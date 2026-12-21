import '../../core/repositories/learning_insights_repository.dart';
import '../../core/repositories/v2_redesign_repository.dart';

enum PlanStepKind { review, nextStep, weakTopic, newTopic }

/// One thing to do today, in the order it should be done.
class PlanStep {
  final PlanStepKind kind;
  final CurriculumTopic? topic;
  final TopicPractice? practice;
  final int minutes;

  const PlanStep(this.kind, {this.topic, this.practice, required this.minutes});
}

/// Whether [topic] belongs to one of the target exams' sections, such as
/// "General Mathematics & Quantitative".
bool isInExam(CurriculumTopic topic, Iterable<String> examSections) {
  final subject = topic.subjectName.toLowerCase();
  return examSections.any((s) => s.toLowerCase().contains(subject));
}

/// Today's plan: due reviews first (they are timed), then the step the server
/// chose, up to two weak topics and one untouched topic. Subjects in the
/// learner's target exams come before the others. [practice] is null when it
/// could not load; nothing is then guessed about topics.
List<PlanStep> buildAdaptivePlan({
  required TodaySnapshot today,
  required List<CurriculumTopic> topics,
  required Map<int, TopicPractice>? practice,
  Iterable<String> examSections = const [],
}) {
  final next = today.nextStep;
  final topicMinutes =
      next.questions > 0 ? (10 * next.minutes / next.questions).ceil() : 8;
  final sections = examSections.toList();

  int byExam(CurriculumTopic a, CurriculumTopic b) =>
      (isInExam(a, sections) ? 0 : 1) - (isInExam(b, sections) ? 0 : 1);

  final others = topics.where((t) => t.id != next.topicId);
  final weak = [
    if (practice != null)
      for (final t in others)
        if (practice[t.id]?.level == 'weak') (t, practice[t.id]!)
  ]..sort((a, b) {
      final exam = byExam(a.$1, b.$1);
      return exam != 0 ? exam : a.$2.mastery.compareTo(b.$2.mastery);
    });

  // On the first day the check-in decides what comes next.
  final firstDay = next.reason == 'getting_started';
  CurriculumTopic? untouched;
  if (practice != null && !firstDay) {
    for (final t in others) {
      if ((practice[t.id]?.seen ?? 0) > 0) continue;
      if (untouched == null || byExam(t, untouched) < 0) untouched = t;
    }
  }

  return [
    if (today.review.due > 0)
      PlanStep(PlanStepKind.review, minutes: today.review.minutes),
    PlanStep(PlanStepKind.nextStep,
        topic: topics.where((t) => t.id == next.topicId).firstOrNull,
        practice: practice?[next.topicId],
        minutes: next.minutes),
    for (final (t, p) in weak.take(2))
      PlanStep(PlanStepKind.weakTopic,
          topic: t, practice: p, minutes: topicMinutes),
    if (untouched != null)
      PlanStep(PlanStepKind.newTopic, topic: untouched, minutes: topicMinutes),
  ];
}
