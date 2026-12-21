import 'dart:async';
import 'package:flutter/widgets.dart';

/// Wall-clock countdown that reconciles after the app is backgrounded.
class ExamCountdownTimer extends ValueNotifier<int>
    with WidgetsBindingObserver {
  ExamCountdownTimer({required this.onComplete}) : super(0) {
    WidgetsBinding.instance.addObserver(this);
  }

  final VoidCallback onComplete;
  Timer? _ticker;
  DateTime? _deadline;
  bool _completed = false;
  bool _stopped = false;

  void reset(Duration duration) {
    _pause();
    _completed = false;
    _stopped = false;
    _deadline = DateTime.now().add(duration);
    value = duration.inSeconds;
  }

  void start(Duration duration) {
    reset(duration);
    _tick();
  }

  /// Stops until [resume]; coming back to the app does not restart it.
  void stop() {
    _stopped = true;
    _pause();
  }

  /// Goes on after [stop] towards the same deadline. The time in between
  /// counts, and a deadline passed meanwhile completes on the next tick.
  void resume() {
    _stopped = false;
    if (!_completed && _deadline != null) _tick();
  }

  void _tick() {
    _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) => _reconcile());
  }

  void _pause() {
    _ticker?.cancel();
    _ticker = null;
  }

  void _reconcile() {
    final deadline = _deadline;
    if (deadline == null || _completed) return;
    final seconds = deadline.difference(DateTime.now()).inSeconds;
    value = seconds > 0 ? seconds : 0;
    if (value == 0) {
      _completed = true;
      stop();
      onComplete();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_stopped) return;
    if (state == AppLifecycleState.resumed) {
      _reconcile();
      if (!_completed && _deadline != null) _tick();
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _pause();
    }
  }

  @override
  void dispose() {
    stop();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
