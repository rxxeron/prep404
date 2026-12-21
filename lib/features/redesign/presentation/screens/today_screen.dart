import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/animations/prep_rive.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/models/user_profile.dart';
import '../../../../core/repositories/learning_insights_repository.dart';
import '../../../../core/repositories/v2_redesign_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/prep404_logo.dart';
import '../../../../core/widgets/redesign_components.dart';
import '../../learner_refresh.dart';

/// R03 Today · one next step (plus A06 first day & A07 offline banner).
class TodayScreen extends StatefulWidget {
  final UserProfile? profile;
  final TodaySnapshot? initialSnapshot;
  final V2RedesignRepository? repository;
  final LearningInsightsRepository? insights;
  final Future<void> Function(TodayNextStep step)? onStartNextStep;
  final VoidCallback? onOpenReview;
  final ValueChanged<TodayGoal>? onOpenGoalPicker;
  final VoidCallback? onOpenLiveExams;
  final VoidCallback? onOpenStreak;

  /// Buttons beside the logo (theme, notifications, profile).
  final List<Widget> actions;

  const TodayScreen({
    super.key,
    this.profile,
    this.initialSnapshot,
    this.repository,
    this.insights,
    this.onStartNextStep,
    this.onOpenReview,
    this.onOpenGoalPicker,
    this.onOpenLiveExams,
    this.onOpenStreak,
    this.actions = const [],
  });

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  late final _repo = widget.repository ?? V2RedesignRepository();
  late final _insights = widget.insights ?? LearningInsightsRepository();

  /// null until something real (live or saved on this device) has loaded.
  late TodaySnapshot? _loaded = widget.initialSnapshot;
  Map<int, CurriculumTopic> _topics = const {};
  bool _isLoading = false;
  bool _isStarting = false;
  int _refreshGeneration = 0;

  TodaySnapshot get _snapshot => _loaded!;

  @override
  void initState() {
    super.initState();
    if (widget.initialSnapshot != null) return;
    LearnerRefresh.revision.addListener(_refresh);
    _refresh();
  }

  @override
  void dispose() {
    LearnerRefresh.revision.removeListener(_refresh);
    super.dispose();
  }

  Future<void> _refresh() async {
    final generation = ++_refreshGeneration;
    setState(() => _isLoading = true);
    final names = _insights.fetchCurriculum();
    final fresh = await _repo.fetchToday();
    if (!mounted || generation != _refreshGeneration) return;
    setState(() {
      // The built-in fallback has no day: it is not this learner's data.
      if (fresh.day.isNotEmpty) _loaded = fresh;
      _isLoading = false;
    });
    final topics = await names;
    if (mounted && topics != null) {
      setState(() => _topics = {for (final t in topics) t.id: t});
    }
  }

  Future<void> _start() async {
    if (_isStarting) return;
    setState(() => _isStarting = true);
    await widget.onStartNextStep?.call(_snapshot.nextStep);
    if (mounted) setState(() => _isStarting = false);
  }

  String _greetingText() {
    final hour = DateTime.now().hour;
    if (hour < 12) return context.tr('Good morning', 'সুপ্রভাত');
    if (hour < 17) return context.tr('Good afternoon', 'শুভ অপরাহ্ণ');
    return context.tr('Good evening', 'শুভ সন্ধ্যা');
  }

  String _formattedDate() {
    final now = DateTime.now();
    final weekdays = context
        .tr('Monday,Tuesday,Wednesday,Thursday,Friday,Saturday,Sunday',
            'সোমবার,মঙ্গলবার,বুধবার,বৃহস্পতিবার,শুক্রবার,শনিবার,রবিবার')
        .split(',');
    final months = context
        .tr('Jan,Feb,Mar,Apr,May,Jun,Jul,Aug,Sep,Oct,Nov,Dec',
            'জানু,ফেব্রু,মার্চ,এপ্রিল,মে,জুন,জুলাই,আগস্ট,সেপ্টে,অক্টো,নভে,ডিসে')
        .split(',');
    return '${weekdays[now.weekday - 1]}, ${now.day} ${months[now.month - 1]}';
  }

