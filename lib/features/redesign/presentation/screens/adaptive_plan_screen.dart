import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/models/university_target.dart';
import '../../../../core/models/user_profile.dart';
import '../../../../core/repositories/learning_insights_repository.dart';
import '../../../../core/repositories/plan_repository.dart';
import '../../../../core/repositories/v2_redesign_repository.dart';
import '../../../../core/services/university_roadmap_service.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/prep_skeleton.dart';
import '../../../../core/widgets/redesign_components.dart';
import '../../../../core/widgets/university_logo.dart';
import '../../adaptive_plan.dart';
import '../../learner_refresh.dart';
import 'milestone_check_screen.dart';
import '../widgets/plan_levels.dart';
import '../widgets/plan_stages.dart';
import '../widgets/topic_blocks.dart';
import '../../../../core/widgets/feature_gate.dart';

/// The adaptive plan: countdown to the nearest announced exam, today's steps
/// and the topic map. Everything comes from the learner's own results and the
/// official exam dates; nothing is estimated.
class AdaptivePlanScreen extends StatefulWidget {
  final UserProfile? profile;
  final V2RedesignRepository? repository;
  final LearningInsightsRepository? insights;
  final PlanRepository? plans;

  /// Completes when the learner is back from the starting test.
  final Future<void> Function()? onOpenStartTest;
  final Future<void> Function(TodayNextStep step)? onStartNextStep;
  final ValueChanged<CurriculumTopic>? onStartTopic;
  final VoidCallback? onOpenReview;
  final ValueChanged<TodayGoal>? onOpenGoalPicker;
  final ValueChanged<PrivateUniversity>? onOpenUniversity;

  const AdaptivePlanScreen({
    super.key,
    this.profile,
    this.repository,
    this.insights,
    this.plans,
    this.onOpenStartTest,
    this.onStartNextStep,
    this.onStartTopic,
    this.onOpenReview,
    this.onOpenGoalPicker,
    this.onOpenUniversity,
  });

  @override
  State<AdaptivePlanScreen> createState() => _AdaptivePlanScreenState();
}

class _AdaptivePlanScreenState extends State<AdaptivePlanScreen> {
  late final _repo = widget.repository ?? V2RedesignRepository();
  late final _insights = widget.insights ?? LearningInsightsRepository();
  late final _plans = widget.plans ?? PlanRepository();
  TodaySnapshot? _today;

  /// null while unknown, so that a lost connection never reads as "no plan".
  ({LearnerPlan? plan})? _plan;

