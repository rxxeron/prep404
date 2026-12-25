import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/redesign_tokens.dart';

enum QuestionMark { right, wrong, answered, skipped, notYet }

/// One question in the list: its number, subject and how far it is.
typedef NavQuestion = ({String subject, QuestionMark mark});

/// Marks for a paper: what is blank before the last answer was passed over,
/// what comes after it was not reached yet.
List<QuestionMark> blankMarks(List<QuestionMark?> answered) {
  final last = answered.lastIndexWhere((m) => m != null);
  return [
    for (final (i, m) in answered.indexed)
      m ?? (i < last ? QuestionMark.skipped : QuestionMark.notYet),
  ];
}

/// "higher_math" reads as "Higher math".
String subjectLabel(String code) {
  if (code == 'gk') return 'General knowledge';
  if (code == 'ict') return 'ICT';
  final words = code.replaceAll('_', ' ').trim();
  return words.isEmpty ? '' : words[0].toUpperCase() + words.substring(1);
}

/// Every question by subject, with its state. A tap on a number opens that
/// question; "3 left" beside a subject opens the first one left there.
class QuestionNavigator extends StatelessWidget {
  final List<NavQuestion> questions;
  final ValueChanged<int> onOpen;

  const QuestionNavigator(
      {super.key, required this.questions, required this.onOpen});

  static bool _blank(QuestionMark m) =>
      m == QuestionMark.skipped || m == QuestionMark.notYet;

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final groups = <String, List<int>>{};
    for (final (i, q) in questions.indexed) {
      groups.putIfAbsent(q.subject, () => []).add(i);
    }
    final marks = {for (final q in questions) q.mark};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: RedesignSpacing.s16,
          runSpacing: RedesignSpacing.s8,
          children: [
            for (final m in QuestionMark.values)
              if (marks.contains(m)) _legend(context, c, m),
          ],
        ),
        for (final MapEntry(key: subject, value: at) in groups.entries) ...[
          const SizedBox(height: RedesignSpacing.s20),
          _heading(context, c, subject, at),
          const SizedBox(height: RedesignSpacing.s8),
          Wrap(
            spacing: RedesignSpacing.s8,
            runSpacing: RedesignSpacing.s8,
            children: [for (final i in at) _number(context, c, i)],
          ),
        ],
      ],
    );
  }

  Widget _heading(
      BuildContext context, RedesignColors c, String subject, List<int> at) {
    final left = [
      for (final i in at)
        if (_blank(questions[i].mark)) i
    ];
    return Row(
      children: [
        Expanded(
          child: Text(
            subject.isEmpty ? context.tr('Questions', 'প্রশ্ন') : subject,
            style: RedesignTypography.labelButton(c.textPrimary),
          ),
        ),
        if (left.isEmpty)
          Text(context.tr('All done', 'সব শেষ'),
              style: RedesignTypography.bodyCaption(c.successText))
        else
          TextButton(
            onPressed: () => onOpen(left.first),
            child: Text(context.tr('${left.length} left', '${left.length}টি বাকি'),
                style: RedesignTypography.bodyCaption(c.textLink)
                    .copyWith(fontWeight: FontWeight.w700)),
          ),
      ],
    );
  }

  static String _name(BuildContext context, QuestionMark m) => switch (m) {
        QuestionMark.right => context.tr('Right', 'ঠিক'),
        QuestionMark.wrong => context.tr('Wrong', 'ভুল'),
        QuestionMark.answered => context.tr('Answered', 'উত্তর দেওয়া'),
        QuestionMark.skipped => context.tr('Skipped', 'বাদ দেওয়া'),
        QuestionMark.notYet => context.tr('Not yet', 'এখনো না'),
      };

  /// Box, border and number.
  static (Color, Color, Color) _look(RedesignColors c, QuestionMark m) =>
      switch (m) {
        QuestionMark.right => (c.successContainer, c.successText, c.successText),
        QuestionMark.wrong => (c.errorContainer, c.errorText, c.errorText),
        QuestionMark.answered => (c.surfaceHero, c.surfaceHero, c.textOnDark),
        QuestionMark.skipped => (
            c.warningContainer,
            c.warningText,
            c.warningText
          ),
        QuestionMark.notYet => (c.surfaceCard, c.borderStrong, c.textPrimary),
      };

  Widget _legend(BuildContext context, RedesignColors c, QuestionMark m) {
    final (box, border, _) = _look(c, m);
    final n = questions.where((q) => q.mark == m).length;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: box,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: border),
          ),
        ),
        const SizedBox(width: 6),
        Text('${_name(context, m)} ($n)',
            style: RedesignTypography.bodyCaption(c.textSecondary)),
      ],
    );
  }

  Widget _number(BuildContext context, RedesignColors c, int i) {
    final mark = questions[i].mark;
    final (box, border, ink) = _look(c, mark);
    return Semantics(
      container: true,
      button: true,
      label: context.tr('Question ${i + 1}', 'প্রশ্ন ${i + 1}'),
      value: _name(context, mark),
      onTap: () => onOpen(i),
      child: ExcludeSemantics(
        child: Material(
          color: box,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(RedesignRadii.md),
            side: BorderSide(color: border),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(RedesignRadii.md),
            onTap: () => onOpen(i),
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: Text('${i + 1}',
                    style: RedesignTypography.bodyCaption(ink)
                        .copyWith(fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The question list as a sheet, for screens without room beside the questions.
Future<void> showQuestionNavigator(
  BuildContext context, {
  required List<NavQuestion> questions,
  required ValueChanged<int> onOpen,
}) {
  final c = RedesignColors.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: c.surfaceCard,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (sheet) => ConstrainedBox(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * 0.8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                RedesignSpacing.s20, 0, RedesignSpacing.s8, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(sheet.tr('All questions', 'সব প্রশ্ন'),
                      style: RedesignTypography.displayH3(c.textPrimary)),
                ),
                IconButton(
                  icon: Icon(Icons.close_rounded, color: c.textSecondary),
                  tooltip: sheet.tr('Close', 'বন্ধ করো'),
                  onPressed: () => Navigator.of(sheet).pop(),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(RedesignSpacing.s20,
                  RedesignSpacing.s8, RedesignSpacing.s20, RedesignSpacing.s24),
              child: QuestionNavigator(
                questions: questions,
                onOpen: (i) {
                  Navigator.of(sheet).pop();
                  onOpen(i);
                },
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Questions with the list always beside them on a wide screen.
class QuestionsWithNavigator extends StatelessWidget {
  static const double _from = 1000;

  /// Whether the list has room beside the questions, so that no button is
  /// needed to open it.
  static bool hasRoom(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= _from;

  final List<NavQuestion> questions;
  final ValueChanged<int> onOpen;

  /// The questions; true when the list is already on the screen.
  final Widget Function(bool listShown) builder;

  const QuestionsWithNavigator({
    super.key,
    required this.questions,
    required this.onOpen,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final wide = box.maxWidth >= _from;
        final c = RedesignColors.of(context);
        return Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: builder(wide),
                ),
              ),
              if (wide)
                Container(
                  width: 300,
                  margin: const EdgeInsets.all(RedesignSpacing.s16),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: c.surfaceCard,
                    borderRadius: BorderRadius.circular(RedesignRadii.lg),
                    border: Border.all(color: c.borderDefault),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(RedesignSpacing.s20),
                    child:
                        QuestionNavigator(questions: questions, onOpen: onOpen),
                  ),
                ),
            ],
          ),
        );
      });
}
