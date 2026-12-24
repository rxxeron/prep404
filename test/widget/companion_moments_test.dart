import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/app_bootstrap_repository.dart';
import 'package:prep404/core/repositories/learning_insights_repository.dart';
import 'package:prep404/core/repositories/v2_redesign_repository.dart';
import 'package:prep404/core/services/cache_service.dart';
import 'package:prep404/features/companion/data/companion.dart';
import 'package:prep404/features/companion/data/panda_tour_plan.dart';
import 'package:prep404/features/companion/presentation/live_panda.dart';
import 'package:prep404/features/companion/presentation/panda_tour.dart';
import 'package:prep404/features/redesign/presentation/screens/review_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/session_result_view.dart';
import 'package:prep404/features/redesign/presentation/screens/today_screen.dart';

import '../support/fake_v2_api.dart';

void main() {
  void config(Map<String, Object?> values) => CacheService()
      .write('app_bootstrap_snapshot_v1', jsonEncode({'config': values}));

  setUp(() {
    config({});
    for (final thing in ['tour', 'reward', 'goal']) {
      CacheService().write('companion_seen_$thing', '');
    }
    PandaTour.asked.value = false;
    Companion.setShown(true);
  });

  void phone(WidgetTester tester, {Size size = const Size(390, 844)}) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  group('rewards', () {
    test('the newest one follows the best streak', () {
      expect(PandaReward.newest(2), isNull);
      expect(PandaReward.newest(3)?.outfit, 'bag_school');
      expect(PandaReward.newest(13)?.move, 'sideflip');
      expect(PandaReward.newest(400)?.outfit, 'scarf_gold');
    });

    test('something new is shown once', () {
      expect(Companion.firstTime('reward', 7), isTrue);
      expect(Companion.firstTime('reward', 7), isFalse);
      expect(Companion.firstTime('reward', 14), isTrue);
    });
  });

  group('session result', () {
    Future<void> show(WidgetTester tester, {int? goal, Size? size}) async {
      phone(tester, size: size ?? const Size(390, 844));
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SessionResultView(
            title: 'Units & Dimensions',
            session: const PracticeSession(id: 's', items: [], review: []),
            topics: const {},
            elapsed: const Duration(minutes: 7, seconds: 42),
            goalMinutesMet: goal,
            onFix: (_) {},
            onBack: () {},
          ),
        ),
      ));
      await tester.pump();
    }

    testWidgets('the panda stands beside the score, also on a small phone',
        (tester) async {
      await show(tester, goal: 20, size: const Size(320, 640));
      expect(tester.takeException(), isNull);
      expect(find.byType(LivePanda), findsOneWidget);
      expect(find.text('Today’s 20-minute goal is done'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
    });

    testWidgets('looks as before when the panda is off', (tester) async {
      Companion.setShown(false);
      await show(tester);
      expect(find.byType(LivePanda), findsNothing);
      expect(find.text('0 of 0 correct'), findsOneWidget);
    });
  });

  group('reviews finished', () {
    Widget screen({required bool inFront}) => MaterialApp(
          home: Scaffold(
            body: ReviewScreen(initialCards: const [], isInFront: inFront),
          ),
        );

    testWidgets('the panda loads only once the page is seen', (tester) async {
      phone(tester);
      await tester.pumpWidget(screen(inFront: false));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(LivePanda), findsNothing);
      await tester.pumpWidget(screen(inFront: true));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(LivePanda), findsOneWidget);
      // Resting, not thrown away, while another page is in front.
      await tester.pumpWidget(screen(inFront: false));
      expect(tester.widget<LivePanda>(find.byType(LivePanda)).active, isFalse);
    });

    testWidgets('the tick comes back when no picture loads', (tester) async {
      phone(tester);
      await tester.pumpWidget(screen(inFront: true));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(tester.getSize(find.byType(LivePanda)), const Size(88, 88));
    });
  });

  group('tour plan', () {
    test('the server can replace it, and a broken one is ignored', () {
      final plan = PandaTourPlan.read({
        'id': '2027-01',
        'everyone': true,
        'steps': [
          {'target': 'streak', 'en': 'New!', 'bn': 'নতুন!'},
          {'target': 'strat', 'en': 'No such target'},
          {'target': 'goal', 'en': 'x' * 200},
          for (var i = 0; i < 9; i++) {'target': 'goal', 'en': 'Step $i'},
        ],
      })!;
      expect(plan.steps, hasLength(PandaTourPlan.maxSteps));
      expect(plan.steps.first.bn, 'নতুন!');
      expect(plan.steps[1].bn, 'Step 0');
      for (final broken in [
        null,
        'x',
        {'id': '1'},
        {
          'id': '1',
          'steps': [5]
        },
        {
          'id': '1',
          'steps': [
            {'target': 'strat', 'en': 'No such target'}
          ]
        }
      ]) {
        expect(PandaTourPlan.read(broken), isNull);
      }
      expect(PandaTourPlan.read({'id': 'off', 'steps': []})!.steps, isEmpty);
    });

    test('is for new learners, once', () {
      expect(PandaTourPlan.builtIn.take(newLearner: false), isFalse);
      expect(PandaTourPlan.builtIn.take(newLearner: true), isTrue);
      expect(PandaTourPlan.builtIn.take(newLearner: true), isFalse);
    });

    test('is not shown when the panda is off', () {
      Companion.setShown(false);
      expect(PandaTourPlan.builtIn.take(newLearner: true), isFalse);
    });
  });

  group('tour on Home', () {
    Map<String, dynamic> today({required bool isNew}) => {
          'day': '2026-12-24',
          'goal': {
            'dailyMinutes': 20,
            'doneMinutes': 0,
            'met': false,
            'isSet': true
          },
          'streak': {'current': isNew ? 0 : 4, 'activeToday': false},
          'review': {'due': isNew ? 0 : 5, 'minutes': 2},
          'nextStep': {
            'mode': 'mixed',
            'questions': 10,
            'minutes': 8,
            'reason': isNew ? 'getting_started' : 'last_mistakes',
          },
        };

    Future<void> home(WidgetTester tester,
        {bool isNew = true, Size size = const Size(390, 844)}) async {
      phone(tester, size: size);
      final api = learnerApi();
      api.routes['GET /api/v2/me/today'] = (_) => (200, today(isNew: isNew));
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: TodayScreen(
            repository: V2RedesignRepository(client: api),
            insights: LearningInsightsRepository(client: api),
          ),
        ),
      ));
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
    }

    Future<void> tap(WidgetTester tester, String label) async {
      await tester.tap(find.text(label));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
    }

    for (final size in const [Size(320, 640), Size(390, 844), Size(1280, 760)]) {
      testWidgets('walks a new learner through four things at $size',
          (tester) async {
        await home(tester, size: size);
        for (final (i, step) in PandaTourPlan.builtIn.steps.indexed) {
          expect(find.text(step.en), findsOneWidget);
          expect(find.text('${i + 1} of 4'), findsOneWidget);
          final words = tester.getRect(find.text(step.en));
          final button =
              tester.getRect(find.text(i == 3 ? 'Got it' : 'Next'));
          expect(words.top, greaterThanOrEqualTo(0));
          expect(button.bottom, lessThanOrEqualTo(size.height));
          expect(tester.takeException(), isNull);
          await tap(tester, i == 3 ? 'Got it' : 'Next');
        }
        expect(find.byType(PandaTour), findsNothing);
      });
    }

    testWidgets('can be skipped at the first step', (tester) async {
      await home(tester);
      await tap(tester, 'Skip');
      expect(find.byType(PandaTour), findsNothing);
      expect(PandaTourPlan.builtIn.take(newLearner: true), isFalse);
    });

    testWidgets('a double tap closes only the tour', (tester) async {
      await home(tester);
      await tester.tap(find.text('Skip'));
      await tester.tap(find.text('Skip'));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
      expect(find.byType(PandaTour), findsNothing);
      expect(find.byType(TodayScreen), findsOneWidget);
    });

    testWidgets('the ring follows a button that moves', (tester) async {
      await home(tester);
      double top() => tester.getTopLeft(find.text('1 of 4')).dy;
      final before = top();
      tester.view.physicalSize = const Size(330, 844);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 250));
      final button = tester.getRect(find.text('Start check-in'));
      expect(top(), isNot(before));
      expect(tester.getRect(find.text('1 of 4')).overlaps(button), isFalse);
    });

    testWidgets('does not bother a learner who knows the app', (tester) async {
      await home(tester, isNew: false);
      expect(find.byType(PandaTour), findsNothing);
    });

    testWidgets('closes when the panda is turned off for everyone',
        (tester) async {
      await home(tester);
      expect(find.byType(PandaTour), findsOneWidget);
      config({'feature.panda': false});
      AppBootstrapRepository.changes.value++;
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
      expect(find.byType(PandaTour), findsNothing);
      expect(find.byType(TodayScreen), findsOneWidget);
    });

    testWidgets('a request from Settings is dropped when the panda is off',
        (tester) async {
      await home(tester, isNew: false);
      PandaTour.asked.value = true;
      Companion.setShown(false);
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect(find.byType(PandaTour), findsNothing);
      expect(PandaTour.asked.value, isFalse);
    });

    testWidgets('opens when it is asked for in Settings', (tester) async {
      await home(tester, isNew: false);
      PandaTour.asked.value = true;
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect(find.byType(PandaTour), findsOneWidget);
      expect(PandaTour.asked.value, isFalse);
      expect(PandaTourPlan.builtIn.take(newLearner: true), isFalse);
    });
  });
}
