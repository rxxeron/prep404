import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/app_bootstrap_repository.dart';
import 'package:prep404/core/repositories/learning_insights_repository.dart';
import 'package:prep404/core/services/cache_service.dart';
import 'package:prep404/features/companion/data/companion.dart';
import 'package:prep404/features/companion/data/panda_game.dart';
import 'package:prep404/features/companion/data/panda_time.dart';
import 'package:prep404/features/companion/presentation/panda_game_screen.dart';
import 'package:prep404/features/redesign/presentation/screens/session_result_view.dart';

void main() {
  void config(Map<String, Object?> values) => CacheService()
      .write('app_bootstrap_snapshot_v1', jsonEncode({'config': values}));

  setUp(() {
    AppBootstrapRepository().debugForget();
    config({});
    Companion.setShown(true);
    CacheService().write('companion_still_until', 0);
    for (final g in PandaGame.values) {
      CacheService().write('companion_best_${g.id}', 0);
    }
    PandaTime.debugNow = () => DateTime(2026, 12, 25, 15);
  });
  tearDown(() => PandaTime.debugNow = null);

  test('a game is offered after a real session only', () {
    expect(PandaGame.offered(answered: 4), isFalse);
    expect(PandaGame.offered(answered: 5), isTrue);
    PandaTime.debugNow = () => DateTime(2026, 12, 25, 23, 30);
    expect(PandaGame.offered(answered: 5), isFalse);
    PandaTime.debugNow = () => DateTime(2026, 12, 25, 15);
    config({'feature.panda_games': false});
    expect(PandaGame.offered(answered: 5), isFalse);
    config({});
    Companion.rememberSlow();
    expect(PandaGame.offered(answered: 5), isFalse);
  });

  test('the best score is kept', () {
    expect(PandaGame.copy.keep(0), isFalse);
    expect(PandaGame.copy.keep(3), isTrue);
    expect(PandaGame.copy.keep(3), isFalse);
    expect(PandaGame.copy.best, 3);
    expect(PandaGame.seek.best, 0);
  });

  test('odd news is ignored', () {
    for (final m in [
      {'type': 'ready'},
      {'type': 'game'},
      {'type': 'game', 'on': 'dance'},
    ]) {
      expect(PandaGameNews.read(m), isNull);
    }
    final over = PandaGameNews.read({'type': 'game', 'on': 'over'});
    expect((over! as GameOver).score, 0);
  });

  Future<PandaGameScreenState> open(WidgetTester tester,
      {void Function(bool)? onClosed}) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            final played = await PandaGameScreen.open(context);
            onClosed?.call(played);
          },
          child: const Text('go'),
        ),
      ),
    ));
    await tester.tap(find.text('go'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    return tester.state(find.byType(PandaGameScreen));
  }

  testWidgets('copy me: only on your turn, then the score, then done',
      (tester) async {
    bool? played;
    final screen = await open(tester, onClosed: (p) => played = p);
    void news(Map<String, dynamic> m) =>
        screen.onMessage({'type': 'game', ...m});
    screen.onMessage({'type': 'ready'});
    await tester.pump();
    await tester.tap(find.text('Copy me'));
    news({'on': 'start'});
    news({'on': 'show', 'move': 'leap'});
    await tester.pump();
    expect(find.text('Your turn!'), findsNothing);
    news({'on': 'turn'});
    await tester.pump();
    expect(find.text('Your turn!'), findsOneWidget);
    expect(find.text('Jump'), findsOneWidget);
    news({'on': 'miss', 'left': 2});
    await tester.pump();
    expect(find.text('Almost! Watch once more.'), findsOneWidget);
    news({'on': 'turn'});
    news({'on': 'score', 'score': 1});
    news({'on': 'over', 'score': 1});
    news({'on': 'score', 'score': 9});
    await tester.pump();
    expect(find.text('1 round'), findsOneWidget);
    expect(find.text('Your best so far!'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(played, isTrue);
  });

  testWidgets('fits a phone held sideways', (tester) async {
    final screen = await open(tester);
    screen.onMessage({'type': 'ready'});
    tester.view.physicalSize = const Size(640, 320);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(tester.getTopLeft(find.text('Copy me')).dx, greaterThan(380));
    expect(tester.state(find.byType(PandaGameScreen)), same(screen));
  });

  testWidgets('a panda that knows no games gives the turn back',
      (tester) async {
    bool? played;
    final screen = await open(tester, onClosed: (p) => played = p);
    screen.onMessage({'type': 'ready'});
    await tester.pump();
    await tester.tap(find.text('Catch'));
    await tester.pump(const Duration(seconds: 9));
    expect(find.text('Back'), findsOneWidget);
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(played, isFalse);
  });

  testWidgets('the result offers it below the score', (tester) async {
    var opened = 0;
    Widget result(VoidCallback? onPlay) => MaterialApp(
          home: Scaffold(
            body: SessionResultView(
              title: 'Units',
              session: const PracticeSession(id: 's', items: [], review: []),
              topics: const {},
              elapsed: const Duration(minutes: 7),
              goalMinutesMet: null,
              onPlay: onPlay,
              onFix: (_) {},
              onBack: () {},
            ),
          ),
        );
    await tester.pumpWidget(result(() => opened++));
    await tester.pump();
    await tester.tap(find.text('Play a short game with your panda'));
    expect(opened, 1);
    await tester.pumpWidget(result(null));
    expect(find.text('Play a short game with your panda'), findsNothing);
  });
}
