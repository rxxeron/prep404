import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:posthog_flutter/posthog_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../firebase_options.dart';
import 'api_client.dart';

/// Product & Behavioral Analytics:
/// One `track()` / `screen()` call dispatches to:
///  1. PostHog (US cloud funnels, per-user timelines, retention, session replay)
///  2. Firebase Analytics (GA4)
///  3. First-party Prep404 Lightsail PostgreSQL (`POST /api/v2/telemetry/events`)
///     for per-learner open time, screen time, and per-question answering time.
///
/// Rules:
/// - Only the Supabase user id identifies a learner. Never email, phone, names or TrxIDs.
/// - Everything is off when the learner turns analytics off in Settings.
class AnalyticsService with WidgetsBindingObserver {
  static final AnalyticsService _instance = AnalyticsService._internal();
  factory AnalyticsService() => _instance;
  AnalyticsService._internal();

  static const _kAnalyticsOn = 'analytics_enabled';
  static const _kTrainingOptIn = 'analytics_training_opt_in';
  static const _kLegacyConsent = 'analytics_consent_enabled';
  static final _nameOk = RegExp(r'^[a-z][a-z0-9_]{0,39}$');
  static const _blockedKeys = {'email', 'phone', 'name', 'trxid', 'password', 'token'};
  static const int _behaviorFlushThreshold = 15;

  bool _ready = false;
  bool _posthogReady = false;
  bool _enabled = true;
  bool _trainingOptIn = false;
  bool _observerAttached = false;
  int _identityEpoch = 0;
  String? _currentUserId;
  FirebaseAnalytics? _firebase;

  // Session & screen duration tracking
  String _sessionId = _newSessionId();
  DateTime _sessionOpenedAt = DateTime.now().toUtc();
  String? _activeScreen;
  DateTime? _activeScreenEnteredAt;

  // Per-question answering timer & option-switch tracking
  final Map<String, DateTime> _questionViewedAt = {};
  final Map<String, int> _questionOptionChanges = {};

  // First-party behavior event batch queue
  final List<Map<String, dynamic>> _behaviorQueue = [];
  Timer? _flushTimer;
  bool _isFlushingBehavior = false;

  bool get enabled => _enabled;
  bool get trainingOptIn => _trainingOptIn;

  static String _newSessionId() =>
      's_${DateTime.now().toUtc().millisecondsSinceEpoch}';

