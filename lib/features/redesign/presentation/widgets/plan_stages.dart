import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/plan_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/redesign_components.dart';
import 'plan_levels.dart';

/// The approved milestones of an exam in the server's order, each with where
/// the learner stands and the check it is at.
class PlanStages extends StatelessWidget {
  final List<PlanStage> stages;
  final String? Function(int topicId) topicName;
  final ValueChanged<PlanStage> onCheck;

  const PlanStages({
    super.key,
    required this.stages,
    required this.topicName,
    required this.onCheck,
  });

  Widget _stage(BuildContext context, RedesignColors c, PlanStage s) {
    final bangla = AppStrings.of(context).isBangla;
    final (label, colors) = switch (s.state) {
      StageState.building => (
          context.tr('Building up', 'গড়ে উঠছে'),
          (c.warningContainer, c.warningText)
        ),
      StageState.ready => (
          context.tr('Ready for the check', 'চেকের জন্য তৈরি'),
          (c.infoContainer, c.infoText)
        ),
      StageState.done => (
          context.tr('Done', 'শেষ'),
          (c.successContainer, c.successText)
        ),
      StageState.needsReview => (
          context.tr('Needs a review', 'আবার দেখা দরকার'),
          (c.warningContainer, c.warningText)
        ),
    };
    final names = s.openTopics.map(topicName).nonNulls.toList();
    final some = names.take(3).join(', ');
    final more = names.length > 3 ? ' +${names.length - 3}' : '';
    final proven = s.topics - s.openTopics.length;
    // Skipping ahead is an offer; the others are the next thing to do.
    final button = switch (s.check) {
      CheckMode.check => context.tr('Take the check', 'চেক দাও'),
      CheckMode.recheck => context.tr('Quick recheck', 'ছোট করে আবার যাচাই'),
      CheckMode.recovery => context.tr('Bring it back', 'ফিরিয়ে আনো'),
      _ => null,
    };
    return Container(
      padding: const EdgeInsets.all(RedesignSpacing.s16),
      decoration: BoxDecoration(
        color: c.surfaceCard,
        borderRadius: BorderRadius.circular(RedesignRadii.lg),
        border: Border.all(
            color: button == null ? c.borderDefault : c.actionPrimary,
            width: button == null ? 1 : 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(bangla ? s.titleBn : s.title,
              style: RedesignTypography.displayH3(c.textPrimary)),
          const SizedBox(height: RedesignSpacing.s8),
          PlanChip(label: label, colors: colors),
          if (s.state == StageState.building) ...[
            const SizedBox(height: RedesignSpacing.s12),
            RedesignProgressBar(
                value: s.topics == 0 ? 0 : proven / s.topics,
                tone: RedesignProgressTone.brand),
            const SizedBox(height: RedesignSpacing.s4),
            Text(
                context.tr('$proven of ${s.topics} topics proven',
                    '${s.topics}টির মধ্যে $provenটি টপিক প্রমাণিত'),
                style: RedesignTypography.bodyCaption(c.textSecondary)),
          ],
          if (some.isNotEmpty) ...[
            const SizedBox(height: RedesignSpacing.s8),
            Text(
                context.tr(
                    'Still to work on: $some$more', 'এখনো বাকি: $some$more'),
                style: RedesignTypography.bodyRegular(c.textPrimary)),
          ],
          if (button != null) ...[
            const SizedBox(height: RedesignSpacing.s16),
            RedesignButton(
                label: button, expand: false, onPressed: () => onCheck(s)),
          ] else if (s.check == CheckMode.testOut)
            TextButton(
              onPressed: () => onCheck(s),
              style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48), padding: EdgeInsets.zero),
              child: Text(context.tr(
                  'I know this already: test me', 'এটা আমি পারি: পরীক্ষা নাও')),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final s in stages)
          Padding(
            padding: const EdgeInsets.only(bottom: RedesignSpacing.s12),
            child: _stage(context, c, s),
          ),
      ],
    );
  }
}
