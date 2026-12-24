import 'dart:async';

/// Runs [init], which calls the function it is given when it is done, and then
/// [run]. With a [limit], [run] does not wait longer than that. It runs once.
Future<void> startOnce(
  Future<void> Function(void Function() ready) init,
  void Function() run, {
  Duration? limit,
}) async {
  var started = false;
  void start() {
    if (started) return;
    started = true;
    run();
  }

  final timer = limit == null ? null : Timer(limit, start);
  try {
    await init(start);
  } finally {
    timer?.cancel();
    start();
  }
}
