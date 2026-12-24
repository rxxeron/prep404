import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/question.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/prep404_primitives.dart';
import '../../../../core/widgets/prep_bounce_tap.dart';
import '../../providers/exam_answers_provider.dart';
import 'katex_question_view.dart';

/// Authentic Software OMR Bubble Sheet Simulator for Private University Exams
class SoftwareOmrSheetView extends StatelessWidget {
  final String title;
  final String candidateName;
  final String candidateCollege;
  final List<Question> questions;
  final Map<String, String> userAnswers;
  final String? answerStateKey;
  final ValueChanged<String>? onQuestionRead;
  final ValueChanged<String>? onFingerThinkStart;
  final void Function(String questionId, String optionId) onOptionSelected;
  final VoidCallback onSubmit;
  final void Function(int questionIndex)? onQuestionTap;

  const SoftwareOmrSheetView({
    super.key,
    required this.title,
    this.candidateName = 'Private Uni Candidate',
    this.candidateCollege = 'Notre Dame College',
    required this.questions,
    required this.userAnswers,
    this.answerStateKey,
    this.onQuestionRead,
    this.onFingerThinkStart,
    required this.onOptionSelected,
    required this.onSubmit,
    this.onQuestionTap,
  });

  void _previewQuestion(BuildContext context, Question q, int number) {
    final colors = context.colors;
    showPrep404BottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Question #$number Preview',
                    style: TextStyle(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 16),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: colors.textSecondary),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              KaTeXQuestionView(
                question: q,
                questionNumber: number,
                isOmrMode: true,
                selectedOptionId: userAnswers[q.id],
                onOptionSelected: (optId) {
                  onOptionSelected(q.id, optId);
                  Navigator.pop(ctx);
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final answeredCount = userAnswers.length;
    final totalCount = questions.length;

    return Column(
      children: [
        // OMR Paper Header Card
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(16),
            border:
                Border.all(color: colors.accentAmber.withValues(alpha: 0.35)),
            boxShadow: colors.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colors.accentAmber.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.radio_button_checked,
                        color: colors.accentAmber, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PREP404 • OMR ANSWER SHEET',
                          style: TextStyle(
                            color: colors.accentAmber,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.1,
                          ),
                        ),
                        Text(
                          title,
                          style: TextStyle(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 14.5),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: colors.border),
                    ),
                    child: Text(
                      'SET-A',
                      style: TextStyle(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Divider(color: colors.border, height: 1),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Candidate: $candidateName',
                      style:
                          TextStyle(color: colors.textSecondary, fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Consumer(builder: (context, ref, _) {
                    final currentAnsweredCount = answerStateKey == null
                        ? answeredCount
                        : ref.watch(examAnswersProvider(answerStateKey!).select(
                            (answers) => answers.length,
                          ));
                    final currentBlankCount = totalCount - currentAnsweredCount;
                    return Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: colors.accentEmerald.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Darkened: $currentAnsweredCount',
                            style: TextStyle(
                                color: colors.accentEmerald,
                                fontWeight: FontWeight.bold,
                                fontSize: 12),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: colors.dangerRed.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Blank: $currentBlankCount',
                            style: TextStyle(
                                color: colors.dangerRed,
                                fontWeight: FontWeight.bold,
                                fontSize: 12),
                          ),
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ],
          ),
        ),

        // Quick Instructions Pill
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 14),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: colors.surfaceElevated,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Icon(Icons.touch_app_outlined,
                  size: 14, color: colors.accentAmber),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Tap a circle once to lock your answer. Tap the question number to preview it.',
                  style: TextStyle(color: colors.textSecondary, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // Main OMR Grid
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            itemCount: questions.length,
            itemBuilder: (context, index) {
              final q = questions[index];
              final qNum = index + 1;
              onQuestionRead?.call(q.id);
              return Consumer(builder: (context, ref, _) {
                final selectedOpt = answerStateKey == null
                    ? userAnswers[q.id]
                    : ref.watch(examAnswersProvider(answerStateKey!).select(
                        (answers) => answers[q.id],
                      ));

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: selectedOpt != null
                        ? (context.isDark
                            ? const Color(0xFF1E293B)
                            : const Color(0xFFFEF3C7).withValues(alpha: 0.5))
                        : colors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selectedOpt != null
                          ? colors.accentAmber.withValues(alpha: 0.6)
                          : colors.border,
                      width: selectedOpt != null ? 1.5 : 1.0,
                    ),
                    boxShadow: colors.cardShadow,
                  ),
                  child: Row(
                    children: [
                      // Question Number Button (Tapping opens question preview with bounce feedback)
                      PrepBounceTap(
                        scaleFactor: 0.94,
                        onTap: () {
                          if (onQuestionTap != null) {
                            onQuestionTap!(index);
                          } else {
                            _previewQuestion(context, q, qNum);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 5),
                          decoration: BoxDecoration(
                            color: colors.surfaceElevated,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: selectedOpt != null
                                  ? colors.accentAmber
                                  : colors.border,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                qNum < 10 ? '0$qNum' : '$qNum',
                                style: TextStyle(
                                  color: selectedOpt != null
                                      ? colors.accentAmber
                                      : colors.textPrimary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13.5,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(Icons.remove_red_eye_outlined,
                                  size: 12, color: colors.textSecondary),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),

                      // One bubble per option. The letter is only the label:
                      // the answer is the option's own id, which the server
                      // numbers from 1.
                      Expanded(
                        child: Wrap(
                          alignment: WrapAlignment.spaceAround,
                          runSpacing: 8,
                          children: q.options.indexed.map((entry) {
                            final (position, option) = entry;
                            final letter = String.fromCharCode(65 + position);
                            final isSelected = selectedOpt == option.id;
                            return Listener(
                              onPointerDown: selectedOpt == null
                                  ? (_) => onFingerThinkStart?.call(q.id)
                                  : null,
                              child: PrepBounceTap(
                                scaleFactor: 0.96,
                                enableHaptic: false,
                                onTap: selectedOpt == null
                                    ? () {
                                        HapticFeedback.selectionClick();
                                        onOptionSelected(q.id, option.id);
                                      }
                                    : null,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 140),
                                  curve: Curves.easeOutCubic,
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isSelected
                                        ? (context.isDark
                                            ? const Color(0xFF0F172A)
                                            : const Color(0xFF1E293B))
                                        : colors.surfaceElevated,
                                    border: Border.all(
                                      color: isSelected
                                          ? colors.accentAmber
                                          : colors.border,
                                      width: isSelected ? 2.5 : 1.5,
                                    ),
                                    boxShadow: isSelected
                                        ? [
                                            BoxShadow(
                                              color: colors.accentAmber
                                                  .withValues(alpha: 0.45),
                                              blurRadius: 8,
                                              spreadRadius: 1,
                                            ),
                                          ]
                                        : null,
                                  ),
                                  alignment: Alignment.center,
                                  child: isSelected
                                      ? Container(
                                          width: 24,
                                          height: 24,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: RadialGradient(
                                              colors: [
                                                colors.accentAmber,
                                                const Color(0xFFD97706),
                                              ],
                                            ),
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            letter,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w900,
                                              fontSize: 13,
                                            ),
                                          ),
                                        )
                                      : Text(
                                          letter,
                                          style: TextStyle(
                                            color: colors.textSecondary,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                );
              });
            },
          ),
        ),

        // Bottom Submission Bar
        Consumer(builder: (context, ref, _) {
          final currentAnsweredCount = answerStateKey == null
              ? answeredCount
              : ref.watch(examAnswersProvider(answerStateKey!).select(
                  (answers) => answers.length,
                ));
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border(top: BorderSide(color: colors.border)),
              boxShadow: colors.cardShadow,
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$currentAnsweredCount of $totalCount Bubbles Filled',
                          style: TextStyle(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5),
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: totalCount == 0
                                ? 0
                                : (currentAnsweredCount / totalCount),
                            backgroundColor: colors.surfaceElevated,
                            valueColor: AlwaysStoppedAnimation<Color>(
                                colors.accentAmber),
                            minHeight: 5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton.icon(
                    onPressed: onSubmit,
                    icon: const Icon(Icons.check_circle_outline, size: 18),
                    label: const Text('Submit OMR'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colors.accentEmerald,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      elevation: 2,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
