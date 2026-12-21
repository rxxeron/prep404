import 'dart:convert';

import 'package:http/http.dart' as http;

import 'exam_models.dart';
import 'question.dart';

/// Reads the v2 attempt answers (`/api/v2/attempts/:id`,
/// `/api/v2/me/analytics/submissions`) into the app's own models.
///
/// Marking happens after the submission is accepted, and the right answers are
/// held back until the exam window closes, so both can be missing at first.

/// Reads the attempt until it is marked. Null when marking takes longer than
/// [delays] allow, or the server can't be reached.
Future<Map<String, dynamic>?> waitForGradedAttempt(
  Future<http.Response?> Function() read, {
  List<Duration> delays = const [
    Duration(milliseconds: 300),
    Duration(milliseconds: 700),
    Duration(seconds: 1),
    Duration(seconds: 2),
    Duration(seconds: 3),
    Duration(seconds: 4),
  ],
}) async {
  for (final delay in delays) {
    await Future<void>.delayed(delay);
    try {
      final res = await read();
      if (res == null || res.statusCode != 200) continue;
      final data = jsonDecode(res.body);
      if (data is Map<String, dynamic> && isGradedAttempt(data)) return data;
    } catch (_) {
      // Tried again after the next delay.
    }
  }
  return null;
}

bool isGradedAttempt(Map<String, dynamic> data) =>
    data['status'] == 'graded' && data['score'] is num;

ExamSubmissionResult submissionResultFromAttempt(
  Map<String, dynamic> data, {
  required String candidateName,
  required double totalMarks,
  required int timeTakenSeconds,
  bool earlierSubmission = false,
}) {
  final review = reviewQuestions(data);
  int count(String key) => (data[key] as num?)?.toInt() ?? 0;
  return ExamSubmissionResult(
    submissionId: data['attemptId']?.toString(),
    candidateName: candidateName,
    score: (data['score'] as num).toDouble(),
    totalMarks: totalMarks,
    correctCount: count('correct'),
    wrongCount: count('wrong'),
    unansweredCount: count('skipped'),
    timeTakenSeconds: earlierSubmission ? 0 : timeTakenSeconds,
    // 0 = the server gave no rank or candidate count.
    rank: count('rank'),
    totalParticipants: 0,
    shareableResultText: '',
    feedback: [
      for (final q in review)
        QuestionFeedback(
          questionId: q.id,
          selectedOption: q.userAnswer,
          correctOption: q.correctOptionId,
          isCorrect: q.userAnswer == q.correctOptionId,
          explanation: q.explanation,
          hints: const [],
        ),
    ],
    isPractice: data['isRanked'] == false,
    submissionPersisted: true,
    reviewAvailableAt: reviewOpensAt(data),
    earlierAnswers: earlierSubmission
        ? {
            for (final q in review)
              if (q.userAnswer case final answer?) q.id: answer,
          }
        : null,
  );
}

/// When the right answers open; null when they are already in [data].
DateTime? reviewOpensAt(Map<String, dynamic> data) =>
    DateTime.tryParse(data['reviewAvailableAt']?.toString() ?? '');

/// The questions with right answers and explanations; empty until the exam
/// window has closed.
List<Question> reviewQuestions(Map<String, dynamic> data) => [
      for (final row in (data['review'] as List? ?? const []).whereType<Map>())
        Question.fromJson({
          ...Map<String, dynamic>.from(row),
          'id': row['questionId'],
          // 0 = skipped.
          'userAnswer': row['chosen'] == 0 ? null : row['chosen'],
        }),
    ];

/// One row of `/me/analytics/submissions` under the names Exam History reads.
Map<String, dynamic> historyRowFromSubmission(Map<String, dynamic> row) {
  if (row['attemptId'] == null) return row;
  double n(String key) => (row[key] as num?)?.toDouble() ?? 0;
  final questions = n('correct') + n('wrong') + n('skipped');
  final marksPerCorrect = questions == 0 ? 0.0 : n('maxScore') / questions;
  return {
    ...row,
    'id': row['attemptId'],
    'totalMarks': row['maxScore'],
    'correctCount': row['correct'],
    'wrongCount': row['wrong'],
    'skippedCount': row['skipped'],
    'timeTakenSeconds': row['timeTakenSec'],
    'negativeMark': n('correct') * marksPerCorrect - n('score'),
    'submittedAt': row['gradedAt'],
    'universityCode': row['institutionCode'],
    'isPractice': row['ranked'] == false,
    'rank': row['rank'] ?? 0,
    'totalCandidates': row['candidates'] ?? 0,
  };
}
