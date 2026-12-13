import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:posthog_flutter/posthog_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../firebase_options.dart';

/// Product analytics: one `track()` call goes to Firebase Analytics (GA4, with the
/// BigQuery export as the raw copy for training) and PostHog (funnels, retention).
///
/// Rules:
/// - Only the Supabase user id identifies a learner. Never email, phone, names or TrxIDs.
/// - Everything is off when the learner turns analytics off in Settings.
/// - "Use my activity to improve Prep404 AI" is a separate opt-in, off by default,
///   sent as a user property so training exports can filter on it.
class AnalyticsService {
  static final AnalyticsService _instance = AnalyticsService._internal();
  factory AnalyticsService() => _instance;
  AnalyticsService._internal();

  static const _kAnalyticsOn = 'analytics_enabled';
  static const _kTrainingOptIn = 'analytics_training_opt_in';
  /// Opt-out key written by the earlier settings screen. Honoured so an existing
  /// opt-out is never silently turned back on.
  static const _kLegacyConsent = 'analytics_consent_enabled';
  static final _nameOk = RegExp(r'^[a-z][a-z0-9_]{0,39}$');
  static const _blockedKeys = {'email', 'phone', 'name', 'trxid', 'password', 'token'};

  bool _ready = false;
  bool _posthogReady = false;
  bool _enabled = true;
  bool _trainingOptIn = false;
  int _identityEpoch = 0;
  String? _currentUserId;
  FirebaseAnalytics? _firebase;

  bool get enabled => _enabled;
  bool get trainingOptIn => _trainingOptIn;

  Future<void> init() async {
    if (_ready) return;
    _ready = true;
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getBool(_kAnalyticsOn) ?? prefs.getBool(_kLegacyConsent);
    _enabled = saved ?? true;
    if (saved != null && !prefs.containsKey(_kAnalyticsOn)) await prefs.setBool(_kAnalyticsOn, saved);
    _trainingOptIn = prefs.getBool(_kTrainingOptIn) ?? false;

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      }
      _firebase = FirebaseAnalytics.instance;
      await _firebase!.setAnalyticsCollectionEnabled(_enabled);
      await _firebase!.setUserProperty(name: 'training_opt_in', value: '$_trainingOptIn');
    } catch (e) {
      debugPrint('Analytics: Firebase unavailable ($e)');
    }

    const compileKey = String.fromEnvironment('POSTHOG_API_KEY');
    final envKey = dotenv.isInitialized ? (dotenv.env['POSTHOG_API_KEY'] ?? '') : '';
    final key = compileKey.isNotEmpty ? compileKey : envKey;
    if (key.isNotEmpty) {
      try {
        const compileHost = String.fromEnvironment('POSTHOG_HOST');
        final envHost = dotenv.isInitialized ? (dotenv.env['POSTHOG_HOST'] ?? '') : '';
        final config = PostHogConfig(key)
          ..host = compileHost.isNotEmpty
              ? compileHost
              : (envHost.isNotEmpty ? envHost : 'https://eu.i.posthog.com')
          ..captureApplicationLifecycleEvents = true
          ..personProfiles = PostHogPersonProfiles.identifiedOnly
          ..sessionReplay = false; // turn on later, with input masking, after review
        await Posthog().setup(config);
        _posthogReady = true;
        if (!_enabled) await Posthog().optOut();
      } catch (e) {
        debugPrint('Analytics: PostHog unavailable ($e)');
      }
    }
  }

  /// [accountConsent] reads the learner's saved choice from the server
  /// (null when it can't be read). A saved opt-out always wins; a failed read
  /// never turns collection on.
  Future<void> identify(String userId, {Future<bool?> Function()? accountConsent}) async {
    if (userId.isEmpty) return;
    final epoch = ++_identityEpoch;
    _currentUserId = userId;
    if (accountConsent != null) {
      final account = await accountConsent();
      if (epoch != _identityEpoch) return;
      if (account == false && _enabled) await setEnabled(false);
      if (epoch != _identityEpoch) return;
    }
    if (!_enabled) return;
    await _firebase?.setUserId(id: userId);
    if (epoch != _identityEpoch) return;
    if (_posthogReady) {
      await Posthog().identify(userId: userId, userProperties: {'training_opt_in': _trainingOptIn});
    }
  }

  /// Called at sign-out. Training consent belongs to the account, so it is
  /// cleared here and never carried over to the next learner on this device.
  Future<void> reset() async {
    ++_identityEpoch;
    _currentUserId = null;
    _trainingOptIn = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kTrainingOptIn);
    await _firebase?.setUserProperty(name: 'training_opt_in', value: 'false');
    await _firebase?.setUserId(id: null);
    if (_posthogReady) await Posthog().reset();
  }

  void screen(String name) {
    if (!_enabled) return;
    unawaited(_firebase?.logScreenView(screenName: name));
    if (_posthogReady) unawaited(Posthog().screen(screenName: name));
  }

  /// Event names: snake_case, ≤40 chars (GA4 limit). Props: ≤25, primitives only.
  void track(String event, [Map<String, Object?> props = const {}]) {
    if (!_enabled) return;
    assert(_nameOk.hasMatch(event), 'Bad analytics event name: $event');
    if (!_nameOk.hasMatch(event)) return;
    final clean = <String, Object>{};
    for (final e in props.entries) {
      if (clean.length >= 25) break;
      final k = e.key.toLowerCase();
      if (_blockedKeys.any(k.contains)) continue;
      final v = e.value;
      if (v is num) {
        clean[k] = v;
      } else if (v is String) {
        clean[k] = v.length > 100 ? v.substring(0, 100) : v;
      } else if (v is bool) {
        clean[k] = v ? 1 : 0; // GA4 has no bool params
      }
    }
    unawaited(_firebase?.logEvent(name: event, parameters: clean));
    if (_posthogReady) unawaited(Posthog().capture(eventName: event, properties: clean));
  }

  Future<void> setEnabled(bool on) async {
    _enabled = on;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kAnalyticsOn, on);
    await _firebase?.setAnalyticsCollectionEnabled(on);
    if (_posthogReady) on ? await Posthog().optIn() : await Posthog().optOut();
    if (on) {
      final userId = _currentUserId;
      final epoch = _identityEpoch;
      if (userId != null && userId.isNotEmpty) {
        await _firebase?.setUserId(id: userId);
        if (epoch == _identityEpoch && _enabled && _posthogReady) {
          await Posthog().identify(
            userId: userId,
            userProperties: {'training_opt_in': _trainingOptIn},
          );
        }
      }
    }
  }

  Future<void> setTrainingOptIn(bool on) async {
    _trainingOptIn = on;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kTrainingOptIn, on);
    await _firebase?.setUserProperty(name: 'training_opt_in', value: '$on');
    if (_posthogReady) {
      // `$set` updates the person property, not just this event.
      await Posthog().capture(eventName: 'training_opt_in_changed', properties: {
        'value': on ? 1 : 0,
        r'$set': {'training_opt_in': on},
      });
    }
  }
}