  String get _platformTag {
    if (kIsWeb) return 'web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'android';
      case TargetPlatform.iOS:
        return 'ios';
      case TargetPlatform.windows:
      case TargetPlatform.macOS:
      case TargetPlatform.linux:
        return 'desktop';
      default:
        return 'unknown';
    }
  }

  Future<void> init() async {
    if (_ready) return;
    _ready = true;
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getBool(_kAnalyticsOn) ?? prefs.getBool(_kLegacyConsent);
    _enabled = saved ?? true;
    if (saved != null && !prefs.containsKey(_kAnalyticsOn)) {
      await prefs.setBool(_kAnalyticsOn, saved);
    }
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
              : (envHost.isNotEmpty ? envHost : 'https://us.i.posthog.com')
          ..captureApplicationLifecycleEvents = true
          ..personProfiles = PostHogPersonProfiles.identifiedOnly
          ..sessionReplay = true;
        await Posthog().setup(config);
        _posthogReady = true;
        if (!_enabled) await Posthog().optOut();
      } catch (e) {
        debugPrint('Analytics: PostHog unavailable ($e)');
      }
    }

    if (!_observerAttached) {
      try {
        WidgetsBinding.instance.addObserver(this);
        _observerAttached = true;
      } catch (_) {
        // Safe in headless/unit tests without binding
      }
    }

    _sessionId = _newSessionId();
    _sessionOpenedAt = DateTime.now().toUtc();
    _flushTimer?.cancel();
    _flushTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      unawaited(flushBehaviorEvents());
    });

    track('app_opened', {'platform': _platformTag});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_enabled) return;
    if (state == AppLifecycleState.resumed) {
      _sessionId = _newSessionId();
      _sessionOpenedAt = DateTime.now().toUtc();
      track('app_opened', {'platform': _platformTag});
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      final durationMs = DateTime.now()
          .toUtc()
          .difference(_sessionOpenedAt)
          .inMilliseconds
          .clamp(0, 86400000);
      _closeActiveScreen();
      _enqueueBehavior(
        eventName: 'app_backgrounded',
        durationMs: durationMs,
        properties: {'lifecycle_state': state.name},
      );
      if (_posthogReady) {
        unawaited(Posthog().capture(eventName: 'app_backgrounded', properties: {
          'duration_ms': durationMs,
          'lifecycle_state': state.name,
        }));
      }
      unawaited(flushBehaviorEvents());
    }
  }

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
      await Posthog().identify(
        userId: userId,
        userProperties: {'training_opt_in': _trainingOptIn, 'platform': _platformTag},
      );
    }
    unawaited(flushBehaviorEvents());
  }

  Future<void> reset() async {
    unawaited(flushBehaviorEvents());
    ++_identityEpoch;
    _currentUserId = null;
    _trainingOptIn = false;
    _questionViewedAt.clear();
    _questionOptionChanges.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kTrainingOptIn);
    await _firebase?.setUserProperty(name: 'training_opt_in', value: 'false');
    await _firebase?.setUserId(id: null);
    if (_posthogReady) await Posthog().reset();
  }

  void _closeActiveScreen() {
    if (_activeScreen == null || _activeScreenEnteredAt == null) return;
    final elapsedMs = DateTime.now()
        .toUtc()
        .difference(_activeScreenEnteredAt!)
        .inMilliseconds
        .clamp(0, 86400000);
    final prev = _activeScreen!;
    _activeScreen = null;
    _activeScreenEnteredAt = null;
    _enqueueBehavior(
      eventName: 'screen_exited',
      screenName: prev,
      durationMs: elapsedMs,
      properties: {'screen_name': prev},
    );
    if (_posthogReady) {
      unawaited(Posthog().capture(eventName: 'screen_exited', properties: {
        'screen_name': prev,
        'duration_ms': elapsedMs,
      }));
    }
  }

  void screen(String name) {
    if (!_enabled) return;
    if (_activeScreen != name) {
      _closeActiveScreen();
      _activeScreen = name;
      _activeScreenEnteredAt = DateTime.now().toUtc();
      _enqueueBehavior(
        eventName: 'screen_viewed',
        screenName: name,
        properties: {'screen_name': name},
      );
    }
    unawaited(_firebase?.logScreenView(screenName: name));
    if (_posthogReady) unawaited(Posthog().screen(screenName: name));
  }

  /// Mark when a learner sees a question so we can compute exact `time_to_answer_ms`.
  void trackQuestionViewed({
    required String questionId,
    String? subjectCode,
    int? topicId,
    String mode = 'practice',
  }) {
    if (!_enabled || questionId.isEmpty) return;
    _questionViewedAt[questionId] = DateTime.now().toUtc();
    _questionOptionChanges[questionId] = 0;
    track('question_viewed', {
      'question_id': questionId,
      if (subjectCode != null) 'subject_code': subjectCode,
      if (topicId != null) 'topic_id': topicId,
      'mode': mode,
    });
  }

  /// Record every option tap (captures hesitation & answer switching).
  void trackQuestionOptionSelected({
    required String questionId,
    required int optionIndex,
    String? subjectCode,
    int? topicId,
    String mode = 'practice',
  }) {
    if (!_enabled || questionId.isEmpty) return;
    final changes = (_questionOptionChanges[questionId] ?? 0) + 1;
    _questionOptionChanges[questionId] = changes;
    final viewedAt = _questionViewedAt[questionId];
    final elapsedMs = viewedAt != null
        ? DateTime.now().toUtc().difference(viewedAt).inMilliseconds.clamp(0, 86400000)
        : null;
    track('question_option_selected', {
      'question_id': questionId,
      'option_index': optionIndex,
      'option_changes': changes,
      if (elapsedMs != null) 'duration_ms': elapsedMs,
      if (subjectCode != null) 'subject_code': subjectCode,
      if (topicId != null) 'topic_id': topicId,
      'mode': mode,
    });
  }

  /// Record final answer submission with exact answering duration & hesitation count.
  void trackQuestionAnswered({
    required String questionId,
    required bool isCorrect,
    int? explicitDurationMs,
    String? subjectCode,
    int? topicId,
    bool usedHint = false,
    String mode = 'practice',
  }) {
    if (!_enabled || questionId.isEmpty) return;
    final viewedAt = _questionViewedAt.remove(questionId);
    final optionChanges = _questionOptionChanges.remove(questionId) ?? 1;
    final durationMs = explicitDurationMs ??
        (viewedAt != null
            ? DateTime.now().toUtc().difference(viewedAt).inMilliseconds.clamp(0, 86400000)
            : null);
    track('question_answered', {
      'question_id': questionId,
      'is_correct': isCorrect,
      'option_changes': optionChanges,
      'used_hint': usedHint,
      if (durationMs != null) 'duration_ms': durationMs,
      if (subjectCode != null) 'subject_code': subjectCode,
      if (topicId != null) 'topic_id': topicId,
      'mode': mode,
    });
  }

  /// Record skipped question with time spent before skipping.
  void trackQuestionSkipped({
    required String questionId,
    String? subjectCode,
    int? topicId,
    String mode = 'practice',
  }) {
    if (!_enabled || questionId.isEmpty) return;
    final viewedAt = _questionViewedAt.remove(questionId);
    _questionOptionChanges.remove(questionId);
    final durationMs = viewedAt != null
        ? DateTime.now().toUtc().difference(viewedAt).inMilliseconds.clamp(0, 86400000)
        : null;
    track('question_skipped', {
      'question_id': questionId,
      if (durationMs != null) 'duration_ms': durationMs,
      if (subjectCode != null) 'subject_code': subjectCode,
      if (topicId != null) 'topic_id': topicId,
      'mode': mode,
    });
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
    if (_posthogReady) {
      unawaited(Posthog().capture(eventName: event, properties: clean));
    }
    final durationRaw = clean['duration_ms'];
    final questionIdRaw = clean['question_id'];
    final subjectRaw = clean['subject_code'];
    final topicRaw = clean['topic_id'];
    _enqueueBehavior(
      eventName: event,
      screenName: _activeScreen,
      durationMs: durationRaw is num ? durationRaw.toInt().clamp(0, 86400000) : null,
      questionId: questionIdRaw is String && _isUuid(questionIdRaw) ? questionIdRaw : null,
      subjectCode: subjectRaw is String ? subjectRaw : null,
      topicId: topicRaw is num && topicRaw.toInt() > 0 ? topicRaw.toInt() : null,
      properties: clean,
    );
  }

  static final _uuidRe = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );
  static bool _isUuid(String s) => _uuidRe.hasMatch(s);

  void _enqueueBehavior({
    required String eventName,
    String? screenName,
    int? durationMs,
    String? questionId,
    String? subjectCode,
    int? topicId,
    Map<String, Object> properties = const {},
  }) {
    if (!_enabled) return;
    _behaviorQueue.add({
      'eventName': eventName,
      'sessionId': _sessionId,
      if (screenName != null) 'screenName': screenName,
      'platform': _platformTag,
      if (durationMs != null) 'durationMs': durationMs,
      if (questionId != null) 'questionId': questionId,
      if (subjectCode != null) 'subjectCode': subjectCode,
      if (topicId != null) 'topicId': topicId,
      'properties': properties,
      'occurredAt': DateTime.now().toUtc().toIso8601String(),
    });
    if (_behaviorQueue.length >= _behaviorFlushThreshold) {
      unawaited(flushBehaviorEvents());
    }
  }

  Future<void> flushBehaviorEvents() async {
    if (_isFlushingBehavior || _behaviorQueue.isEmpty) return;
    if (_currentUserId == null || _currentUserId!.isEmpty) return;
    _isFlushingBehavior = true;
    final batch = _behaviorQueue.take(50).toList();
    _behaviorQueue.removeRange(0, batch.length);
    try {
      final ok = await ApiClient().submitBehaviorEvents(batch);
      if (!ok && _behaviorQueue.length < 100) {
        _behaviorQueue.insertAll(0, batch.take(25));
      }
    } catch (_) {
      if (_behaviorQueue.length < 100) {
        _behaviorQueue.insertAll(0, batch.take(25));
      }
    } finally {
      _isFlushingBehavior = false;
    }
  }

  Future<void> setEnabled(bool on) async {
    _enabled = on;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kAnalyticsOn, on);
    await _firebase?.setAnalyticsCollectionEnabled(on);
    if (_posthogReady) on ? await Posthog().optIn() : await Posthog().optOut();
    if (!on) {
      _behaviorQueue.clear();
    } else {
      final userId = _currentUserId;
      final epoch = _identityEpoch;
      if (userId != null && userId.isNotEmpty) {
        await _firebase?.setUserId(id: userId);
        if (epoch == _identityEpoch && _enabled && _posthogReady) {
          await Posthog().identify(
            userId: userId,
            userProperties: {'training_opt_in': _trainingOptIn, 'platform': _platformTag},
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
      await Posthog().capture(eventName: 'training_opt_in_changed', properties: {
        'value': on ? 1 : 0,
        r'$set': {'training_opt_in': on},
      });
    }
  }
}
