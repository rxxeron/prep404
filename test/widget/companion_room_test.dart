import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/learning_insights_repository.dart';
import 'package:prep404/core/repositories/v2_redesign_repository.dart';
import 'package:prep404/core/services/cache_service.dart';
import 'package:prep404/core/widgets/redesign_components.dart';
import 'package:prep404/features/companion/data/companion.dart';
import 'package:prep404/features/companion/data/panda_catalog.dart';
import 'package:prep404/features/companion/data/panda_events.dart';
import 'package:prep404/features/companion/data/panda_look.dart';
import 'package:prep404/features/companion/data/panda_time.dart';
import 'package:prep404/features/companion/presentation/panda_room_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/today_screen.dart';

import '../support/fake_v2_api.dart';

const _pack = {
  'items': {
    'glasses': {
      'slot': 'face',
      'get': {'by': 'free'},
      'name': {'en': 'Round glasses', 'bn': 'গোল চশমা'}
    },
    'cap': {
      'slot': 'head',
      'get': {'by': 'streak', 'days': 30},
      'name': {'en': 'Graduation cap'}
    },
    'crown': {
      'slot': 'head',
      'get': {'by': 'event', 'event': 'x'},
      'name': {'en': 'Flower crown'}
    },
    'hat': {
      'slot': 'head',
      'get': {'by': 'gift'},
      'name': {'en': 'Party hat'}
    },
    'lamp': {
      'slot': 'left',
      'get': {'by': 'free'},
      'name': {'en': 'Floor lamp'}
    },
    'broken': {'slot': 'head'},
  },
  'rooms': {
    'room_study': {
      'name': {'en': 'Study room'}
    },
    'room_night': {
      'name': {'en': 'Night room'}
    },
    'room_fest': {
      'name': {'en': 'Festival'},
      'get': {
        'by': 'dates',
        'dates': [
          ['2027-02-15', '2027-02-22'],
          ['2028-02-15', '2028-02-22'],
        ]
      }
    },
  },
  'moves': {
    'dance': {
      'name': {'en': 'Dance'}
    },
    'cheer': {'secs': 1},
    'odd': {
      'get': 'free',
      'name': {'en': 'Odd'}
    },
  },
};

Map<String, dynamic> _given({int done = 40, bool won = false}) => {
      'day': '2026-12-24',
      'owned': [
        if (won) {'id': 'crown', 'from': 'event', 'eventId': 'x', 'at': ''},
      ],
      'events': [
        {
          'id': 'x',
          'name': {'en': 'Victory Day', 'bn': 'বিজয় দিবস'},
          'startsOn': '2026-12-14',
          'endsOn': '2026-12-31',
          'prize': 'crown',
          'tasks': [
            {'count': 'questions', 'goal': 71, 'done': done}
          ],
          'done': won,
        },
      ],
    };