  String _nextStepTitle(TodayNextStep step) {
    if (step.title != null && step.title!.isNotEmpty) return step.title!;
    final topic = _topics[step.topicId];
    if (topic != null) {
      return topic.label(bangla: AppStrings.of(context).isBangla);
    }
    return switch (step.reason) {
      'getting_started' => context.tr('A ${step.questions}-question check-in',
          '${step.questions} প্রশ্নের একটি চেক-ইন'),
      'last_mistakes' =>
        context.tr('Fix your recent mistakes', 'সাম্প্রতিক ভুলগুলো ঠিক করো'),
      _ => context.tr('Your weakest topic', 'তোমার দুর্বল টপিক'),
    };
  }

  String _nextStepSubtitle(TodayNextStep step) {
    final size = context.tr(
        '${step.questions} questions · about ${step.minutes} min',
        '${step.questions} টি প্রশ্ন · প্রায় ${step.minutes} মিনিট');
    final why = switch (step.reason) {
      'getting_started' => context.tr('a mix from every subject. Your results pick your next topics',
          'সব বিষয় মিলিয়ে। ফল দেখে পরের টপিক ঠিক হবে'),
      'last_mistakes' => context.tr(
          'picked from your last mistakes', 'তোমার শেষ ভুলগুলো থেকে নেওয়া'),
      _ => context.tr('your weakest topic so far', 'এখন পর্যন্ত তোমার দুর্বল টপিক'),
    };
    return '$size · $why';
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    if (_loaded == null) {
      return _isLoading
          ? Center(child: CircularProgressIndicator(color: c.actionPrimary))
          : RedesignRetry(
              title: context.tr('Couldn’t load today', 'আজকের তথ্য লোড করা গেল না'),
              message: context.tr('Check your connection and try again.',
                  'ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করো।'),
              action: context.tr('Try again', 'আবার চেষ্টা করো'),
              onRetry: _refresh,
            );
    }
    final isFirstDay = _snapshot.nextStep.reason == 'getting_started' &&
        _snapshot.goal.doneMinutes == 0 &&
        _snapshot.review.due == 0;
    final goalProgress = _snapshot.goal.dailyMinutes > 0
        ? (_snapshot.goal.doneMinutes / _snapshot.goal.dailyMinutes).clamp(0.0, 1.0)
        : 0.0;
    final exam = widget.profile?.nextAnnouncedExam;

    final heroCard = Container(
      padding: const EdgeInsets.all(RedesignSpacing.s20),
      decoration: BoxDecoration(
        color: c.surfaceHero,
        borderRadius: BorderRadius.circular(RedesignRadii.lg),
        boxShadow: RedesignShadows.raised,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isFirstDay
                ? context.tr('START HERE', 'এখান থেকে শুরু')
                : context.tr('YOUR NEXT STEP', 'তোমার পরের ধাপ'),
            style: RedesignTypography.labelOverline(c.textOnDark),
          ),
          const SizedBox(height: RedesignSpacing.s12),
          Text(
            _nextStepTitle(_snapshot.nextStep),
            style: RedesignTypography.displayH2(c.textOnDark),
          ),
          const SizedBox(height: RedesignSpacing.s4),
          Text(
            _nextStepSubtitle(_snapshot.nextStep),
            style: RedesignTypography.bodyRegular(
              c.textOnDark.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: RedesignSpacing.s16),
          RedesignButton(
            label: isFirstDay
                ? context.tr('Start check-in', 'চেক-ইন শুরু করো')
                : context.tr('Start session', 'সেশন শুরু করো'),
            loadingLabel: context.tr('Opening…', 'খোলা হচ্ছে…'),
            isLoading: _isStarting,
            onPressed: _start,
          ),
        ],
      ),
    ).animate().fadeIn(delay: 60.ms, duration: 280.ms).slideY(begin: 0.05, end: 0);

