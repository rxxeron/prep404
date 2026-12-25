import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/learning_insights_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/redesign_components.dart';
import '../screens/practice_session_screen.dart';

const privateUniversityPath = 'private-university';

String _title(BuildContext context) =>
    context.tr('Private universities', 'প্রাইভেট বিশ্ববিদ্যালয়');

String _subject(BuildContext context, String code) => switch (code) {
      'english' => context.tr('English', 'ইংরেজি'),
      'general_mathematics' => context.tr('Mathematics', 'গণিত'),
      _ => code,
    };

/// The way into the private universities' syllabus, above the subjects.
class PathCard extends StatelessWidget {
  final List<PathChapter> chapters;
  final VoidCallback onOpen;

  const PathCard({super.key, required this.chapters, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    return RedesignBlock(
      icon: Icons.school_rounded,
      title: _title(context),
      caption: context.tr(
          '${chapters.length} chapters of English and Mathematics, for NSU, BRACU, EWU, IUB and the others',
          'ইংরেজি ও গণিতের ${chapters.length}টি অধ্যায়: NSU, BRACU, EWU, IUB ও অন্যান্য'),
      color: c.surfaceCard,
      onTap: onOpen,
    );
  }
}

/// Every chapter of the path by subject. A tap starts ten questions.
class PathChapters extends StatelessWidget {
  final List<PathChapter> chapters;
  final VoidCallback onBack;
  final ValueChanged<PracticeRequest> onStart;

  const PathChapters({
    super.key,
    required this.chapters,
    required this.onBack,
    required this.onStart,
  });

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final subjects = <String, List<PathChapter>>{};
    for (final ch in chapters) {
      subjects.putIfAbsent(ch.subjectCode, () => []).add(ch);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: onBack,
            style: TextButton.styleFrom(
              foregroundColor: c.textBrand,
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.only(right: RedesignSpacing.s12),
            ),
            icon: const Icon(Icons.arrow_back_rounded, size: 20),
            label: Text(context.tr('All subjects', 'সব বিষয়')),
          ),
        ),
        const SizedBox(height: RedesignSpacing.s4),
        Text(_title(context),
            style: RedesignTypography.displayH2(c.textPrimary)),
        const SizedBox(height: RedesignSpacing.s4),
        Text(
            context.tr('Choose a chapter for 10 questions. Easier ones come first.',
                '১০টি প্রশ্নের জন্য একটি অধ্যায় বেছে নাও। সহজগুলো আগে আসবে।'),
            style: RedesignTypography.bodyRegular(c.textSecondary)),
        for (final MapEntry(key: code, value: list) in subjects.entries) ...[
          const SizedBox(height: RedesignSpacing.s24),
          Text(_subject(context, code),
              style: RedesignTypography.labelOverline(c.textBrand)),
          const SizedBox(height: RedesignSpacing.s12),
          RedesignBlockGrid(children: [
            for (final ch in list) _chapter(context, ch),
          ]),
        ],
      ],
    );
  }

  Widget _chapter(BuildContext context, PathChapter ch) {
    final c = RedesignColors.of(context);
    final name = context.tr(ch.name, ch.nameBn.isEmpty ? ch.name : ch.nameBn);
    final empty = ch.questions == 0;
    return RedesignBlock(
      leading: Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: c.textLink.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(RedesignRadii.md),
        ),
        child: Text('${ch.number}',
            style: RedesignTypography.labelButton(c.textLink)),
      ),
      title: name,
      caption: ch.about.isEmpty ? null : ch.about,
      footer: empty
          ? context.tr('No questions yet', 'এখনো প্রশ্ন নেই')
          : ch.done == 0
              ? context.tr(
                  '${ch.questions} questions', '${ch.questions}টি প্রশ্ন')
              : context.tr('${ch.done} of ${ch.questions} done',
                  '${ch.questions}টির মধ্যে ${ch.done}টি শেষ'),
      progress: ch.done == 0 ? null : ch.done / ch.questions,
      onTap: empty
          ? null
          : () => onStart(PracticeRequest.path(
              privateUniversityPath, ch.code, '${_title(context)}: $name')),
    );
  }
}
