import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/learning_insights_repository.dart';
import 'package:prep404/core/repositories/v2_redesign_repository.dart';

import '../support/fake_v2_api.dart';

void main() {
  test('curriculum keeps only topics that have questions', () async {
    final topics =
        await LearningInsightsRepository(client: learnerApi()).fetchCurriculum();
    expect(topics!.map((t) => t.id), [21, 11, 12]);
    expect(topics[1].label(bangla: true), 'ভেক্টর');
    expect(topics[1].subjectName, 'Physics');
  });

  test('a failed request is null, not an empty list', () async {
    final repo = LearningInsightsRepository(client: FakeV2Api());
    expect(await repo.fetchCurriculum(), isNull);
    expect(await repo.fetchPracticeMap(), isNull);
  });

  test('practice map mastery is a percentage', () async {
    final p = (await LearningInsightsRepository(client: learnerApi())
            .fetchPracticeMap())!
        .single;
    expect((p.mastery, p.accuracy), (64, 75));
  });

  test('league standing comes from the learner\'s own row', () async {
    final repo = LearningInsightsRepository(
        client: FakeV2Api({
      'GET /api/v2/me/league': (_) => (
            200,
            {
              'league': {
                'standings': [
                  {'user_id': 'a', 'weekly_xp': '90'},
                  {'user_id': 'me', 'weekly_xp': 70},
                  {'user_id': 'b', 'weekly_xp': 10},
                ]
              }
            }
          ),
    }));
    final mine = (await repo.fetchLeague(userId: 'me'))!;
    expect((mine.rank, mine.size, mine.xpToNext), (2, 3, 20));
    expect((await repo.fetchLeague(userId: 'a'))!.xpToNext, isNull);
    expect(await repo.fetchLeague(userId: 'someone-else'), isNull);
  });

  test('an answer that already reached the server returns its stored verdict',
      () async {
    final api = FakeV2Api({
      'PUT /api/v2/practice/sessions/s1/items/1': (_) =>
          (409, {'error': 'already_answered'}),
      'GET /api/v2/practice/sessions/s1': (_) => (
            200,
            {
              'answered': [
                {
                  'position': 1,
                  'chosen': 2,
                  'correct': true,
                  'correctOption': 2,
                }
              ]
            }
          ),
    });
    final v = await LearningInsightsRepository(client: api)
        .answerPractice('s1', 1, 1, 900);
    expect((v!.chosen, v.correct), (2, true));
  });

  test('due cards without question text are a failure, not "all caught up"',
      () async {
    final api = FakeV2Api({
      'GET /api/v2/me/review/due': (_) => (
            200,
            {
              'cards': [
                {'questionId': 'q1'}
              ]
            }
          ),
    });
    expect(await V2RedesignRepository(client: api).fetchDueReviewsResult(),
        isNull);
  });

  test('a withdrawn question leaves the review pile', () async {
    final api = FakeV2Api({
      'GET /api/v2/me/review/due': (_) => (
            200,
            {
              'cards': [
                {'questionId': 'q1'},
                {'questionId': 'q2'}
              ]
            }
          ),
      'GET /api/v2/questions/review-cards': (_) => (
            200,
            {
              'cards': [
                {
                  'questionId': 'q1',
                  'status': 'ok',
                  'stem': 'Stem',
                  'options': [
                    {'pos': 1, 'body': 'Alpha'},
                    {'pos': 2, 'body': 'Beta'}
                  ],
                  'correctOption': 2,
                },
                {'questionId': 'q2', 'status': 'gone'},
              ]
            }
          ),
    });
    final cards =
        await V2RedesignRepository(client: api).fetchDueReviewsResult();
    expect(cards!.single.answerText, contains('Beta'));
    expect(api.of('DELETE', '/api/v2/me/review/q2'), hasLength(1));
  });
}
