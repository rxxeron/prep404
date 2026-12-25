import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/learning_insights_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/redesign_components.dart';
import '../../../companion/data/companion.dart';
import '../../../companion/data/panda_moment.dart';
import '../../../companion/presentation/live_panda.dart';
import '../../../companion/presentation/panda_says.dart';

/// R05 Session result · next step first. Shows only what the server graded.
class SessionResultView extends StatelessWidget {
  final String title;
  final PracticeSession session;
  final Map<int, CurriculumTopic> topics;
  final Duration elapsed;

  /// The daily goal in minutes when the server says today's is met.
  final int? goalMinutesMet;

  /// The streak once it is known, and what the panda does about the goal.
  final int streak;
  final PandaAct? pandaAct;

  /// Something the panda has to say about the day.
  final PandaMoment? pandaMoment;

  /// Opens this session's one game with the panda; null when there is none.
  final VoidCallback? onPlay;
  final ValueChanged<List<String>> onFix;
  final VoidCallback onBack;

  /// What the AI finds in the mistakes, or what this practice has fixed.
  final Widget? causes;

  const SessionResultView({
    super.key,
    required this.title,
    required this.session,
    required this.topics,
    required this.elapsed,
    required this.goalMinutesMet,
    this.streak = 0,
    this.pandaAct,
    this.pandaMoment,
    this.onPlay,
    required this.onFix,
    required this.onBack,
    this.causes,
  });

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final total = session.items.length;
    final correct = session.correct ?? 0;
    final wrongAt = {
      for (final r in session.review)
        if (r.chosen > 0 &&
            r.correctOption != null &&
            r.chosen != r.correctOption)
          r.position
    };
    final missed =
        session.items.where((i) => wrongAt.contains(i.position)).toList();
    final bangla = AppStrings.of(context).isBangla;
    final byTopic = <String, int>{};
    for (final i in missed) {
      final name = topics[i.topicId]?.label(bangla: bangla) ?? title;
      byTopic[name] = (byTopic[name] ?? 0) + 1;
    }
    final n = missed.length;
    final minutes = (n * 0.8).ceil();
    final time =
        '${elapsed.inMinutes}:${(elapsed.inSeconds % 60).toString().padLeft(2, '0')}';

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(RedesignSpacing.s20),
            children: [
              PandaSays(pandaMoment, onPage: true),
              _score(context, c, correct, total),
              if (goalMinutesMet != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(RedesignSpacing.s16),
                  decoration: BoxDecoration(
                    color: c.accentSunshine,
                    borderRadius: BorderRadius.circular(RedesignRadii.md),
                  ),
                  child: Text(
                    context.tr('Today’s $goalMinutesMet-minute goal is done',
                        'আজকের $goalMinutesMet মিনিটের লক্ষ্য পূরণ হয়েছে'),
                    // Sunshine is light in both themes.
                    style: RedesignTypography.labelButton(
                        RedesignColors.light.textOnPrimary),
                  ),
                ),
                const SizedBox(height: RedesignSpacing.s16),
              ],
              Row(
                children: [
                  _ResultTile(
                    value: total == 0
                        ? '0%'
                        : '${(correct / total * 100).round()}%',
                    label: context.tr('Accuracy', 'নির্ভুলতা'),
                  ),
                  const SizedBox(width: RedesignSpacing.s12),
                  _ResultTile(value: time, label: context.tr('Time', 'সময়')),
                  const SizedBox(width: RedesignSpacing.s12),
                  _ResultTile(value: '$n', label: context.tr('To fix', 'ভুল')),
                ],
              ),
              if (n > 0) ...[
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
                        context.tr(
                            n == 1
                                ? '1 mistake is ready to fix'
                                : '$n mistakes are ready to fix',
                            '$n টি ভুল ঠিক করার জন্য তৈরি'),
                        style: RedesignTypography.labelButton(c.textPrimary),
                      ),
                      for (final e in byTopic.entries)
                        Padding(
                          padding:
                              const EdgeInsets.only(top: RedesignSpacing.s12),
                          child: Row(
                            children: [
                              Icon(Icons.circle,
                                  size: 8, color: c.actionReview),
                              const SizedBox(width: RedesignSpacing.s12),
                              Expanded(
                                child: Text(
                                  e.value == 1
                                      ? e.key
                                      : '${e.key} · ${e.value}',
                                  style: RedesignTypography.banglaBody(
                                      c.textSecondary),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              // Also after a practice without a mistake: it may have fixed one.
              if (causes != null) ...[
                const SizedBox(height: RedesignSpacing.s16),
                causes!,
              ],
              // Below the mistakes: fixing those comes first.
              if (onPlay != null) ...[
                const SizedBox(height: RedesignSpacing.s16),
                RedesignButton(
                  label: context.tr('Play a short game with your panda',
                      'পান্ডার সাথে ছোট্ট একটা খেলা'),
                  variant: RedesignButtonVariant.secondary,
                  onPressed: onPlay,
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(RedesignSpacing.s20),
          child: Column(
            children: [
              if (n > 0) ...[
                RedesignButton(
                  label: context.tr(
                      'Fix $n ${n == 1 ? 'mistake' : 'mistakes'} · $minutes min',
                      '$n টি ভুল ঠিক করো · $minutes মিনিট'),
                  variant: RedesignButtonVariant.review,
                  onPressed: () =>
                      onFix([for (final i in missed) i.questionId]),
                ),
                const SizedBox(height: RedesignSpacing.s12),
              ],
              RedesignButton(
                label: context.tr('Done', 'শেষ'),
                variant: n > 0
                    ? RedesignButtonVariant.ghost
                    : RedesignButtonVariant.primary,
                onPressed: onBack,
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// The score, with the panda beside it standing on what comes below. It
  /// celebrates the effort, whatever the score.
  Widget _score(
      BuildContext context, RedesignColors c, int correct, int total) {
    final words = Padding(
      padding: const EdgeInsets.symmetric(vertical: RedesignSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr(
                'SESSION DONE · ${title.toUpperCase()}', 'সেশন শেষ · $title'),
            style: RedesignTypography.labelOverline(c.textBrand),
          ),
          const SizedBox(height: RedesignSpacing.s8),
          Text(
            context.tr('$correct of $total correct',
                '$total টির মধ্যে $correct টি সঠিক'),
            style: RedesignTypography.displayH2(c.textPrimary),
          ),
        ],
      ),
    );
    return ListenableBuilder(
      listenable: Companion.changes,
      builder: (context, _) => !Companion.isOn
          ? words
          : LayoutBuilder(
              builder: (context, box) => Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(child: words),
                  LivePanda(
                    width: box.maxWidth < 310 ? 112 : 148,
                    day: PandaDay.celebrating(streak: streak),
                    act: pandaAct,
                  ),
                ],
              ),
            ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  final String value;
  final String label;

  const _ResultTile({required this.value, required this.label});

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
