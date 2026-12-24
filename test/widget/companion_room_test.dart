import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/v2_redesign_repository.dart';
import 'package:prep404/core/services/cache_service.dart';
import 'package:prep404/core/widgets/redesign_components.dart';
import 'package:prep404/features/companion/data/companion.dart';
import 'package:prep404/features/companion/data/panda_catalog.dart';
import 'package:prep404/features/companion/data/panda_look.dart';
import 'package:prep404/features/companion/presentation/panda_room_screen.dart';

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
    'broken': {'slot': 'head'},
  },
  'rooms': {
    'room_study': {
      'name': {'en': 'Study room'}
    },
    'room_night': {
      'name': {'en': 'Night room'}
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

void main() {
  setUp(() {
    PandaLook.debugForget();
    PandaCatalog.debugSet(PandaCatalog.read(_pack));
    Companion.setShown(true);
  });

  test('reads what can be earned, and leaves the rest out', () {
    final catalog = PandaCatalog.read(_pack);
    expect(catalog.ids, {'glasses', 'cap', 'room_study', 'room_night', 'dance'});
    expect(catalog.things.last.days, 30);
    for (final junk in [null, 'x', [], {}, {'items': 5}]) {
      expect(PandaCatalog.read(junk).things, isEmpty);
    }
  });

  test('one thing in each place, and unknown things are dropped', () {
    var look = const PandaLook().toggle('head', 'cap').toggle('face', 'glasses');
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
      {int best = 1, Future<int>? bestLater, Size size = const Size(390, 844)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    PandaCatalog.debugSet(PandaCatalog.read(_pack));
    await tester.pumpWidget(MaterialApp(
      home: PandaRoomScreen(
        repository: V2RedesignRepository(client: learnerApi()),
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
    addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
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
}
