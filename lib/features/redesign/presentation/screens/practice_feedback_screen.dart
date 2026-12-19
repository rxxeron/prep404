import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/animations/prep_rive.dart';
import '../../../../core/services/analytics_service.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/redesign_components.dart';

class PracticeFeedbackItem {
  final String id;
  final String stem;
  final List<String> options;
  final int correctIndex;
  final String explanation;
  final String topicTag;

  const PracticeFeedbackItem({
    required this.id,
    required this.stem,
    required this.options,
    required this.correctIndex,
    required this.explanation,
    required this.topicTag,
  });
}

/// R04 / L02–L04 Practice · instant idempotent answer feedback + R05 Session result.
class PracticeFeedbackScreen extends StatefulWidget {
  final String title;
  final List<PracticeFeedbackItem> items;
  final VoidCallback? onFixMistakes;
  final VoidCallback? onBackToToday;

  const PracticeFeedbackScreen({
    super.key,
    this.title = 'Physics · Vectors',
    required this.items,
    this.onFixMistakes,
    this.onBackToToday,
  });

  @override
  State<PracticeFeedbackScreen> createState() => _PracticeFeedbackScreenState();
}

class _PracticeFeedbackScreenState extends State<PracticeFeedbackScreen> {
  static const _letters = ['A', 'B', 'C', 'D', 'E', 'F'];
  int _index = 0;
  int? _selectedOption;
  bool _checked = false;
  int _correctCount = 0;
  final List<String> _missedTopics = [];
  final Stopwatch _stopwatch = Stopwatch();

  @override
  void initState() {
    super.initState();
    _stopwatch.start();
    AnalyticsService().screen('practice_feedback');
    if (widget.items.isNotEmpty) {
      AnalyticsService().trackQuestionViewed(
        questionId: widget.items[0].id,
        mode: 'practice',
      );
    }
  }

  @override
  void dispose() {
    _stopwatch.stop();
    super.dispose();
  }

  void _checkAnswer() {
    if (_selectedOption == null || _checked) return;
    final item = widget.items[_index];
    final isRight = _selectedOption == item.correctIndex;
    AnalyticsService().trackQuestionAnswered(
      questionId: item.id,
      isCorrect: isRight,
      mode: 'practice',
    );
    setState(() {
      _checked = true;
      if (isRight) {
        _correctCount++;
      } else {
        _missedTopics.add(item.topicTag);
      }
    });
  }

