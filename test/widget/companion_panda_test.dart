import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/app_bootstrap_repository.dart';
import 'package:prep404/core/repositories/learning_insights_repository.dart';
import 'package:prep404/core/repositories/v2_redesign_repository.dart';
import 'package:prep404/core/services/cache_service.dart';
import 'package:prep404/features/companion/data/companion.dart';
import 'package:prep404/features/companion/data/panda_look.dart';
import 'package:prep404/features/companion/data/panda_time.dart';
import 'package:prep404/features/companion/presentation/live_panda.dart';
import 'package:prep404/features/companion/presentation/panda_at_home.dart';
import 'package:prep404/features/companion/presentation/panda_still.dart';
import 'package:prep404/features/companion/presentation/panda_frame_api.dart';
import 'package:prep404/features/companion/presentation/panda_peek.dart';
import 'package:prep404/features/redesign/presentation/screens/practice_session_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/today_screen.dart';

import '../support/fake_v2_api.dart';

/// A 1×1 picture.
final Uint8List _dot = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');

TodaySnapshot _today({int done = 0, int streak = 4, int due = 8}) =>
    TodaySnapshot(
      day: '2026-12-24',
      goal: TodayGoal(
          dailyMinutes: 20, doneMinutes: done, met: done >= 20, isSet: true),
      streak: TodayStreak(current: streak, activeToday: done > 0),
      review: TodayReviewSummary(due: due, minutes: 4),
      nextStep: const TodayNextStep(
        mode: 'vault',
        questions: 10,
        minutes: 8,
        reason: 'last_mistakes',
        title: 'Units & Dimensions',
      ),
    );

/// Answers every picture with [_dot]; tests have no network.
class _Pictures extends Fake implements HttpClient {
  @override
  set autoUncompress(bool _) {}
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _Request();
}

class _Request extends Fake implements HttpClientRequest {
  @override
  Future<HttpClientResponse> close() async => _Response();
}

class _Response extends Fake implements HttpClientResponse {
  @override
  int get statusCode => 200;
  @override
  int get contentLength => _dot.length;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(void Function(List<int>)? onData,
          {Function? onError, void Function()? onDone, bool? cancelOnError}) =>
      Stream<List<int>>.value(_dot).listen(onData, onDone: onDone);
}

