import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/models/question.dart';
import 'package:prep404/features/analytics/data/models/exam_history_item.dart';

Question _q(String id, String subject, String key) => Question.fromJson({
      'id': id,
      'subject': subject,
      'text': 'Question $id',
      'correct_option_id': key,
      'options': [
        {'id': 'a', 'text': 'one'},
        {'id': 'b', 'text': 'two'}
      ],
    });

ExamHistoryItem _exam(List<Question> questions, int correct) => ExamHistoryItem(
      id: 'x',
      title: 'Exam',
      date: '26 Dec',
      score: 1,
      totalMarks: 3,
      totalQuestions: 3,
      correctCount: correct,
      wrongCount: 1,
      negativeMark: 0,
      skippedCount: 1,
      timeTakenSeconds: 60,
      rank: 0,
      totalCandidates: 0,
      isPassed: true,
      questions: questions,
      userAnswers: const {'1': 'a', '2': 'b'},
    );

void main() {
  Map<String, List<int>> count(ExamHistoryItem e) =>
      subjectsOf([e], (s) => s).map((k, v) =>
          MapEntry(k, [v.total, v.correct, v.wrong, v.skipped]));

  test('right, wrong and skipped by subject', () {
    expect(
        count(_exam([
          _q('1', 'physics', 'a'),
          _q('2', 'physics', 'a'),
          _q('3', 'english', 'a')
        ], 1)),
        {
          'physics': [2, 1, 1, 0],
          'english': [1, 0, 0, 1]
        });
  });

  test('an exam saved without its answers says nothing about subjects', () {
    expect(
        count(_exam([
          _q('1', 'physics', ''),
          _q('2', 'physics', ''),
          _q('3', 'english', '')
        ], 1)),
        isEmpty);
  });

  test('a question without a subject belongs to none', () {
    expect(
        count(_exam([
          _q('1', 'General', 'a'),
          _q('2', 'physics', 'a'),
          _q('3', 'physics', 'a')
        ], 1)),
        {
          'physics': [2, 0, 1, 1]
        });
  });
}
