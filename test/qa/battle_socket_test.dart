import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prep404/features/battle/presentation/controllers/battle_controller.dart';
import 'package:web_socket_channel/io.dart';

/// Runs the controller against a real local WebSocket server that speaks the
/// battle service's protocol and, like it, rejects sockets without a token.
void main() {
  late HttpServer server;
  late List<Map<String, dynamic>> received;
  late Completer<WebSocket> connected;

  setUp(() async {
    received = [];
    connected = Completer();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final offered = (request.headers.value('sec-websocket-protocol') ?? '')
          .split(',')
          .map((p) => p.trim())
          .toList();
      if (offered.length != 2 ||
          offered[0] != 'prep404.bearer' ||
          offered[1] != 'good-token') {
        request.response.statusCode = 401;
        await request.response.close();
        return;
      }
      final socket = await WebSocketTransformer.upgrade(request,
          protocolSelector: (_) => 'prep404.bearer');
      socket.listen((raw) =>
          received.add(jsonDecode(raw as String) as Map<String, dynamic>));
      connected.complete(socket);
    });
  });

  tearDown(() => server.close(force: true));

  BattleController create({String? token = 'good-token'}) =>
      http.runWithClient(
        () => BattleController(
          accessToken: () => token,
          userId: () => 'me',
          connect: (_, protocols) => IOWebSocketChannel.connect(
              Uri.parse('ws://127.0.0.1:${server.port}'),
              protocols: protocols),
        ),
        () => MockClient((_) async => http.Response('{}', 404)),
      );

  Future<void> until(bool Function() done) async {
    final clock = Stopwatch()..start();
    while (!done()) {
      if (clock.elapsed > const Duration(seconds: 5)) {
        fail('The expected state was not reached');
      }
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  test('plays a whole match', () async {
    final battle = create();
    addTearDown(battle.dispose);
    battle.joinQueue();
    final socket = await connected.future.timeout(const Duration(seconds: 5));
    void send(Map<String, dynamic> m) => socket.add(jsonEncode(m));

    await until(() => received.isNotEmpty);
    expect(received.single, {'type': 'QUEUE'});

    send({'type': 'QUEUED'});
    send({
      'type': 'MATCH_FOUND',
      'matchId': 'm1',
      'rounds': 1,
      'format': null,
      'players': ['me', 'them'],
    });
    send({
      'type': 'ROUND_START',
      'round': 0,
      'durationMs': 15000,
      'question': {
        'stem': 'Two plus two?',
        'options': [
          {'pos': 1, 'body': 'Three'},
          {'pos': 2, 'body': 'Four'},
        ],
      },
    });
    await until(() => battle.state.status == BattleStatus.questionActive);
    expect(battle.state.currentQuestion!.text, 'Two plus two?');
    expect(battle.state.currentQuestion!.options.map((o) => o.text),
        ['Three', 'Four']);

    battle.submitAnswer(battle.state.currentQuestion!.options[1].id);
    await until(() => received.length == 2);
    expect(received.last, {'type': 'ANSWER', 'round': 0, 'option': 2});

    send({
      'type': 'ROUND_RESULT',
      'round': 0,
      'correctOption': 2,
      'scores': {'me': 10, 'them': 0},
    });
    await until(() => battle.state.status == BattleStatus.roundSummary);
    expect(battle.state.correctOptionId, '2');

    send({
      'type': 'MATCH_END',
      'matchId': 'm1',
      'standings': [
        {'userId': 'me', 'score': 10},
        {'userId': 'them', 'score': 0},
      ],
    });
    await until(() => battle.state.status == BattleStatus.finished);
    expect(battle.state.isVictory, isTrue);
    expect(battle.state.myPlayer!.score, 10);
  });

  test('points won are right when another opponent takes the lead', () async {
    final battle = create();
    addTearDown(battle.dispose);
    battle.joinQueue();
    final socket = await connected.future.timeout(const Duration(seconds: 5));
    void send(Map<String, dynamic> m) => socket.add(jsonEncode(m));
    send({
      'type': 'MATCH_FOUND',
      'matchId': 'm1',
      'rounds': 2,
      'players': ['me', 'a', 'b'],
    });
    send({
      'type': 'ROUND_RESULT',
      'round': 0,
      'scores': {'me': 0, 'a': 4, 'b': 3},
    });
    await until(() => battle.state.opponentPlayer?.score == 4);
    send({
      'type': 'ROUND_RESULT',
      'round': 1,
      'scores': {'me': 0, 'a': 4, 'b': 13},
    });
    await until(() => battle.state.opponentPlayer?.score == 13);
    expect(battle.state.opponentPlayer!.id, 'b');
    expect(battle.state.opponentPlayer!.roundPoints, 10);
  });

  test('a refused sign-in shows a sentence, not an error code', () async {
    final battle = create(token: 'bad-token');
    addTearDown(battle.dispose);
    battle.joinQueue();
    await until(() => battle.state.status == BattleStatus.error);
    expect(battle.state.errorMessage, contains('could not reach'));
    expect(received, isEmpty);
  });

  test('server error codes become sentences', () async {
    final battle = create();
    addTearDown(battle.dispose);
    battle.joinPrivateRoom(roomCode: '123456');
    final socket = await connected.future.timeout(const Duration(seconds: 5));
    await until(() => received.isNotEmpty);
    expect(received.single, {'type': 'JOIN_ROOM', 'pin': '123456'});
    socket.add(jsonEncode({'type': 'ERROR', 'code': 'room_not_found'}));
    await until(() => battle.state.status == BattleStatus.error);
    expect(battle.state.errorMessage, startsWith('No open room'));
  });

  test("the default track is the learner's own target", () {
    DuelUniversity uni(String code) => DuelUniversity(
        id: code, code: code, shortName: code, fullName: code, programs: const []);
    final list = [uni('AUST'), uni('BRACU')];
    expect(BattleController.universityForTargets(list, ['brac'])!.code, 'BRACU');
    expect(BattleController.universityForTargets(list, ['nsu']), isNull);
  });
}