  /// A starting test that was paused half way.
  StartTest? _open;
  List<CurriculumTopic>? _topics;
  Map<int, TopicPractice>? _practice;
  bool _loading = false;
  bool _starting = false;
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
    final (today, topics, practice, plan, last) = await (
      _repo.fetchToday(),
      _insights.fetchCurriculum(refresh: refresh),
      _insights.fetchPracticeMap(),
      _plans.fetchPlan(),
      _plans.fetchTest(),
    ).wait;
    if (!mounted || generation != _generation) return;
    setState(() {
      _loading = false;
      // The built-in fallback has no day: it is not this learner's data.
      if (today.day.isNotEmpty) _today = today;
      _topics = topics ?? _topics;
      _plan = plan ?? _plan;
      if (last != null) {
        _open = last.test?.question == null ? null : last.test;
      }
      if (practice != null) {
        _practice = {for (final p in practice) p.topicId: p};
      }
    });
  }

  Future<void> _openStartTest() async {
    await widget.onOpenStartTest?.call();
    // Paused half way, or finished: both change what is shown here.
    if (mounted) await _load();
  }

  Future<void> _openCheck(LearnerPlan plan, PlanStage stage) =>
      Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
        builder: (_) => MilestoneCheckScreen(
            examCode: plan.examCode,
            stage: stage,
            repository: _plans,
            insights: _insights),
      ));

  Future<void> _start(PlanStep step) async {
    switch (step.kind) {
      case PlanStepKind.review:
        widget.onOpenReview?.call();
      case PlanStepKind.weakTopic || PlanStepKind.newTopic:
        widget.onStartTopic?.call(step.topic!);
      case PlanStepKind.nextStep:
        if (_starting) return;
        _starting = true;
        try {
          await widget.onStartNextStep?.call(_today!.nextStep);
        } finally {
          _starting = false;
        }
    }
  }

  String _date(DateTime d) {
    final weekdays = context
        .tr('Mon,Tue,Wed,Thu,Fri,Sat,Sun', 'সোম,মঙ্গল,বুধ,বৃহঃ,শুক্র,শনি,রবি')
        .split(',');
    final months = context
        .tr('Jan,Feb,Mar,Apr,May,Jun,Jul,Aug,Sep,Oct,Nov,Dec',
            'জানু,ফেব্রু,মার্চ,এপ্রিল,মে,জুন,জুলাই,আগস্ট,সেপ্টে,অক্টো,নভে,ডিসে')
        .split(',');
    return '${weekdays[d.weekday - 1]}, ${d.day} ${months[d.month - 1]} ${d.year}';
  }

  String _daysLeft(int days) => days == 0
      ? context.tr('Today', 'আজ')
      : context.tr('$days ${days == 1 ? 'day' : 'days'}', '$days দিন');

  Widget _hero(RedesignColors c, AnnouncedExam? exam, TodayGoal goal) {
    final soft = c.textOnDark.withValues(alpha: 0.86);
    return Material(
      borderRadius: BorderRadius.circular(RedesignRadii.lg),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        padding: const EdgeInsets.all(RedesignSpacing.s20),
        // Dark enough at both ends for white text.
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF542747), Color(0xFF7A3667), Color(0xFFB23F12)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              exam == null
                  ? context.tr('YOUR ADMISSION TEST', 'তোমার ভর্তি পরীক্ষা')
                  : context.tr('${exam.university.code} ADMISSION TEST',
                      '${exam.university.code} ভর্তি পরীক্ষা'),
              style: RedesignTypography.labelOverline(c.accentSunshine),
            ),
            const SizedBox(height: RedesignSpacing.s4),
            Text(
              exam == null
                  ? context.tr(
                      'No date announced yet', 'তারিখ এখনও ঘোষণা হয়নি')
                  : _daysLeft(exam.days),
              style: RedesignTypography.displayH2(c.textOnDark)
                  .copyWith(fontSize: exam == null ? 22 : 34),
            ),
            const SizedBox(height: RedesignSpacing.s4),
            Text(
              exam == null
                  ? context.tr(
                      'The countdown starts when one of your target universities publishes its date.',
                      'তোমার কোনো টার্গেট বিশ্ববিদ্যালয় তারিখ জানালেই কাউন্টডাউন শুরু হবে।')
                  : [_date(exam.date), if (exam.time.isNotEmpty) exam.time]
                      .join(' · '),
              style: RedesignTypography.bodyRegular(soft),
            ),
            const SizedBox(height: RedesignSpacing.s12),
            InkWell(
              onTap: widget.onOpenGoalPicker == null
                  ? null
                  : () => widget.onOpenGoalPicker!(goal),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: RedesignSpacing.s8),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                              context.tr('Today’s goal', 'আজকের লক্ষ্য'),
                              style:
                                  RedesignTypography.labelButton(c.textOnDark)),
                        ),
                        Expanded(
                          child: Text(
                            textAlign: TextAlign.end,
                            context.tr(
                                '${goal.doneMinutes} of ${goal.dailyMinutes} min',
                                '${goal.dailyMinutes} মিনিটের ${goal.doneMinutes}'),
                            style: RedesignTypography.bodyRegular(soft),
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded,
                            size: 20, color: soft),
                      ],
                    ),
                    const SizedBox(height: RedesignSpacing.s8),
                    RedesignProgressBar(
                      value: goal.dailyMinutes > 0
                          ? goal.doneMinutes / goal.dailyMinutes
                          : 0,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _step(RedesignColors c, int number, PlanStep step) {
    final today = _today!;
    final next = today.nextStep;
    final topicName =
        step.topic?.label(bangla: AppStrings.of(context).isBangla);
    final mastery = step.practice?.mastery;
    final (title, why, icon, tint, ink) = switch (step.kind) {
      PlanStepKind.review => (
          context.tr(
              today.review.due == 1
                  ? 'Review 1 card'
                  : 'Review ${today.review.due} cards',
              '${today.review.due} টি কার্ড রিভিউ করো'),
          context.tr('Due today, so you remember them',
              'আজই করার সময়, যাতে মনে থাকে'),
          Icons.repeat_rounded,
          c.surfaceReviewSoft,
          c.textReview,
        ),
      PlanStepKind.nextStep => (
          next.title ??
              topicName ??
              switch (next.reason) {
                'getting_started' => context.tr(
                    'A ${next.questions}-question check-in',
                    '${next.questions} প্রশ্নের একটি চেক-ইন'),
                'last_mistakes' => context.tr(
                    'Fix your recent mistakes', 'সাম্প্রতিক ভুলগুলো ঠিক করো'),
                _ => context.tr('Mixed practice', 'মিশ্র অনুশীলন'),
              },
          switch (next.reason) {
            'getting_started' => context.tr('Your results pick the next topics',
                'ফল দেখে পরের টপিক ঠিক হবে'),
            'last_mistakes' =>
              context.tr('From your last mistakes', 'তোমার শেষ ভুলগুলো থেকে'),
            'plan' => context.tr(
                'First in your milestones', 'তোমার মাইলস্টোনের প্রথমটি'),
            'weak_topic' => context.tr(
                'Your weakest topic so far', 'এখন পর্যন্ত তোমার দুর্বল টপিক'),
            _ => context.tr('Picked for you today', 'আজ তোমার জন্য বাছাই করা'),
          },
          Icons.track_changes_rounded,
          c.surfacePrimarySoft,
          c.textLink,
        ),
      PlanStepKind.weakTopic => (
          topicName!,
          context.tr('Weak: $mastery% mastery', 'দুর্বল: $mastery% দক্ষতা'),
          Icons.trending_up_rounded,
          c.errorContainer,
          c.errorText,
        ),
      PlanStepKind.newTopic => (
          topicName!,
          context.tr('Not started yet', 'এখনও শুরু হয়নি'),
          Icons.explore_outlined,
          c.infoContainer,
          c.infoText,
        ),
    };
    // The first step is the one to tap now.
    final first = number == 1;
    return RedesignBlock(
      icon: icon,
      title: title,
      caption: why,
      footer: context.tr('Step $number · ${step.minutes} min',
          'ধাপ $number · ${step.minutes} মিনিট'),
      color: first ? c.actionPrimary : tint,
      ink: first ? c.textOnPrimary : ink,
      textColor: first ? c.textOnPrimary : null,
      onTap: () => _start(step),
    );
  }

  /// The way to a plan, for someone who has none yet.
  Widget _startCard(RedesignColors c) => Container(
        padding: const EdgeInsets.all(RedesignSpacing.s20),
        decoration: BoxDecoration(
          color: c.surfacePlumSoft,
          borderRadius: BorderRadius.circular(RedesignRadii.lg),
          border: Border.all(color: c.textBrand.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.tr('Find your starting point', 'শুরুটা কোথায়, দেখো'),
                style: RedesignTypography.displayH3(c.textPrimary)),
            const SizedBox(height: RedesignSpacing.s8),
            Text(
                _open != null
                    ? context.tr(
                        '${_open!.answered} of ${_open!.questions} questions are done. Go on where you stopped, and your plan is ready after the last one.',
                        '${_open!.questions}টির মধ্যে ${_open!.answered}টি প্রশ্ন শেষ। যেখানে থেমেছিলে সেখান থেকে চালিয়ে যাও, শেষ হলেই তোমার প্ল্যান তৈরি।')
                    : context.tr(
                        'A short test puts the topics where you can win most marks first. No negative marking, no rank.',
                        'ছোট একটা টেস্ট দাও, যে টপিকে সবচেয়ে বেশি নম্বর বাড়বে সেগুলো আগে আসবে। নেগেটিভ মার্কিং নেই, র‍্যাঙ্কও নেই।'),
                style: RedesignTypography.bodyRegular(c.textPrimary)),
            const SizedBox(height: RedesignSpacing.s16),
            RedesignButton(
              label: _open == null
                  ? context.tr('Take the starting test', 'স্টার্টিং টেস্ট দাও')
                  : context.tr('Go on with the test', 'টেস্ট চালিয়ে যাও'),
              expand: false,
              onPressed: _openStartTest,
            ),
          ],
        ),
      );

  Widget _milestone(RedesignColors c, PlanMilestone m, CurriculumTopic topic) {
    final bangla = AppStrings.of(context).isBangla;
    final first = m.place == 1;
    final (label, colors) = switch (m.state) {
      MilestoneState.toDo => (
          context.tr('Not tested', 'যাচাই হয়নি'),
          (c.neutralTrack, c.textSecondary)
        ),
      MilestoneState.building => (
          context.tr('Building up', 'গড়ে উঠছে'),
          (c.warningContainer, c.warningText)
        ),
      MilestoneState.toProve => (
          context.tr('Almost there', 'প্রায় হয়ে গেছে'),
          (c.infoContainer, c.infoText)
        ),
      MilestoneState.onTarget => (
          context.tr('On target', 'লক্ষ্যে'),
          (c.successContainer, c.successText)
        ),
    };
    final up = m.movedFrom != null && m.movedFrom! > m.place;
    return Material(
      color: c.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(RedesignRadii.lg),
        side: BorderSide(
            color: first ? c.actionPrimary : c.borderDefault,
            width: first ? 2 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => widget.onStartTopic?.call(topic),
        child: Padding(
          padding: const EdgeInsets.all(RedesignSpacing.s16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: first ? c.actionPrimary : c.surfacePlumSoft,
                child: Text('${m.place}',
                    style: RedesignTypography.labelButton(
                        first ? c.textOnPrimary : c.textBrand)),
              ),
              const SizedBox(width: RedesignSpacing.s16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(topic.label(bangla: bangla),
                        style: RedesignTypography.displayH3(c.textPrimary)),
                    const SizedBox(height: 2),
                    Text(topic.subjectName,
                        style: RedesignTypography.bodyCaption(c.textSecondary)),
                    const SizedBox(height: RedesignSpacing.s8),
                    Text(bangla ? m.reasonBn : m.reason,
                        style: RedesignTypography.bodyRegular(c.textPrimary)),
                    const SizedBox(height: RedesignSpacing.s12),
                    Wrap(
                      spacing: RedesignSpacing.s8,
                      runSpacing: RedesignSpacing.s8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        PlanChip(label: label, colors: colors),
                        if (m.movedFrom != null && m.movedFrom != m.place)
                          Icon(
                              up
                                  ? Icons.arrow_upward_rounded
                                  : Icons.arrow_downward_rounded,
                              size: 18,
                              color: c.textSecondary,
                              semanticLabel: up
                                  ? context.tr('Moved up', 'উপরে উঠেছে')
                                  : context.tr('Moved down', 'নিচে নেমেছে')),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.play_circle_outline_rounded, color: c.textLink),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      FeatureGate(feature: 'studyPlan', builder: _page);

  Widget _page(BuildContext context) {
    final c = RedesignColors.of(context);
    final today = _today;
    final topics = _topics;
    if (today == null || topics == null) {
      return _loading
          ? const PrepPageSkeleton()
          : RedesignRetry(
              title: context.tr(
                  'Couldn’t load your plan', 'তোমার পরিকল্পনা লোড করা গেল না'),
              message: context.tr('Check your connection and try again.',
                  'ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করো।'),
              action: context.tr('Try again', 'আবার চেষ্টা করো'),
              onRetry: _load,
            );
    }

    final targets = widget.profile?.targetSelections.keys.toList() ?? const [];
    final exams = widget.profile?.announcedExams ?? const <AnnouncedExam>[];
    final universities = [
      for (final u in UniversityCatalog.universities)
        if (targets.contains(u.id)) u
    ];
    final steps = buildAdaptivePlan(
      today: today,
      topics: topics,
      practice: _practice,
      examSections: [
        if (targets.isNotEmpty)
          for (final r
              in UniversityRoadmapService().getRoadmapsForTargets(targets))
            for (final s in r.sections) s.name
      ],
    );
    Widget heading(String text) => Padding(
          padding: const EdgeInsets.only(
              top: RedesignSpacing.s24, bottom: RedesignSpacing.s12),
          child:
              Text(text, style: RedesignTypography.labelOverline(c.textBrand)),
        );

    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 680;
      final side = wide ? RedesignSpacing.s32 : RedesignSpacing.s16;
      return RefreshIndicator(
        onRefresh: () => _load(refresh: true),
        color: c.actionPrimary,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(side, wide ? 24 : 16, side, 96),
          children: [
            Text(context.tr('Your adaptive plan', 'তোমার অ্যাডাপ্টিভ প্ল্যান'),
                style: RedesignTypography.displayH2(c.textPrimary)),
            const SizedBox(height: RedesignSpacing.s4),
            Text(
              context.tr('It changes as you practise.',
                  'অনুশীলনের সঙ্গে সঙ্গে এটি বদলায়।'),
              style: RedesignTypography.bodyRegular(c.textSecondary),
            ),
            if (today.isOfflineFallback) ...[
              const SizedBox(height: RedesignSpacing.s12),
              RedesignBanner(
                tone: RedesignBannerTone.offline,
                message: context.tr(
                    'Couldn’t refresh just now. This is what we last loaded for you.',
                    'এখন নতুন তথ্য আনা যায়নি। এগুলো শেষবার লোড হওয়া তথ্য।'),
              ),
            ],
            const SizedBox(height: RedesignSpacing.s16),
            _hero(c, exams.firstOrNull, today.goal),
            if (_plan case (plan: final plan?)) ...[
              if (plan.stages.isNotEmpty) ...[
                heading(context.tr('YOUR MILESTONES', 'তোমার মাইলস্টোন')),
                PlanStages(
                  stages: plan.stages,
                  topicName: (id) => topics
                      .where((t) => t.id == id)
                      .firstOrNull
                      ?.label(bangla: AppStrings.of(context).isBangla),
                  onCheck: (s) => _openCheck(plan, s),
                ),
              ],
              heading(plan.stages.isEmpty
                  ? context.tr('MILESTONES FOR ${plan.name.toUpperCase()}',
                      '${plan.name} এর মাইলস্টোন')
                  : context.tr(
                      'TOPICS TO WORK ON FIRST', 'আগে যে টপিকে কাজ করবে')),
              Text(
                  context.tr(
                      'The topics where you can win most marks come first. The order changes after every test.',
                      'যে টপিকে সবচেয়ে বেশি নম্বর বাড়াতে পারো সেটা আগে। প্রতিটি টেস্টের পর এই ক্রম বদলায়।'),
                  style: RedesignTypography.bodyRegular(c.textSecondary)),
              const SizedBox(height: RedesignSpacing.s16),
              for (final m in plan.milestones)
                if (topics.where((t) => t.id == m.topicId).firstOrNull
                    case final topic?)
                  Padding(
                    padding: const EdgeInsets.only(bottom: RedesignSpacing.s12),
                    child: _milestone(c, m, topic),
                  ),
              if (plan.later > 0)
                Text(
                    context.tr('${plan.later} more topics come after these.',
                        'এরপর আরও ${plan.later}টি টপিক আছে।'),
                    style: RedesignTypography.bodyCaption(c.textSecondary)),
              heading(context.tr('WHERE YOU STAND', 'তুমি এখন কোথায়')),
              SubjectLevels(
                subjects: plan.subjects,
                target: plan.target,
                nameOf: (code) =>
                    topics
                        .where((t) => t.subjectCode == code)
                        .firstOrNull
                        ?.subjectName ??
                    code,
              ),
              const SizedBox(height: RedesignSpacing.s16),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: _openStartTest,
                  child: Text(switch (_open) {
                    final open? => context.tr(
                        'Go on with the starting test: ${open.answered} of ${open.questions} done',
                        'স্টার্টিং টেস্ট চালিয়ে যাও: ${open.questions}টির মধ্যে ${open.answered}টি শেষ'),
                    null => context.tr('Take the starting test again',
                        'স্টার্টিং টেস্ট আবার দাও'),
                  }),
                ),
              ),
            ] else if (_plan != null && targets.isNotEmpty) ...[
              const SizedBox(height: RedesignSpacing.s20),
              _startCard(c),
            ],
            heading(context.tr('TODAY’S STEPS', 'আজকের ধাপ')),
            RedesignBlockGrid(children: [
              for (final (i, s) in steps.indexed) _step(c, i + 1, s),
            ]),
            if (universities.isNotEmpty) ...[
              heading(context.tr('YOUR TARGETS', 'তোমার টার্গেট')),
              RedesignBlockGrid(children: [
                for (final u in universities)
                  RedesignBlock(
                    leading: UniversityLogo(
                        universityKey: u.code, logoUrl: u.logoUrl, size: 36),
                    title: u.code,
                    caption: switch (exams
                        .where((e) => e.university.id == u.id)
                        .firstOrNull) {
                      null =>
                        context.tr('Date not announced', 'তারিখ ঘোষণা হয়নি'),
                      final e => '${_date(e.date)} · ${_daysLeft(e.days)}',
                    },
                    onTap: () => widget.onOpenUniversity?.call(u),
                  ),
              ]),
            ],
            heading(context.tr('TOPIC MAP', 'টপিক ম্যাপ')),
            TopicBlocks(
              topics: topics,
              practice: _practice,
              wide: wide,
              onStartTopic: widget.onStartTopic,
            ),
          ],
        ),
      );
    });
  }
}
