import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/widgets/redesign_components.dart';
import 'package:prep404/core/repositories/learning_insights_repository.dart';
import 'package:prep404/core/routing/app_router.dart';
import 'package:prep404/features/redesign/learner_refresh.dart';
import 'package:prep404/features/redesign/presentation/screens/ask_bhaiya_redesign_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/practice_session_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/practice_topics_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/profile_settings_redesign_screen.dart';

import '../support/fake_v2_api.dart';

void main() {
  testWidgets('L01 Practice shows every subject, then its chapters, and starts the tapped topic',
      (tester) async {
    PracticeRequest? started;
    String? opened;
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RedesignPracticeTopicsScreen(
            insights: LearningInsightsRepository(client: learnerApi()),
            onStartCustomPractice: (request) => started = request,
            onOpen: (route) => opened = route,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Nobody has to guess that there is more than Physics.
    expect(find.text('Physics'), findsOneWidget);
    expect(find.text('Chemistry'), findsOneWidget);
    expect(find.text('12 answered · 75% right'), findsOneWidget);
    expect(find.text('Not started yet'), findsOneWidget);
    expect(find.text('Vectors'), findsNothing);

    await tester.tap(find.text('Physics'));
    await tester.pumpAndSettle();
    expect(find.text('Vectors'), findsOneWidget);
    expect(find.text('12 of 40 done · 75% right'), findsOneWidget);
    expect(find.text('0 of 25 · new'), findsOneWidget);
    expect(find.text('Chemical bonds'), findsNothing);

    await tester.tap(find.text('All subjects'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chemistry'));
    await tester.pumpAndSettle();
    expect(find.text('Vectors'), findsNothing);
    await tester.tap(find.text('Chemical bonds'));
    expect(started?.body, {'mode': 'topic', 'topicId': 21, 'size': 10});

    await tester.tap(find.text('All subjects'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Universities'));
    expect(opened, AppRoutes.dashboardBank);
  });

  testWidgets('L01 a set can mix topics of several subjects', (tester) async {
    PracticeRequest? started;
    tester.view.physicalSize = const Size(400, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: RedesignPracticeTopicsScreen(
          insights: LearningInsightsRepository(client: learnerApi()),
          onStartCustomPractice: (request) => started = request,
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mix your own set'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vectors'));
    await tester.tap(find.text('Chemistry'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chemical bonds'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Start Practice'));
    expect(started?.body['mode'], 'mixed');
    expect(started?.body['topicIds'], unorderedEquals([11, 21]));

    await tester.tap(find.text('Exit Custom Builder'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a subject to see its chapters.'), findsOneWidget);
  });

  testWidgets('L01 topic bar shows the questions done, as its caption says',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: RedesignPracticeTopicsScreen(
            insights: LearningInsightsRepository(client: learnerApi())),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Physics'));
    await tester.pumpAndSettle();
    expect(find.textContaining('12 of 40 done'), findsOneWidget);
    expect(
        tester
            .widget<RedesignProgressBar>(find.byType(RedesignProgressBar))
            .value,
        12 / 40);
  });

  testWidgets('L01 an older slow refresh never replaces newer progress',
      (tester) async {
    const map = 'GET /api/v2/me/practice-map';
    final api = learnerApi();
    var seen = 12;
    api.routes[map] = (_) => (
          200,
          {
            'nodes': [
              {'topicId': 11, 'seen': seen, 'correct': 9, 'mastery': 0.64}
            ]
          }
        );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: RedesignPracticeTopicsScreen(
            insights: LearningInsightsRepository(client: api)),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Physics'));
    await tester.pumpAndSettle();

    final slow = Completer<void>();
    api.holds[map] = [slow];
    LearnerRefresh.bump();
    seen = 22;
    LearnerRefresh.bump();
    await tester.pumpAndSettle();
    expect(find.textContaining('22 of 40 done'), findsOneWidget);
    slow.complete();
    await tester.pumpAndSettle();
    expect(find.textContaining('22 of 40 done'), findsOneWidget);
  });

  testWidgets('L01 never calls a topic new when progress could not load',
      (tester) async {
    final api = learnerApi()..routes.remove('GET /api/v2/me/practice-map');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RedesignPracticeTopicsScreen(
            insights: LearningInsightsRepository(client: api),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Physics'));
    await tester.pumpAndSettle();
    expect(find.text('40 questions'), findsOneWidget);
    expect(find.textContaining('new'), findsNothing);
  });

  testWidgets('L09 AskBhaiyaRedesignScreen sends prompt and renders Socratic reply',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AskBhaiyaRedesignScreen(
          onAsk: (q) async => 'Step 1: Identify the net force on the block.',
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('Give me a 1-line exam shortcut'));
    await tester.pumpAndSettle();

    expect(find.text('Step 1: Identify the net force on the block.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets('U01 RedesignProfileSettingsScreen renders study, billing, privacy, and delete rows',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: RedesignProfileSettingsScreen()),
    );
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Study rhythm & reminders'), findsOneWidget);
    expect(find.text('Upgrade to Pro Season'), findsOneWidget);
    expect(find.text('Billing & payment history'), findsOneWidget);
    expect(find.text('Learning analytics'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 500));
  });
}
