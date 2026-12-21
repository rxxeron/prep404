import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/animations/prep_rive.dart';
import '../../../../core/repositories/v2_redesign_repository.dart';
import '../../../../core/services/analytics_service.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/prep404_logo.dart';
import '../../../../core/widgets/redesign_components.dart';

class RedesignExamQuestion {
  final String id;
  final String subject;
  final String stem;
  final List<String> options;
  final int correctIndex;

  const RedesignExamQuestion({
    required this.id,
    required this.subject,
    required this.stem,
    required this.options,
    required this.correctIndex,
  });
}

/// Figma L05 (Live exam sheet) + L06 (Submit confirmation) + L07 (Live exam result).
class RedesignLiveExamScreen extends StatefulWidget {
  final String slug;
  final String title;
  final int durationMinutes;
  final double negativeMark;
  final List<RedesignExamQuestion> questions;
  final V2RedesignRepository? repository;
  final Future<int?> Function(Map<String, int> answers)? onSubmitToServer;
  final VoidCallback? onReviewMistakes;
  final VoidCallback? onBackToToday;

  const RedesignLiveExamScreen({
    super.key,
    this.slug = 'live-model-test',
    this.title = 'NSU / BRACU Live Model Test',
    this.durationMinutes = 30,
    this.negativeMark = 0.0,
    required this.questions,
    this.repository,
    this.onSubmitToServer,
    this.onReviewMistakes,
    this.onBackToToday,
  });

  static List<RedesignExamQuestion> sampleQuestions() => const [
        RedesignExamQuestion(
          id: 'q1',
          subject: 'Physics',
          stem: 'Two perpendicular forces of 6 N and 8 N act on a body. What is the magnitude of their resultant?',
          options: ['10 N', '14 N', '2 N', '12 N'],
          correctIndex: 0,
        ),
        RedesignExamQuestion(
          id: 'q2',
          subject: 'Math',
          stem: 'What is the derivative of f(x) = x³ − 3x at x = 2?',
          options: ['6', '9', '12', '3'],
          correctIndex: 1,
        ),
        RedesignExamQuestion(
          id: 'q3',
          subject: 'English',
          stem: 'Choose the grammatically correct sentence:',
          options: [
            'Neither of the candidates have arrived.',
            'Neither of the candidates has arrived.',
            'Neither of the candidate has arrived.',
            'Neither candidates has arrived.',
          ],
          correctIndex: 1,
        ),
      ];

  @override
  State<RedesignLiveExamScreen> createState() => _RedesignLiveExamScreenState();
}

class _RedesignLiveExamScreenState extends State<RedesignLiveExamScreen> {
  static const _letters = ['A', 'B', 'C', 'D', 'E', 'F'];
  final Map<String, int> _answers = {};
  final Set<String> _flagged = {};
  int _index = 0;
  late int _remainingSeconds = widget.durationMinutes * 60;
  Timer? _timer;
  bool _submitting = false;
  bool _submitted = false;
  int? _rank;