    final goalCard = InkWell(
      onTap: widget.onOpenGoalPicker == null
          ? null
          : () => widget.onOpenGoalPicker!(_snapshot.goal),
      borderRadius: BorderRadius.circular(RedesignRadii.lg),
      child: Container(
        padding: const EdgeInsets.all(RedesignSpacing.s20),
        decoration: BoxDecoration(
          color: c.surfaceCard,
          borderRadius: BorderRadius.circular(RedesignRadii.lg),
          border: Border.all(color: c.borderDefault),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr('Today’s goal', 'আজকের লক্ষ্য'),
                    style: RedesignTypography.labelButton(c.textPrimary),
                  ),
                ),
                Text(
                  context.tr(
                      '${_snapshot.goal.doneMinutes} of ${_snapshot.goal.dailyMinutes} min',
                      '${_snapshot.goal.dailyMinutes} মিনিটের ${_snapshot.goal.doneMinutes}'),
                  style: RedesignTypography.bodyRegular(c.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: RedesignSpacing.s12),
            RedesignProgressBar(
              value: goalProgress,
              tone: RedesignProgressTone.primary,
            ),
            const SizedBox(height: RedesignSpacing.s12),
            Text(
              _snapshot.goal.met
                  ? context.tr('Today’s goal is done.', 'আজকের লক্ষ্য পূরণ হয়েছে।')
                  : context.tr(
                      '${_snapshot.goal.dailyMinutes - _snapshot.goal.doneMinutes} min left today. Tap to change your goal.',
                      'আজ আর ${_snapshot.goal.dailyMinutes - _snapshot.goal.doneMinutes} মিনিট বাকি। লক্ষ্য বদলাতে চাপ দাও।'),
              style: RedesignTypography.bodyCaption(c.textMuted),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: 110.ms, duration: 260.ms);

    final reviewCard = InkWell(
      onTap: widget.onOpenReview,
      borderRadius: BorderRadius.circular(RedesignRadii.lg),
      child: Container(
        padding: const EdgeInsets.all(RedesignSpacing.s20),
        decoration: BoxDecoration(
          color: c.surfaceReviewSoft,
          borderRadius: BorderRadius.circular(RedesignRadii.lg),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: c.surfaceCard,
                borderRadius: BorderRadius.circular(RedesignRadii.full),
              ),
              child: Icon(
                Icons.style_rounded,
                size: 20,
                color: c.textReview,
              ),
            ),
            const SizedBox(width: RedesignSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _snapshot.review.due > 0
                        ? context.tr(
                            _snapshot.review.due == 1
                                ? '1 card to review'
                                : '${_snapshot.review.due} cards to review',
                            '${_snapshot.review.due} টি কার্ড রিভিউ বাকি')
                        : context.tr('Nothing to review right now',
                            'এখন রিভিউ করার কিছু নেই'),
                    style: RedesignTypography.labelButton(c.textPrimary),
                  ),
                  const SizedBox(height: RedesignSpacing.s4),
                  Text(
                    _snapshot.review.due > 0
                        ? context.tr(
                            'About ${_snapshot.review.minutes} min. Reviewing now keeps them in memory.',
                            'প্রায় ${_snapshot.review.minutes} মিনিট। এখন রিভিউ করলে মনে থাকবে।')
                        : context.tr(
                            'Questions you miss will show up here, timed so you remember them.',
                            'ভুল করা প্রশ্নগুলো ঠিক সময়ে এখানে আসবে, যাতে মনে থাকে।'),
                    style: RedesignTypography.bodyCaption(c.textSecondary),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 24,
              color: c.textSecondary,
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: 150.ms, duration: 260.ms);

    final examCountdown = exam != null
        ? Container(
            padding: const EdgeInsets.symmetric(
              horizontal: RedesignSpacing.s16,
              vertical: RedesignSpacing.s12,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(RedesignRadii.md),
              border: Border.all(color: c.borderDefault),
            ),
            child: Row(
              children: [
                Icon(Icons.track_changes_rounded,
                    size: 20, color: c.textSecondary),
                const SizedBox(width: RedesignSpacing.s12),
                Expanded(
                  child: Text(
                    exam.days == 0
                        ? context.tr('${exam.code} admission test is today',
                            'আজ ${exam.code} ভর্তি পরীক্ষা')
                        : context.tr(
                            '${exam.code} admission test in ${exam.days} ${exam.days == 1 ? 'day' : 'days'}',
                            '${exam.code} ভর্তি পরীক্ষা ${exam.days} দিন পরে'),
                    style: RedesignTypography.bodyRegular(c.textSecondary),
                  ),
                ),
              ],
            ),
          )
        : null;

    final liveRow = RedesignLinkRow(
      icon: Icons.timer_outlined,
      label: context.tr('Live exams', 'লাইভ পরীক্ষা'),
      onTap: () => widget.onOpenLiveExams?.call(),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 680;
        return RefreshIndicator(
          onRefresh: _refresh,
          color: c.actionPrimary,
          child: ListView(
            padding: EdgeInsets.symmetric(
              horizontal: isWide ? RedesignSpacing.s32 : RedesignSpacing.s20,
              vertical: isWide ? RedesignSpacing.s24 : RedesignSpacing.s16,
            ),
            children: [
              // Brand Logo Strip + Loading indicator
              Row(
                children: [
                  const Prep404Logo(height: 26),
                  const Spacer(),
                  if (_isLoading)
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(c.actionPrimary),
                      ),
                    ),
                  ...widget.actions,
                ],
              ),
              if (_snapshot.isOfflineFallback) ...[
                const SizedBox(height: RedesignSpacing.s12),
                RedesignBanner(
                  tone: RedesignBannerTone.offline,
                  message: context.tr(
                      'You’re offline. This is what we last loaded for you.',
                      'তুমি অফলাইনে আছ। এগুলো শেষবার লোড হওয়া তথ্য।'),
                ),
              ],
              const SizedBox(height: RedesignSpacing.s16),

              // Header: Date + Greeting + Streak Pill
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _formattedDate(),
                          style: RedesignTypography.bodyCaption(c.textMuted),
                        ),
                        const SizedBox(height: RedesignSpacing.s4),
                        Text(
                          isFirstDay
                              ? context.tr('Welcome to Prep404', 'Prep404-এ স্বাগতম')
                              : _greetingText(),
                          style: RedesignTypography.displayH2(c.textPrimary),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: widget.onOpenStreak,
                    borderRadius: BorderRadius.circular(RedesignRadii.full),
                    child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: RedesignSpacing.s12,
                      vertical: RedesignSpacing.s8,
                    ),
                    decoration: BoxDecoration(
                      color: c.surfacePrimarySoft,
                      borderRadius: BorderRadius.circular(RedesignRadii.full),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: PrepRive(
                            assetPath: 'assets/animations/streak_flame.riv',
                            width: 18,
                            height: 18,
                            fallback: Icon(
                              Icons.local_fire_department_rounded,
                              size: 18,
                              color: c.textLink,
                            ),
                          ),
                        ),
                        const SizedBox(width: RedesignSpacing.s4),
                        Text(
                          context.tr(
                              _snapshot.streak.current == 1
                                  ? '1 day'
                                  : '${_snapshot.streak.current} days',
                              '${_snapshot.streak.current} দিন'),
                          style: RedesignTypography.labelButton(c.textLink),
                        ),
                      ],
                    ),
                  ),
                  ),
                ],
              ).animate().fadeIn(duration: 240.ms).slideY(begin: 0.04, end: 0),

              const SizedBox(height: RedesignSpacing.s20),

              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 7,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          heroCard,
                          const SizedBox(height: RedesignSpacing.s16),
                          liveRow,
                          if (examCountdown != null) ...[
                            const SizedBox(height: RedesignSpacing.s16),
                            examCountdown,
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: RedesignSpacing.s20),
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          goalCard,
                          const SizedBox(height: RedesignSpacing.s16),
                          reviewCard,
                        ],
                      ),
                    ),
                  ],
                )
              else ...[
                heroCard,
                const SizedBox(height: RedesignSpacing.s16),
                goalCard,
                const SizedBox(height: RedesignSpacing.s16),
                reviewCard,
                const SizedBox(height: RedesignSpacing.s16),
                liveRow,
                if (examCountdown != null) ...[
                  const SizedBox(height: RedesignSpacing.s16),
                  examCountdown,
                ],
              ],

              const SizedBox(height: 80),
            ],
          ),
        );
      },
    );
  }
}
