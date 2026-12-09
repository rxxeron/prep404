import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prep404/core/models/question.dart';
import 'package:prep404/core/repositories/ai_mentor_repository.dart';
import 'package:prep404/features/ai_tutor/services/ai_socratic_tutor.dart';
import 'package:prep404/features/ai_tutor/services/sse_event_parser.dart';

const _uuid = '11111111-2222-4333-8444-555555555555';
const _rid = '99999999-8888-4777-8666-555555555555';

Question _question({
  String id = _uuid,
  List<String> hints = const ['Think about logs.', 'Take log2 of both sides.'],
  String explanation = 'x = 2, so (x+1)^2 = 9.',
}) =>
    Question(
      id: id,
      subjectId: 'math',
      topicId: 'algebra',
      text: 'If 2^(x+3) = 32, what is (x+1)^2?',
      options: const [
        QuestionOption(id: 'A', text: '4', hasMath: false, isCorrect: false),
        QuestionOption(id: 'B', text: '9', hasMath: false, isCorrect: true),
      ],
      correctOptionId: 'B',
      explanation: explanation,
      hints: hints,
    );

String _sse(Map<String, dynamic> event) => 'data: ${jsonEncode(event)}\n\n';

/// Streaming fake that emits [chunks] (already SSE-encoded) as the body.
MockClient _sseClient(
  List<String> chunks, {
  int status = 200,
  void Function(http.BaseRequest request, String body)? onRequest,
}) {
  return MockClient.streaming((request, bodyStream) async {
    final body = await bodyStream.bytesToString();
    onRequest?.call(request, body);
    return http.StreamedResponse(
      Stream.fromIterable(chunks.map(utf8.encode)),
      status,
      headers: {'content-type': 'text/event-stream'},
    );
  });
}

SocraticStudyHintService _service(http.Client Function() factory,
        {List<String> hosts = const ['http://api.test']}) =>
    SocraticStudyHintService(
      clientFactory: factory,
      apiHosts: hosts,
      accessTokenProvider: () => 'test-token',
      offlineChunkDelay: Duration.zero,
    );

String _text(List<TutorHintEvent> events) =>
    events.where((e) => !e.done).map((e) => e.delta).join();