  @override
  void initState() {
    super.initState();
    AnalyticsService().screen('live_exam');
    AnalyticsService().track('exam_started', {
      'slug': widget.slug,
      'question_count': widget.questions.length,
      'duration_minutes': widget.durationMinutes,
    });
    if (widget.questions.isNotEmpty) {
      AnalyticsService().trackQuestionViewed(
        questionId: widget.questions[0].id,
        subjectCode: widget.questions[0].subject,
        mode: 'exam',
      );
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _submitted) return;
      if (_remainingSeconds <= 1) {
        _timer?.cancel();
        _finalizeSubmission();
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatClock(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _openSubmitSheet() async {
    final c = RedesignColors.of(context);
    final answered = _answers.length;
    final total = widget.questions.length;
    final unanswered = total - answered;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(RedesignRadii.lg),
        ),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(RedesignSpacing.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Submit your exam?',
                style: RedesignTypography.displayH2(c.textPrimary),
              ),
              const SizedBox(height: RedesignSpacing.s8),
              Text(
                'You answered $answered of $total questions (${_flagged.length} flagged).',
                style: RedesignTypography.bodyRegular(c.textSecondary),
              ),
              if (unanswered > 0) ...[
                const SizedBox(height: RedesignSpacing.s12),
                RedesignBanner(
                  message: '$unanswered questions are still unanswered.',
                  tone: RedesignBannerTone.warning,
                ),
              ],
              const SizedBox(height: RedesignSpacing.s20),
              RedesignButton(
                label: 'Submit now',
                onPressed: () => Navigator.of(sheetCtx).pop(true),
              ),
              const SizedBox(height: RedesignSpacing.s12),
              RedesignButton(
                label: 'Keep reviewing',
                variant: RedesignButtonVariant.secondary,
                onPressed: () => Navigator.of(sheetCtx).pop(false),
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed == true) {
      await _finalizeSubmission();
    }
  }

  Future<void> _finalizeSubmission() async {
    if (_submitting || _submitted) return;
    _timer?.cancel();
    final elapsedMs =
        ((widget.durationMinutes * 60) - _remainingSeconds).clamp(0, 86400) * 1000;
    for (final q in widget.questions) {
      final pick = _answers[q.id];
      if (pick != null) {
        AnalyticsService().trackQuestionAnswered(
          questionId: q.id,
          isCorrect: pick == q.correctIndex,
          subjectCode: q.subject,
          mode: 'exam',
        );
      } else {
        AnalyticsService().trackQuestionSkipped(
          questionId: q.id,
          subjectCode: q.subject,
          mode: 'exam',
        );
      }
    }
    AnalyticsService().track('exam_submitted', {
      'slug': widget.slug,
      'answered_count': _answers.length,
      'total_questions': widget.questions.length,
      'duration_ms': elapsedMs,
    });
    setState(() => _submitting = true);
    final repo = widget.repository ?? V2RedesignRepository();
    final serverRank = await (widget.onSubmitToServer?.call(Map.of(_answers)) ??
        repo.submitLiveExamAttempt(
          slug: widget.slug,
          answers: Map.of(_answers),
        ));
    if (!mounted) return;
    setState(() {
      _rank = serverRank;
      _submitting = false;
      _submitted = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    if (_submitted) {
      return _buildResultScreen(c);
    }

    final q = widget.questions[_index];
    final selected = _answers[q.id];
    final isFlagged = _flagged.contains(q.id);
    final lowTime = _remainingSeconds < 120;

    return Scaffold(
      backgroundColor: c.bgPage,
      appBar: AppBar(
        backgroundColor: c.bgPage,
        elevation: 0,
        title: Text(
          widget.title,
          style: RedesignTypography.displayH3(c.textPrimary),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(
              vertical: 10,
              horizontal: RedesignSpacing.s12,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: lowTime ? c.errorContainer : c.surfacePlumSoft,
              borderRadius: BorderRadius.circular(RedesignRadii.full),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: 16,
                  color: lowTime ? c.errorText : c.textBrand,
                ),
                const SizedBox(width: 4),
                Text(
                  _formatClock(_remainingSeconds),
                  style: RedesignTypography.bodyCaption(
                    lowTime ? c.errorText : c.textBrand,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 44,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(
                  horizontal: RedesignSpacing.s20,
                ),
                scrollDirection: Axis.horizontal,
                itemCount: widget.questions.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final item = widget.questions[i];
                  final isCurrent = i == _index;
                  final isAnswered = _answers.containsKey(item.id);
                  final flagged = _flagged.contains(item.id);
                  final bg = isCurrent
                      ? c.surfaceHero
                      : isAnswered
                          ? c.surfacePrimarySoft
                          : c.bgSubtle;
                  final fg = isCurrent ? c.textOnDark : c.textPrimary;
                  return InkWell(
                    borderRadius: BorderRadius.circular(RedesignRadii.md),
                    onTap: () => setState(() => _index = i),
                    child: Container(
                      width: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(RedesignRadii.md),
                        border: Border.all(
                          color: flagged
                              ? c.warningText
                              : isCurrent
                                  ? c.surfaceHero
                                  : c.borderDefault,
                        ),
                      ),
                      child: Text(
                        '${i + 1}',
                        style: RedesignTypography.bodyCaption(fg),
                      ),
                    ),
                  );
                },
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(RedesignSpacing.s20),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${q.subject.toUpperCase()} · Q${_index + 1} OF ${widget.questions.length}',
                        style: RedesignTypography.labelOverline(c.textMuted),
                      ),
                      TextButton.icon(
                        onPressed: () => setState(() {
                          if (isFlagged) {
                            _flagged.remove(q.id);
                          } else {
                            _flagged.add(q.id);
                          }
                        }),
                        icon: Icon(
                          isFlagged
                              ? Icons.flag_rounded
                              : Icons.outlined_flag_rounded,
                          size: 18,
                          color: isFlagged ? c.warningText : c.textMuted,
                        ),
                        label: Text(
                          isFlagged ? 'Flagged' : 'Flag',
                          style: RedesignTypography.bodyCaption(
                            isFlagged ? c.warningText : c.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: RedesignSpacing.s12),
                  Text(
                    q.stem,
                    style: RedesignTypography.displayH3(c.textPrimary),
                  ),
                  const SizedBox(height: RedesignSpacing.s20),
                  ...List.generate(q.options.length, (i) {
                    return Padding(
                      padding:
                          const EdgeInsets.only(bottom: RedesignSpacing.s12),
                      child: RedesignOptionTile(
                        letter: i < _letters.length ? _letters[i] : '${i + 1}',
                        option: q.options[i],
                        state: selected == i
                            ? RedesignOptionState.selected
                            : RedesignOptionState.normal,
                        onTap: () {
                          AnalyticsService().trackQuestionOptionSelected(
                            questionId: q.id,
                            optionIndex: i,
                            subjectCode: q.subject,
                            mode: 'exam',
                          );
                          setState(() => _answers[q.id] = i);
                        },
                      ),
                    );
                  }),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(
                RedesignSpacing.s20,
                RedesignSpacing.s12,
                RedesignSpacing.s20,
                RedesignSpacing.s16,
              ),
              decoration: BoxDecoration(
                color: c.surfaceCard,
                border: Border(top: BorderSide(color: c.borderDefault)),
              ),
              child: Row(
                children: [
                  if (_index > 0)
                    Expanded(
                      child: RedesignButton(
                        label: 'Previous',
                        variant: RedesignButtonVariant.secondary,
                        onPressed: () => setState(() => _index--),
                      ),
                    ),
                  if (_index > 0) const SizedBox(width: RedesignSpacing.s12),
                  Expanded(
                    child: RedesignButton(
                      label: _index < widget.questions.length - 1
                          ? 'Next'
                          : 'Submit exam',
                      loadingLabel: 'Submitting…',
                      isLoading: _submitting,
                      onPressed: _index < widget.questions.length - 1
                          ? () => setState(() => _index++)
                          : _openSubmitSheet,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultScreen(RedesignColors c) {
    int correct = 0;
    int wrong = 0;
    final Map<String, List<bool>> bySubject = {};
    for (final q in widget.questions) {
      final pick = _answers[q.id];
      final isRight = pick != null && pick == q.correctIndex;
      if (pick != null) {
        if (isRight) {
          correct++;
        } else {
          wrong++;
        }
      }
      bySubject.putIfAbsent(q.subject, () => []).add(isRight);
    }
    final score = (correct - (wrong * widget.negativeMark)).clamp(0, 9999);
    final accuracy = widget.questions.isEmpty
        ? 0
        : ((correct / widget.questions.length) * 100).round();

    return Scaffold(
      backgroundColor: c.bgPage,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(RedesignSpacing.s24),
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: Prep404Logo(height: 26),
            ),
            const SizedBox(height: RedesignSpacing.s20),
            Container(
              padding: const EdgeInsets.all(RedesignSpacing.s24),
              decoration: BoxDecoration(
                color: c.surfaceHero,
                borderRadius: BorderRadius.circular(RedesignRadii.lg),
              ),
              child: Column(
                children: [
                  PrepRive(
                    assetPath: 'assets/rive/prep_celebration.riv',
                    width: 72,
                    height: 72,
                    fallback: Icon(
                      Icons.emoji_events_rounded,
                      size: 48,
                      color: c.accentSunshine,
                    ),
                  ),
                  const SizedBox(height: RedesignSpacing.s12),
                  Text(
                    'EXAM SUBMITTED',
                    style: RedesignTypography.labelOverline(c.accentSunshine),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${score.toStringAsFixed(widget.negativeMark > 0 ? 2 : 0)} / ${widget.questions.length}',
                    style: RedesignTypography.displayH2(c.textOnDark),
                  ),
                  const SizedBox(height: RedesignSpacing.s12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _heroStat(c, 'Accuracy', '$accuracy%'),
                      _heroStat(c, 'Correct', '$correct'),
                      _heroStat(c, 'Rank', _rank != null ? '#$_rank' : '—'),
                    ],
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 280.ms),
            const SizedBox(height: RedesignSpacing.s24),
            Text(
              'SUBJECT BREAKDOWN',
              style: RedesignTypography.labelOverline(c.textMuted),
            ),
            const SizedBox(height: RedesignSpacing.s12),
            ...bySubject.entries.map((entry) {
              final rightCount = entry.value.where((v) => v).length;
              final ratio = rightCount / entry.value.length;
              return Container(
                margin: const EdgeInsets.only(bottom: RedesignSpacing.s12),
                padding: const EdgeInsets.all(RedesignSpacing.s16),
                decoration: BoxDecoration(
                  color: c.surfaceCard,
                  borderRadius: BorderRadius.circular(RedesignRadii.md),
                  border: Border.all(color: c.borderDefault),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          entry.key,
                          style: RedesignTypography.labelButton(c.textPrimary),
                        ),
                        Text(
                          '$rightCount/${entry.value.length}',
                          style: RedesignTypography.bodyCaption(c.textSecondary),
                        ),
                      ],
                    ),
                    const SizedBox(height: RedesignSpacing.s8),
                    RedesignProgressBar(
                      value: ratio,
                      tone: ratio >= 0.7
                          ? RedesignProgressTone.review
                          : RedesignProgressTone.primary,
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: RedesignSpacing.s20),
            if (wrong > 0) ...[
              RedesignButton(
                label: 'Review $wrong mistakes',
                variant: RedesignButtonVariant.review,
                onPressed: widget.onReviewMistakes,
              ),
              const SizedBox(height: RedesignSpacing.s12),
            ],
            RedesignButton(
              label: 'Back to Today',
              variant: RedesignButtonVariant.secondary,
              onPressed:
                  widget.onBackToToday ?? () => Navigator.of(context).maybePop(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heroStat(RedesignColors c, String label, String value) {
    return Column(
      children: [
        Text(value, style: RedesignTypography.displayH3(c.textOnDark)),
        Text(
          label,
          style: RedesignTypography.bodyCaption(
            c.textOnDark.withValues(alpha: 0.78),
          ),
        ),
      ],
    );
  }
}
