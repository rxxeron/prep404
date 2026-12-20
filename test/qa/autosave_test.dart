import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prep404/core/models/question.dart';
import 'package:prep404/core/repositories/exam_repository.dart';
import 'package:prep404/features/exam/domain/answer_autosaver.dart';

void main() {
  testWidgets('a failed save is retried without another edit', (tester) async {
    var online = false;
    var calls = 0;
    final saver = AnswerAutosaver(() async {
      calls++;
      return online;
    });
    saver.changed();
    await tester.pump(const Duration(seconds: 2));
    expect(calls, 1);
    expect(saver.hasUnsaved, isTrue);

    online = true;
    await tester.pump(const Duration(seconds: 5));
    expect(calls, 2);
    expect(saver.hasUnsaved, isFalse);
    saver.close();
    expect(calls, 2);
  });

  testWidgets('leaving after a failed save tries again', (tester) async {
    var calls = 0;
    final saver = AnswerAutosaver(() async => ++calls > 1);
    saver.changed();
    await tester.pump(const Duration(seconds: 2));
    saver.close();
    await tester.pump();
    expect(calls, 2);
    expect(saver.hasUnsaved, isFalse);
  });

  testWidgets('an edit made during a save is sent after it', (tester) async {
    final pending = <Completer<bool>>[];
    final saver = AnswerAutosaver(() {
      pending.add(Completer<bool>());
      return pending.last.future;
    });
    saver.changed();
    await tester.pump(const Duration(seconds: 2));
    saver.changed();
    saver.close();
    expect(pending, hasLength(1));
    pending.first.complete(true);
    await tester.pump();
    expect(pending, hasLength(2));
    pending.last.complete(true);
    await tester.pump();
    expect(saver.hasUnsaved, isFalse);
  });

  test('saves go to the server that started the exam, with answer times',
      () async {
    final sent = <http.Request>[];
    const id = '11111111-1111-4111-8111-111111111111';
    final ok = await http.runWithClient(
      () => ExamRepository().saveAttemptAnswers(
        attemptId: 'a1',
        questions: [
          Question.fromJson({
            'id': id,
            'stem': 'Q',
            'options': [
              {'pos': 1, 'body': 'A'},
              {'pos': 2, 'body': 'B'},
            ],
          }),
        ],
        answers: {id: '2'},
        answerTiming: {
          id: {'ms': 4200, 'changes': 1},
        },
      ),
      () => MockClient((request) async {
        sent.add(request);
        return http.Response('{}', 200);
      }),
    );
    expect(ok, isTrue);
    expect(sent.single.url.toString(),
        'https://api.prep404.app/api/v2/attempts/a1/answers');
    expect(jsonDecode(sent.single.body), {
      'answers': [2],
      'answerMs': [4200],
    });
  });
}
