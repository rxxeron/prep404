import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/learning_insights_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/redesign_components.dart';

/// HSC Subject → Paper (1st / 2nd Paper) → Chapter-wise topic blocks,
/// coloured by how well the learner knows each topic.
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
    'ict',
    'english',
    'bangla',
  ];

  String? _subject;
  int? _selectedPaper; // null = all papers, 1 = 1st Paper, 2 = 2nd Paper
  final Set<String> _collapsedChapters = <String>{};

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final isBangla = AppStrings.of(context).isBangla;

    int rank(String code) {
      final i = _subjectOrder.indexOf(code);
      return i < 0 ? _subjectOrder.length : i;
    }

    final subjects = {
      for (final t in widget.topics) t.subjectCode: t.subjectName
    }.entries.toList()
      ..sort((a, b) => rank(a.key).compareTo(rank(b.key)));
    final subject = _subject ?? subjects.firstOrNull?.key;

    final subjectTopics = [
      for (final t in widget.topics)
        if (t.subjectCode == subject) t,
    ];

    final papers = {
      for (final t in subjectTopics)
        if (t.paper != null) t.paper!,
    }.toList()
      ..sort();
    final activePaper =
        _selectedPaper != null && papers.contains(_selectedPaper)
            ? _selectedPaper
            : null;

    final filteredTopics = [
      for (final t in subjectTopics)
        if (activePaper == null || t.paper == activePaper) t,
    ];

    final chips = [
      for (final s in subjects)
        _FilterChip(
          label: s.value,
          selected: s.key == subject,
          onTap: () => setState(() {
            _subject = s.key;
            _selectedPaper = null;
          }),
        ),
    ];

    final hasChapterInfo =
        filteredTopics.any((t) => t.chapterName.isNotEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Subject row: wraps on desktop, scrolls on phone.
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

        // HSC Paper selector (1st Paper / 2nd Paper) when the subject has multiple papers.
        if (papers.length > 1) ...[
          const SizedBox(height: RedesignSpacing.s12),
          Wrap(
            spacing: RedesignSpacing.s8,
            runSpacing: RedesignSpacing.s8,
            children: [
              _FilterChip(
                label: context.tr('All Papers', 'সব পত্র'),
                selected: activePaper == null,
                compact: true,
                onTap: () => setState(() => _selectedPaper = null),
              ),
              for (final p in papers)
                _FilterChip(
                  label: p == 1
                      ? context.tr('1st Paper', '১ম পত্র')
                      : context.tr('2nd Paper', '২য় পত্র'),
                  selected: activePaper == p,
                  compact: true,
                  onTap: () => setState(() => _selectedPaper = p),
                ),
            ],
          ),
        ],

        const SizedBox(height: RedesignSpacing.s16),

        if (!hasChapterInfo)
          RedesignBlockGrid(children: [
            for (final t in filteredTopics) _topic(context, t),
          ])
        else
          ..._buildChapterSections(context, c, filteredTopics, isBangla),
      ],
    );
  }

  List<Widget> _buildChapterSections(
    BuildContext context,
    RedesignColors c,
    List<CurriculumTopic> topics,
    bool isBangla,
  ) {
    final grouped = <String, List<CurriculumTopic>>{};
    for (final t in topics) {
      final key = t.chapterId != null
          ? 'ch_${t.chapterId}'
          : 'ch_${t.paper ?? 0}_${t.chapterName}';
      grouped.putIfAbsent(key, () => []).add(t);
    }

    final sections = <Widget>[];
    for (final entry in grouped.entries) {
      final key = entry.key;
      final list = entry.value;
      final first = list.first;
      final collapsed = _collapsedChapters.contains(key);
      final totalQuestions =
          list.fold<int>(0, (sum, item) => sum + item.questions);
      final chapterTitle = first.chapterLabel(bangla: isBangla).isNotEmpty
          ? first.chapterLabel(bangla: isBangla)
          : context.tr('General', 'সাধারণ');
      final paperTag = first.paper == 1
          ? context.tr('1st Paper', '১ম পত্র')
          : first.paper == 2
              ? context.tr('2nd Paper', '২য় পত্র')
              : null;

      sections.add(
        Padding(
          padding: const EdgeInsets.only(bottom: RedesignSpacing.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Material(
                color: c.surfaceCard,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: c.borderDefault),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => setState(() {
                    if (collapsed) {
                      _collapsedChapters.remove(key);
                    } else {
                      _collapsedChapters.add(key);
                    }
                  }),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: RedesignSpacing.s16,
                      vertical: RedesignSpacing.s12,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (paperTag != null) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: c.surfacePlumSoft,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    paperTag,
                                    style: RedesignTypography.bodyCaption(
                                      c.textBrand,
                                    ).copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                const SizedBox(height: 4),
                              ],
                              Text(
                                chapterTitle,
                                style:
                                    RedesignTypography.displayH3(c.textPrimary),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                context.tr(
                                  '${list.length} ${list.length == 1 ? 'topic' : 'topics'} · $totalQuestions questions',
                                  '${list.length} টি টপিক · $totalQuestions টি প্রশ্ন',
                                ),
                                style: RedesignTypography.bodyCaption(
                                  c.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          collapsed
                              ? Icons.expand_more_rounded
                              : Icons.expand_less_rounded,
                          color: c.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (!collapsed) ...[
                const SizedBox(height: RedesignSpacing.s12),
                RedesignBlockGrid(children: [
                  for (final t in list) _topic(context, t),
                ]),
              ],
            ],
          ),
        ),
      );
    }
    return sections;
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

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    this.compact = false,
    required this.onTap,
  });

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
            padding: EdgeInsets.symmetric(
              horizontal: compact ? RedesignSpacing.s12 : RedesignSpacing.s16,
              vertical: compact ? RedesignSpacing.s8 : RedesignSpacing.s12,
            ),
            child: Text(
              label,
              style: RedesignTypography.bodyRegular(
                selected ? c.textBrand : c.textPrimary,
              ).copyWith(
                fontSize: compact ? 13 : null,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
