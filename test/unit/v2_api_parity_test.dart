import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prep404/core/config/app_config.dart';
import 'package:prep404/core/network/resilient_api_client.dart';
import 'package:prep404/core/repositories/printable_omr_repository.dart';
import 'package:prep404/core/repositories/v2_redesign_repository.dart';
import 'package:prep404/core/services/api_client.dart';
import 'package:prep404/features/battle/presentation/controllers/battle_controller.dart';

class _FakeResilientClient implements ResilientApiClient {
  final Future<http.Response?> Function(String method, String path, Object? body)
      handler;

  _FakeResilientClient(this.handler);

  @override
  Map<String, String> get defaultHeaders => {
        'X-Prep404-App-Client': AppConfig.appClientHeader,
        'Accept': 'application/json',
      };

  @override
  Future<http.Response?> getWithFallback(
    String endpointPath, {
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 4),
  }) =>
      handler('GET', endpointPath, null);

  @override
  Future<http.Response?> postWithFallback(
    String endpointPath, {
    Object? body,
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 5),
    bool keepServerError = false,
  }) =>
      handler('POST', endpointPath, body);

  @override
  Future<http.Response?> putWithFallback(
    String endpointPath, {
    Object? body,
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 5),
  }) =>
      handler('PUT', endpointPath, body);

  @override
  Future<http.Response?> deleteWithFallback(
    String endpointPath, {
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 5),
  }) =>
      handler('DELETE', endpointPath, null);
}

