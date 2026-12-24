import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/models/university_target.dart';
import 'package:prep404/core/models/user_profile.dart';
import 'package:prep404/core/providers/app_providers.dart';
import 'package:prep404/core/repositories/learning_insights_repository.dart';
import 'package:prep404/core/repositories/v2_redesign_repository.dart';
import 'package:prep404/core/routing/app_router.dart';
import 'package:prep404/core/services/cache_service.dart';
import 'package:prep404/core/widgets/redesign_components.dart';
import 'package:prep404/features/dashboard/presentation/screens/app_shell.dart';
import 'package:prep404/features/question_bank/presentation/screens/question_bank_screen.dart';
import 'package:prep404/features/redesign/learner_refresh.dart';
import 'package:prep404/features/redesign/presentation/screens/adaptive_plan_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/practice_topics_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/redesign_app_shell.dart';
import 'package:prep404/features/redesign/presentation/screens/review_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/today_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_v2_api.dart';

const _profile = UserProfile(
  id: 'learner-1',
  name: 'Learner',
  phone: '',
  medium: StudentMedium.bangla,
  academicBatch: "HSC '25",
  institutionName: 'College',
  targetSelections: {},
);

Future<void> _initialize() async {}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Finder tab(String label) => find.descendant(
      of: find.byType(RedesignBottomNav), matching: find.text(label));

  Future<void> pumpShell(WidgetTester tester, FakeV2Api api) async {
    phone(tester);
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        home: RedesignAppShell(
          repository: V2RedesignRepository(client: api),
          insights: LearningInsightsRepository(client: api),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  Future<dynamic> startNextStep(WidgetTester tester, FakeV2Api api) async {
    await pumpShell(tester, api);
    await tester.tap(find.text('Start session'));
    await tester.pumpAndSettle();
    expect(find.text('Question 1 of 2'), findsOneWidget);
    return api.of('POST', '/api/v2/practice/sessions').single.body;
  }

  testWidgets('Today names the suggested topic and starts it', (tester) async {
    final api = learnerApi();
    await pumpShell(tester, api);
    expect(find.text('Vectors'), findsWidgets);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(await startNextStep(tester, learnerApi()),
        {'mode': 'topic', 'topicId': 11, 'size': 10});
  });

  testWidgets('a mistakes step opens the learner\'s own mistakes',
      (tester) async {
    final api = learnerApi();
    api.routes['GET /api/v2/me/today'] =
        (_) => (200, today(mode: 'vault', reason: 'last_mistakes'));
    expect(await startNextStep(tester, api), {
      'mode': 'vault',
      'questionIds': ['q1'],
      'newQuestions': true,
    });
    expect(api.of('GET', '/api/v2/me/vault').single.path,
        endsWith('?topicId=11'));
  });

  testWidgets('a mistakes step does not need the topic list', (tester) async {
    final api = learnerApi();
    api.routes['GET /api/v2/me/today'] =
        (_) => (200, today(mode: 'vault', reason: 'last_mistakes'));
    api.routes.remove('GET /api/v2/curriculum/tree');
    expect((await startNextStep(tester, api))['mode'], 'vault');
  });

  testWidgets('mistakes that cannot load are not replaced by another session',
      (tester) async {
    final api = learnerApi();
    api.routes['GET /api/v2/me/today'] =
        (_) => (200, today(mode: 'vault', reason: 'last_mistakes'));
    api.routes.remove('GET /api/v2/me/vault');
    await pumpShell(tester, api);
    await tester.tap(find.text('Start session'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Couldn’t open the session'), findsOneWidget);
    expect(api.of('POST', '/api/v2/practice/sessions'), isEmpty);
  });

  Map<String, dynamic> due(List<int> cards) => {
        'cards': [
          for (final n in cards)
            {'questionId': 'c$n', 'stem': 'Card $n', 'answerText': 'A$n'}
        ]
      };

  testWidgets('Home is up to date after leaving a half-finished review',
      (tester) async {
    final api = learnerApi();
    api.routes['GET /api/v2/me/review/due'] = (_) => (200, due([1, 2]));
    api.routes['POST /api/v2/me/review/c1'] = (_) => (200, {'ok': true});
    await pumpShell(tester, api);
    await tester.tap(find.text('2 cards to review'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(find.text('Review · 2 of 2'), findsOneWidget);
    // Not after every card.
    expect(api.of('GET', '/api/v2/me/today'), hasLength(1));
    await tester.tap(find.text('Back to Home'));
    await tester.pumpAndSettle();
    expect(api.of('GET', '/api/v2/me/today'), hasLength(2));
  });

  testWidgets('a slow first load never hides an answer already shown',
      (tester) async {
    const route = 'GET /api/v2/me/review/due';
    final api = learnerApi();
    api.routes[route] = (_) => (200, due([1, 2]));
    final slow = Completer<void>();
    api.holds[route] = [slow];
    phone(tester);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ReviewScreen(repository: V2RedesignRepository(client: api)))));
    LearnerRefresh.bump();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    expect(find.text('Got it'), findsOneWidget);
    slow.complete();
    await tester.pumpAndSettle();
    expect(find.text('Got it'), findsOneWidget);
  });

  testWidgets('a mixed step takes topics from every subject', (tester) async {
    final api = learnerApi();
    api.routes['GET /api/v2/me/today'] =
        (_) => (200, today(mode: 'mixed', topicId: null, reason: 'mixed'));
    expect(await startNextStep(tester, api), {
      'mode': 'mixed',
      'topicIds': [21, 11, 12],
      'size': 10,
    });
  });

  testWidgets('changing the goal starts from it and keeps the reminder',
      (tester) async {
    final api = learnerApi();
    api.routes['GET /api/v2/me/today'] = (_) => (200, today(dailyMinutes: 25));
    api.routes['PUT /api/v2/me/goal'] = (_) => (200, {'ok': true});
    await pumpShell(tester, api);
    await tester.tap(find.text('Today’s goal'));
    await tester.pumpAndSettle();
    expect(find.text('25 min'), findsOneWidget);
    await tester.tap(find.text('30 min'));
    await tester.pump();
    await tester.tap(find.text('Save daily goal'));
    await tester.pumpAndSettle();
    expect(api.of('PUT', '/api/v2/me/goal').single.body,
        {'dailyMinutes': 30, 'reminderAt': '19:30'});
    expect(api.of('GET', '/api/v2/me/today'), hasLength(2));
  });

  testWidgets('with no connection and nothing saved, every page offers a retry',
      (tester) async {
    await pumpShell(tester, FakeV2Api());
    expect(find.text('Couldn’t load today'), findsOneWidget);
    for (final (block, title) in [
      ('Practice', 'Couldn’t load the topics'),
      ('Review', 'Couldn’t load your reviews'),
      ('Progress', 'Couldn’t load your progress'),
    ]) {
      // The phone bar has a Practice tab too: the first match is Home's block.
      await tester.tap(find.text(block).first);
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget, reason: block);
      // Practice is a tab, so it needs no way back of its own.
      await tester.tap(find.text(block == 'Practice' ? 'Home' : 'Back to Home'));
      await tester.pumpAndSettle();
      expect(find.text(title), findsNothing, reason: block);
    }
  });

  Future<ProviderContainer> pumpRouter(WidgetTester tester) async {
    // The one-time notification prompt would cover the page.
    CacheService().write('notification_prompted', true);
    // Below the desktop width, with room for the wide test font.
    tester.view.physicalSize = const Size(895, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final router = container.read(appRouterProvider(_initialize));
    container
        .read(authStateProvider.notifier)
        .setSession(token: 't', name: 'Learner', phone: '');
    container.read(userProfileProvider.notifier).setProfile(_profile);
    router.go(AppRoutes.dashboard);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 2));
    return container;
  }

  testWidgets('home greets by name and keeps the live content when offline',
      (tester) async {
    await pumpRouter(tester);
    expect(find.textContaining('Learner! 👋'), findsOneWidget);
    // Nothing answers in this test: the next step offers a retry in its own
    // place, and the rest of the home page stays.
    expect(find.text('Couldn’t load today'), findsOneWidget);
    expect(find.text('YOUR TARGET UNIVERSITIES'), findsOneWidget);
    expect(find.text('Live 1v1 Quiz Duel (PvP Battle)'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('the dashboard is the redesign, and other pages open inside it',
      (tester) async {
    final container = await pumpRouter(tester);
    expect(find.byType(RedesignAppShell), findsOneWidget);
    expect(find.byType(AppShell), findsNothing);

    final router = container.read(appRouterProvider(_initialize));
    // The plan loads only when it is opened.
    expect(find.byType(AdaptivePlanScreen, skipOffstage: false), findsNothing);
    for (final (i, label, route, page) in [
      (2, 'Plan', AppRoutes.dashboardPlan, AdaptivePlanScreen),
      (3, 'Universities', AppRoutes.dashboardBank, QuestionBankScreen),
      (4, 'Live', AppRoutes.dashboardLive, null),
      (5, 'History', AppRoutes.dashboardHistory, null),
      (1, 'Practice', AppRoutes.dashboardHome, RedesignPracticeTopicsScreen),
      (0, 'Home', AppRoutes.dashboardHome, TodayScreen),
    ]) {
      await tester.tap(tab(label));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(seconds: 1));
      expect(router.state.uri.path, route);
      expect(
          tester
              .widget<RedesignBottomNav>(find.byType(RedesignBottomNav))
              .selectedIndex,
          i,
          reason: label);
      if (route == AppRoutes.dashboardBank) {
        expect(
            tester
                .getRect(find.byType(FloatingActionButton))
                .overlaps(tester.getRect(find.text('Model Tests'))),
            isFalse);
      }
      if (page != null) {
        expect(find.byType(page), findsOneWidget, reason: label);
      }
    }

    // Rankings opens from Practice and Progress: no tab claims it.
    router.go(AppRoutes.dashboardRanks);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 1));
    expect(
        tester
            .widget<RedesignBottomNav>(find.byType(RedesignBottomNav))
            .selectedIndex,
        -1);

    // The old roadmap address leads to the plan too.
    router.go(AppRoutes.hikingRoadmap);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 1));
    expect(router.state.uri.path, AppRoutes.dashboardPlan);
    expect(find.byType(AdaptivePlanScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });
}
