import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/app_bootstrap_repository.dart';
import 'package:prep404/core/repositories/learning_insights_repository.dart';
import 'package:prep404/core/repositories/v2_redesign_repository.dart';
import 'package:prep404/core/services/cache_service.dart';
import 'package:prep404/features/companion/data/companion.dart';
import 'package:prep404/features/companion/data/panda_moment.dart';
import 'package:prep404/features/companion/data/panda_time.dart';
import 'package:prep404/features/companion/presentation/live_panda.dart';
import 'package:prep404/features/redesign/presentation/screens/session_result_view.dart';
import 'package:prep404/features/redesign/presentation/screens/today_screen.dart';

import '../support/fake_v2_api.dart';

void main() {
  void config(Map<String, Object?> values) => CacheService()
      .write('app_bootstrap_snapshot_v1', jsonEncode({'config': values}));
  void clock(DateTime t) => PandaTime.debugNow = () => t;

  setUp(() {
    AppBootstrapRepository().debugForget();
    config({});
    for (final m in PandaMoment.values) {
      CacheService().write('companion_seen_${m.id}', '');
    }
    CacheService().write('companion_last_home', '');
    Companion.setShown(true);
  });
  tearDown(() => PandaTime.debugNow = null);

  PandaMoment? home({int streak = 0, bool active = false, bool test = false}) =>
      PandaMoment.forHome(
          streak: streak, activeToday: active, hasDailyTest: test);

  group('on Home', () {
    test('welcomes back after three days, once', () {
      clock(DateTime(2026, 12, 20, 15));
      expect(home(), isNull);
      clock(DateTime(2026, 12, 22, 15));
      expect(home(), isNull);
      clock(DateTime(2026, 12, 25, 15));
      expect(home(), PandaMoment.welcomeBack);
      expect(home(), isNull);
    });

    test('nobody is away who studied on another device', () {
      clock(DateTime(2026, 12, 20, 15));
      home();
      clock(DateTime(2026, 12, 28, 15));
      expect(home(streak: 8), isNull);
    });

    test('is for the test in the hour before 10 AM in Dhaka', () {
      DateTime dhaka(int h, int m) =>
          DateTime.utc(2026, 12, 25, h, m).subtract(const Duration(hours: 6));
      for (final (h, m, soon) in [
        (8, 59, false),
        (9, 0, true),
        (9, 59, true),
        (10, 0, false),
      ]) {
        CacheService().write('companion_seen_exam_soon', '');
        clock(dhaka(h, m).toLocal());
        expect(home(test: true) == PandaMoment.examSoon, soon, reason: '$h:$m');
        CacheService().write('companion_seen_exam_soon', '');
        expect(home(), isNot(PandaMoment.examSoon));
      }
    });

    test('one night is one night, also after midnight', () {
      clock(DateTime(2026, 12, 25, 22, 59));
      expect(home(), isNull);
      clock(DateTime(2026, 12, 25, 23, 5));
      expect(home(), PandaMoment.lateNight);
      expect(PandaMoment.lateNight.stillFits(activeToday: true), isTrue);
      clock(DateTime(2026, 12, 26, 1));
      expect(home(), isNull);
      clock(DateTime(2026, 12, 26, 23, 5));
      expect(home(), PandaMoment.lateNight);
      clock(DateTime(2026, 12, 27, 7));
      expect(PandaMoment.lateNight.stillFits(activeToday: true), isFalse);
    });

    test('the server can change the words or turn one off', () {
      config({
        'panda.moments': {
          'late_night': {'en': 'Good night!'},
          'streak_saved': {'en': 'x' * 200},
          'session_done': false,
        }
      });
      expect(PandaMoment.lateNight.en, 'Good night!');
      expect(PandaMoment.lateNight.bn, 'Good night!');
      expect(PandaMoment.streakSaved.en, startsWith('Phew'));
      expect(PandaMoment.sessionDone.isOn, isFalse);
      Companion.setShown(false);
      clock(DateTime(2026, 12, 25, 23, 30));
      expect(home(), isNull);
    });
  });

  test('after a session', () {
    PandaMoment? at(int hour, {int streak = 5, bool first = true}) {
      clock(DateTime(2026, 12, 25, hour));
      return PandaMoment.afterSession(streak: streak, first: first);
    }

    expect(at(15), PandaMoment.sessionDone);
    expect(at(21), PandaMoment.streakSaved);
    expect(at(21, first: false), PandaMoment.sessionDone);
    expect(at(21, streak: 1), PandaMoment.sessionDone);
    expect(at(23), PandaMoment.streakSaved);
    expect(at(23, first: false), PandaMoment.lateNight);
    expect(at(2, first: false), PandaMoment.lateNight);
  });

  testWidgets('Home shows the words with the panda, also on a small phone',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    clock(DateTime(2026, 12, 25, 23, 30));
    final api = learnerApi();
    api.routes['GET /api/v2/me/today'] = (_) => (200, today(reason: 'plan'));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TodayScreen(
          repository: V2RedesignRepository(client: api),
          insights: LearningInsightsRepository(client: api),
        ),
      ),
    ));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(tester.takeException(), isNull);
    expect(find.text(PandaMoment.lateNight.en), findsOneWidget);
    expect(tester.widget<LivePanda>(find.byType(LivePanda)).act, isNotNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the result says why it is relieved, and nothing when it is off',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SessionResultView(
          title: 'Units',
          session: const PracticeSession(id: 's', items: [], review: []),
          topics: const {},
          elapsed: const Duration(minutes: 7),
          goalMinutesMet: null,
          pandaMoment: PandaMoment.streakSaved,
          onFix: (_) {},
          onBack: () {},
        ),
      ),
    ));
    await tester.pump();
    expect(find.text(PandaMoment.streakSaved.en), findsOneWidget);
    Companion.setShown(false);
    await tester.pump();
    expect(find.text(PandaMoment.streakSaved.en), findsNothing);
  });
}
