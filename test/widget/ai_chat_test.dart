import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prep404/core/repositories/ai_mentor_repository.dart';
import 'package:prep404/features/ai_mentor/presentation/screens/ai_mentor_chat_screen.dart';
import 'package:prep404/features/ai_mentor/presentation/widgets/batched_hint_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 24 Dec, live: the chat said "HTTP 502" and "the tutor is busy", and showed
/// "Senior Mentor" for a program.
typedef _Answer = FutureOr<http.StreamedResponse> Function(Map body);

/// What the message address does, one call after another; the last one stays.
final _answers = <_Answer>[];
final _asked = <String>[];

/// What the server has stored, for a look after a broken line.
List<Map<String, dynamic>> _stored = [];

http.StreamedResponse _events(Stream<List<int>> body) =>
    http.StreamedResponse(body, 200, headers: {'content-type': 'text/event-stream; charset=utf-8'});
List<int> _event(Map<String, dynamic> e) => utf8.encode('data: ${jsonEncode(e)}\n\n');
http.StreamedResponse _plain(String body, int status) =>
    http.StreamedResponse(Stream.value(utf8.encode(body)), status);
http.StreamedResponse _reply(String text) => _events(Stream.fromIterable([
      _event({'type': 'status', 'state': 'thinking'}),
      _event({'type': 'token', 'token': text}),
      _event({'type': 'done', 'assistantMessageId': '7', 'remainingToday': 9}),
    ]));

http.Response _rest(http.Request req) {
  final body = switch ((req.method, req.url.path)) {
    ('POST', '/api/v2/ai/conversations') => {'conversationId': 'c1'},
    ('GET', '/api/v2/ai/conversations/c1') => {'messages': _stored},
    ('GET', '/api/v2/ai/conversations') => {'items': []},
    ('GET', '/api/v2/ai/fleet/status') => {'available': true},
    _ => null,
  };
  return http.Response(jsonEncode(body ?? {}), body == null ? 404 : 200);
}

Future<void> _open(WidgetTester tester, {double width = 400}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MaterialApp(home: AiMentorChatScreen()));
  await _wait(tester);
}

/// [realTime]: the end of a stream arrives outside fake time.
Future<void> _wait(WidgetTester tester,
    [int ms = 600, bool realTime = false]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (realTime) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    }
  }
}

