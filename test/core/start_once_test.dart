import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/utils/start_once.dart';

void main() {
  const limit = Duration(seconds: 2);

  testWidgets('starts when init is ready, and only once', (tester) async {
    var runs = 0;
    await startOnce((ready) async => ready(), () => runs++, limit: limit);
    await tester.pump(limit * 2);
    expect(runs, 1);
  });

  testWidgets('does not wait for an init that hangs', (tester) async {
    var runs = 0;
    final hang = Completer<void>();
    late void Function() late_;
    unawaited(startOnce((ready) {
      late_ = ready;
      return hang.future;
    }, () => runs++, limit: limit));
    await tester.pump(const Duration(seconds: 1));
    expect(runs, 0);
    await tester.pump(const Duration(seconds: 1));
    expect(runs, 1);
    late_();
    hang.complete();
    await tester.pump();
    expect(runs, 1);
  });

  testWidgets('starts also when init fails', (tester) async {
    var runs = 0;
    await expectLater(
        startOnce((_) async => throw StateError('no'), () => runs++),
        throwsStateError);
    expect(runs, 1);
  });
}
