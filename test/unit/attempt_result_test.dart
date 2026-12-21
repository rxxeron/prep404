import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:prep404/core/models/attempt_result.dart';
import 'package:prep404/core/models/exam_models.dart';
import 'package:prep404/core/repositories/exam_repository.dart';

// The answers of the assessment service (services/assessment/src/app.ts).
const _grading = {
  'attemptId': 'a1',
  'examId': 'e1',
  'title': 'Daily Sprint',
  'status': 'submitted',
  'isRanked': true,
};
final _graded = {
  ..._grading,
  'status': 'graded',
  'score': 2,
  'correct': 2,
  'wrong': 1,
  'skipped': 37,
  'rank': 2,
  'gradedAt': '2026-12-21T09:00:00.000Z',
  'reviewAvailableAt': '2026-12-21T16:00:00.000Z',
};
final _closed = {
  ..._graded,
  'reviewAvailableAt': null,
  'review': [
    {
      'position': 1,
      'questionId': 'q1',
      'version': 1,
      'stem': 'paint is to brush as',
      'options': [
        {'pos': 1, 'body': 'ink : paper'},
        {'pos': 2, 'body': 'cement : trowel'},
      ],
      'chosen': 1,
      'correctOption': 2,
      'explanation': 'Material and its tool.',
    },
    {
      'position': 2,
      'questionId': 'q2',
      'version': 1,
      'stem': 'skipped one',
      'options': [
        {'pos': 1, 'body': 'a'},
        {'pos': 2, 'body': 'b'},
      ],
      'chosen': 0,
      'correctOption': 1,
      'explanation': null,
    },
  ],
};

http.Response _ok(Object body) => http.Response(jsonEncode(body), 200);

void main() {
  const quick = [Duration.zero, Duration.zero, Duration.zero];

  test('waits until the attempt is marked, through a failed request', () async {
    final replies = [_ok(_grading), null, _ok(_graded)];
    var i = 0;
    final data =
        await waitForGradedAttempt(() async => replies[i++], delays: quick);
    expect(data?['score'], 2);
    expect(i, 3);
  });

  test('marking that never finishes gives no result, not a zero', () async {
    expect(
        await waitForGradedAttempt(() async => _ok(_grading), delays: quick),
        isNull);
  });

  test('the score, counts and rank are the server\'s', () {
    final r = submissionResultFromAttempt(_graded,
        candidateName: 'A', totalMarks: 40, timeTakenSeconds: 65);
    expect(r.submissionId, 'a1');
    expect((r.score, r.totalMarks), (2.0, 40.0));
    expect((r.correctCount, r.wrongCount, r.unansweredCount), (2, 1, 37));
    expect((r.rank, r.timeTakenSeconds), (2, 65));
    expect(r.feedback, isEmpty);
    expect(r.reviewAvailableAt, DateTime.utc(2026, 12, 21, 16));
  });

  test('no rank from the server is not shown as rank 1', () {
    final r = submissionResultFromAttempt({..._graded, 'rank': null},
        candidateName: 'A', totalMarks: 40, timeTakenSeconds: 65);
    expect(r.rank, 0);
  });

  test('a closed exam brings the right answers and explanations', () {
    final qs = reviewQuestions(_closed);
    expect(qs.first.id, 'q1');
    expect(qs.first.userAnswer, '1');
    expect(qs.first.effectiveCorrectOptionId, '2');
    expect(qs.first.explanation, 'Material and its tool.');
    expect(qs.last.userAnswer, isNull);

    final r = submissionResultFromAttempt(_closed,
        candidateName: 'A', totalMarks: 40, timeTakenSeconds: 65);
    expect(r.feedback.first.correctOption, '2');
    expect(r.feedback.first.isCorrect, isFalse);
    expect(r.reviewAvailableAt, isNull);
  });

  test('a history row keeps the attempt, its marks and its counts', () {
    final row = historyRowFromSubmission({
      'attemptId': 'a1',
      'examId': 'e1',
      'title': 'Daily Sprint',
      'institutionCode': 'BRAC',
      'ranked': true,
      'score': 1.5,
      'maxScore': 40,
      'correct': 2,
      'wrong': 2,
      'skipped': 36,
      'rank': null,
      'candidates': 9,
      'timeTakenSec': 65,
      'gradedAt': '2026-12-21T09:00:00.000Z',
    });
    expect(row['id'], 'a1');
    expect((row['totalMarks'], row['negativeMark']), (40, 0.5));
    expect((row['correctCount'], row['wrongCount'], row['skippedCount']),
        (2, 2, 36));
    expect((row['timeTakenSeconds'], row['rank'], row['totalCandidates']),
        (65, 0, 9));
    expect(row['isPractice'], isFalse);
  });

  test('the learner is found on the ranking by user id', () {
    final entries = [
      {'rank': 1, 'userId': 'u1'},
      {'rank': 2, 'userId': 'u2'},
    ];
    expect(ExamRepository.ownEntry(entries, 'u2')?['rank'], 2);
    expect(ExamRepository.ownEntry(entries, null), isNull);
  });

  test('a result without a rank does not claim first place', () {
    final r = ExamSubmissionResult.fromJson({'score': 3, 'totalMarks': 10});
    expect(r.rank, 0);
    expect(r.totalParticipants, 0);
  });
}
