import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/learning_insights_repository.dart';
import 'package:prep404/features/redesign/learner_refresh.dart';
import 'package:prep404/features/redesign/presentation/screens/practice_session_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/practice_topics_screen.dart';

import '../support/fake_v2_api.dart';

Map<String, dynamic> _chapter(
        String code, String subject, int number, String name, int questions,
        {int done = 0}) =>
    {
      'code': code,
      'subjectCode': subject,
      'number': number,
      'name': name,
      'nameBn': '',
      'about': 'About $name',
      'questions': questions,
      'basic': questions,
      'done': done,
    };

Future<List<PracticeRequest>> _open(WidgetTester tester, FakeV2Api api) async {
  final started = <PracticeRequest>[];
  tester.view.physicalSize = const Size(400, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
      home: Scaffold(
          body: RedesignPracticeTopicsScreen(
              insights: LearningInsightsRepository(client: api),
              onStartCustomPractice: started.add))));
  await tester.pumpAndSettle();
  return started;
}

void main() {
  testWidgets('the private universities have their own chapters to practise',
      (tester) async {
    final api = learnerApi();
    api.routes['GET /api/v2/practice/paths/private-university'] = (_) => (
          200,
          {
            'path': 'private-university',
            'chapters': [
              _chapter('en-11', 'english', 11, 'Tag questions', 140, done: 14),
              _chapter('en-18', 'english', 18, 'Essay', 0),
              _chapter('ma-06', 'general_mathematics', 6, 'Work and time', 35),
            ],
          }
        );
    final started = await _open(tester, api);
    // The subjects stay where they were.
    expect(find.text('Physics'), findsOneWidget);
    await tester.tap(find.text('Private universities'));
    await tester.pumpAndSettle();
    expect(find.text('Physics'), findsNothing);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('Mathematics'), findsOneWidget);
    expect(find.text('14 of 140 done'), findsOneWidget);
    expect(find.text('35 questions'), findsOneWidget);

    await tester.tap(find.text('Work and time'));
    expect(started.single.body, {
      'mode': 'path',
      'path': 'private-university',
      'chapter': 'ma-06',
      'size': 10
    });
    // A chapter without questions says so and starts nothing.
    expect(find.text('No questions yet'), findsOneWidget);
    await tester.tap(find.text('Essay'));
    expect(started, hasLength(1));

    await tester.tap(find.text('All subjects'));
    await tester.pumpAndSettle();
    expect(find.text('Physics'), findsOneWidget);
  });

  testWidgets('without such a path the practice page looks as before',
      (tester) async {
    await _open(tester, learnerApi());
    expect(find.text('Physics'), findsOneWidget);
    expect(find.text('Private universities'), findsNothing);
  });

  testWidgets('the subjects do not wait for the path, and a removed path goes',
      (tester) async {
    final api = learnerApi();
    const route = 'GET /api/v2/practice/paths/private-university';
    var there = true;
    api.routes[route] = (_) => there
        ? (
            200,
            {
              'chapters': [_chapter('en-04', 'english', 4, 'Tense', 9)]
            }
          )
        : (404, {'error': 'not_found'});
    final slow = Completer<void>();
    api.holds[route] = [slow];
    await _open(tester, api);
    expect(find.text('Physics'), findsOneWidget);
    expect(find.text('Private universities'), findsNothing);
    slow.complete();
    await tester.pumpAndSettle();
    expect(find.text('Private universities'), findsOneWidget);

    // A lost connection keeps it; the server saying "none" takes it away.
    api.routes.remove(route);
    LearnerRefresh.revision.value++;
    await tester.pumpAndSettle();
    expect(find.text('Private universities'), findsOneWidget);
    there = false;
    api.routes[route] = (_) => (404, {'error': 'not_found'});
    await tester.tap(find.text('Private universities'));
    await tester.pumpAndSettle();
    LearnerRefresh.revision.value++;
    await tester.pumpAndSettle();
    expect(find.text('Physics'), findsOneWidget);
    expect(find.text('Private universities'), findsNothing);
  });
}