void main() {
  tearDown(() => PandaTime.debugNow = null);

  setUp(() {
    PandaTime.debugNow = () => DateTime(2026, 12, 25, 12);
    PandaLook.debugForget();
    PandaCatalog.debugSet(PandaCatalog.read(_pack));
    Companion.setShown(true);
  });

  test('reads what can be earned, and leaves the rest out', () {
    final catalog = PandaCatalog.read(_pack);
    expect(catalog.ids, {
      'lamp',
      'glasses', 'cap', 'crown', 'hat', 'room_study', 'room_night', 'dance' //
    });
    final hat = catalog.find('hat')!;
    expect([
      hat.isEarned(99),
      hat.isEarned(0, {'hat'})
    ], [
      false,
      true
    ]);
    expect(catalog.things.last.days, 30);
    for (final junk in [
      null,
      'x',
      [],
      {},
      {'items': 5}
    ]) {
      expect(PandaCatalog.read(junk).things, isEmpty);
    }
  });

  test('an event this app cannot show completely is left out', () {
    final json = _given();
    final e = PandaGiven.read(json).events.single;
    expect([e.daysLeft, e.tasks.single.done, e.done], [8, 40, false]);
    for (final change in [
      {'tasks': []},
      {
        'tasks': [
          {'count': 'questions', 'goal': 5, 'done': 0},
          {'count': 'duels', 'goal': 5, 'done': 0}
        ]
      },
      {'endsOn': 'soon'},
      {'name': null},
      {'prize': null},
    ]) {
      final bad = {...(json['events'] as List).single as Map, ...change};
      expect(
          PandaGiven.read({
            ...json,
            'events': [bad]
          }).events,
          isEmpty);
    }
    expect(PandaGiven.read(const {}).owned, isEmpty);
  });

  test('one thing in each place, and unknown things are dropped', () {
    var look =
        const PandaLook().toggle('head', 'cap').toggle('face', 'glasses');
    look = look.toggle('head', 'hat');
    expect(look.items, {'head': 'hat', 'face': 'glasses'});
    expect(look.toggle('face', 'glasses').items, {'head': 'hat'});
    final kept = look.inRoom('gone').only({'glasses', 'room_study'});
    expect(kept.items, {'face': 'glasses'});
    expect(kept.room, PandaLook.defaultRoom);
  });

  test('signing out keeps the look and the best streak, a lower one does not',
      () {
    PandaLook.save(const PandaLook(items: {'face': 'glasses'}));
    expect(PandaLook.keepBestStreak(30), 30);
    expect(PandaLook.keepBestStreak(1), 30);
    CacheService().write('something_private', 'x');
    CacheService().clearAccountData();
    PandaLook.debugForget(stored: false);
    expect(PandaLook.saved.value.items, {'face': 'glasses'});
    expect(PandaLook.bestStreak, 30);
    expect(CacheService().read<String>('something_private'), isNull);
  });

  Future<void> open(WidgetTester tester,
      {int best = 1,
      Future<int>? bestLater,
      Map<String, dynamic>? given,
      Size size = const Size(390, 844)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    PandaCatalog.debugSet(PandaCatalog.read(_pack));
    await tester.pumpWidget(MaterialApp(
      home: PandaRoomScreen(
        repository: V2RedesignRepository(
            client: learnerApi()
              ..routes.addAll({
                if (given != null) 'GET /api/v2/me/panda': (_) => (200, given),
              })),
        bestStreak: () => bestLater ?? Future.value(best),
      ),
    ));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tap(WidgetTester tester, Finder what) async {
    await tester.tap(what);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  for (final size in const [Size(320, 640), Size(390, 844), Size(1280, 760)]) {
    testWidgets('fits at $size', (tester) async {
      await open(tester, size: size);
      expect(find.text('Your panda'), findsOneWidget);
      expect(find.textContaining('Energy '), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tap(tester, find.text('Decorate'));
      expect(find.text('Round glasses'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  group('festival rooms and furniture', () {
    // Midnight in Dhaka is 18:00 UTC the day before.
    void dhaka(int month, int day, [int hour = 12]) {
      final t = DateTime.utc(2027, month, day, hour)
          .subtract(const Duration(hours: 6))
          .toLocal();
      PandaTime.debugNow = () => t;
    }

    test('is hidden, then soon, then open, then gone', () {
      (bool, bool, bool) at() {
        final all = PandaCatalog.read(_pack);
        final room = all.find('room_fest');
        return (
          room != null,
          room?.isEarned(0) ?? false,
          all.ids.contains('room_fest')
        );
      }

      dhaka(1, 31);
      expect(at(), (false, false, false));
      dhaka(2, 1);
      expect(at(), (true, false, false));
      dhaka(2, 15, 0);
      expect(at(), (true, true, true));
      expect(PandaCatalog.read(_pack).of(PandaThingKind.room).first.id,
          'room_fest');
      dhaka(2, 22, 23);
      expect(at(), (true, true, true));
      dhaka(2, 23, 0);
      expect(at(), (false, false, false));
    });

    testWidgets('tells when it opens, and until when it is open',
        (tester) async {
      dhaka(2, 10);
      await open(tester);
      await tap(tester, find.text('Rooms'));
      await tap(tester, find.text('Festival'));
      expect(find.text('Festival: opens on 15 Feb.'), findsOneWidget);
      expect(find.text('From 15 Feb'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      dhaka(2, 16);
      await open(tester);
      await tap(tester, find.text('Rooms'));
      expect(find.text('Until 22 Feb'), findsOneWidget);
      await tap(tester, find.text('Festival'));
      await tap(tester, find.text('Save this room'));
      expect(PandaLook.saved.value.room, 'room_fest');
      // After the festival it is back home.
      await tester.pumpWidget(const SizedBox());
      dhaka(3, 1);
      await open(tester);
      await tap(tester, find.text('Rooms'));
      expect(find.text('Living here'), findsOneWidget);
      expect(find.text('Festival'), findsNothing);
    });

    testWidgets('furniture is with the rooms, and saved with the look',
        (tester) async {
      dhaka(3, 1);
      await open(tester);
      await tap(tester, find.text('Decorate'));
      expect(find.text('Floor lamp'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 300));
      await tap(tester, find.text('Rooms'));
      expect(find.text('Left side'), findsOneWidget);
      await tap(tester, find.text('Floor lamp'));
      expect(find.text('In the room'), findsOneWidget);
      await tap(tester, find.text('Save this room'));
      expect(PandaLook.saved.value.items, {'left': 'lamp'});
    });
  });

  testWidgets('saves a look', (tester) async {
    await open(tester);
    await tap(tester, find.text('Decorate'));
    await tap(tester, find.text('Round glasses'));
    expect(find.text('Wearing'), findsOneWidget);
    expect(PandaLook.saved.value.items, isEmpty);
    await tap(tester, find.text('Save this look'));
    expect(PandaLook.saved.value.items, {'face': 'glasses'});
    expect(find.text('Your panda'), findsOneWidget);
  });

  testWidgets('going back without saving keeps the old look', (tester) async {
    await open(tester);
    await tap(tester, find.text('Decorate'));
    await tap(tester, find.text('Round glasses'));
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Your panda'), findsOneWidget);
    await tap(tester, find.text('Decorate'));
    expect(find.text('Wearing'), findsNothing);
  });

  testWidgets('a locked thing says how to earn it', (tester) async {
    await open(tester);
    await tap(tester, find.text('Decorate'));
    expect(find.text('30-day streak'), findsOneWidget);
    await tap(tester, find.text('Graduation cap'));
    final how = find.textContaining('study 30 days in a row');
    expect(how, findsOneWidget);
    // Above the Save button, never on it.
    expect(find.byType(SnackBar), findsNothing);
    expect(tester.getRect(how).bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(RedesignButton)).top));
    expect(find.text('Wearing'), findsNothing);
  });

  testWidgets('how to earn a thing goes away once it is earned',
      (tester) async {
    final best = Completer<int>();
    await open(tester, bestLater: best.future);
    await tap(tester, find.text('Decorate'));
    await tap(tester, find.text('Graduation cap'));
    expect(find.textContaining('study 30 days in a row'), findsOneWidget);
    best.complete(30);
    await tester.pump();
    await tester.pump();
    expect(find.text('30-day streak'), findsNothing);
    expect(find.textContaining('study 30 days in a row'), findsNothing);
  });

  testWidgets('what was earned once stays earned', (tester) async {
    await open(tester, best: 30);
    await tester.pumpWidget(const SizedBox());
    await open(tester, best: 1);
    await tap(tester, find.text('Decorate'));
    expect(find.text('30-day streak'), findsNothing);
    await tap(tester, find.text('Graduation cap'));
    expect(find.text('Wearing'), findsOneWidget);
  });

  testWidgets('closes from Decorate when the panda is turned off',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => PandaRoomScreen.open(context,
              repository: V2RedesignRepository(client: learnerApi())),
          child: const Text('go'),
        ),
      ),
    ));
    await tap(tester, find.text('go'));
    await tester.pump(const Duration(milliseconds: 400));
    await tap(tester, find.text('Decorate'));
    Companion.setShown(false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(PandaRoomScreen), findsNothing);
    expect(find.text('go'), findsOneWidget);
  });

  testWidgets('says why the panda keeps still with reduced motion',
      (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await open(tester, size: const Size(320, 640));
    expect(find.textContaining('keeps still'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
    // In Decorate too, where going Home to read it would drop the new look.
    await tap(tester, find.text('Decorate'));
    expect(find.textContaining('keeps still'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('moves need the live panda', (tester) async {
    await open(tester);
    final moves = tester.widget<RedesignButton>(find.ancestor(
        of: find.text('Moves'), matching: find.byType(RedesignButton)));
    expect(moves.onPressed, isNull);
  });

  for (final size in const [Size(320, 640), Size(1280, 760)]) {
    testWidgets('an event shows its task and its locked prize at $size',
        (tester) async {
      await open(tester, given: _given(), size: size);
      await tester.scrollUntilVisible(find.text('40 of 71'), 80,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('Victory Day'), findsOneWidget);
      expect(find.text('Win: Flower crown'), findsOneWidget);
      expect(find.text('8 days left'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.text('Decorate'), -80,
          scrollable: find.byType(Scrollable).first);
      await tap(tester, find.text('Decorate'));
      // A gift nobody gave is not shown.
      expect(find.text('Party hat'), findsNothing);
      await tester.scrollUntilVisible(find.text('Flower crown'), 80,
          scrollable: find.byType(Scrollable).last);
      await tap(tester, find.text('Flower crown'));
      expect(find.text('Flower crown: finish Victory Day to win it.'),
          findsOneWidget);
      expect(find.text('Wearing'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a won prize can be tried on, and stays after the event',
      (tester) async {
    await open(tester,
        given: _given(done: 71, won: true), size: const Size(1280, 760));
    expect(find.text('You won: Flower crown'), findsOneWidget);
    await tap(tester, find.text('Try it on'));
    expect(find.text('Wearing'), findsOneWidget);
    await tap(tester, find.text('Save this look'));
    expect(PandaLook.saved.value.items, {'head': 'crown'});
    // Later, without a connection and without the event.
    await tester.pumpWidget(const SizedBox());
    await open(tester, size: const Size(1280, 760));
    expect(find.text('Victory Day'), findsNothing);
    await tap(tester, find.text('Decorate'));
    expect(find.text('Flower crown'), findsOneWidget);
    expect(find.text('Wearing'), findsOneWidget);
  });

  testWidgets('rooms have their own page, and leaving it unsaved moves nobody',
      (tester) async {
    await open(tester, size: const Size(1280, 760));
    await tap(tester, find.text('Decorate'));
    expect(find.text('Night room'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 300));
    await tap(tester, find.text('Rooms'));
    expect(find.text('Living here'), findsOneWidget);
    await tap(tester, find.text('Night room'));
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 300));
    expect(PandaLook.saved.value.room, PandaLook.defaultRoom);
    await tap(tester, find.text('Rooms'));
    await tap(tester, find.text('Night room'));
    await tap(tester, find.text('Save this room'));
    expect(PandaLook.saved.value.room, 'room_night');
    expect(find.text('Your panda'), findsOneWidget);
  });

  test('a room brings its wall colour, and a bad one is ignored', () {
    PandaCatalog rooms(Object? wall) => PandaCatalog.read({
          'rooms': {
            'r': {
              'name': {'en': 'R'},
              'wall': wall
            }
          }
        });
    expect(rooms('#d9f0cf').find('r')!.wall, 0xFFD9F0CF);
    for (final bad in [null, 5, '#fff', 'red']) {
      expect(rooms(bad).find('r')!.wall, isNull);
    }
  });

  group('the line on Home', () {
    PandaEvent event(String id, int daysLeft, {bool done = false}) =>
        PandaEvent(
            id: id,
            en: id,
            bn: id,
            prize: 'p',
            daysLeft: daysLeft,
            done: done,
            tasks: [PandaTask('questions', goal: 5, done: done ? 5 : 1)]);

    test('a new prize comes first, then the event that ends first', () {
      final events = [
        event('late', 9),
        event('soon', 2),
        event('won', 5, done: true)
      ];
      expect(PandaEvent.forHome(events, {})?.id, 'won');
      expect(PandaEvent.forHome(events, {'won'})?.id, 'soon');
      expect(PandaEvent.forHome([events.last], {'won'}), isNull);
    });

    Future<FakeV2Api> home(WidgetTester tester, Map<String, dynamic>? given,
        {double width = 390,
        String reason = 'plan',
        int doneMinutes = 5,
        VoidCallback? onOpen}) async {
      tester.view.physicalSize = Size(width, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final api = learnerApi();
      final day = today(reason: reason, doneMinutes: doneMinutes);
      if (reason == 'getting_started') day['review'] = {'due': 0, 'minutes': 0};
      api.routes['GET /api/v2/me/today'] = (_) => (200, day);
      if (given != null) {
        api.routes['GET /api/v2/me/panda'] = (_) => (200, given);
      }
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: TodayScreen(
                  repository: V2RedesignRepository(client: api),
                  insights: LearningInsightsRepository(client: api),
                  onOpenPanda: onOpen ?? () {}))));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      return api;
    }

    for (final width in [320.0, 1280.0]) {
      testWidgets('says what is left and opens the room at $width',
          (tester) async {
        var opened = 0;
        await home(tester, _given(done: 70),
            width: width, onOpen: () => opened++);
        expect(find.text('1 question to go'), findsOneWidget);
        // Its arrow stands under the one of today's goal.
        final arrows = find.byIcon(Icons.chevron_right_rounded);
        expect(tester.getCenter(arrows.at(1)).dx,
            tester.getCenter(arrows.at(0)).dx);
        await tester.tap(find.text('Victory Day'));
        expect(opened, 1);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('a won prize is told until the room was opened',
        (tester) async {
      await home(tester, _given(done: 71, won: true));
      expect(find.text('You won a prize!'), findsOneWidget);
      PandaLook.markSeen(['x']);
      await tester.pump();
      expect(find.text('Victory Day'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      PandaLook.debugForget();
      await open(tester, given: _given(done: 71, won: true));
      expect(PandaLook.seenEvents, {'x'});
    });

    testWidgets(
        'is not there on a first day, without an event, or without the panda',
        (tester) async {
      await home(tester, _given(), reason: 'getting_started', doneMinutes: 0);
      expect(find.text('Victory Day'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await home(tester, null);
      expect(find.text('Start session'), findsOneWidget);
      expect(find.text('Victory Day'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      Companion.setShown(false);
      final api = await home(tester, _given());
      expect(find.text('Victory Day'), findsNothing);
      expect(api.of('GET', '/api/v2/me/panda'), isEmpty);
    });
  });
}
