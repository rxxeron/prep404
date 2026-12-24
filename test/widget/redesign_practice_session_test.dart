import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/learning_insights_repository.dart';
import 'package:prep404/core/repositories/v2_redesign_repository.dart';
import 'package:prep404/features/redesign/learner_refresh.dart';
import 'package:prep404/features/redesign/presentation/screens/practice_session_screen.dart';

import '../support/fake_v2_api.dart';

const _start = 'POST /api/v2/practice/sessions';
const _firstItem = 'PUT /api/v2/practice/sessions/s1/items/1';
const _submit = 'POST /api/v2/practice/sessions/s1/submit';

void main() {
  Future<void> open(WidgetTester tester, FakeV2Api api,
      {PracticeRequest? request}) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => PracticeSessionScreen(
              request: request ?? PracticeRequest.topic(11, 'Vectors'),
              insights: LearningInsightsRepository(client: api),
              repository: V2RedesignRepository(client: api),
            ),
          )),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> check(WidgetTester tester, String option) async {
    await tester.tap(find.text(option));
    await tester.pump();
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
  }

  /// Pumps without settling, so the goal's delayed requests stay pending.
  Future<void> tapAndPump(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  Iterable<FakeCall> starts(FakeV2Api api) =>
      api.of('POST', '/api/v2/practice/sessions');
  dynamic submitted(FakeV2Api api) =>
      api.of('POST', '/api/v2/practice/sessions/s1/submit').last.body['answers'];

  testWidgets('a question about a text shows the text, and it can be folded',
      (tester) async {
    final api = learnerApi();
    final session = practiceSession('s1');
    (session['items'] as List).first['passage'] = 'The river floods.';
    api.routes[_start] = (_) => (201, session);
    await open(tester, api);
    expect(find.text('Read this first'), findsOneWidget);
    expect(find.text('The river floods.'), findsOneWidget);
    await tester.tap(find.text('Read this first'));
    await tester.pumpAndSettle();
    expect(find.text('The river floods.'), findsNothing);
    await check(tester, 'right 1');
    await tester.tap(find.text('Next question'));
    await tester.pumpAndSettle();
    expect(find.text('Read this first'), findsNothing);
  });

  testWidgets('leaving while it saves still updates the other pages',
      (tester) async {
    final api = learnerApi();
    await open(tester, api);
    await check(tester, 'right 1');
    await tapAndPump(tester, 'Next question');
    await check(tester, 'right 2');
    final saving = Completer<void>();
    api.holds[_submit] = [saving];
    final before = LearnerRefresh.revision.value;
    await tapAndPump(tester, 'See result');

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(PracticeSessionScreen), findsNothing);
    expect(LearnerRefresh.revision.value, before);
    saving.complete();
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(LearnerRefresh.revision.value, greaterThan(before));
  });

  testWidgets('the server marks each answer and the result', (tester) async {
    final api = learnerApi();
    final before = LearnerRefresh.revision.value;
    await open(tester, api);
    expect(
        starts(api).single.body, {'mode': 'topic', 'topicId': 11, 'size': 10});

    await check(tester, 'wrong 1');
    expect(find.text('Not quite. The answer is B) right 1'), findsOneWidget);
    expect(find.text('Because 1'), findsOneWidget);
    expect(find.text('Ask Bhaiya'), findsOneWidget);

    await tapAndPump(tester, 'Next question');
    expect(find.text('Question 2 of 2'), findsOneWidget);
    await check(tester, 'right 2');
    expect(find.text('Right.'), findsOneWidget);
    await tapAndPump(tester, 'See result');

    expect(submitted(api), [1, 2]);
    expect(find.text('1 of 2 correct'), findsOneWidget);
    expect(find.text('1 mistake is ready to fix'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 2));
    // 5 of 20 minutes: nothing may say the goal is met.
    expect(find.textContaining('goal is done'), findsNothing);
    expect(LearnerRefresh.revision.value, greaterThan(before));

    await tester.tap(find.text('Fix 1 mistake · 1 min'));
    await tester.pumpAndSettle();
    expect(starts(api).last.body, {
      'mode': 'vault',
      'questionIds': ['q1'],
      'newQuestions': true,
    });
  });

  testWidgets('the goal banner shows when the server says the goal is met',
      (tester) async {
    final api = learnerApi();
    api.routes['GET /api/v2/me/today'] = (_) => (200, today(doneMinutes: 21));
    await open(tester, api);
    await check(tester, 'right 1');
    await tapAndPump(tester, 'Next question');
    await check(tester, 'right 2');
    await tapAndPump(tester, 'See result');
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('Today’s 20-minute goal is done'), findsOneWidget);
    expect(find.textContaining('ready to fix'), findsNothing);
  });

  testWidgets('a failed start can be tried again with the same key',
      (tester) async {
    final api = learnerApi();
    final start = api.routes.remove(_start)!;
    await open(tester, api);
    expect(find.text('Couldn’t open this session'), findsOneWidget);

    api.routes[_start] = start;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Question 1 of 2'), findsOneWidget);
    expect(starts(api), hasLength(2));
    final keys = starts(api).map((c) => c.headers['Idempotency-Key']).toSet();
    expect(keys.single, isNotEmpty);
  });

  testWidgets('a lost answer or result can be sent again', (tester) async {
    final api = learnerApi();
    final item = api.routes.remove(_firstItem)!;
    final submit = api.routes.remove(_submit)!;
    await open(tester, api);
    await check(tester, 'right 1');
    expect(find.text('Couldn’t check that answer. Try again.'), findsOneWidget);
    api.routes[_firstItem] = item;
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    expect(find.text('Right.'), findsOneWidget);
    await tapAndPump(tester, 'Next question');
    await check(tester, 'right 2');
    await tapAndPump(tester, 'See result');
    expect(find.text('Couldn’t save this session'), findsOneWidget);

    api.routes[_submit] = submit;
    await tapAndPump(tester, 'Try again');
    expect(find.text('2 of 2 correct'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('leaving part way asks first and counts what was checked',
      (tester) async {
    final api = learnerApi();
    await open(tester, api);
    await check(tester, 'right 1');
    await tapAndPump(tester, 'Next question');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('End this session?'), findsOneWidget);
    await tapAndPump(tester, 'End session');
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 2));
    expect(submitted(api), [2, 0]);
  });

  testWidgets('an answer held back for an open exam is not called wrong',
      (tester) async {
    final api = learnerApi();
    api.routes[_firstItem] =
        (b) => (200, {'position': 1, 'chosen': b['chosen'], 'correct': null});
    await open(tester, api);
    await check(tester, 'wrong 1');
    expect(find.textContaining('Saved. This question is in an exam'),
        findsOneWidget);
    expect(find.textContaining('Not quite'), findsNothing);
  });

  testWidgets('questions are answered in any order, and blank ones are asked about',
      (tester) async {
    final api = learnerApi();
    await open(tester, api);
    // Both questions are on one page: the second one first.
    await tester.scrollUntilVisible(find.text('right 2'), 200,
        scrollable: find.byType(Scrollable).first);
    await check(tester, 'right 2');
    // What to do next is never hidden under the bar.
    expect(find.text('Next question').hitTestable(), findsOneWidget);
    expect(find.text('1 of 2 answered'), findsOneWidget);
    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();
    expect(find.text('Finish with 1 left blank?'), findsOneWidget);
    await tester.tap(find.text('Keep going'));
    await tester.pumpAndSettle();
    // The one that is left is above.
    await tester.tap(find.text('Next question'));
    await tester.pumpAndSettle();
    expect(find.text('Question 1 of 2'), findsOneWidget);
    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();
    await tapAndPump(tester, 'Finish now');
    await tester.pump(const Duration(seconds: 3));
    expect(submitted(api), [0, 2]);
  });

  testWidgets('the list shows every question by subject and opens one',
      (tester) async {
    final api = learnerApi();
    await open(tester, api);
    await check(tester, 'wrong 1');
    await tester.tap(find.text('1 of 2 answered'));
    await tester.pumpAndSettle();
    expect(find.text('Wrong (1)'), findsOneWidget);
    expect(find.text('Not yet (1)'), findsOneWidget);
    await tester.tap(find.text('1 left'));
    await tester.pumpAndSettle();
    expect(find.text('All questions'), findsNothing);
    expect(tester.getTopLeft(find.text('Question 2 of 2')).dy, lessThan(200));
  });

  testWidgets('a paper is left with its answers kept, and picked up again',
      (tester) async {
    final api = learnerApi();
    final paper = PracticeRequest.paper('exam-1', 'BRACU Fall 2024');
    await open(tester, api, request: paper);
    expect(starts(api).single.body, {'mode': 'paper', 'examId': 'exam-1'});
    await check(tester, 'wrong 1');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Leave this paper?'), findsOneWidget);
    await tester.tap(find.text('Leave for now'));
    await tester.pumpAndSettle();
    expect(find.byType(PracticeSessionScreen), findsNothing);
    expect(api.of('POST', '/api/v2/practice/sessions/s1/submit'), isEmpty);

    api.routes[_start] = (_) => (
          200,
          {
            ...practiceSession('s1'),
            'answered': [
              {
                'position': 1,
                'questionId': 'q1',
                'chosen': 1,
                'correct': false,
                'correctOption': 2,
              }
            ],
          }
        );
    await open(tester, api, request: paper);
    expect(find.text('Question 2 of 2'), findsOneWidget);
    await check(tester, 'right 2');
    await tapAndPump(tester, 'See result');
    await tester.pump(const Duration(seconds: 3));
    expect(submitted(api), [1, 2]);
  });

  testWidgets('a paper whose questions are in an open exam says so',
      (tester) async {
    final api = learnerApi();
    api.routes[_start] = (_) => (409, {'error': 'no_questions'});
    await open(tester, api,
        request: PracticeRequest.paper('exam-1', 'BRACU Fall 2024'));
    expect(find.textContaining('in an exam that is still open'),
        findsOneWidget);
    expect(find.textContaining('another topic'), findsNothing);
  });

  testWidgets('an empty topic says so', (tester) async {
    final api = learnerApi();
    api.routes[_start] = (_) => (409, {'error': 'no_questions'});
    await open(tester, api);
    expect(find.text('No questions to practise right now'), findsOneWidget);
  });
}