  void _nextQuestion() {
    if (_index + 1 >= widget.items.length) {
      _stopwatch.stop();
      AnalyticsService().track('practice_completed', {
        'total_questions': widget.items.length,
        'correct_count': _correctCount,
        'duration_ms': _stopwatch.elapsedMilliseconds,
      });
      setState(() => _index = widget.items.length);
    } else {
      final nextIdx = _index + 1;
      AnalyticsService().trackQuestionViewed(
        questionId: widget.items[nextIdx].id,
        mode: 'practice',
      );
      setState(() {
        _index = nextIdx;
        _selectedOption = null;
        _checked = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);

    if (_index >= widget.items.length) {
      return SessionResultScreen(
        totalQuestions: widget.items.length,
        correctCount: _correctCount,
        elapsed: _stopwatch.elapsed,
        missedTopics: _missedTopics,
        onFixMistakes: widget.onFixMistakes,
        onBackToToday: widget.onBackToToday ?? () => Navigator.of(context).maybePop(),
      );
    }

    final item = widget.items[_index];
    final progress = (_index + 1) / widget.items.length;
    final isCorrect = _checked && _selectedOption == item.correctIndex;

    return Scaffold(
      backgroundColor: c.bgPage,
      appBar: RedesignAppBar(
        title: '${widget.title} · ${_index + 1} of ${widget.items.length}',
        onClose: () => Navigator.of(context).maybePop(),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: RedesignSpacing.s20),
            child: RedesignProgressBar(
              value: progress,
              tone: RedesignProgressTone.brand,
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(RedesignSpacing.s20),
              children: [
                Text(
                  item.stem,
                  style: RedesignTypography.banglaTitle(c.textPrimary),
                ),
                const SizedBox(height: RedesignSpacing.s20),
                ...List.generate(item.options.length, (i) {
                  RedesignOptionState state;
                  if (!_checked) {
                    state = _selectedOption == i
                        ? RedesignOptionState.selected
                        : RedesignOptionState.normal;
                  } else if (i == item.correctIndex) {
                    state = RedesignOptionState.correct;
                  } else if (i == _selectedOption) {
                    state = RedesignOptionState.wrong;
                  } else {
                    state = RedesignOptionState.disabled;
                  }

                  return Padding(
                    padding: const EdgeInsets.only(bottom: RedesignSpacing.s12),
                    child: RedesignOptionTile(
                      letter: _letters[i % _letters.length],
                      option: item.options[i],
                      state: state,
                      onTap: _checked
                          ? null
                          : () {
                              AnalyticsService().trackQuestionOptionSelected(
                                questionId: item.id,
                                optionIndex: i,
                                mode: 'practice',
                              );
                              setState(() => _selectedOption = i);
                            },
                    ),
                  );
                }),
                if (_checked) ...[
                  const SizedBox(height: RedesignSpacing.s8),
                  Container(
                    padding: const EdgeInsets.all(RedesignSpacing.s16),
                    decoration: BoxDecoration(
                      color: isCorrect ? c.successContainer : c.errorContainer,
                      borderRadius: BorderRadius.circular(RedesignRadii.md),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isCorrect
                              ? 'Right. ${item.explanation}'
                              : 'Not quite. ${item.explanation}',
                          style: RedesignTypography.bodyRegular(
                            isCorrect ? c.successText : c.errorText,
                          ).copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: RedesignSpacing.s4),
                        Text(
                          isCorrect
                              ? 'Next time this comes back in 3 days, so it sticks.'
                              : 'Added to your Review list so you remember it tomorrow.',
                          style: RedesignTypography.bodyCaption(
                            isCorrect ? c.successText : c.errorText,
                          ),
                        ),
                      ],
                    ),
                  ).animate().fadeIn(duration: 180.ms).slideY(begin: 0.04, end: 0),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(RedesignSpacing.s20),
              child: RedesignButton(
                label: _checked
                    ? (_index + 1 >= widget.items.length
                        ? 'See session result'
                        : 'Next question')
                    : 'Check answer',
                onPressed: _checked
                    ? _nextQuestion
                    : (_selectedOption != null ? _checkAnswer : null),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// R05 Session result · next step first (Figma 61:333).
class SessionResultScreen extends StatelessWidget {
  final int totalQuestions;
  final int correctCount;
  final Duration elapsed;
  final List<String> missedTopics;
  final bool dailyGoalMet;
  final VoidCallback? onFixMistakes;
  final VoidCallback? onBackToToday;

  const SessionResultScreen({
    super.key,
    required this.totalQuestions,
    required this.correctCount,
    required this.elapsed,
    required this.missedTopics,
    this.dailyGoalMet = true,
    this.onFixMistakes,
    this.onBackToToday,
  });

  String _formatDuration(Duration d) {
    final m = d.inMinutes;
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final accuracy = totalQuestions > 0
        ? ((correctCount / totalQuestions) * 100).round()
        : 0;
    final misses = missedTopics.length;

    return Scaffold(
      backgroundColor: c.bgPage,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(RedesignSpacing.s20),
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 44,
                        height: 44,
                        child: PrepRive(
                          assetPath: 'assets/animations/session_done.riv',
                          width: 44,
                          height: 44,
                          fallback: Icon(
                            Icons.emoji_events_rounded,
                            size: 36,
                            color: c.actionPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: RedesignSpacing.s12),
                      Expanded(
                        child: Text(
                          'Session complete',
                          style: RedesignTypography.displayH2(c.textPrimary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: RedesignSpacing.s16),

                  if (dailyGoalMet)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: RedesignSpacing.s16,
                        vertical: RedesignSpacing.s12,
                      ),
                      decoration: BoxDecoration(
                        color: c.accentSunshine,
                        borderRadius: BorderRadius.circular(RedesignRadii.md),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.track_changes_rounded,
                              size: 20, color: c.textOnPrimary),
                          const SizedBox(width: RedesignSpacing.s8),
                          Expanded(
                            child: Text(
                              'Today’s 20-minute goal is done',
                              style: RedesignTypography.labelButton(c.textOnPrimary),
                            ),
                          ),
                        ],
                      ),
                    ).animate().fadeIn(duration: 240.ms).scale(begin: const Offset(0.97, 0.97)),

                  const SizedBox(height: RedesignSpacing.s16),

                  // Accuracy / Time / To fix stat cards
                  Row(
                    children: [
                      _ResultStatCard(value: '$accuracy%', label: 'Accuracy'),
                      const SizedBox(width: RedesignSpacing.s12),
                      _ResultStatCard(
                          value: _formatDuration(elapsed), label: 'Time'),
                      const SizedBox(width: RedesignSpacing.s12),
                      _ResultStatCard(value: '$misses', label: 'To fix'),
                    ],
                  ),

                  if (misses > 0) ...[
                    const SizedBox(height: RedesignSpacing.s16),
                    Container(
                      padding: const EdgeInsets.all(RedesignSpacing.s20),
                      decoration: BoxDecoration(
                        color: c.surfaceCard,
                        borderRadius: BorderRadius.circular(RedesignRadii.lg),
                        border: Border.all(color: c.borderDefault),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$misses mistakes are ready to fix',
                            style: RedesignTypography.labelButton(c.textPrimary),
                          ),
                          const SizedBox(height: RedesignSpacing.s12),
                          ...missedTopics.take(5).map(
                                (topic) => Padding(
                                  padding: const EdgeInsets.only(
                                      bottom: RedesignSpacing.s8),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: c.actionReview,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: RedesignSpacing.s12),
                                      Expanded(
                                        child: Text(
                                          topic,
                                          style: RedesignTypography.banglaBody(
                                              c.textSecondary),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(
                RedesignSpacing.s20,
                RedesignSpacing.s12,
                RedesignSpacing.s20,
                RedesignSpacing.s24,
              ),
              child: Column(
                children: [
                  if (misses > 0) ...[
                    RedesignButton(
                      label: 'Fix $misses mistakes · ${misses + 1} min',
                      variant: RedesignButtonVariant.review,
                      onPressed: onFixMistakes,
                    ),
                    const SizedBox(height: RedesignSpacing.s12),
                  ],
                  RedesignButton(
                    label: 'Back to Today',
                    variant: misses > 0
                        ? RedesignButtonVariant.secondary
                        : RedesignButtonVariant.primary,
                    onPressed: onBackToToday,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultStatCard extends StatelessWidget {
  final String value;
  final String label;

  const _ResultStatCard({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(RedesignSpacing.s16),
        decoration: BoxDecoration(
          color: c.surfaceCard,
          borderRadius: BorderRadius.circular(RedesignRadii.lg),
          border: Border.all(color: c.borderDefault),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: RedesignTypography.displayH2(c.textPrimary)),
            const SizedBox(height: RedesignSpacing.s4),
            Text(label, style: RedesignTypography.bodyCaption(c.textMuted)),
          ],
        ),
      ),
    );
  }
}
