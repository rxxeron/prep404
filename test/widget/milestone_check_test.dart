import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/learning_insights_repository.dart';
import 'package:prep404/core/repositories/plan_repository.dart';
import 'package:prep404/features/redesign/presentation/screens/milestone_check_screen.dart';
import 'package:prep404/features/redesign/presentation/widgets/plan_stages.dart';

import '../support/fake_v2_api.dart';

Map<String, Object?> _stage(String state, String? check, {bool open = true}) =>
    {
      'id': 'm1',
      'title': {'en': 'Motion', 'bn': 'গতি'},
      'state': state,
      'check': check,
      'topics': [
        {'topicId': 11, 'open': open},
        {'topicId': 21, 'open': false},
      ],
    };

Map<String, Object?> _check(
    {String status = 'open', bool passed = false, int seconds = 120}) {
  final now = DateTime.now().toUtc();
  return {
    'checkId': 'c1',
    'milestoneId': 'm1',
    'mode': 'check',
    'status': status,
    'startedAt': now.toIso8601String(),
    'deadlineAt': now.add(Duration(seconds: seconds)).toIso8601String(),
    'items': [
      if (status == 'open')
        for (final n in [1, 2])
          {
            'position': n,
            'topicId': 11,
            'stem': 'Question $n?',
            'options': [
              {'pos': 1, 'body': 'First'},
              {'pos': 2, 'body': 'Second'},
            ],
          }
    ],
    'result': status == 'open'
        ? null
        : {
            'passed': passed,
            'topics': [
              {'topicId': 11, 'asked': 2, 'right': passed ? 2 : 0}
            ],
            'weakTopics': passed ? [] : [11],
          },
  };
}

const _submit = 'POST /api/v2/milestone-checks/c1/submit';

FakeV2Api _api({Map<String, Object?>? check, Map<String, Object?>? result}) =>
    learnerApi()
      ..routes['POST /api/v2/milestone-checks'] =
          ((_) => (201, check ?? _check()))
      ..routes[_submit] =
          ((_) => (200, result ?? _check(status: 'graded', passed: true)));

Future<void> _open(WidgetTester tester, FakeV2Api api) async {
  tester.view.physicalSize = const Size(400, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: MilestoneCheckScreen(
      examCode: 'bracu',
      stage: PlanStage.fromJson(_stage('ready', 'check')),
      repository: PlanRepository(client: api),
      insights: LearningInsightsRepository(client: api),
    ),
  ));
  await _tap(tester, 'Start the check');
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('answers are handed in together, and the result is shown',
      (tester) async {
    final api = _api();
    await _open(tester, api);
    expect(api.of('POST', '/api/v2/milestone-checks').single.body,
        {'blueprintCode': 'bracu', 'milestoneId': 'm1'});
    await _tap(tester, 'Second');
    await _tap(tester, 'Next');
    await _tap(tester, 'Hand in');
    expect(
        find.text('1 without an answer. They count as wrong.'), findsOneWidget);
    await _tap(tester, 'Go on');
    await _tap(tester, 'First');
    await _tap(tester, 'Hand in');
    final sent = api.calls.last.body as Map;
    expect(sent['answers'], [2, 1]);
    expect(sent['answerMs'], hasLength(2));
    expect(find.text('Milestone done!'), findsOneWidget);
  });

  testWidgets('it hands itself in when the time is over', (tester) async {
    final api = _api(
        check: _check(seconds: 30), result: _check(status: 'graded'));
    await _open(tester, api);
    await tester.runAsync(() async {});
    expect(find.textContaining('00:'), findsOneWidget);
    expect(find.text('Milestone done!'), findsNothing);
    // the time itself is a real stopwatch: a check that is already over
    await tester.pumpWidget(const SizedBox());
    final late = _api(
        check: _check(seconds: 0), result: _check(status: 'graded'));
    await _open(tester, late);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('Not yet'), findsOneWidget);
    expect(find.text('Vectors'), findsOneWidget);
    expect(find.text('0/2'), findsOneWidget);
  });

  testWidgets('a lost connection keeps the answers; Back asks first',
      (tester) async {
    final api = _api();
    final submit = api.routes.remove(_submit)!;
    await _open(tester, api);
    await _tap(tester, 'Second');
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Leave the check?'), findsOneWidget);
    await _tap(tester, 'Go on');
    await _tap(tester, 'Next');
    await _tap(tester, 'First');
    await _tap(tester, 'Hand in');
    expect(find.textContaining('Your answers are still here'), findsOneWidget);
    api.routes[_submit] = submit;
    await _tap(tester, 'Hand in');
    expect((api.calls.last.body as Map)['answers'], [2, 1]);
    expect(find.text('Milestone done!'), findsOneWidget);
  });

  testWidgets('a refusal says what to do', (tester) async {
    final api = _api()
      ..routes['POST /api/v2/milestone-checks'] =
          ((_) => (409, {'error': 'practise_first', 'message': 'x'}));
    await _open(tester, api);
    expect(find.textContaining('Practise the weak topics a bit more'),
        findsOneWidget);
  });

  testWidgets('each milestone offers the check it is at', (tester) async {
    final opened = <PlanStage>[];
    for (final (state, check, button) in [
      ('building', 'test_out', 'I know this already: test me'),
      ('ready', 'check', 'Take the check'),
      ('done', 'recheck', 'Quick recheck'),
      ('needs_review', 'recovery', 'Bring it back'),
    ]) {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: PlanStages(
            stages: [PlanStage.fromJson(_stage(state, check))],
            topicName: (id) => 'Topic $id',
            onCheck: opened.add,
          ),
        ),
      ));
      expect(find.text('Motion'), findsOneWidget);
      expect(find.text('Still to work on: Topic 11'), findsOneWidget);
      await tester.tap(find.text(button));
    }
    expect(opened, hasLength(4));
    expect(find.text('1 of 2 topics proven'), findsNothing);
  });
}
