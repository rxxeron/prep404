import '../../../../core/models/question.dart';

class ExamHistoryItem {
  final String id;
  final String? examId;
  final String title;
  final String date;
  final double score;
  final double totalMarks;
  final int totalQuestions;
  final int correctCount;
  final int wrongCount;
  final double negativeMark;
  final int skippedCount;
  final int timeTakenSeconds;
  final int rank;
  final int totalCandidates;
  final bool isPassed;
  final List<Question> questions;
  final Map<String, String> userAnswers;
  final String? universityCode;
  final bool? isPractice;
  final DateTime? submittedAt;

  bool get isPracticeMode => isPractice == true;

  const ExamHistoryItem({
    required this.id,
    this.examId,
    required this.title,
    required this.date,
    required this.score,
    required this.totalMarks,
    required this.totalQuestions,
    required this.correctCount,
    required this.wrongCount,
    required this.negativeMark,
    required this.skippedCount,
    required this.timeTakenSeconds,
    required this.rank,
    required this.totalCandidates,
    required this.isPassed,
    required this.questions,
    required this.userAnswers,
    this.universityCode,
    this.isPractice = false,
    this.submittedAt,
  });
}

class SubjectAggregate {
  final String name;
  int total = 0;
  int correct = 0;
  int wrong = 0;
  int skipped = 0;

  SubjectAggregate({required this.name});
}

/// Right, wrong and skipped by subject. Only for exams whose answers are
/// saved here: without the key every answer looked wrong, "0/40 correct" under
/// a result of 29. A question without a subject belongs to none.
Map<String, SubjectAggregate> subjectsOf(
    Iterable<ExamHistoryItem> exams, String Function(String) nameOf) {
  final subjects = <String, SubjectAggregate>{};
  for (final exam in exams) {
    bool right(Question q) =>
        q.effectiveCorrectOptionId.isNotEmpty &&
        exam.userAnswers[q.id] == q.effectiveCorrectOptionId;
    if (exam.questions.where(right).length != exam.correctCount) continue;
    for (final q in exam.questions) {
      if (q.subjectId.isEmpty || q.subjectId == 'General') continue;
      final name = nameOf(q.subjectId);
      final subject =
          subjects.putIfAbsent(name, () => SubjectAggregate(name: name));
      subject.total++;
      if ((exam.userAnswers[q.id] ?? '').isEmpty) {
        subject.skipped++;
      } else if (right(q)) {
        subject.correct++;
      } else {
        subject.wrong++;
      }
    }
  }
  return subjects;
}
