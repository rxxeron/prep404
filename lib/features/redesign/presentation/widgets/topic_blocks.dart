import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/learning_insights_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/redesign_components.dart';

/// HSC Subject → Paper (1st / 2nd Paper) → Chapter-wise topic blocks,
/// coloured by how well the learner knows each topic, with optional
/// 1-tap chapter practice and multi-topic custom practice builder.
class TopicBlocks extends StatefulWidget {
  /// The topics on screen: a search may have left some out.
  final List<CurriculumTopic> topics;

  /// Every topic that can be picked, so a pick survives a search. Defaults to
  /// [topics].
  final List<CurriculumTopic>? pickable;

  /// null while unknown: a topic is never called "new" on a failed request.
  final Map<int, TopicPractice>? practice;
  final bool wide;
  final ValueChanged<CurriculumTopic>? onStartTopic;
  final void Function(List<CurriculumTopic> selectedTopics, int questionCount)?
      onStartCustomPractice;

  /// Opens ready to pick topics. Leaving that mode is then up to the page.
  final VoidCallback? onExitCustom;

  const TopicBlocks({
    super.key,
    required this.topics,
    this.pickable,
    required this.practice,
    required this.wide,
    this.onStartTopic,
    this.onStartCustomPractice,
    this.onExitCustom,
  });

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

  /// Where a subject stands in every list of subjects.
  static int subjectRank(String code) {
    final i = _subjectOrder.indexOf(code);
    return i < 0 ? _subjectOrder.length : i;
  }

  @override
  State<TopicBlocks> createState() => _TopicBlocksState();
}

class _TopicBlocksState extends State<TopicBlocks> {
  static const _maxCustomTopics = 20;
  static const _questionCounts = [10, 20, 30, 50];

  String? _subject;
  int? _selectedPaper; // null = all papers, 1 = 1st Paper, 2 = 2nd Paper
  final Set<String> _collapsedChapters = <String>{};
  late bool _customMode = widget.onExitCustom != null;
  final Set<int> _selectedTopicIds = <int>{};
  int _questionCount = 20;

  void _toggleTopicSelection(int topicId) {
    setState(() {
      if (_selectedTopicIds.contains(topicId)) {
        _selectedTopicIds.remove(topicId);
      } else if (_selectedTopicIds.length < _maxCustomTopics) {
        _selectedTopicIds.add(topicId);
      }
    });
  }

  void _toggleChapterSelection(List<CurriculumTopic> chapterTopics) {
    final ids = chapterTopics.map((t) => t.id).toList();
    final allSelected = ids.every(_selectedTopicIds.contains);
    setState(() {
      if (allSelected) {
        _selectedTopicIds.removeAll(ids);
      } else {
        for (final id in ids) {
          if (_selectedTopicIds.length >= _maxCustomTopics) break;
          _selectedTopicIds.add(id);
        }
      }
    });
  }