void main() {
  void remote(Object? value) => CacheService().write(
        'app_bootstrap_snapshot_v1',
        jsonEncode({
          'config': {if (value != null) 'feature.panda': value}
        }),
      );

  setUp(() {
    AppBootstrapRepository().debugForget();
    remote(null);
    PandaTime.debugNow = () => DateTime(2026, 12, 25, 14);
    Companion.setShown(true);
    Companion.debugSetClip('right', _dot);
    Companion.debugSetClip('wrong', _dot);
  });

  group('energy', () {
    PandaDay day(int streak, int done, int due) =>
        PandaDay(streak: streak, doneMinutes: done, goalMinutes: 20, due: due);

    test('a new day is sleepy, studying makes it happy, the goal makes it glow',
        () {
      expect(day(4, 0, 12).energy, 33);
      expect(day(4, 0, 12).mood, PandaMood.sleepy);
      expect(day(4, 8, 3).mood, PandaMood.happy);
      expect(day(5, 20, 0).energy, 90);
      expect(day(5, 20, 0).mood, PandaMood.glowing);
    });

    test('stays between 0 and 100, also with no goal', () {
      expect(day(900, 900, 0).energy, 100);
      expect(
          const PandaDay(streak: 0, doneMinutes: 5, goalMinutes: 0, due: 3)
              .energy,
          25);
    });
  });

  group('morning, afternoon and night', () {
    test('by the hour of the learner', () {
      PandaTime at(int h, [int m = 0]) =>
          PandaTime.at(DateTime(2026, 12, 25, h, m));
      expect([at(4, 59), at(5), at(11, 59)],
          [PandaTime.night, PandaTime.morning, PandaTime.morning]);
      expect([
        at(12),
        at(17, 59),
        at(18),
        at(0)
      ], [
        PandaTime.afternoon,
        PandaTime.afternoon,
        PandaTime.night,
        PandaTime.night
      ]);
    });

    test('knows when the next one starts, also over midnight', () {
      Duration from(int h, int m) {
        PandaTime.debugNow = () => DateTime(2026, 12, 31, h, m);
        return PandaTime.untilNext;
      }

      expect(from(3, 30), const Duration(hours: 1, minutes: 30));
      expect(from(5, 0), const Duration(hours: 7));
      expect(from(17, 59), const Duration(minutes: 1));
      expect(from(22, 0), const Duration(hours: 7));
    });

    test('what the learner chose stays, only empty places are filled', () {
      const mine = PandaLook(items: {'head': 'cap', 'face': 'glasses'});
      expect(PandaTime.night.on(mine), mine);
      expect(PandaTime.morning.on(mine).items,
          {'hand': 'tea_cup', 'head': 'cap', 'face': 'glasses'});
      expect(PandaTime.afternoon.on(mine), mine);
      expect(
          PandaTime.night.on(const PandaLook()).items, {'head': 'cap_night'});
    });
  });

  test('only messages from the panda page are read', () {
    expect(readPandaMessage('{"panda":1,"type":"ready"}')?['type'], 'ready');
    for (final junk in [
      null,
      5,
      '',
      '{',
      '[]',
      '{"type":"ready"}',
      'x' * 3000
    ]) {
      expect(readPandaMessage(junk), isNull);
    }
  });

  group('Home', () {
    /// The setting has to be back before the test ends, also when it fails.
    Future<void> withPictures(Future<void> Function() body) async {
      debugNetworkImageHttpClientProvider = _Pictures.new;
      try {
        await body();
      } finally {
        debugNetworkImageHttpClientProvider = null;
        imageCache.clear();
        imageCache.clearLiveImages();
      }
    }

    Future<void> show(WidgetTester tester, {double width = 400}) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(body: TodayScreen(initialSnapshot: _today()))));
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets('shows the panda and keeps the start button', (tester) async {
      await show(tester);
      expect(find.byType(LivePanda), findsOneWidget);
      expect(find.text('Units & Dimensions'), findsOneWidget);
      expect(find.text('Start session'), findsOneWidget);
    });

    testWidgets('the picture wears the saved look, and follows a new one',
        (tester) async {
      await withPictures(() async {
        addTearDown(PandaLook.debugForget);
        List<String> urls() => [
              for (final i in tester.widgetList<Image>(find.descendant(
                  of: find.byType(PandaStill), matching: find.byType(Image))))
                (i.image as NetworkImage).url.split('/still/').last
            ];
        PandaLook.adopt(const PandaLook(items: {'head': 'cap', 'back': 'bag'}));
        await show(tester);
        final mood = urls().first;
        expect(urls(), [
          mood,
          for (final id in ['bag', 'cap']) mood.replaceAll('.webp', '/$id.webp')
        ]);
        PandaLook.adopt(const PandaLook(items: {'hand': 'balloon'}));
        await tester.pump();
        // Instead of the panda with its pencil, not on top of it.
        expect(urls().first, mood.replaceAll('.webp', '/balloon.webp'));
      });
    });

    testWidgets('has its sky, and falls asleep at six while Home is open',
        (tester) async {
      await withPictures(() async {
        var now = DateTime(2026, 12, 25, 17, 59, 30);
        PandaTime.debugNow = () => now;
        List<String> urls() => [
              for (final i in tester.widgetList<Image>(find.descendant(
                  of: find.byType(PandaAtHome), matching: find.byType(Image))))
                (i.image as NetworkImage).url.split('.app/').last
            ];
        await show(tester);
        expect(urls().first, 'sky/afternoon.webp');
        expect(urls()[1], isNot(contains('sleeping')));
        now = DateTime(2026, 12, 25, 18, 0, 1);
        await tester.pump(const Duration(seconds: 32));
        await tester.pump();
        expect(urls(), [
          'sky/night.webp',
          'still/sleeping.webp',
          'still/sleeping/cap_night.webp'
        ]);
        await tester.pumpWidget(const SizedBox());
      });
    });

    testWidgets('has the right sky after the device slept', (tester) async {
      await withPictures(() async {
        var now = DateTime(2026, 12, 25, 14);
        PandaTime.debugNow = () => now;
        String sky() => (tester
                .widget<Image>(find
                    .descendant(
                        of: find.byType(PandaAtHome),
                        matching: find.byType(Image))
                    .first)
                .image as NetworkImage)
            .url
            .split('/')
            .last;
        await show(tester);
        expect(sky(), 'afternoon.webp');

        // The clock moved on, the timers did not.
        now = DateTime(2026, 12, 25, 21);
        for (final s in [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(s);
        }
        await tester.pump();
        expect(sky(), 'night.webp');

        // And without the app noticing that it was away.
        now = DateTime(2026, 12, 26, 7);
        await tester.pump(const Duration(minutes: 5));
        await tester.pump();
        expect(sky(), 'morning.webp');
        await tester.pumpWidget(const SizedBox());
      });
    });

    testWidgets('a screen reader can open the panda', (tester) async {
      await withPictures(() async {
        final handle = tester.ensureSemantics();
        var opened = 0;
        await tester.pumpWidget(MaterialApp(
            home: Scaffold(
                body: TodayScreen(
                    initialSnapshot: _today(), onOpenPanda: () => opened++))));
        for (var i = 0; i < 3; i++) {
          await tester.pump(const Duration(milliseconds: 400));
        }
        final node = tester.getSemantics(find.byType(LivePanda));
        node.owner!.performAction(node.id, SemanticsAction.tap);
        expect(opened, 1);
        expect(node.label, startsWith('Your panda'));
        await tester.tap(find.byType(LivePanda));
        expect(opened, 2);
        handle.dispose();
      });
    });

    testWidgets('Tab reaches the panda, and Enter and Space open it',
        (tester) async {
      await withPictures(() async {
        var opened = 0;
        await tester.pumpWidget(MaterialApp(
            home: Scaffold(
                body: LivePanda(
                    width: 140,
                    onTap: () => opened++,
                    day: const PandaDay(
                        streak: 1, doneMinutes: 0, goalMinutes: 20, due: 0)))));
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        expect(opened, 0);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        expect(opened, 2);
      });
    });

    testWidgets('a look with another picture brings a missing panda back',
        (tester) async {
      addTearDown(PandaLook.debugForget);
      await show(tester);
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(PandaStill), findsNothing);
      await withPictures(() async {
        PandaLook.adopt(const PandaLook(items: {'hand': 'balloon'}));
        for (var i = 0; i < 3; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(find.byType(PandaStill), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      });
    });

    testWidgets('fits a small phone', (tester) async {
      await show(tester, width: 320);
      expect(tester.takeException(), isNull);
      expect(tester.widget<PandaAtHome>(find.byType(PandaAtHome)).width, 122);
    });

    testWidgets('gives its space back when no picture loads', (tester) async {
      await show(tester);
      // The test client answers every picture with an error.
      await tester.pump();
      await tester.pump();
      expect(tester.getSize(find.byType(LivePanda)), Size.zero);
    });

    testWidgets('the learner can turn it off and on', (tester) async {
      await show(tester);
      Companion.setShown(false);
      await tester.pump();
      expect(find.byType(LivePanda), findsNothing);
      Companion.setShown(true);
      await tester.pump();
      expect(find.byType(LivePanda), findsOneWidget);
    });

    testWidgets('app-config turns it off for everyone', (tester) async {
      remote(false);
      await show(tester);
      expect(find.byType(LivePanda), findsNothing);
      expect(find.text('Start session'), findsOneWidget);
    });

    testWidgets('app-config turns it off while Home is open', (tester) async {
      await show(tester);
      expect(find.byType(LivePanda), findsOneWidget);
      remote(false);
      AppBootstrapRepository.changes.value++;
      await tester.pump();
      expect(find.byType(LivePanda), findsNothing);
    });
  });

  testWidgets('a picture that failed does not block the next one',
      (tester) async {
    Future<void> show(int done) async {
      await tester.pumpWidget(MaterialApp(
        home: Center(
          child: LivePanda(
              day: PandaDay(
                  streak: 4, doneMinutes: done, goalMinutes: 20, due: 3)),
        ),
      ));
    }

    await show(0);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(Image), findsNothing);
    await show(8);
    expect(
      tester.widget<Image>(find.byType(Image)).image,
      NetworkImage(Companion.stillUrl(PandaMood.happy.name)),
    );
  });

  testWidgets('a clip already showing follows the reduced-motion setting',
      (tester) async {
    final still = Uint8List.fromList(_dot);
    // Set here so both arrive on this test's own clock.
    Companion.debugSetClip('right', _dot);
    Companion.debugSetClip('right_still', still);
    Future<Uint8List> shown(bool calm) async {
      await tester.pumpWidget(MediaQuery(
        data: MediaQueryData(disableAnimations: calm),
        child: const Directionality(
            textDirection: TextDirection.ltr, child: PandaPeek(right: true)),
      ));
      await tester.pump();
      await tester.pump();
      return (tester.widget<Image>(find.byType(Image)).image as MemoryImage)
          .bytes;
    }

    expect(await shown(false), same(_dot));
    expect(await shown(true), same(still));
  });

  group('practice', () {
    Future<void> answer(WidgetTester tester, String option,
        {double height = 900}) async {
      tester.view.physicalSize = Size(400, height);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final api = learnerApi();
      await tester.pumpWidget(MaterialApp(
        home: PracticeSessionScreen(
          request: PracticeRequest.topic(11, 'Vectors'),
          insights: LearningInsightsRepository(client: api),
          repository: V2RedesignRepository(client: api),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.byType(PandaPeek), findsNothing);
      await tester.tap(find.text(option));
      await tester.pump();
      await tester.tap(find.text('Check answer'));
      await tester.pumpAndSettle();
    }

    testWidgets('looks over the sheet after an answer, covering no option',
        (tester) async {
      await answer(tester, 'right 1');
      expect(tester.widget<PandaPeek>(find.byType(PandaPeek)).right, isTrue);
      final top = tester.getTopLeft(find.byType(PandaPeek)).dy;
      for (final option in ['right 1', 'wrong 1']) {
        expect(tester.getBottomLeft(find.text(option)).dy, lessThan(top));
      }
    });

    testWidgets('only its eyes show after a wrong answer', (tester) async {
      await answer(tester, 'wrong 1');
      expect(tester.widget<PandaPeek>(find.byType(PandaPeek)).right, isFalse);
    });

    testWidgets('stays away when there is no room', (tester) async {
      await answer(tester, 'right 1', height: 560);
      expect(find.byType(PandaPeek), findsNothing);
      expect(find.text('Right.'), findsOneWidget);
    });

    testWidgets('leaves when the window gets too small, and comes back',
        (tester) async {
      await answer(tester, 'right 1');
      expect(find.byType(PandaPeek), findsOneWidget);
      tester.view.physicalSize = const Size(400, 560);
      await tester.pumpAndSettle();
      expect(find.byType(PandaPeek), findsNothing);
      tester.view.physicalSize = const Size(400, 900);
      await tester.pumpAndSettle();
      expect(find.byType(PandaPeek), findsOneWidget);
    });

    testWidgets('stays away when it is turned off', (tester) async {
      Companion.setShown(false);
      await answer(tester, 'right 1');
      expect(find.byType(PandaPeek), findsNothing);
    });
  });
}
