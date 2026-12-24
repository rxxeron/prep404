import 'locked_questions.dart';
import 'question.dart';

/// `/api/v2/me/vault/summary` under the names the vault screens read. The
/// server sends topic ids only; [tree] is `/api/v2/curriculum/tree`.
Map<String, dynamic> vaultSummaryFromV2(
    Map<String, dynamic> summary, List<dynamic> tree) {
  final names = <int, ({String topic, String subject})>{};
  for (final s in tree.whereType<Map>()) {
    for (final c in ((s['chapters'] as List?) ?? const []).whereType<Map>()) {
      for (final t in ((c['topics'] as List?) ?? const []).whereType<Map>()) {
        names[(t['id'] as num).toInt()] =
            (topic: '${t['name']}', subject: '${s['name']}');
      }
    }
  }
  int n(Map t, String key) => (t[key] as num?)?.toInt() ?? 0;
  final open = ((summary['topics'] as List?) ?? const [])
      .whereType<Map>()
      .where((t) => n(t, 'open') > 0)
      .toList();
  return {
    'success': true,
    'locked': LockedQuestions.fromJson(summary['locked']),
    'totalMistakes': open.fold<int>(0, (sum, t) => sum + n(t, 'wrong')),
    'totalSkipped': open.fold<int>(0, (sum, t) => sum + n(t, 'skipped')),
    'weakTopics': [
      for (final t in open)
        {
          'topicId': t['topic_id'],
          'topicName': names[t['topic_id']]?.topic ?? 'Topic',
          'subjectName': names[t['topic_id']]?.subject ?? '',
          'wrongCount': n(t, 'wrong'),
          'skippedCount': n(t, 'skipped'),
        },
    ],
  };
}

/// The vault's questions of one kind.
class VaultQuestions {
  final List<Question> questions;

  /// Still in a running exam, so the server holds them back for now.
  final int locked;

  const VaultQuestions(this.questions, {this.locked = 0});

  factory VaultQuestions.fromCards(List<dynamic> cards) => VaultQuestions(
        [
          for (final c in cards.whereType<Map>())
            if (c['status'] == 'ok')
              Question.fromJson(
                  {...Map<String, dynamic>.from(c), 'id': c['questionId']}),
        ],
        locked: cards
            .whereType<Map>()
            .where((c) => c['status'] == 'reserved')
            .length,
      );
}
