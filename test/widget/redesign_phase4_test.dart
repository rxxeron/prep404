import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/widgets/redesign_components.dart';
import 'package:prep404/core/repositories/learning_insights_repository.dart';
import 'package:prep404/core/routing/app_router.dart';
import 'package:prep404/features/redesign/learner_refresh.dart';
import 'package:prep404/features/redesign/presentation/screens/ask_bhaiya_redesign_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/practice_topics_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/profile_settings_redesign_screen.dart';

import '../support/fake_v2_api.dart';

void main() {
  testWidgets('L01 PracticeTopicsScreen lists real topics and starts the tapped one',
      (tester) async {
    CurriculumTopic? started;
    String? opened;
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RedesignPracticeTopicsScreen(
            insights: LearningInsightsRepository(client: learnerApi()),
            onStartTopic: (topic) => started = topic,
            onOpen: (route) => opened = route,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Physics first.
    expect(find.text('Vectors'), findsOneWidget);
    expect(find.text('12 of 40 done · 75% right'), findsOneWidget);
    expect(find.text('0 of 25 · new'), findsOneWidget);
    expect(find.text('Chemical bonds'), findsNothing);

    await tester.tap(find.text('Chemistry'));
    await tester.pump();
    expect(find.text('Vectors'), findsNothing);
    await tester.tap(find.text('Chemical bonds'));
    expect(started?.id, 21);

    await tester.tap(find.text('Universities'));
    expect(opened, AppRoutes.dashboardBank);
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
