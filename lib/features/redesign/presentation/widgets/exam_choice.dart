import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/admission_exam_repository.dart';
import '../../../../core/repositories/real_exam_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/redesign_components.dart';

/// 105 → '1 h 45 min'.
String examTime(BuildContext context, int minutes) {
  final h = minutes ~/ 60, m = minutes % 60;
  return [
    if (h > 0) context.tr('$h h', '$h ঘণ্টা'),
    if (m > 0) context.tr('$m min', '$m মিনিট'),
  ].join(' ');
}

String _figure(num n) => n % 1 == 0 ? '${n.toInt()}' : '$n';

/// Which admission test the learner is preparing for: one choice per test, not
/// per program, and "All subjects".
class ExamChoice extends StatelessWidget {
  final List<AdmissionExam> exams;
  final AdmissionExam? selected;
  final ValueChanged<AdmissionExam?> onSelect;

  const ExamChoice({
    super.key,
    required this.exams,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    Widget chip(String label, bool on, VoidCallback onTap) => ChoiceChip(
          label: Text(label),
          selected: on,
          showCheckmark: false,
          backgroundColor: c.surfaceCard,
          selectedColor: c.surfacePrimarySoft,
          padding: const EdgeInsets.symmetric(
            horizontal: RedesignSpacing.s8,
            vertical: RedesignSpacing.s8,
          ),
          side: BorderSide(color: on ? c.actionPrimary : c.borderDefault),
          labelStyle: RedesignTypography.bodyRegular(
            on ? c.textBrand : c.textSecondary,
          ).copyWith(fontWeight: on ? FontWeight.w700 : FontWeight.w500),
          onSelected: (_) => onTap(),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('YOUR EXAM', 'তোমার পরীক্ষা'),
          style: RedesignTypography.labelOverline(c.textBrand),
        ),
        const SizedBox(height: RedesignSpacing.s8),
        Wrap(
          spacing: RedesignSpacing.s8,
          runSpacing: RedesignSpacing.s8,
          children: [
            for (final e in exams)
              chip(e.name, e.code == selected?.code, () => onSelect(e)),
            chip(
              context.tr('All subjects', 'সব বিষয়'),
              selected == null,
              () => onSelect(null),
            ),
          ],
        ),
      ],
    );
  }
}

