import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/models/mistake_vault.dart';

void main() {
  test('the summary carries counts and topic names, without solved topics', () {
    final s = vaultSummaryFromV2({
      'totals': {'open': 5, 'resolved': 3},
      'topics': [
        {'topic_id': 42, 'open': 4, 'wrong': 3, 'skipped': 1, 'resolved': 0},
        {'topic_id': 77, 'open': 1, 'wrong': 0, 'skipped': 1, 'resolved': 2},
        {'topic_id': 9, 'open': 0, 'wrong': 0, 'skipped': 0, 'resolved': 1},
      ],
    }, [
      {
        'name': 'English',
        'chapters': [
          {
            'topics': [
              {'id': 42, 'name': 'Analogy'},
            ],
          },
        ],
      },
    ]);
    expect((s['totalMistakes'], s['totalSkipped']), (3, 2));
    final topics = s['weakTopics'] as List;
    expect(topics, hasLength(2));
    expect(topics.first, {
      'topicId': 42,
      'topicName': 'Analogy',
      'subjectName': 'English',
      'wrongCount': 3,
      'skippedCount': 1,
    });
    expect(topics.last['topicName'], 'Topic');
  });

  test('cards become questions; ones in a running exam are counted as locked',
      () {
    final v = VaultQuestions.fromCards([
      {
        'questionId': 'q1',
        'status': 'ok',
        'version': 1,
        'topicId': 42,
        'stem': 'stem',
        'options': [
          {'pos': 1, 'body': 'a'},
          {'pos': 2, 'body': 'b'},
        ],
        'correctOption': 2,
        'explanation': 'why',
      },
      {'questionId': 'q2', 'status': 'reserved'},
      {'questionId': 'q3', 'status': 'gone'},
    ]);
    expect(v.locked, 1);
    expect(v.questions.single.id, 'q1');
    expect(v.questions.single.effectiveCorrectOptionId, '2');
    expect(v.questions.single.explanation, 'why');
  });
}