  void _launchCustomPractice() {
    final callback = widget.onStartCustomPractice;
    if (callback == null || _selectedTopicIds.isEmpty) return;
    final selected = [
      for (final t in widget.pickable ?? widget.topics)
        if (_selectedTopicIds.contains(t.id)) t,
    ];
    if (selected.isEmpty) return;
    callback(selected, _questionCount);
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final isBangla = AppStrings.of(context).isBangla;

    final subjects = {
      for (final t in widget.topics) t.subjectCode: t.subjectName
    }.entries.toList()
      ..sort((a, b) => TopicBlocks.subjectRank(a.key)
          .compareTo(TopicBlocks.subjectRank(b.key)));
    // A search can take the chosen subject out of the list.
    final subject = subjects.any((s) => s.key == _subject)
        ? _subject
        : subjects.firstOrNull?.key;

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
        if (chips.length < 2)
          const SizedBox.shrink()
        else if (widget.wide)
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

        // HSC Paper selector + Custom Practice Builder toggle.
        if (papers.length > 1 || widget.onStartCustomPractice != null) ...[
          if (chips.length > 1) const SizedBox(height: RedesignSpacing.s12),
          Wrap(
            spacing: RedesignSpacing.s8,
            runSpacing: RedesignSpacing.s8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (papers.length > 1) ...[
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
              if (widget.onStartCustomPractice != null)
                _FilterChip(
                  label: _customMode
                      ? context.tr('Exit Custom Builder', 'কাস্টম মোড বন্ধ')
                      : context.tr('Custom Practice', 'কাস্টম প্র্যাকটিস'),
                  icon: _customMode
                      ? Icons.close_rounded
                      : Icons.tune_rounded,
                  selected: _customMode,
                  compact: true,
                  onTap: widget.onExitCustom ??
                      () => setState(() {
                            _customMode = !_customMode;
                            if (!_customMode) _selectedTopicIds.clear();
                          }),
                ),
            ],
          ),
        ],

        if (_customMode && widget.onStartCustomPractice != null) ...[
          const SizedBox(height: RedesignSpacing.s12),
          _buildCustomPracticeBar(context, c),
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

  Widget _buildCustomPracticeBar(BuildContext context, RedesignColors c) {
    final count = _selectedTopicIds.length;
    return Container(
      padding: const EdgeInsets.all(RedesignSpacing.s16),
      decoration: BoxDecoration(
        color: c.surfacePlumSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.textBrand.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.tune_rounded, size: 18, color: c.textBrand),
              const SizedBox(width: RedesignSpacing.s8),
              Expanded(
                child: Text(
                  count == 0
                      ? context.tr(
                          'Pick chapters or topics (up to $_maxCustomTopics)',
                          'সর্বোচ্চ $_maxCustomTopicsটি অধ্যায় বা টপিক বাছাই করো',
                        )
                      : context.tr(
                          '$count of $_maxCustomTopics topics selected',
                          '$_maxCustomTopicsটির মধ্যে $countটি টপিক বাছাই করা হয়েছে',
                        ),
                  style: RedesignTypography.bodyRegular(c.textPrimary)
                      .copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              if (count > 0)
                TextButton(
                  onPressed: () => setState(_selectedTopicIds.clear),
                  child: Text(
                    context.tr('Clear', 'মুছো'),
                    style: RedesignTypography.bodyCaption(c.textBrand)
                        .copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
          const SizedBox(height: RedesignSpacing.s12),
          Wrap(
            spacing: RedesignSpacing.s8,
            runSpacing: RedesignSpacing.s8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                context.tr('Questions:', 'প্রশ্ন সংখ্যা:'),
                style: RedesignTypography.bodyCaption(c.textSecondary)
                    .copyWith(fontWeight: FontWeight.w600),
              ),
              for (final q in _questionCounts)
                _FilterChip(
                  label: '$q',
                  selected: _questionCount == q,
                  compact: true,
                  onTap: () => setState(() => _questionCount = q),
                ),
              const SizedBox(width: RedesignSpacing.s4),
              FilledButton.icon(
                onPressed: count > 0 ? _launchCustomPractice : null,
                style: FilledButton.styleFrom(
                  backgroundColor: c.actionPrimary,
                  foregroundColor: c.textOnPrimary,
                  disabledBackgroundColor: c.neutralTrack,
                  disabledForegroundColor: c.textMuted,
                  padding: const EdgeInsets.symmetric(
                    horizontal: RedesignSpacing.s16,
                    vertical: RedesignSpacing.s12,
                  ),
                  shape: const StadiumBorder(),
                ),
                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                label: Text(
                  context.tr(
                    'Start Practice ($_questionCount Qs)',
                    'অনুশীলন শুরু ($_questionCount প্রশ্ন)',
                  ),
                  style: RedesignTypography.labelButton(
                    count > 0 ? c.textOnPrimary : c.textMuted,
                  ).copyWith(fontSize: 13.5),
                ),
              ),
            ],
          ),
        ],
      ),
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

      final allChapterSelected =
          list.isNotEmpty && list.every((t) => _selectedTopicIds.contains(t.id));
      final someChapterSelected =
          !allChapterSelected && list.any((t) => _selectedTopicIds.contains(t.id));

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
                  side: BorderSide(
                    color: (_customMode && (allChapterSelected || someChapterSelected))
                        ? c.textBrand
                        : c.borderDefault,
                    width: (_customMode && (allChapterSelected || someChapterSelected))
                        ? 1.5
                        : 1,
                  ),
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
                        if (_customMode) ...[
                          Checkbox(
                            tristate: true,
                            value: allChapterSelected
                                ? true
                                : (someChapterSelected ? null : false),
                            activeColor: c.textBrand,
                            onChanged: (_) => _toggleChapterSelection(list),
                          ),
                          const SizedBox(width: RedesignSpacing.s4),
                        ],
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
                        if (!_customMode &&
                            widget.onStartCustomPractice != null &&
                            totalQuestions > 0) ...[
                          TextButton(
                            onPressed: () => widget.onStartCustomPractice!(
                              list.take(_maxCustomTopics).toList(),
                              totalQuestions.clamp(1, 15),
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: c.textBrand,
                              padding: const EdgeInsets.symmetric(
                                horizontal: RedesignSpacing.s12,
                                vertical: RedesignSpacing.s8,
                              ),
                            ),
                            child: Text(
                              context.tr('Practice chapter', 'অধ্যায় অনুশীলন'),
                              style: RedesignTypography.bodyCaption(c.textBrand)
                                  .copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: RedesignSpacing.s4),
                        ],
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
    final selectedInCustom =
        _customMode && _selectedTopicIds.contains(topic.id);
    final (color, ink, icon) = selectedInCustom
        ? (
            c.surfacePlumSoft,
            c.textBrand,
            Icons.check_box_rounded,
          )
        : _customMode
            ? (
                c.surfaceCard,
                c.textSecondary,
                Icons.check_box_outline_blank_rounded,
              )
            : switch (started ? p.level : 'new') {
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
                'weak' => (
                    c.errorContainer,
                    c.errorText,
                    Icons.trending_down_rounded
                  ),
                _ => (c.surfaceCard, c.textLink, Icons.menu_book_outlined),
              };
    return RedesignBlock(
      icon: icon,
      title: topic.label(bangla: AppStrings.of(context).isBangla),
      caption: caption,
      color: color,
      ink: ink,
      // The same count as the caption; mastery is on Progress.
      progress: !_customMode && started && p.seen < q ? p.seen / q : null,
      onTap: _customMode
          ? () => _toggleTopicSelection(topic.id)
          : () => widget.onStartTopic?.call(topic),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    this.icon,
    required this.selected,
    this.compact = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final fg = selected ? c.textBrand : c.textPrimary;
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
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: compact ? 15 : 17, color: fg),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: RedesignTypography.bodyRegular(fg).copyWith(
                    fontSize: compact ? 13 : null,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
