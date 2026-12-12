import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Watches one exam attempt for fairness signals and per-question timing.
///
/// Privacy: it only records THAT the exam lost focus and for how long.
/// It never asks which other app was opened, and needs no extra permission.
class ExamIntegrityTracker with WidgetsBindingObserver {
  static const _secureChannel = MethodChannel('prep404/secure_screen');

  bool _running = false;
  int _awayCount = 0;
  int _awayTotalMs = 0;
  int _longestAwayMs = 0;
  bool _multiWindow = false;
  DateTime? _awaySince;
  Size? _baseSize;

  final Stopwatch _sinceLastAnswer = Stopwatch();
  final Map<String, int> _timeMs = {};
  final Map<String, int> _changes = {};

  void start() {
    if (_running) return;
    _running = true;
    WidgetsBinding.instance.addObserver(this);
    _baseSize = _displayOrCurrentSize();
    _checkMultiWindow();
    _sinceLastAnswer
      ..reset()
      ..start();
    _setSecure(true);
  }

  /// Restart tracking after [stop] without losing what was recorded so far,
  /// e.g. when a submission fails and the learner can still edit answers.
  void resume() {
    if (_running) return;
    _running = true;
    WidgetsBinding.instance.addObserver(this);
    _baseSize ??= _displayOrCurrentSize();
    _checkMultiWindow();
    final currentLifecycle = WidgetsBinding.instance.lifecycleState;
    if (currentLifecycle != null && currentLifecycle != AppLifecycleState.resumed) {
      didChangeAppLifecycleState(currentLifecycle);
    }
    _sinceLastAnswer.start();
    _setSecure(true);
  }

  void stop() {
    if (!_running) return;
    _closeAwayWindow();
    _running = false;
    _sinceLastAnswer.stop();
    WidgetsBinding.instance.removeObserver(this);
    _setSecure(false);
  }

  /// Call whenever the learner picks / changes / clears an answer.
  void onAnswer(String questionId) {
    if (!_running) return;
    final elapsed = _sinceLastAnswer.elapsedMilliseconds;
    _timeMs[questionId] = (_timeMs[questionId] ?? 0) + elapsed;
    if (_changes.containsKey(questionId)) {
      _changes[questionId] = _changes[questionId]! + 1;
    } else {
      _changes[questionId] = 0;
    }
    _sinceLastAnswer
      ..reset()
      ..start();
  }

  Map<String, dynamic> integrityJson() => {
        'platform': kIsWeb
            ? 'web'
            : defaultTargetPlatform == TargetPlatform.iOS
                ? 'ios'
                : 'android',
        'awayCount': _awayCount,
        'awayTotalMs': _awayTotalMs,
        'longestAwayMs': _longestAwayMs,
        'multiWindow': _multiWindow,
        'screenCaptureBlocked': 0,
      };

  static final _uuid = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
      caseSensitive: false);

  /// Only server question ids (UUIDs); offline/local ids are skipped.
  Map<String, Map<String, int>> answerTimingJson() => {
        for (final id in _timeMs.keys)
          if (_uuid.hasMatch(id))
            id: {'ms': _timeMs[id]!, 'changes': _changes[id] ?? 0},
      };

  int get awayCount => _awayCount;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_running) return;
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        if (_awaySince == null) {
          _awaySince = DateTime.now();
          _awayCount++;
        }
        break;
      case AppLifecycleState.resumed:
        _closeAwayWindow();
        break;
      case AppLifecycleState.detached:
        break;
    }
  }

  @override
  void didChangeMetrics() {
    if (!_running || _baseSize == null) return;
    _checkMultiWindow();
  }

  void _checkMultiWindow() {
    if (_baseSize == null) return;
    final now = _currentSize();
    if (now == null) return;
    // Split-screen / floating window shrinks the window noticeably.
    // Rotation swaps width/height, so compare areas.
    final baseArea = _baseSize!.width * _baseSize!.height;
    final nowArea = now.width * now.height;
    if (baseArea > 0 && nowArea / baseArea < 0.8) _multiWindow = true;
  }

  void _closeAwayWindow() {
    final since = _awaySince;
    if (since == null) return;
    final ms = DateTime.now().difference(since).inMilliseconds;
    _awayTotalMs += ms;
    if (ms > _longestAwayMs) _longestAwayMs = ms;
    _awaySince = null;
  }

  Size? _displayOrCurrentSize() {
    final views = PlatformDispatcher.instance.views;
    if (views.isEmpty) return null;
    final view = views.first;
    final displaySize = view.display.size;
    if (displaySize.width > 0 && displaySize.height > 0) {
      return displaySize;
    }
    return view.physicalSize;
  }

  Size? _currentSize() {
    final views = PlatformDispatcher.instance.views;
    if (views.isEmpty) return null;
    return views.first.physicalSize;
  }

  Future<void> _setSecure(bool on) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _secureChannel.invokeMethod<void>('setSecure', on);
    } catch (_) {
      // Older builds without the channel: ignore.
    }
  }
}
