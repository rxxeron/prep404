import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/features/exam/domain/exam_integrity_tracker.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const q1 = '00000000-0000-0000-0000-000000000001';

  test('counts leaving the exam and ignores events when stopped', () async {
    final t = ExamIntegrityTracker()..start();
    t.didChangeAppLifecycleState(AppLifecycleState.inactive);
    t.didChangeAppLifecycleState(AppLifecycleState.paused); // same exit
    await Future<void>.delayed(const Duration(milliseconds: 20));
    t.didChangeAppLifecycleState(AppLifecycleState.resumed);
    t.stop();
    t.didChangeAppLifecycleState(AppLifecycleState.paused); // after stop
    final j = t.integrityJson();
    expect(j['awayCount'], 1);
    expect(j['awayTotalMs'] as int, greaterThanOrEqualTo(15));
    expect(j.containsKey('foregroundApp'), isFalse);
  });

  test('answer timing counts changes and skips non-uuid ids', () {
    final t = ExamIntegrityTracker()..start();
    t.onAnswer(q1);
    t.onAnswer(q1);
    t.onAnswer('local-q');
    t.stop();
    final timing = t.answerTimingJson();
    expect(timing.keys, [q1]);
    expect(timing[q1]!['changes'], 1);
  });
}
