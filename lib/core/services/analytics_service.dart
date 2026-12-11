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
  static final _nameOk = RegExp(r'^[a-z][a-z0-9_]{0,39}$');
  static const _blockedKeys = {'email', 'phone', 'name', 'trxid', 'password', 'token'};

  bool _ready = false;
  bool _posthogReady = false;
  bool _enabled = true;
  bool _trainingOptIn = false;
  FirebaseAnalytics? _firebase;

  bool get enabled => _enabled;
  bool get trainingOptIn => _trainingOptIn;

  Future<void> init() async {
    if (_ready) return;
    _ready = true;
    final prefs = await SharedPreferences.getInstance();
    _enabled = prefs.getBool(_kAnalyticsOn) ?? true;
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

    final key = dotenv.maybeGet('POSTHOG_API_KEY') ?? const String.fromEnvironment('POSTHOG_API_KEY');
    if (key.isNotEmpty) {
      try {
        final config = PostHogConfig(key)
          ..host = dotenv.maybeGet('POSTHOG_HOST') ?? 'https://eu.i.posthog.com'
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

  Future<void> identify(String userId) async {
    if (!_enabled || userId.isEmpty) return;
    await _firebase?.setUserId(id: userId);
    if (_posthogReady) {
      await Posthog().identify(userId: userId, userProperties: {'training_opt_in': _trainingOptIn});
    }
  }

  Future<void> reset() async {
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
  }

  Future<void> setTrainingOptIn(bool on) async {
    _trainingOptIn = on;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kTrainingOptIn, on);
    await _firebase?.setUserProperty(name: 'training_opt_in', value: '$on');
    if (_posthogReady) {
      await Posthog().capture(eventName: 'training_opt_in_changed', properties: {'value': on ? 1 : 0});
    }
  }
}