void main() {
  test('AppConfig.appClientHeader identifies non-web as mobile app', () {
    expect(AppConfig.appClientHeader, 'prep404-mobile-app');
  });

  test('ApiClient routes consent, deletion, app-open, reports, and practice to v2',
      () async {
    final calls = <(String, String, dynamic)>[];
    final mockHttp = MockClient((req) async {
      final decoded = req.body.isNotEmpty ? jsonDecode(req.body) : null;
      calls.add((req.method, req.url.path, decoded));
      if (req.url.path.endsWith('/me/analytics-consent') && req.method == 'GET') {
        return http.Response(jsonEncode({'enabled': true}), 200);
      }
      if (req.url.path.endsWith('/me/question-reports') && req.method == 'GET') {
        return http.Response(
          jsonEncode({
            'items': [
              {'id': 'r1', 'reason': 'wrong_key'}
            ]
          }),
          200,
        );
      }
      if (req.url.path.endsWith('/practice/sessions') && req.method == 'POST') {
        return http.Response(jsonEncode({'id': 'sess-1'}), 201);
      }
      if (req.url.path.endsWith('/practice/sessions/sess-1/items/1') &&
          req.method == 'PUT') {
        return http.Response(
          jsonEncode({
            'position': 1,
            'correct': true,
            'correctOption': 2,
            'explanation': 'Because F = ma',
          }),
          200,
        );
      }
      return http.Response(jsonEncode({'ok': true}), 200);
    });

    final api = ApiClient(
      baseUrl: 'https://api.prep404.app/api/v2',
      httpClient: mockHttp,
    );

    expect(await api.fetchAnalyticsConsent(), isTrue);
    await api.updateAnalyticsConsent(false);
    await api.recordAppOpen();
    final reports = await api.fetchLearnerQuestionReports();
    expect(reports.single['id'], 'r1');
    final reported = await api.submitLearnerQuestionReport(
      questionId: '11111111-1111-1111-1111-111111111111',
      category: 'incorrect_answer',
      description: 'Option B is correct',
    );
    expect(reported, isTrue);

    final graded = await api.submitPracticeAttempt(
      questionId: '11111111-1111-1111-1111-111111111111',
      selectedOptionId: 'B',
      selectedOptionPosition: 2,
      attemptId: 'attempt-1234',
    );
    expect(graded['isCorrect'], isTrue);
    expect(graded['correctOptionId'], 'B');

    await api.reportTutorResponse(
      category: 'wrong',
      responseText: 'Incorrect formula',
      questionId: '11111111-1111-1111-1111-111111111111',
      messageId: 42,
    );

    await api.deleteAccount(reason: 'done');

    final paths = calls.map((c) => '${c.$1} ${c.$2}').toList();
    expect(paths, contains('GET /api/v2/me/analytics-consent'));
    expect(paths, contains('PUT /api/v2/me/analytics-consent'));
    expect(paths, contains('POST /api/v2/me/events/app-open'));
    expect(paths, contains('GET /api/v2/me/question-reports'));
    expect(paths, contains('POST /api/v2/question-reports'));
    expect(paths, contains('POST /api/v2/practice/sessions'));
    expect(paths, contains('PUT /api/v2/practice/sessions/sess-1/items/1'));
    expect(paths, contains('POST /api/v2/practice/sessions/sess-1/submit'));
    expect(paths, contains('POST /api/v2/ai/messages/42/report'));
    expect(paths, contains('DELETE /api/v2/me'));

    final reportCall =
        calls.firstWhere((c) => c.$2 == '/api/v2/question-reports');
    expect((reportCall.$3 as Map)['reason'], 'wrong_key');
    expect((reportCall.$3 as Map)['note'], 'Option B is correct');
  });

  test('V2RedesignRepository parses nodes, league standings, hydrated review cards, and manual checkout phone',
      () async {
    Map<String, dynamic>? checkoutBody;
    Map<String, dynamic>? submitBody;

    final fakeClient = _FakeResilientClient((method, path, body) async {
      if (path == '/api/v2/me/practice-map') {
        return http.Response(
          jsonEncode({
            'nodes': [
              {'topicId': 7, 'seen': 12, 'correct': 9, 'mastery': 0.75, 'openMistakes': 2}
            ]
          }),
          200,
        );
      }
      if (path == '/api/v2/me/league') {
        return http.Response(
          jsonEncode({
            'league': {
              'id': 'lg-1',
              'tier': 'bronze',
              'standings': [
                {'user_id': 'u-1', 'weekly_xp': 450}
              ]
            }
          }),
          200,
        );
      }
      if (path.startsWith('/api/v2/me/review/due')) {
        return http.Response(
          jsonEncode({
            'cards': [
              {
                'questionId': 'q-uuid-1',
                'nextInDays': {'forgot': 0, 'hard': 1, 'good': 4, 'easy': 9}
              }
            ]
          }),
          200,
        );
      }
      if (path.startsWith('/api/v2/questions/review-cards')) {
        return http.Response(
          jsonEncode({
            'cards': [
              {
                'questionId': 'q-uuid-1',
                'status': 'ok',
                'stem': 'What is 2 + 2?',
                'options': [
                  {'pos': 1, 'body': '3'},
                  {'pos': 2, 'body': '4'},
                ],
                'correctOption': 2,
                'explanation': 'Simple addition.',
              }
            ]
          }),
          200,
        );
      }
      if (path == '/api/v2/billing/checkout') {
        checkoutBody = jsonDecode(body as String) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'paymentId': 'pay-1',
            'amountPaisa': 49900,
            'status': 'pending',
          }),
          201,
        );
      }
      if (path == '/api/v2/attempts/att-1/submit') {
        submitBody = jsonDecode(body as String) as Map<String, dynamic>;
        return http.Response(jsonEncode({'rank': 5}), 200);
      }
      return http.Response('{}', 404);
    });

    final repo = V2RedesignRepository(client: fakeClient);

    final topics = await repo.fetchPracticeTopicsRaw();
    expect(topics.length, 1);
    expect(topics.first['topicId'], 7);

    final league = await repo.fetchWeeklyLeagueRaw();
    expect(league.length, 1);
    expect(league.first['weekly_xp'], 450);

    final cards = await repo.fetchDueReviewsResult();
    expect(cards, isNotNull);
    expect(cards!.single.stem, 'What is 2 + 2?');
    expect(cards.single.answerText, '4');
    expect(cards.single.explanation, 'Simple addition.');

    await repo.startCheckout(
      planCode: 'pro_season',
      provider: 'manual',
      wallet: 'bkash',
      phone: '01711223344',
    );
    expect(checkoutBody?['phone'], '01711223344');
    expect(checkoutBody?['wallet'], 'bkash');

    final rank = await repo.submitLiveExamAttempt(
      slug: 'att-1',
      answers: {'0': 1, '1': 3},
    );
    expect(rank, 5);
    expect(submitBody?['answers'], [1, 3]);
    expect(submitBody?['answerMs'], [0, 0]);
  });

  test('PrintableOmrPack and DuelUniversity parse live v2 backend payloads', () {
    final omr = PrintableOmrPack.fromApiResponse({
      'code': 'P404-AB12CD',
      'examId': 'exam-uuid-1',
      'title': 'NSU SEPS Model Test',
      'setLabel': 'SET-A',
      'durationSec': 3600,
      'negativeMark': 0.25,
      'total': 50,
      'questions': const [],
      'attempts': const [
        {'id': 'a1', 'score': 42.5}
      ],
    });
    expect(omr.shortCode, 'P404-AB12CD');
    expect(omr.durationMinutes, 60);
    expect(omr.totalQuestions, 50);
    expect(omr.previousAttempts.length, 1);

    final uni = DuelUniversity.fromJson({
      'institutionCode': 'BRACU',
      'formats': [
        {
          'code': 'bracu-cse-eng',
          'name': 'BRACU Engineering & Computing',
          'unitCode': 'SDS',
          'sections': [
            {'count': 20, 'subjectCode': 'english'},
            {'count': 15, 'subjectCode': 'physics'},
          ],
        }
      ],
    });
    expect(uni.code, 'BRACU');
    expect(uni.programs.single.slug, 'bracu-cse-eng');
    expect(uni.programs.single.sections, ['english', 'physics']);
  });
}
