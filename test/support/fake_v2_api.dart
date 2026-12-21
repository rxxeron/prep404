import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:prep404/core/network/resilient_api_client.dart';

typedef FakeCall = ({
  String method,
  String path,
  dynamic body,
  Map<String, String> headers
});

typedef FakeRoute = (int, Object?) Function(dynamic body);

/// The v2 API as the redesign screens see it. [routes] maps `METHOD /path`
/// (without the query) to `(status, json)`; anything else fails like a lost
/// connection.
class FakeV2Api implements ResilientApiClient {
  final Map<String, FakeRoute> routes;
  final List<FakeCall> calls = [];

  /// Answers to hold back, by route: the next call takes the first one. What
  /// it answers is decided when it is asked, as on a slow connection.
  final Map<String, List<Completer<void>>> holds = {};

  FakeV2Api([Map<String, FakeRoute>? routes]) : routes = {...?routes};

  Iterable<FakeCall> of(String method, String path) =>
      calls.where((c) => c.method == method && c.path.split('?').first == path);

  Future<http.Response?> _answer(
      String method, String path, Object? body, Map<String, String>? h) async {
    final decoded = body is String ? jsonDecode(body) : body;
    calls.add((method: method, path: path, body: decoded, headers: h ?? {}));
    final route = routes['$method ${path.split('?').first}'];
    if (route == null) return null;
    final (status, json) = route(decoded);
    final held = holds['$method ${path.split('?').first}'];
    if (held != null && held.isNotEmpty) await held.removeAt(0).future;
    return http.Response.bytes(utf8.encode(jsonEncode(json)), status,
        headers: {'content-type': 'application/json; charset=utf-8'});
  }

  @override
  Map<String, String> get defaultHeaders => const {};

  @override
  Future<http.Response?> getWithFallback(String endpointPath,
          {Map<String, String>? headers,
          Duration timeout = const Duration(seconds: 4)}) =>
      _answer('GET', endpointPath, null, headers);

  @override
  Future<http.Response?> postWithFallback(String endpointPath,
          {Object? body,
          Map<String, String>? headers,
          bool keepServerError = false,
          Duration timeout = const Duration(seconds: 5)}) =>
      _answer('POST', endpointPath, body, headers);

  @override
  Future<http.Response?> putWithFallback(String endpointPath,
          {Object? body,
          Map<String, String>? headers,
          Duration timeout = const Duration(seconds: 5)}) =>
      _answer('PUT', endpointPath, body, headers);

  @override
  Future<http.Response?> deleteWithFallback(String endpointPath,
          {Map<String, String>? headers,
          Duration timeout = const Duration(seconds: 5)}) =>
      _answer('DELETE', endpointPath, null, headers);
}

Map<String, dynamic> _topic(int id, String name, String bn, int questions) =>
    {'id': id, 'name': name, 'nameBn': bn, 'approvedQuestions': questions};

final Map<String, dynamic> curriculumTree = {
  'tree': [
    {
      'code': 'chemistry',
      'name': 'Chemistry',
      'chapters': [
        {
          'topics': [_topic(21, 'Chemical bonds', 'রাসায়নিক বন্ধন', 35)]
        }
      ],
    },
    {
      'code': 'physics',
      'name': 'Physics',
      'chapters': [
        {
          'topics': [
            _topic(11, 'Vectors', 'ভেক্টর', 40),
            _topic(12, 'Optics', 'আলোকবিজ্ঞান', 25),
            _topic(13, 'Empty topic', '', 0),
          ]
        }
      ],
    },
  ],
};

Map<String, dynamic> today({
  String mode = 'topic',
  int? topicId = 11,
  String reason = 'weak_topic',
  int doneMinutes = 5,
  int dailyMinutes = 20,
}) =>
    {
      'day': '2026-12-21',
      'goal': {
        'dailyMinutes': dailyMinutes,
        'doneMinutes': doneMinutes,
        'met': doneMinutes >= dailyMinutes,
        'reminderAt': '19:30',
        'isSet': true,
      },
      'streak': {'current': 3, 'activeToday': true},
      'review': {'due': 2, 'minutes': 1},
      'nextStep': {
        'mode': mode,
        'topicId': topicId,
        'questions': 10,
        'minutes': 8,
        'reason': reason,
      },
    };

/// Two questions; option 2 is right for both.
Map<String, dynamic> practiceSession(String id) => {
      'sessionId': id,
      'items': [
        for (final n in [1, 2])
          {
            'position': n,
            'questionId': 'q$n',
            'topicId': 11,
            'stem': 'Question stem $n',
            'options': [
              {'pos': 1, 'body': 'wrong $n'},
              {'pos': 2, 'body': 'right $n'},
            ],
          }
      ],
    };

/// A signed-in learner with some history.
FakeV2Api learnerApi() => FakeV2Api({
      'GET /api/v2/me/today': (_) => (200, today()),
      'GET /api/v2/curriculum/tree': (_) => (200, curriculumTree),
      'GET /api/v2/me/practice-map': (_) => (
            200,
            {
              'nodes': [
                {
                  'topicId': 11,
                  'seen': 12,
                  'correct': 9,
                  'mastery': 0.64,
                  'level': 'learning',
                  'openMistakes': 2,
                }
              ]
            }
          ),
      'GET /api/v2/me/review/due': (_) => (200, {'cards': []}),
      'GET /api/v2/me/vault': (_) => (
            200,
            {
              'items': [
                {'question_id': 'q1', 'topic_id': 11}
              ]
            }
          ),
      'GET /api/v2/me/progress': (_) => (
            200,
            {
              'xp': 420,
              'streak': {'current': 3, 'longest': 6},
              'totals': {'answered': 50, 'correct': 40},
              'last7Days': [],
            }
          ),
      'POST /api/v2/practice/sessions': (_) => (201, practiceSession('s1')),
      for (final n in [1, 2])
        'PUT /api/v2/practice/sessions/s1/items/$n': (body) => (
              200,
              {
                'position': n,
                'chosen': body['chosen'],
                'correct': body['chosen'] == 2,
                'correctOption': 2,
                'explanation': 'Because $n',
              }
            ),
      'POST /api/v2/practice/sessions/s1/submit': (body) {
        final answers = (body['answers'] as List).cast<int>();
        return (
          200,
          {
            ...practiceSession('s1'),
            'correct': answers.where((a) => a == 2).length,
            'wrong': answers.where((a) => a == 1).length,
            'skipped': answers.where((a) => a == 0).length,
            'review': [
              for (final (i, a) in answers.indexed)
                {'position': i + 1, 'chosen': a, 'correctOption': 2}
            ],
          }
        );
      },
    });