Future<void> _ask(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.tap(find.byIcon(Icons.send_rounded));
  await _wait(tester);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    // The API client keeps the http client it is first created with.
    await http.runWithClient(() => AiMentorRepository().fetchFleetAvailable(),
        () => MockClient((req) async => _rest(req)));
    AiMentorRepository.clientForTests = () => MockClient.streaming((req, body) async {
          final sent = jsonDecode(await body.bytesToString()) as Map;
          _asked.add('${sent['body']}');
          final next = _answers.length > 1 ? _answers.removeAt(0) : _answers.single;
          return next(sent);
        });
    AiMentorRepository.pauses = const [Duration(milliseconds: 200), Duration(milliseconds: 200)];
    AiMentorRepository.followUpEvery = const Duration(milliseconds: 200);
  });
  setUp(() {
    _answers.clear();
    _asked.clear();
    _stored = [];
    BatchedHintSheet.clearCache();
  });

  testWidgets('it is called an AI, and says what it is doing until the answer is in',
      (tester) async {
    final line = StreamController<List<int>>();
    _answers.add((_) => _events(line.stream));
    await _open(tester);
    expect(find.textContaining('AI study helper'), findsOneWidget);
    expect(find.textContaining('Senior'), findsNothing);
    expect(find.textContaining('can be wrong'), findsOneWidget);

    await _ask(tester, 'Explain velocity');
    line.add(_event({'type': 'status', 'state': 'waiting', 'ahead': 2}));
    await _wait(tester, 200);
    expect(find.text('2 questions are ahead of yours'), findsOneWidget);
    line.add(_event({'type': 'status', 'state': 'waking'}));
    await _wait(tester, 200);
    expect(find.textContaining('Bhaiya is waking up'), findsOneWidget);
    line.add(_event({'type': 'token', 'token': 'Speed with a direction.'}));
    line.add(_event({'type': 'done', 'assistantMessageId': '7'}));
    await _wait(tester);
    expect(find.textContaining('Speed with a direction', findRichText: true), findsOneWidget);
    expect(find.textContaining('waking'), findsNothing);
    unawaited(line.close());
  });

  testWidgets('a server that is restarting is asked again; no code is ever shown',
      (tester) async {
    _answers.addAll([
      (_) => _plain('<html>502 Bad Gateway</html>', 502),
      (_) => throw http.ClientException('refused'),
      (_) => _reply('Here it is.'),
    ]);
    await _open(tester);
    await _ask(tester, 'x');
    await _wait(tester);
    expect(find.textContaining('Here it is', findRichText: true), findsOneWidget);
    expect(_asked, ['x', 'x', 'x']);
    expect(find.textContaining('502'), findsNothing);
  });

  testWidgets('no answer: plain words and a second try that adds no second question',
      (tester) async {
    _answers.addAll([
      (_) => _events(Stream.value(_event({'type': 'error', 'code': 'ai_unavailable', 'message': 'the tutor is busy'}))),
      (_) => _reply('Torque turns things.'),
    ]);
    await _open(tester);
    await _ask(tester, 'Explain torque');
    expect(find.textContaining('doesn’t count towards today’s limit'), findsOneWidget);
    expect(find.textContaining('busy'), findsNothing);
    await tester.tap(find.text('Try again'));
    await _wait(tester);
    expect(find.textContaining('Torque turns things', findRichText: true), findsOneWidget);
    expect(find.textContaining('Explain torque', findRichText: true), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('used up for today: says when it goes on, and offers no useless button',
      (tester) async {
    _answers.add((_) => _plain('{"error":"quota_exceeded","message":"daily limit of 10 messages reached"}', 429));
    await _open(tester);
    await _ask(tester, 'x');
    expect(find.textContaining('after midnight'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
    expect(_asked, ['x']);
  });

  testWidgets('a line that breaks half way still brings the answer the server stored',
      (tester) async {
    _answers.add((_) => _events(Stream.fromIterable([_event({'type': 'status', 'state': 'thinking'})])));
    await _open(tester);
    _stored = [
      {'id': 1, 'role': 'user', 'body': 'x'},
      {'id': 2, 'role': 'assistant', 'body': 'Stored answer.'},
    ];
    await _ask(tester, 'x');
    await _wait(tester, 1200, true);
    expect(find.textContaining('Stored answer', findRichText: true), findsOneWidget);
    expect(_asked, ['x'], reason: 'it is not asked twice');
  });

  testWidgets('on a wide screen the chat keeps a readable width', (tester) async {
    _answers.add((_) => _reply('word ' * 120));
    await _open(tester, width: 1400);
    await _ask(tester, 'x');
    final box = tester.getSize(find
        .ancestor(
            of: find.textContaining('word word', findRichText: true).first,
            matching: find.byType(Container))
        .first);
    expect(box.width, lessThanOrEqualTo(620));
  });

  testWidgets('hints wait for a sleeping AI, and are kept when the sheet was closed',
      (tester) async {
    final line = StreamController<List<int>>();
    _answers.add((_) => _events(line.stream));
    Widget sheet() => const MaterialApp(
        home: Scaffold(body: BatchedHintSheet(cacheKey: 'q1', questionStem: 'What is force?')));
    await tester.pumpWidget(sheet());
    line.add(_event({'type': 'status', 'state': 'waking'}));
    await _wait(tester);
    expect(find.textContaining('Bhaiya is waking up'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await _wait(tester, 30000);
    line.add(_event({'type': 'token', 'token': 'HINT 1: Think of mass.\nHINT 2: Think of acceleration.\nHINT 3: Multiply.'}));
    line.add(_event({'type': 'done', 'assistantMessageId': '7'}));
    await _wait(tester);
    await tester.pumpWidget(sheet());
    await _wait(tester);
    expect(find.textContaining('Think of mass'), findsOneWidget);
    expect(_asked, hasLength(1));
    unawaited(line.close());
  });
}