/// How the chosen test looks: time, sections, rules, and what is not certain.
class ExamRulesCard extends StatelessWidget {
  final AdmissionExam exam;
  const ExamRulesCard({super.key, required this.exam});

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final small = RedesignTypography.bodyCaption(c.textSecondary);
    final facts = [
      if (exam.minutes != null) examTime(context, exam.minutes!),
      if (exam.questions != null)
        context.tr('${exam.questions} questions', '${exam.questions}টি প্রশ্ন'),
      if (exam.marks != null)
        context.tr(
          '${_figure(exam.marks!)} marks',
          '${_figure(exam.marks!)} নম্বর',
        ),
    ];
    final rules = [
      if (exam.timedSections)
        context.tr(
          'Each section has its own time.',
          'প্রতিটি অংশের আলাদা সময় আছে।',
        ),
      if (exam.negativeMark == 0)
        context.tr('No negative marking.', 'নেগেটিভ মার্কিং নেই।'),
      if ((exam.negativeMark ?? 0) > 0)
        context.tr(
          '−${_figure(exam.negativeMark!)} for a wrong answer.',
          'ভুল উত্তরে −${_figure(exam.negativeMark!)}।',
        ),
      if (exam.calculator == true)
        context.tr('Calculator allowed.', 'ক্যালকুলেটর নেওয়া যাবে।'),
      if (exam.calculator == false)
        context.tr('No calculator.', 'ক্যালকুলেটর নেওয়া যাবে না।'),
    ];
    String sectionFigures(ExamSection s) => [
          if (s.questions != null)
            '${s.questions} ${context.tr('Q', 'প্রশ্ন')}',
          if (s.marks != null)
            '${_figure(s.marks!)} ${context.tr('marks', 'নম্বর')}',
          if (s.minutes != null) '${s.minutes} ${context.tr('min', 'মিনিট')}',
        ].join(' · ');
    Widget line(String text, {IconData? icon, Color? color}) => Padding(
          padding: const EdgeInsets.only(top: RedesignSpacing.s8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: color ?? c.textSecondary),
                const SizedBox(width: RedesignSpacing.s8),
              ],
              Expanded(
                child: Text(text, style: small.copyWith(color: color)),
              ),
            ],
          ),
        );

    return Material(
      color: c.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(RedesignRadii.md),
        side: BorderSide(color: c.borderDefault),
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: PageStorageKey('exam-rules-${exam.code}'),
          iconColor: c.textBrand,
          collapsedIconColor: c.textSecondary,
          title: Text(
            context.tr('How the exam works', 'পরীক্ষাটি যেমন হয়'),
            style: RedesignTypography.bodyRegular(c.textPrimary)
                .copyWith(fontWeight: FontWeight.w700),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              [
                ...facts,
                if (!exam.confirmed)
                  context.tr('Not fully confirmed', 'পুরো নিশ্চিত নয়'),
              ].join(' · '),
              style: small,
            ),
          ),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final s in exam.sections)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        s.name,
                        style: RedesignTypography.bodyRegular(c.textPrimary),
                      ),
                    ),
                    const SizedBox(width: RedesignSpacing.s12),
                    Text(sectionFigures(s), style: small),
                  ],
                ),
              ),
            if (rules.isNotEmpty) line(rules.join(' ')),
            if (exam.note != null) line(exam.note!),
            if (exam.viva != null) line(exam.viva!),
            for (final o in exam.openPoints)
              line(o, icon: Icons.help_outline_rounded, color: c.warningText),
            if (exam.sections.any(
              (s) => s.kind == 'written' || s.kind == 'drawing',
            ))
              line(
                context.tr(
                  'Writing and drawing are part of the real exam, not of practice.',
                  'লেখা ও আঁকা আসল পরীক্ষায় আছে, অনুশীলনে নেই।',
                ),
              ),
            line(
              context.tr(
                'Source: ${exam.source}. Checked ${exam.checkedOn}.',
                'উৎস: ${exam.source}। যাচাই ${exam.checkedOn}।',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Starts a full mock of the chosen test, and shows how the last ones went.
class RealExamCard extends StatelessWidget {
  final AdmissionExam exam;
  final List<PastRealExam> past;
  final VoidCallback onStart;
  final ValueChanged<String> onOpen;

  const RealExamCard({
    super.key,
    required this.exam,
    required this.past,
    required this.onStart,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    return Container(
      padding: const EdgeInsets.all(RedesignSpacing.s16),
      decoration: BoxDecoration(
        color: c.surfacePrimarySoft,
        borderRadius: BorderRadius.circular(RedesignRadii.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.tr('Real exam', 'আসল পরীক্ষা'),
              style: RedesignTypography.displayH3(c.textPrimary)),
          const SizedBox(height: RedesignSpacing.s4),
          Text(
              context.tr(
                  'A new paper with the real sections and time. No help until you hand it in.',
                  'আসল অংশ আর সময় দিয়ে নতুন প্রশ্নপত্র। জমা দেওয়ার আগে কোনো সাহায্য নেই।'),
              style: RedesignTypography.bodyRegular(c.textSecondary)),
          const SizedBox(height: RedesignSpacing.s12),
          RedesignButton(
              label: context.tr('Take a real exam', 'আসল পরীক্ষা দাও'),
              onPressed: onStart),
          for (final p in past.take(3))
            TextButton(
              onPressed: () => onOpen(p.id),
              style: TextButton.styleFrom(
                  foregroundColor: c.textBrand,
                  minimumSize: const Size.fromHeight(48)),
              child: Text(
                  '${p.startedAt.day}/${p.startedAt.month}/${p.startedAt.year} · ${_figure(p.marks)} / ${_figure(p.outOf)}'),
            ),
        ],
      ),
    );
  }
}
