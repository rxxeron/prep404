import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/learning_insights_repository.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/redesign_components.dart';
import '../../learner_refresh.dart';

typedef MoreDestination = ({String label, IconData icon, String route});

/// The rest of the learner app, listed in the Practice tab and the sidebar.
List<MoreDestination> moreDestinations(BuildContext context) => [
      (
        label: context.tr('Live exams', 'লাইভ পরীক্ষা'),
        icon: Icons.timer_outlined,
        route: AppRoutes.dashboardLive,
      ),
      (
        label: context.tr('Question bank', 'প্রশ্নব্যাংক'),
        icon: Icons.library_books_outlined,
        route: AppRoutes.dashboardBank,
      ),
      (
        label: context.tr('Exam history', 'পরীক্ষার ইতিহাস'),
        icon: Icons.history_rounded,
        route: AppRoutes.dashboardHistory,
      ),
      (
        label: context.tr('Study plan', 'পড়ার পরিকল্পনা'),
        icon: Icons.map_outlined,
        route: AppRoutes.dashboardPlan,
      ),
      (
        label: context.tr('Rankings', 'র‍্যাঙ্কিং'),
        icon: Icons.leaderboard_outlined,
        route: AppRoutes.dashboardRanks,
      ),
      (
        label: context.tr('1v1 battle', '১ বনাম ১ ব্যাটল'),
        icon: Icons.bolt_rounded,
        route: AppRoutes.battle,
      ),
    ];

/// L01 Practice · subjects, then the topics that have questions.
class RedesignPracticeTopicsScreen extends StatefulWidget {
  final LearningInsightsRepository? insights;
  final ValueChanged<CurriculumTopic>? onStartTopic;

  /// Opens another part of the app by route.
  final ValueChanged<String>? onOpen;

  const RedesignPracticeTopicsScreen({
    super.key,
    this.insights,
    this.onStartTopic,
    this.onOpen,
  });

  @override
  State<RedesignPracticeTopicsScreen> createState() =>
      _RedesignPracticeTopicsScreenState();
}

class _RedesignPracticeTopicsScreenState
    extends State<RedesignPracticeTopicsScreen> {
  static const _subjectOrder = [
    'physics',
    'chemistry',
    'higher_mathematics',
    'general_mathematics',
    'biology',
    'english',
    'bangla',
  ];

  late final _insights = widget.insights ?? LearningInsightsRepository();
  List<CurriculumTopic>? _topics;

  /// null while unknown: a topic is never called "new" on a failed request.
  Map<int, TopicPractice>? _practice;
  bool _loading = false;
  String? _subject;

  @override
  void initState() {
    super.initState();
    LearnerRefresh.revision.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    LearnerRefresh.revision.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final (topics, practice) =
        await (_insights.fetchCurriculum(), _insights.fetchPracticeMap()).wait;
    if (!mounted) return;
    setState(() {
      _loading = false;
      _topics = topics ?? _topics;
      if (practice != null) {
        _practice = {for (final p in practice) p.topicId: p};
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final topics = _topics;
    if (topics == null) {
      return _loading
          ? Center(child: CircularProgressIndicator(color: c.actionPrimary))
          : RedesignRetry(
              title: context.tr(
                  'Couldn’t load the topics', 'টপিকগুলো লোড করা গেল না'),
              message: context.tr('Check your connection and try again.',
                  'ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করো।'),
              action: context.tr('Try again', 'আবার চেষ্টা করো'),
              onRetry: _load,
            );
    }

    int rank(String code) {
      final i = _subjectOrder.indexOf(code);
      return i < 0 ? _subjectOrder.length : i;
    }

    final subjects = {for (final t in topics) t.subjectCode: t.subjectName}
        .entries
        .toList()
      ..sort((a, b) => rank(a.key).compareTo(rank(b.key)));
    final subject = _subject ?? subjects.firstOrNull?.key;
    final shown = topics.where((t) => t.subjectCode == subject);

    final chips = [
      for (final s in subjects)
        _SubjectChip(
          label: s.value,
          selected: s.key == subject,
          onTap: () => setState(() => _subject = s.key),
        ),
    ];

    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 680;
      return RefreshIndicator(
        onRefresh: _load,
        color: c.actionPrimary,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
              wide ? 32 : 20, wide ? 24 : 16, wide ? 32 : 20, 96),
          children: [
            Text(context.tr('Practice', 'অনুশীলন'),
                style: RedesignTypography.displayH2(c.textPrimary)),
            const SizedBox(height: RedesignSpacing.s12),
            // One row that scrolls on a phone; a mouse can't swipe, so it wraps there.
            if (wide)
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
            for (final t in shown)
              Padding(
                padding: const EdgeInsets.only(bottom: RedesignSpacing.s12),
                child: _TopicCard(
                  topic: t,
                  practice: _practice?[t.id],
                  known: _practice != null,
                  onTap: () => widget.onStartTopic?.call(t),
                ),
              ),
            const SizedBox(height: RedesignSpacing.s12),
            Text(context.tr('MORE WAYS TO PRACTISE', 'আরও অনুশীলন'),
                style: RedesignTypography.labelOverline(c.textBrand)),
            const SizedBox(height: RedesignSpacing.s12),
            for (final m in moreDestinations(context))
              Padding(
                padding: const EdgeInsets.only(bottom: RedesignSpacing.s8),
                child: RedesignLinkRow(
                  icon: m.icon,
                  label: m.label,
                  onTap: () => widget.onOpen?.call(m.route),
                ),
              ),
          ],
        ),
      );
    });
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

class _TopicCard extends StatelessWidget {
  final CurriculumTopic topic;
  final TopicPractice? practice;
  final bool known;
  final VoidCallback onTap;

  const _TopicCard({
    required this.topic,
    required this.practice,
    required this.known,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final p = practice;
    final q = topic.questions;
    final started = p != null && p.seen > 0;
    final String caption;
    if (!known) {
      caption = context.tr('$q questions', '$q টি প্রশ্ন');
    } else if (started) {
      final done = p.seen.clamp(0, q);
      caption = context.tr('$done of $q done · ${p.accuracy}% right',
          '$q টির মধ্যে $done টি শেষ · ${p.accuracy}% সঠিক');
    } else {
      caption = context.tr('0 of $q · new', '$q টির মধ্যে 0 · নতুন');
    }

    return Material(
      color: c.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(RedesignRadii.lg),
        side: BorderSide(color: c.borderDefault),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(RedesignSpacing.s16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      topic.label(bangla: AppStrings.of(context).isBangla),
                      style: RedesignTypography.labelButton(c.textPrimary),
                    ),
                    const SizedBox(height: RedesignSpacing.s4),
                    Text(caption,
                        style: RedesignTypography.bodyCaption(c.textSecondary)),
                    // The same count as the caption; mastery is on Progress.
                    if (started && p.seen < q) ...[
                      const SizedBox(height: RedesignSpacing.s12),
                      RedesignProgressBar(value: p.seen / q),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: RedesignSpacing.s12),
              if (p?.level == 'mastered')
                Icon(Icons.check_circle_rounded, color: c.successText)
              else
                Icon(Icons.chevron_right_rounded, color: c.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
