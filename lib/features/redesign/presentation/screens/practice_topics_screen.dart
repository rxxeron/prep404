import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/learning_insights_repository.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/prep_skeleton.dart';
import '../../../../core/widgets/redesign_components.dart';
import '../../learner_refresh.dart';
import '../widgets/topic_blocks.dart';
import 'practice_session_screen.dart';

typedef MoreDestination = ({String label, IconData icon, String route});

/// The rest of the learner app, listed in the Practice tab and the sidebar.
List<MoreDestination> moreDestinations(BuildContext context) => [
      (
        label: context.tr('Adaptive plan', 'অ্যাডাপ্টিভ প্ল্যান'),
        icon: Icons.trending_up_rounded,
        route: AppRoutes.dashboardPlan,
      ),
      (
        label: context.tr('Universities', 'বিশ্ববিদ্যালয়'),
        icon: Icons.account_balance_outlined,
        route: AppRoutes.dashboardBank,
      ),
      (
        label: context.tr('Live exams', 'লাইভ পরীক্ষা'),
        icon: Icons.bolt_rounded,
        route: AppRoutes.dashboardLive,
      ),
      (
        label: context.tr('Exam history', 'পরীক্ষার ইতিহাস'),
        icon: Icons.history_rounded,
        route: AppRoutes.dashboardHistory,
      ),
      (
        label: context.tr('Rankings', 'র‍্যাঙ্কিং'),
        icon: Icons.emoji_events_outlined,
        route: AppRoutes.dashboardRanks,
      ),
      (
        label: context.tr('1v1 battle', '১ বনাম ১ ব্যাটল'),
        icon: Icons.sports_kabaddi_rounded,
        route: AppRoutes.battle,
      ),
      (
        label: context.tr('My classes', 'আমার ক্লাস'),
        icon: Icons.groups_rounded,
        route: AppRoutes.myClasses,
      ),
    ];

/// L01 Practice · subjects, then the topics that have questions.
class RedesignPracticeTopicsScreen extends StatefulWidget {
  final LearningInsightsRepository? insights;
  final ValueChanged<CurriculumTopic>? onStartTopic;
  final ValueChanged<PracticeRequest>? onStartCustomPractice;

  /// Opens another part of the app by route.
  final ValueChanged<String>? onOpen;

  const RedesignPracticeTopicsScreen({
    super.key,
    this.insights,
    this.onStartTopic,
    this.onStartCustomPractice,
    this.onOpen,
  });

  @override
  State<RedesignPracticeTopicsScreen> createState() =>
      _RedesignPracticeTopicsScreenState();
}

class _RedesignPracticeTopicsScreenState
    extends State<RedesignPracticeTopicsScreen> {
  late final _insights = widget.insights ?? LearningInsightsRepository();
  List<CurriculumTopic>? _topics;

  /// null while unknown: a topic is never called "new" on a failed request.
  Map<int, TopicPractice>? _practice;
  bool _loading = false;

  int _generation = 0;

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

  Future<void> _load({bool refresh = false}) async {
    final generation = ++_generation;
    setState(() => _loading = true);
    final (topics, practice) = await (
      _insights.fetchCurriculum(refresh: refresh),
      _insights.fetchPracticeMap()
    ).wait;
    if (!mounted || generation != _generation) return;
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
    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 680;
      return RefreshIndicator(
        onRefresh: () => _load(refresh: true),
        color: c.actionPrimary,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
              wide ? 32 : 20, wide ? 24 : 16, wide ? 32 : 20, 96),
          children: [
            Text(context.tr('Practice', 'অনুশীলন'),
                style: RedesignTypography.displayH2(c.textPrimary)),
            const SizedBox(height: RedesignSpacing.s12),
            if (topics == null)
              _loading
                  ? const PrepInlineSkeleton(count: 5)
                  : RedesignRetry(
                      title: context.tr('Couldn’t load the topics',
                          'টপিকগুলো লোড করা গেল না'),
                      message: context.tr(
                          'Check your connection and try again.',
                          'ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করো।'),
                      action: context.tr('Try again', 'আবার চেষ্টা করো'),
                      onRetry: _load,
                    )
            else
              TopicBlocks(
                topics: topics,
                practice: _practice,
                wide: wide,
                onStartTopic: widget.onStartTopic,
                onStartCustomPractice: widget.onStartCustomPractice == null
                    ? null
                    : (selected, count) {
                        final bangla = AppStrings.of(context).isBangla;
                        final request = _buildCustomRequest(
                          context,
                          selected,
                          count,
                          bangla: bangla,
                        );
                        widget.onStartCustomPractice!(request);
                      },
              ),
            const SizedBox(height: RedesignSpacing.s24),
            Text(context.tr('MORE WAYS TO PRACTISE', 'আরও অনুশীলন'),
                style: RedesignTypography.labelOverline(c.textBrand)),
            const SizedBox(height: RedesignSpacing.s12),
            RedesignBlockGrid(children: [
              for (final m in moreDestinations(context))
                RedesignBlock(
                  icon: m.icon,
                  title: m.label,
                  onTap: () => widget.onOpen?.call(m.route),
                ),
            ]),
          ],
        ),
      );
    });
  }

  PracticeRequest _buildCustomRequest(
    BuildContext context,
    List<CurriculumTopic> selected,
    int questionCount, {
    required bool bangla,
  }) {
    if (selected.length == 1) {
      final t = selected.first;
      return PracticeRequest.topic(
        t.id,
        '${t.subjectName} · ${t.label(bangla: bangla)}',
        size: questionCount,
      );
    }
    final ids = selected.map((t) => t.id).take(20).toList();
    final uniqueChapters = selected
        .map((t) => t.chapterLabel(bangla: bangla))
        .where((name) => name.isNotEmpty)
        .toSet();
    final uniqueSubjects = selected.map((t) => t.subjectName).toSet();
    final String title;
    if (uniqueChapters.length == 1 && uniqueSubjects.length == 1) {
      title = '${uniqueSubjects.first} · ${uniqueChapters.first}';
    } else if (uniqueSubjects.length == 1) {
      title = context.tr(
        '${uniqueSubjects.first} · Custom (${ids.length} topics)',
        '${uniqueSubjects.first} · কাস্টম (${ids.length} টপিক)',
      );
    } else {
      title = context.tr(
        'Custom Practice (${ids.length} topics)',
        'কাস্টম অনুশীলন (${ids.length} টপিক)',
      );
    }
    return PracticeRequest.mixed(ids, title, size: questionCount);
  }
}
