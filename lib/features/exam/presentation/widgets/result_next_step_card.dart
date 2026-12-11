import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/models/question.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/prep_motion.dart';
import '../../../ai_mentor/presentation/screens/ai_mentor_chat_screen.dart';
import '../../../analytics/presentation/screens/fsrs_review_session_screen.dart';

/// The topic the student did worst on in one exam.
class WeakTopic {
  final String topicId;
  final String subjectId;
  final int total;
  final List<String> wrongQuestionIds;

  const WeakTopic({
    required this.topicId,
    required this.subjectId,
    required this.total,
    required this.wrongQuestionIds,
  });

  int get wrong => wrongQuestionIds.length;
}

/// Picks the topic with the most wrong answers (ties: lower accuracy, then
/// more questions). Returns null when nothing was answered wrong.
WeakTopic? pickWeakestTopic(
  List<Question> questions,
  Map<String, String> userAnswers,
) {
  final totals = <String, int>{};
  final wrongs = <String, List<String>>{};
  final subjects = <String, String>{};
  for (final q in questions) {
    final key = q.topicId.isEmpty ? 'general' : q.topicId;
    totals[key] = (totals[key] ?? 0) + 1;
    subjects.putIfAbsent(key, () => q.subjectId);
    final ans = userAnswers[q.id];
    if (ans != null &&
        ans.isNotEmpty &&
        q.correctOptionId.isNotEmpty &&
        ans != q.correctOptionId) {
      wrongs.putIfAbsent(key, () => []).add(q.id);
    }
  }
  if (wrongs.isEmpty) return null;

  final keys = wrongs.keys.toList()
    ..sort((a, b) {
      final byWrong = wrongs[b]!.length.compareTo(wrongs[a]!.length);
      if (byWrong != 0) return byWrong;
      final accA = 1 - wrongs[a]!.length / totals[a]!;
      final accB = 1 - wrongs[b]!.length / totals[b]!;
      final byAcc = accA.compareTo(accB);
      if (byAcc != 0) return byAcc;
      return totals[b]!.compareTo(totals[a]!);
    });
  final k = keys.first;
  return WeakTopic(
    topicId: k,
    subjectId: subjects[k] ?? '',
    total: totals[k]!,
    wrongQuestionIds: List.unmodifiable(wrongs[k]!),
  );
}

/// Result-screen block that turns the weakest topic into one clear next step:
/// drill those exact mistakes now, or ask the AI mentor about them.
class ResultNextStepCard extends StatelessWidget {
  final WeakTopic topic;
  final String subjectLabel;
  final String examTitle;
  final String examSlug;

  const ResultNextStepCard({
    super.key,
    required this.topic,
    required this.subjectLabel,
    required this.examTitle,
    required this.examSlug,
  });

  void _drill(BuildContext context) {
    HapticFeedback.lightImpact();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            FsrsReviewSessionScreen(questionIds: topic.wrongQuestionIds),
      ),
    );
  }

  void _askMentor(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AiMentorChatScreen(
          contextType: 'question_help',
          contextRefId: examSlug,
          contextPayload: {
            'examTitle': examTitle,
            'subject': subjectLabel,
            'topicId': topic.topicId,
            'questionIds': topic.wrongQuestionIds,
          },
          initialPrompt:
              'I got ${topic.wrong} of ${topic.total} $subjectLabel questions wrong in "$examTitle". Explain the concepts I am missing and give me a quick drill.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final w = topic.wrong;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: PrepMotion.of(context, PrepMotion.slow),
      curve: PrepMotion.enter,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 16 * (1 - t)), child: child),
      ),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFFF7A36), width: 1.5),
          boxShadow: colors.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'YOUR NEXT STEP',
              style: TextStyle(
                color: Color(0xFFFF7A36),
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.9,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Fix $subjectLabel — you missed $w of ${topic.total}',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Drill ${w == 1 ? 'this mistake' : 'these $w mistakes'} now while they are fresh.',
              style: TextStyle(fontSize: 13, color: colors.textSecondary),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _drill(context),
                    icon: const Icon(Icons.bolt_rounded, size: 18),
                    label: const Text('Drill now'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF7A36),
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _askMentor(context),
                    icon: const Icon(Icons.chat_bubble_outline_rounded,
                        size: 18),
                    label: const Text('Ask Bhaiya'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF542747),
                      minimumSize: const Size.fromHeight(46),
                      side: BorderSide(color: colors.border, width: 1.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
