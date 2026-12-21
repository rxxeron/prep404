import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/learning_insights_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/redesign_components.dart';

/// Subject chips over the chosen subject's topics as blocks, coloured by how
/// well the learner knows each one.
class TopicBlocks extends StatefulWidget {
  final List<CurriculumTopic> topics;

  /// null while unknown: a topic is never called "new" on a failed request.
  final Map<int, TopicPractice>? practice;
  final bool wide;
  final ValueChanged<CurriculumTopic>? onStartTopic;

  const TopicBlocks({
    super.key,
    required this.topics,
    required this.practice,
    required this.wide,
    this.onStartTopic,
  });

  @override
  State<TopicBlocks> createState() => _TopicBlocksState();
}

class _TopicBlocksState extends State<TopicBlocks> {
  static const _subjectOrder = [
    'physics',
    'chemistry',
    'higher_mathematics',
    'general_mathematics',
    'biology',
    'english',
    'bangla',
  ];

  String? _subject;

  @override
  Widget build(BuildContext context) {
    int rank(String code) {
      final i = _subjectOrder.indexOf(code);
      return i < 0 ? _subjectOrder.length : i;
    }

    final subjects = {
      for (final t in widget.topics) t.subjectCode: t.subjectName
    }.entries.toList()
      ..sort((a, b) => rank(a.key).compareTo(rank(b.key)));
    final subject = _subject ?? subjects.firstOrNull?.key;
    final chips = [
      for (final s in subjects)
        _SubjectChip(
          label: s.value,
          selected: s.key == subject,
          onTap: () => setState(() => _subject = s.key),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // One row that scrolls on a phone; a mouse can't swipe, so it wraps there.
        if (widget.wide)
          Wrap(
            spacing: RedesignSpacing.s8,
            runSpacing: RedesignSpacing.s8,
            children: chips,
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(spacing: RedesignSpacing.s8, children: chips),
          ),
        const SizedBox(height: RedesignSpacing.s16),
        RedesignBlockGrid(children: [
          for (final t in widget.topics)
            if (t.subjectCode == subject) _topic(context, t),
        ]),
      ],
    );
  }

  Widget _topic(BuildContext context, CurriculumTopic topic) {
    final c = RedesignColors.of(context);
    final p = widget.practice?[topic.id];
    final q = topic.questions;
    final started = p != null && p.seen > 0;
    final String caption;
    if (widget.practice == null) {
      caption = context.tr('$q questions', '$q টি প্রশ্ন');
    } else if (started) {
      final done = p.seen.clamp(0, q);
      caption = context.tr('$done of $q done · ${p.accuracy}% right',
          '$q টির মধ্যে $done টি শেষ · ${p.accuracy}% সঠিক');
    } else {
      caption = context.tr('0 of $q · new', '$q টির মধ্যে 0 · নতুন');
    }
    final (color, ink, icon) = switch (started ? p.level : 'new') {
      'mastered' => (
          c.successContainer,
          c.successText,
          Icons.check_circle_rounded
        ),
      'strong' => (
          c.successContainer,
          c.successText,
          Icons.trending_up_rounded
        ),
      'learning' => (
          c.warningContainer,
          c.warningText,
          Icons.timelapse_rounded
        ),
      'weak' => (c.errorContainer, c.errorText, Icons.trending_down_rounded),
      _ => (c.surfaceCard, c.textLink, Icons.menu_book_outlined),
    };
    return RedesignBlock(
      icon: icon,
      title: topic.label(bangla: AppStrings.of(context).isBangla),
      caption: caption,
      color: color,
      ink: ink,
      // The same count as the caption; mastery is on Progress.
      progress: started && p.seen < q ? p.seen / q : null,
      onTap: () => widget.onStartTopic?.call(topic),
    );
  }
}

class _SubjectChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SubjectChip(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? c.surfacePlumSoft : c.surfaceCard,
        shape: StadiumBorder(
          side: BorderSide(
              color: selected ? c.textBrand : c.borderDefault,
              width: selected ? 1.5 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(
              label,
              style: RedesignTypography.labelButton(
                      selected ? c.textBrand : c.textSecondary)
                  .copyWith(fontSize: 13),
            ),
          ),
        ),
      ),
    );
  }
}
