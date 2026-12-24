import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/v2_redesign_repository.dart';
import 'package:prep404/features/companion/data/companion.dart';
import 'package:prep404/features/companion/data/panda_catalog.dart';
import 'package:prep404/features/companion/data/panda_look.dart';
import 'package:prep404/features/companion/data/panda_sync.dart';
import 'package:prep404/features/companion/presentation/panda_room_screen.dart';

import '../support/fake_v2_api.dart';

const _glasses = PandaLook(items: {'face': 'glasses'});
const _night = PandaLook(items: {'head': 'cap'}, room: 'room_night');

/// The account on the server; [online] false is a lost connection.
class _Account {
  Map<String, Object?>? look;
  bool online = true;
  bool knowsLooks = true;
  final api = learnerApi();
  late final repo = V2RedesignRepository(client: api);

  _Account([PandaLook? l]) : look = l?.toJson() {
    api.routes['GET /api/v2/me/panda'] = (_) => online
        ? (
            200,
            {
              'day': '2026-12-24',
              'owned': [],
              'events': [],
              if (knowsLooks) 'look': look,
            }
          )
        : (503, {});
    api.routes['PUT /api/v2/me/panda/look'] = (body) {
      if (!online) return (503, {});
      if (!knowsLooks) return (404, {});
      look = Map<String, Object?>.from(body as Map);
      return (200, {'look': body});
    };
  }

  int get sent => api.of('PUT', '/api/v2/me/panda/look').length;
}

void main() {
  setUp(() {
    PandaLook.debugForget();
    PandaLook.debugHasAccount = true;
    Companion.setShown(true);
  });
  tearDown(() => PandaLook.debugHasAccount = null);

  test('a saved look goes to the account, and another device shows it',
      () async {
    final account = _Account();
    await PandaSync.save(account.repo, _night);
    expect(PandaLook.fromJson(account.look), _night);
    expect(PandaLook.isUnsent, isFalse);
    PandaLook.debugForget();
    await PandaSync.fetch(account.repo);
    expect(PandaLook.saved.value, _night);
    expect(account.sent, 1);
  });

  test('without a connection it stays here and is sent later', () async {
    final account = _Account(_glasses)..online = false;
    await PandaSync.save(account.repo, _night);
    expect(PandaLook.saved.value, _night);
    expect(PandaLook.isUnsent, isTrue);
    await PandaSync.fetch(account.repo);
    expect(PandaLook.saved.value, _night);
    account.online = true;
    await PandaSync.fetch(account.repo);
    expect(PandaLook.fromJson(account.look), _night);
    expect(PandaLook.isUnsent, isFalse);
  });

  test('a look from before accounts kept them is sent once', () async {
    PandaLook.adopt(_glasses);
    final account = _Account();
    await PandaSync.fetch(account.repo);
    await PandaSync.fetch(account.repo);
    expect(PandaLook.fromJson(account.look), _glasses);
    expect(account.sent, 1);
  });

  test('taking everything off is a choice too', () async {
    PandaLook.adopt(_glasses);
    await PandaSync.fetch(_Account(const PandaLook()).repo);
    expect(PandaLook.saved.value, const PandaLook());
  });

  test('an answer from before the save does not undo it', () async {
    final account = _Account(_glasses);
    final slow = Completer<void>();
    account.api.holds['GET /api/v2/me/panda'] = [slow];
    final asked = PandaSync.fetch(account.repo);
    await PandaSync.save(account.repo, _night);
    slow.complete();
    await asked;
    expect(PandaLook.saved.value, _night);
  });

  test('two quick saves leave the last one in the account', () async {
    final account = _Account();
    final slow = Completer<void>();
    account.api.holds['PUT /api/v2/me/panda/look'] = [slow];
    final first = PandaSync.save(account.repo, _glasses);
    final second = PandaSync.save(account.repo, _night);
    slow.complete();
    await Future.wait([first, second]);
    expect(PandaLook.fromJson(account.look), _night);
    expect(PandaLook.isUnsent, isFalse);
  });

  test('an older server, a guest and a broken answer change nothing', () async {
    final old = _Account()..knowsLooks = false;
    await PandaSync.save(old.repo, _night);
    await PandaSync.fetch(old.repo);
    expect(PandaLook.saved.value, _night);
    expect(PandaLook.isUnsent, isTrue);

    PandaLook.debugHasAccount = false;
    final guest = _Account();
    await PandaSync.save(guest.repo, _glasses);
    await PandaSync.fetch(guest.repo);
    expect(guest.sent, 0);

    PandaLook.debugForget();
    PandaLook.debugHasAccount = true;
    final broken = _Account()..look = {'items': 5};
    await PandaSync.fetch(broken.repo);
    expect(PandaLook.saved.value, const PandaLook());
  });

  testWidgets('the room shows a look from another device, but keeps what is tried on',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    PandaCatalog.debugSet(PandaCatalog.read(const {
      'items': {
        'glasses': {'slot': 'face', 'name': {'en': 'Round glasses'}},
        'balloon': {'slot': 'hand', 'name': {'en': 'Balloon'}},
      },
      'rooms': {'room_study': {'name': {'en': 'Study room'}}},
    }));
    Future<Completer<void>> open(PandaLook there) async {
      await tester.pumpWidget(const SizedBox());
      final account = _Account(there);
      final slow = Completer<void>();
      account.api.holds['GET /api/v2/me/panda'] = [slow];
      await tester.pumpWidget(MaterialApp(
          home: PandaRoomScreen(
              repository: account.repo, bestStreak: () async => 1)));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Decorate'));
      await tester.pump(const Duration(milliseconds: 300));
      return slow;
    }

    var slow = await open(_glasses);
    expect(find.text('Wearing'), findsNothing);
    slow.complete();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Wearing'), findsOneWidget);

    PandaLook.debugForget();
    slow = await open(_glasses);
    await tester.tap(find.text('Balloon'));
    slow.complete();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Wearing'), findsOneWidget);
    await tester.tap(find.text('Save this look'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(PandaLook.saved.value.items, {'hand': 'balloon'});
  });
}
