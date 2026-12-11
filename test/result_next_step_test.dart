import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/models/question.dart';
import 'package:prep404/features/exam/presentation/widgets/result_next_step_card.dart';

Question q(String id, String topic, {String subject = 'physics'}) => Question(
      id: id,
      subjectId: subject,
      topicId: topic,
      text: 'Q$id',
      options: const [],
      correctOptionId: 'A',
      explanation: '',
    );

void main() {
  test('returns null when nothing was answered wrong', () {
    final qs = [q('1', 't1'), q('2', 't2')];
    expect(pickWeakestTopic(qs, {'1': 'A'}), isNull);
  });

  test('picks topic with most wrong answers', () {
    final qs = [q('1', 't1'), q('2', 't1'), q('3', 't2'), q('4', 't2')];
    final w = pickWeakestTopic(qs, {'1': 'B', '3': 'B', '4': 'C'})!;
    expect(w.topicId, 't2');
    expect(w.wrongQuestionIds, ['3', '4']);
    expect(w.total, 2);
  });

  test('ties break on lower accuracy', () {
    final qs = [q('1', 'big'), q('2', 'big'), q('3', 'big'), q('4', 'small')];
    final w = pickWeakestTopic(qs, {'1': 'B', '4': 'B'})!;
    expect(w.topicId, 'small');
  });

  test('skipped questions do not count as wrong', () {
    final qs = [q('1', 't1'), q('2', 't2')];
    final w = pickWeakestTopic(qs, {'2': 'D'})!;
    expect(w.topicId, 't2');
    expect(w.wrong, 1);
  });
}
