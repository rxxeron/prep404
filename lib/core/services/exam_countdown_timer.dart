import 'dart:async';
import 'package:flutter/foundation.dart';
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

  void reset(Duration duration) {
    _ticker?.cancel();
    _completed = false;
    _deadline = DateTime.now().add(duration);
    value = duration.inSeconds;
  }

  void start(Duration duration) {
    reset(duration);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _reconcile());
  }

  void stop() {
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
    if (state == AppLifecycleState.resumed) {
      _reconcile();
      if (!_completed && _deadline != null && _ticker == null) {
        _ticker = Timer.periodic(
          const Duration(seconds: 1),
          (_) => _reconcile(),
        );
      }
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      stop();
    }
  }

  @override
  void dispose() {
    stop();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
