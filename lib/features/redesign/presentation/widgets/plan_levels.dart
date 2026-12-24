import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/plan_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/redesign_components.dart';

String planLevelLabel(BuildContext context, PlanLevel level) => switch (level) {
      PlanLevel.far => context.tr('Start here', 'এখান থেকে শুরু'),
      PlanLevel.building => context.tr('Building up', 'গড়ে উঠছে'),
      PlanLevel.close => context.tr('Close', 'কাছাকাছি'),
      PlanLevel.ready => context.tr('Ready', 'তৈরি'),
    };

(Color, Color) planLevelColors(RedesignColors c, PlanLevel level) =>
    switch (level) {
      PlanLevel.far => (c.errorContainer, c.errorText),
      PlanLevel.building => (c.warningContainer, c.warningText),
      PlanLevel.close => (c.infoContainer, c.infoText),
      PlanLevel.ready => (c.successContainer, c.successText),
    };

/// Each subject of the exam with the learner's level against its target.
class SubjectLevels extends StatelessWidget {
  final List<SubjectResult> subjects;
  final double target;
  final String Function(String subjectCode) nameOf;

  const SubjectLevels({
    super.key,
    required this.subjects,
    required this.target,
    required this.nameOf,
  });

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, s) in subjects.indexed) ...[
          if (i > 0) const SizedBox(height: RedesignSpacing.s20),
          Row(
            children: [
              Expanded(
                child: Text(nameOf(s.subjectCode),
                    style: RedesignTypography.labelButton(c.textPrimary)),
              ),
              const SizedBox(width: RedesignSpacing.s12),
              PlanChip(
                  label: planLevelLabel(context, s.level),
                  colors: planLevelColors(c, s.level)),
            ],
          ),
          const SizedBox(height: RedesignSpacing.s8),
          RedesignProgressBar(value: s.share),
          const SizedBox(height: RedesignSpacing.s4),
          Text(
            s.asked == 0
                ? context.tr('Not tested yet', 'এখনো যাচাই হয়নি')
                : context.tr(
                    '${s.right} of ${s.asked} right · about ${(s.share * 100).round()}%, goal ${(target * 100).round()}%',
                    '${s.asked}টির মধ্যে ${s.right}টি ঠিক · প্রায় ${(s.share * 100).round()}%, লক্ষ্য ${(target * 100).round()}%'),
            style: RedesignTypography.bodyCaption(c.textSecondary),
          ),
        ],
      ],
    );
  }
}

class PlanChip extends StatelessWidget {
  final String label;
  final (Color, Color) colors;

  const PlanChip({super.key, required this.label, required this.colors});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
            color: colors.$1, borderRadius: BorderRadius.circular(999)),
        child: Text(label,
            style: RedesignTypography.bodyCaption(colors.$2)
                .copyWith(fontWeight: FontWeight.w700)),
      );
}
