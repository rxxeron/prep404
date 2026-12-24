import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/learning_insights_repository.dart';
import 'package:prep404/core/repositories/plan_repository.dart';
import 'package:prep404/features/redesign/presentation/screens/start_test_screen.dart';

import '../support/fake_v2_api.dart';

Map<String, Object?> _exam(String code, String name) => {
      'blueprintCode': code,
      'name': name,
      'institutionCode': 'BRACU',
      'questions': 2,
      'minutes': 3,
      'subjects': [
        {'subjectCode': 'physics', 'questions': 2}
      ],
    };

Map<String, Object?> _state(int answered, {bool done = false}) => {
      'testId': 't1',
      'blueprintCode': 'bracu-cse-eng',
      'name': 'BRACU Engineering',
      'institutionCode': 'BRACU',
      'status': done ? 'graded' : 'open',
      'questions': 2,
      'minutes': 3,
      'answered': answered,
      'question': done
          ? null
          : {
              'position': answered + 1,
              'subjectCode': 'physics',
              'stem': 'Question number ${answered + 1}?',
              'options': [
                {'pos': 1, 'body': 'First'},
                {'pos': 2, 'body': 'Second'},
              ],
            },
      'result': done
          ? {
              'target': 0.7,
              'asked': 2,
              'right': 1,
              'subjects': [
                {
                  'subjectCode': 'physics',
                  'asked': 2,
                  'right': 1,
                  'share': 0.5,
                  'level': 'building'
                }
              ],
              'weakTopics': [
                {'topicId': 11, 'subjectCode': 'physics', 'asked': 1, 'right': 0}
              ],
            }
          : null,
    };

FakeV2Api _api({List<Object>? exams, Object? open}) => learnerApi()
  ..routes['GET /api/v2/start-test/options'] = ((_) => (
        200,
        {
          'exams': exams ?? [_exam('bracu-cse-eng', 'BRACU Engineering')]
        }
      ))
  ..routes['GET /api/v2/start-test'] = ((_) => (200, {'test': open}))
  ..routes['POST /api/v2/start-test'] = ((_) => (201, _state(0)))
  ..routes['PUT /api/v2/start-test/t1/answers/1'] = ((_) => (200, _state(1)))
  ..routes['PUT /api/v2/start-test/t1/answers/2'] =
      ((_) => (200, _state(2, done: true)));

Future<List<bool>> _pump(WidgetTester tester, FakeV2Api api,
    {bool first = false}) async {
  tester.view.physicalSize = const Size(400, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final done = <bool>[];
  await tester.pumpWidget(MaterialApp(
    home: StartTestScreen(
      institutions: const ['BRACU', 'NSU'],
      afterOnboarding: first,
      repository: PlanRepository(client: api),
      insights: LearningInsightsRepository(client: api),
      onDone: done.add,
    ),
  ));
  // Told to leave, the page keeps its loading picture until it is gone.
  first ? await tester.pump(const Duration(seconds: 1)) : await tester.pumpAndSettle();
  return done;
}

void main() {
  testWidgets('from the first question to the result and the plan',
      (tester) async {
    final api = _api();
    final done = await _pump(tester, api);
    expect(api.of('GET', '/api/v2/start-test/options').single.path,
        contains('BRACU'));
    expect(find.text('No negative marking, no rank, no pass or fail.'),
        findsOneWidget);
    await tester.tap(find.text('Start: 2 questions, about 3 min'));
    await tester.pumpAndSettle();
    expect(api.of('POST', '/api/v2/start-test').single.body,
        {'blueprintCode': 'bracu-cse-eng'});

    await tester.tap(find.text('Second'));
    await tester.pump();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(
        api.of('PUT', '/api/v2/start-test/t1/answers/1').single.body['chosen'],
        2);
    expect(find.text('Question number 2?'), findsOneWidget);

    await tester.tap(find.text('I don’t know'));
    await tester.pumpAndSettle();
    expect(
        api.of('PUT', '/api/v2/start-test/t1/answers/2').single.body['chosen'],
        0);
    expect(find.text('This is where you start'), findsOneWidget);
    expect(find.text('Building up'), findsOneWidget);
    expect(find.text('Vectors'), findsOneWidget);
    await tester.tap(find.text('See my plan'));
    expect(done, [true]);
  });

  testWidgets('a lost answer is sent again as it was', (tester) async {
    final api = _api();
    final good = api.routes.remove('PUT /api/v2/start-test/t1/answers/1')!;
    await _pump(tester, api);
    await tester.tap(find.text('Start: 2 questions, about 3 min'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('First'));
    await tester.pump();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.textContaining('That didn’t reach us'), findsOneWidget);

    // It may have arrived: another choice now could be refused.
    await tester.tap(find.text('Second'));
    await tester.pump();
    api.routes['PUT /api/v2/start-test/t1/answers/1'] = good;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    final sent = api.of('PUT', '/api/v2/start-test/t1/answers/1').toList();
    expect(sent, hasLength(2));
    expect(sent.last.body, sent.first.body);
    expect(find.text('Question number 2?'), findsOneWidget);
  });

  testWidgets('with several exams one is chosen first; an open test goes on',
      (tester) async {
    await _pump(
        tester, _api(exams: [_exam('a', 'Exam A'), _exam('b', 'Exam B')]));
    expect(find.text('Choose an exam'), findsOneWidget);
    await tester.tap(find.text('Exam B'));
    await tester.pump();
    expect(find.text('Start: 2 questions, about 3 min'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await _pump(tester, _api(open: _state(1)));
    await tester.tap(find.text('Go on: 1 of 2 done'));
    await tester.pumpAndSettle();
    expect(find.text('Question number 2?'), findsOneWidget);
  });

  testWidgets('right after onboarding nobody is stopped by a test there is not',
      (tester) async {
    expect(await _pump(tester, _api(exams: []), first: true), [false]);
    await tester.pumpWidget(const SizedBox());
    expect(await _pump(tester, _api(exams: [])), isEmpty);
    expect(find.text('There is no starting test for your universities yet.'),
        findsOneWidget);
  });

  testWidgets('Back leads on to Home when the test follows onboarding',
      (tester) async {
    final done = await _pump(tester, _api(), first: true);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(done, [false]);
  });

  testWidgets('missing topic names are not called "no weak topic"',
      (tester) async {
    final api = _api(open: _state(1));
    final tree = api.routes.remove('GET /api/v2/curriculum/tree')!;
    await _pump(tester, api);
    if (find.text('Go on: 1 of 2 done').evaluate().isNotEmpty) {
      await tester.tap(find.text('Go on: 1 of 2 done'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('I don’t know'));
    await tester.pumpAndSettle();
    expect(find.text('This is where you start'), findsOneWidget);
    expect(find.text('No weak topic showed up'), findsNothing);
    expect(find.text('Couldn’t load the topic names'), findsOneWidget);

    api.routes['GET /api/v2/curriculum/tree'] = tree;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Vectors'), findsOneWidget);
  });
}