void main() {
  group('SseJsonEventParser', () {
    test('parses events split across arbitrary chunk boundaries', () {
      final parser = SseJsonEventParser();
      final raw = _sse({'char': 'Hel', 'done': false}) +
          _sse({'char': 'lo', 'done': false}) +
          _sse({'done': true, 'hintAvailable': true});
      final events = <Map<String, dynamic>>[];
      for (var i = 0; i < raw.length; i += 7) {
        events.addAll(parser.add(raw.substring(i, (i + 7).clamp(0, raw.length))));
      }
      events.addAll(parser.close());
      expect(events.map((e) => e['char']).whereType<String>().join(), 'Hello');
      expect(events.last['done'], isTrue);
    });

    test('handles CRLF, comments, malformed JSON and a trailing event', () {
      final parser = SseJsonEventParser();
      final events = [
        ...parser.add(': keep-alive\r\n\r\ndata: {not json}\r\n\r\n'),
        ...parser.add('event: message\r\ndata: {"char":"x"}\r\n\r\n'),
        ...parser.add('data: {"done":true}'),
      ];
      expect(events, [
        {'char': 'x'}
      ]);
      expect(parser.close(), [
        {'done': true}
      ]);
    });
  });

  group('SocraticStudyHintService.streamHint', () {
    test('streams AI tokens and sends the doubt-solver contract', () async {
      late http.BaseRequest seen;
      late Map<String, dynamic> body;
      final service = _service(() => _sseClient(
            [
              _sse({'char': 'What ', 'done': false, 'tier': 2, 'source': 'llm-local', 'response_id': _rid}),
              _sse({'char': 'is [answer hidden]?', 'done': false, 'tier': 2, 'source': 'llm-local', 'response_id': _rid}),
              _sse({
                'done': true,
                'hintAvailable': true,
                'reportable': true,
                'guard': {'redactions': 1},
                'tier': 2,
                'source': 'llm-local',
                'response_id': _rid,
              }),
            ],
            onRequest: (r, b) {
              seen = r;
              body = jsonDecode(b) as Map<String, dynamic>;
            },
          ));

      final events = await service
          .streamHint(
            question: _question(),
            tier: SocraticTier.scaffolding,
            studentChosenOptionId: 'A',
          )
          .toList();

      expect(seen.method, 'POST');
      expect(seen.url.toString(), 'http://api.test/api/v1/ai/doubt-solver');
      expect(seen.headers['Accept'], 'text/event-stream');
      expect(seen.headers['Authorization'], 'Bearer test-token');
      expect(body['questionId'], _uuid);
      expect(body['currentHintLevel'], 2);
      expect(body['studentAttempt'], contains('option A: 4'));

      expect(_text(events), 'What is [answer hidden]?');
      expect(events.every((e) => e.responseId == _rid), isTrue);
      expect(events.last.reportable, isTrue);
      expect(events.last.redactions, 1);
      expect(events.where((e) => e.done), hasLength(1));
      expect(events.last.done, isTrue);
      expect(events.last.source, TutorHintSource.aiFleet);
      expect(events.last.hintAvailable, isTrue);
      expect(events.every((e) => e.source != TutorHintSource.offlineAuthored),
          isTrue);
    });

    test('maps cloud and server-authored sources', () async {
      for (final entry in {
        'llm-local': TutorHintSource.aiFleet,
        'llm-cloud': TutorHintSource.cloudLlm,
        'authored': TutorHintSource.serverAuthored,
        'ai_fleet': TutorHintSource.aiFleet,
        'cloud_llm': TutorHintSource.cloudLlm,
        'cloud:gemini': TutorHintSource.cloudLlm,
        'authored_db': TutorHintSource.serverAuthored,
      }.entries) {
        final service = _service(() => _sseClient([
              _sse({'char': 'hi', 'done': false, 'source': entry.key}),
              _sse({'done': true, 'hintAvailable': true, 'source': entry.key}),
            ]));
        final events = await service.streamHint(question: _question()).toList();
        expect(events.last.source, entry.value, reason: entry.key);
      }
    });

    test('reads response id from header; not reportable without a flag',
        () async {
      final service = _service(() => MockClient.streaming((request, body) async =>
          http.StreamedResponse(
            Stream.fromIterable([
              _sse({'char': 'hi', 'source': 'llm-cloud'}),
              _sse({'done': true, 'hintAvailable': true, 'source': 'llm-cloud', 'provider': 'cloud:groq'}),
            ].map(utf8.encode)),
            200,
            headers: {'x-prep404-response-id': _rid},
          )));
      final events = await service.streamHint(question: _question()).toList();
      expect(events.last.responseId, _rid);
      expect(events.last.provider, 'cloud:groq');
      expect(events.last.reportable, isFalse);
    });

    test('401 flags sign-in and still shows the labelled offline hint',
        () async {
      var calls = 0;
      final service = _service(
        () => MockClient((_) async {
          calls++;
          return http.Response(jsonEncode({'error': 'Sign in to use study hints.'}), 401);
        }),
        hosts: const ['http://a.test', 'http://b.test'],
      );
      final events = await service.streamHint(question: _question()).toList();
      expect(calls, 1);
      expect(_text(events), 'Think about logs.');
      expect(events.every((e) => e.requiresSignIn), isTrue);
      expect(events.last.source, TutorHintSource.offlineAuthored);
      expect(events.last.reportable, isFalse);
    });

    test('falls back to offline authored hint when the server is unreachable',
        () async {
      var calls = 0;
      final service = _service(
        () => MockClient((_) async {
          calls++;
          throw http.ClientException('connection refused');
        }),
        hosts: const ['http://a.test', 'http://b.test'],
      );
      final events = await service.streamHint(question: _question()).toList();
      expect(calls, 2, reason: 'tries every candidate host');
      expect(_text(events), 'Think about logs.');
      expect(events.every((e) => e.source == TutorHintSource.offlineAuthored),
          isTrue);
      expect(events.last.done, isTrue);
      expect(events.last.notice, isNotNull);
      expect(events.last.requiresSignIn, isFalse);
    });

    test('falls back offline on a 4xx without trying other hosts', () async {
      var calls = 0;
      final service = _service(
        () => MockClient((_) async {
          calls++;
          return http.Response(jsonEncode({'error': 'Approved question not found.'}), 404);
        }),
        hosts: const ['http://a.test', 'http://b.test'],
      );
      final events = await service
          .streamHint(question: _question(), tier: SocraticTier.resolution)
          .toList();
      expect(calls, 1);
      expect(_text(events), 'x = 2, so (x+1)^2 = 9.');
      expect(events.last.notice, 'Approved question not found.');
      expect(events.last.source, TutorHintSource.offlineAuthored);
    });

    test('non-UUID question ids skip the network and use the offline hint',
        () async {
      var calls = 0;
      final service = _service(() => MockClient((_) async {
            calls++;
            return http.Response('', 200);
          }));
      final events =
          await service.streamHint(question: _question(id: 'local_q_1')).toList();
      expect(calls, 0);
      expect(_text(events), 'Think about logs.');
      expect(events.last.source, TutorHintSource.offlineAuthored);
    });

    test('reports no hint when neither server nor local copy has one',
        () async {
      final service = _service(() => _sseClient([
            _sse({'done': true, 'hintAvailable': false, 'source': 'authored_db'}),
          ]));
      final events = await service
          .streamHint(question: _question(hints: const []), tier: SocraticTier.intuition)
          .toList();
      expect(events, hasLength(1));
      expect(events.single.done, isTrue);
      expect(events.single.hintAvailable, isFalse);
    });

    test('keeps partial text and flags an error when the stream breaks',
        () async {
      final service = _service(() => MockClient.streaming((request, body) async {
            final controller = StreamController<List<int>>();
            controller.add(utf8.encode(_sse({'char': 'Partial', 'source': 'cloud_llm'})));
            controller.addError(http.ClientException('reset'));
            unawaited(controller.close());
            return http.StreamedResponse(controller.stream, 200);
          }));
      final events = await service.streamHint(question: _question()).toList();
      expect(_text(events), 'Partial');
      expect(events.last.done, isTrue);
      expect(events.last.errorMessage, isNotNull);
      expect(events.last.source, TutorHintSource.cloudLlm);
    });

    test('cancelling the subscription closes the HTTP client', () async {
      final bodyController = StreamController<List<int>>();
      final closed = Completer<void>();
      final client = _ClosingClient(
        MockClient.streaming((request, body) async =>
            http.StreamedResponse(bodyController.stream, 200)),
        onClose: () {
          if (!closed.isCompleted) closed.complete();
        },
      );
      final service = _service(() => client);
      final received = <TutorHintEvent>[];
      final sub = service.streamHint(question: _question()).listen(received.add);

      bodyController.add(utf8.encode(_sse({'char': 'one', 'source': 'ai_fleet'})));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await sub.cancel();
      await closed.future.timeout(const Duration(seconds: 1));

      bodyController.add(utf8.encode(_sse({'char': 'two', 'source': 'ai_fleet'})));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(_text(received), 'one');
      await bodyController.close();
    });
  });

  group('offlineHintFor', () {
    test('maps tiers to authored hints and the solution', () {
      final q = _question();
      expect(SocraticStudyHintService.offlineHintFor(q, SocraticTier.intuition),
          'Think about logs.');
      expect(SocraticStudyHintService.offlineHintFor(q, SocraticTier.scaffolding),
          'Take log2 of both sides.');
      expect(SocraticStudyHintService.offlineHintFor(q, SocraticTier.resolution),
          'x = 2, so (x+1)^2 = 9.');
      expect(
          SocraticStudyHintService.offlineHintFor(
              _question(hints: const ['only one']), SocraticTier.scaffolding),
          isNull);
    });
  });

  group('reportHint', () {
    test('reports by responseId without sending the text', () async {
      late http.Request seen;
      final service = _service(() => MockClient((request) async {
            seen = request;
            return http.Response(jsonEncode({'success': true}), 201);
          }));
      await service.reportHint(
          category: 'unsafe', questionId: _uuid, responseId: _rid, responseText: 'ignored');
      expect(jsonDecode(seen.body), {
        'category': 'unsafe',
        'questionId': _uuid,
        'responseId': _rid,
      });
    });

    test('409 is surfaced as alreadyReported', () async {
      final service = _service(() => MockClient((_) async => http.Response(
          jsonEncode({'error': 'You have already reported this response.'}), 409)));
      await expectLater(
        service.reportHint(category: 'other', questionId: _uuid, responseId: _rid),
        throwsA(isA<TutorReportException>()
            .having((e) => e.alreadyReported, 'alreadyReported', isTrue)),
      );
    });

    test('posts the authored-text payload when there is no responseId', () async {
      late http.Request seen;
      final service = _service(() => MockClient((request) async {
            seen = request;
            return http.Response(jsonEncode({'success': true, 'id': 'x'}), 201);
          }));
      await service.reportHint(
          category: 'incorrect', questionId: _uuid, responseText: ' Bad hint ');
      expect(seen.url.toString(), 'http://api.test/api/v1/ai/response-reports');
      expect(jsonDecode(seen.body), {
        'category': 'incorrect',
        'questionId': _uuid,
        'responseText': 'Bad hint',
      });
    });

    test('surfaces the server error message', () async {
      final service = _service(() => MockClient((_) async => http.Response(
          jsonEncode({'error': 'Sign in to report a tutor response.'}), 401)));
      expect(
        () => service.reportHint(
            category: 'other', questionId: _uuid, responseText: 'x'),
        throwsA(isA<TutorReportException>()
            .having((e) => e.message, 'message', 'Sign in to report a tutor response.')
            .having((e) => e.alreadyReported, 'alreadyReported', isFalse)),
      );
    });
  });

  group('AiMentorRepository.buildMessageBody', () {
    test('defaults to the legacy mentor body', () {
      expect(AiMentorRepository.buildMessageBody(content: 'hi'), {'content': 'hi'});
    });

    test('includes socratic mode, hint level and question context', () {
      expect(
        AiMentorRepository.buildMessageBody(
          content: 'help',
          mode: 'socratic',
          hintLevel: 7,
          questionContext: {'questionText': 'Q?'},
        ),
        {
          'content': 'help',
          'mode': 'socratic',
          'hintLevel': 3,
          'questionContext': {'questionText': 'Q?'},
        },
      );
    });
  });
}

class _ClosingClient extends http.BaseClient {
  _ClosingClient(this._inner, {required this.onClose});
  final http.Client _inner;
  final void Function() onClose;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      _inner.send(request);

  @override
  void close() {
    onClose();
    _inner.close();
  }
}
