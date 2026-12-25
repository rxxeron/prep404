import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/animations/prep_rive.dart';
import '../../../../core/widgets/prep_skeleton.dart';
import '../../../companion/data/companion.dart';
import '../../../companion/data/panda_events.dart';
import '../../../companion/data/panda_look.dart';
import '../../../companion/data/panda_moment.dart';
import '../../../companion/data/panda_sync.dart';
import '../../../companion/data/panda_tour_plan.dart';
import '../../../companion/presentation/panda_at_home.dart';
import '../../../companion/presentation/panda_says.dart';
import '../../../companion/presentation/panda_tour.dart';
import '../../../dashboard/presentation/widgets/dashboard_home_sections.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/models/user_profile.dart';
import '../../../../core/repositories/learning_insights_repository.dart';
import '../../../../core/repositories/v2_redesign_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/prep404_logo.dart';
import '../../../../core/widgets/redesign_components.dart';
import '../../learner_refresh.dart';

/// Today: one next step, the daily goal and due reviews, among the live home
/// content (target universities, today's test, question pattern, 1v1 battle).
class TodayScreen extends StatefulWidget {
  final UserProfile? profile;
  final TodaySnapshot? initialSnapshot;
  final V2RedesignRepository? repository;
  final LearningInsightsRepository? insights;
  final Future<void> Function(TodayNextStep step)? onStartNextStep;
  final VoidCallback? onOpenReview;
  final ValueChanged<TodayGoal>? onOpenGoalPicker;
  final VoidCallback? onStartBattle;
  final VoidCallback? onOpenPlan;
  final VoidCallback? onOpenPractice;
  final VoidCallback? onOpenProgress;
  final VoidCallback? onOpenUniversities;
  final VoidCallback? onEditTargets;
  final VoidCallback? onOpenStreak;
  final VoidCallback? onOpenPanda;

  /// Buttons beside the logo (theme, notifications, profile).
  final List<Widget> actions;

  /// False while another tab or page covers Home, so the panda can rest.
  final bool isInFront;

  const TodayScreen({
    super.key,
    this.profile,
    this.initialSnapshot,
    this.repository,
    this.insights,
    this.onStartNextStep,
    this.onOpenReview,
    this.onOpenGoalPicker,
    this.onStartBattle,
    this.onOpenPlan,
    this.onOpenPractice,
    this.onOpenProgress,
    this.onOpenUniversities,
    this.onEditTargets,
    this.onOpenStreak,
    this.onOpenPanda,
    this.actions = const [],
    this.isInFront = true,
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
  List<PandaEvent> _events = const [];
  PandaMoment? _moment;
  PandaAct? _momentAct;
  bool _isLoading = false;
  bool _isStarting = false;
  int _refreshGeneration = 0;

  TodaySnapshot get _snapshot => _loaded!;

  @override
  void initState() {
    super.initState();
    if (widget.initialSnapshot != null) return;
    LearnerRefresh.revision.addListener(_refresh);
    PandaTour.asked.addListener(_offerTour);
    _refresh();
  }

  @override
  void dispose() {
    _tour?.cancel();
    LearnerRefresh.revision.removeListener(_refresh);
    PandaTour.asked.removeListener(_offerTour);
    super.dispose();
  }

  Future<void> _refresh() async {
    final generation = ++_refreshGeneration;
    setState(() => _isLoading = true);
    final names = _insights.fetchCurriculum();
    unawaited(_loadEvents(generation));
    final fresh = await _repo.fetchToday();
    if (!mounted || generation != _refreshGeneration) return;
    setState(() {
      // The built-in fallback has no day: it is not this learner's data.
      if (fresh.day.isNotEmpty) _loaded = fresh;
      _isLoading = false;
    });
    // Met before the next session starts, so that one gets no goal flip.
    if (!fresh.isOfflineFallback && fresh.goal.met) {
      Companion.firstTime('goal', fresh.day);
    }
    if (!fresh.isOfflineFallback) _noticeMoment(fresh);
    _offerTour();
    final topics = await names;
    if (mounted && topics != null) {
      setState(() => _topics = {for (final t in topics) t.id: t});
    }
  }

  /// Whether the panda has something to say: after days away, before today's
  /// test, or late at night.
  void _noticeMoment(TodaySnapshot fresh) {
    final active = fresh.streak.activeToday;
    if (active) PandaMoment.studied(fresh.day);
    final next = PandaMoment.forHome(
      streak: fresh.streak.current,
      activeToday: active,
      hasDailyTest: widget.profile?.targetSelections.isNotEmpty ?? false,
    );
    if (next != null && !_isFirstDay) {
      setState(() {
        _moment = next;
        _momentAct = next.act;
      });
    } else if (_moment?.stillFits(activeToday: active) == false) {
      setState(() => _moment = _momentAct = null);
    }
  }

  /// Apart from the rest: Home never waits for the panda's events.
  Future<void> _loadEvents(int generation) async {
    if (!Companion.isOn) return;
    final json = await PandaSync.fetch(_repo);
    if (!mounted || generation != _refreshGeneration || json == null) return;
    setState(() => _events = PandaGiven.read(json).events);
  }

  Timer? _tour;

  /// The panda shows a new learner around once, after Home has settled.
  void _offerTour() {
    if (_tour != null || _loaded == null) return;
    _tour = Timer(const Duration(milliseconds: 1200), () {
      _tour = null;
      if (!mounted || !widget.isInFront || _isStarting) return;
      if (!(ModalRoute.isCurrentOf(context) ?? true)) return;
      final plan = PandaTourPlan.current;
      final asked = PandaTour.asked.value && Companion.isOn;
      if (asked) plan.markShown();
      PandaTour.asked.value = false;
      if (asked || plan.take(newLearner: _isFirstDay)) {
        PandaTour.open(context, plan);
      }
    });
  }

  @override
  void didUpdateWidget(TodayScreen old) {
    super.didUpdateWidget(old);
    if (widget.isInFront && !old.isInFront) _offerTour();
  }

  Future<void> _start() async {
    if (_isStarting) return;
    setState(() => _isStarting = true);
    await widget.onStartNextStep?.call(_snapshot.nextStep);
    if (mounted) setState(() => _isStarting = false);
  }

  String _greetingText() {
    final hour = DateTime.now().hour;
    // Somebody up after midnight has not started the morning yet.
    if (hour >= 5 && hour < 12) return context.tr('Good morning', 'সুপ্রভাত');
    if (hour >= 12 && hour < 17) return context.tr('Good afternoon', 'শুভ অপরাহ্ণ');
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

  /// The streak, in the live app's sunshine pill.
  Widget _streakPill(RedesignColors c) {
    final days = _loaded?.streak.current ?? widget.profile?.studyStreakDays ?? 0;
    return PandaTourTarget(
      name: 'streak',
      child: Tooltip(
        message: context.tr(
            'Study streak: $days ${days == 1 ? 'day' : 'days'}', 'স্ট্রিক: $days দিন'),
        child: InkWell(
          onTap: widget.onOpenStreak,
          borderRadius: BorderRadius.circular(RedesignRadii.full),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: RedesignSpacing.s12),
            decoration: BoxDecoration(
              color: c.accentSunshine.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(RedesignRadii.full),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                PrepRive(
                  assetPath: 'assets/animations/streak_flame.riv',
                  width: 18,
                  height: 18,
                  fallback: Icon(Icons.local_fire_department_rounded,
                      size: 18, color: c.textBrand),
                ),
                const SizedBox(width: RedesignSpacing.s4),
                Text('$days', style: RedesignTypography.labelButton(c.textBrand)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The way to Review, Practice, Universities and Progress. Shown even when
  /// today could not load, as a phone has no other way there.
  Widget _blocks(RedesignColors c) {
    final review = _loaded?.review;
    final due = review?.due ?? 0;
    return RedesignBlockGrid(children: [
      RedesignBlock(
        icon: Icons.repeat_rounded,
        title: due > 0
            ? context.tr(due == 1 ? '1 card to review' : '$due cards to review',
                '$due টি কার্ড রিভিউ বাকি')
            : review == null
                ? context.tr('Review', 'রিভিউ')
                : context.tr('Nothing to review', 'রিভিউ করার কিছু নেই'),
        caption: due > 0
            ? context.tr('About ${review!.minutes} min',
                'প্রায় ${review.minutes} মিনিট')
            : context.tr('Missed questions come back here',
                'ভুল করা প্রশ্ন এখানে ফিরবে'),
        color: c.surfaceReviewSoft,
        ink: c.textReview,
        onTap: widget.onOpenReview,
      ),
      PandaTourTarget(
        name: 'practice',
        child: RedesignBlock(
          icon: Icons.menu_book_outlined,
          title: context.tr('Practice', 'অনুশীলন'),
          caption: context.tr('Pick any topic', 'যেকোনো টপিক বেছে নাও'),
          color: c.warningContainer,
          ink: c.warningText,
          onTap: widget.onOpenPractice,
        ),
      ),
      RedesignBlock(
        icon: Icons.account_balance_outlined,
        title: context.tr('Universities', 'বিশ্ববিদ্যালয়'),
        caption: context.tr(
            'Question banks & model tests', 'প্রশ্নব্যাংক ও মডেল টেস্ট'),
        color: c.surfacePlumSoft,
        ink: c.textBrand,
        onTap: widget.onOpenUniversities,
      ),
      RedesignBlock(
        icon: Icons.bar_chart_rounded,
        title: context.tr('Progress', 'অগ্রগতি'),
        caption: context.tr('Accuracy & mastery', 'সঠিকতা ও দক্ষতা'),
        color: c.infoContainer,
        ink: c.infoText,
        onTap: widget.onOpenProgress,
      ),
    ]).animate().fadeIn(delay: 150.ms, duration: 260.ms);
  }

  Widget _layout(bool isWide, Widget main, Widget beside) => isWide
      ? Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 7, child: main),
            const SizedBox(width: RedesignSpacing.s16),
            Expanded(flex: 5, child: beside),
          ],
        )
      : Column(children: [
          main,
          const SizedBox(height: RedesignSpacing.s12),
          beside,
        ]);

  /// What to do next, with the panda standing on the start button beside it.
  Widget _nextStepWords(RedesignColors c, bool isFirstDay) {
    final words = Padding(
      padding: const EdgeInsets.only(bottom: RedesignSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isFirstDay
                ? context.tr('START HERE', 'এখান থেকে শুরু')
                : context.tr('YOUR NEXT STEP', 'তোমার পরের ধাপ'),
            style: RedesignTypography.labelOverline(c.textLink),
          ),
          const SizedBox(height: RedesignSpacing.s8),
          Text(
            _nextStepTitle(_snapshot.nextStep),
            style: RedesignTypography.displayH2(c.textPrimary),
          ),
          const SizedBox(height: RedesignSpacing.s4),
          Text(
            _nextStepSubtitle(_snapshot.nextStep),
            style: RedesignTypography.bodyRegular(c.textSecondary),
          ),
        ],
      ),
    );
    return ListenableBuilder(
      listenable: Companion.changes,
      builder: (context, _) => !Companion.isOn
          ? words
          : LayoutBuilder(
              builder: (context, box) => Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(child: words),
                  Transform.translate(
                    offset: const Offset(0, 1),
                    child: PandaAtHome(
                      width: box.maxWidth < 290 ? 122 : 158,
                      active: widget.isInFront,
                      act: _momentAct,
                      onTap: widget.onOpenPanda,
                      day: PandaDay(
                        streak: _snapshot.streak.current,
                        doneMinutes: _snapshot.goal.doneMinutes,
                        goalMinutes: _snapshot.goal.dailyMinutes,
                        due: _snapshot.review.due,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  /// One line about the panda's event; it opens the panda's room.
  Widget _eventNote(RedesignColors c) => ListenableBuilder(
        listenable:
            Listenable.merge([Companion.changes, PandaLook.seenChanges]),
        builder: (context, _) {
          final e = PandaEvent.forHome(_events, PandaLook.seenEvents);
          if (e == null || !Companion.isOn || widget.onOpenPanda == null) {
            return const SizedBox.shrink();
          }
          final open = e.open.toList();
          final n = open.isEmpty ? 0 : open.first.goal - open.first.done;
          final what = e.done
              ? context.tr('You won a prize!', 'পুরস্কার জিতেছ!')
              : open.length > 1
                  ? context.tr(
                      '${open.length} tasks to go', '${open.length}টি কাজ বাকি')
                  : switch (open.first.count) {
                      'questions' => context.tr(
                          '$n ${n == 1 ? 'question' : 'questions'} to go',
                          '$nটি প্রশ্ন বাকি'),
                      'reviews' => context.tr(
                          '$n ${n == 1 ? 'card' : 'cards'} to review',
                          '$nটি কার্ড রিভিউ বাকি'),
                      _ => context.tr(
                          '$n goal ${n == 1 ? 'day' : 'days'} to go',
                          'লক্ষ্য পূরণের $n দিন বাকি'),
                    };
          return Semantics(
            button: true,
            child: InkWell(
              onTap: widget.onOpenPanda,
              borderRadius: BorderRadius.circular(RedesignRadii.md),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(children: [
                  Icon(
                      e.done
                          ? Icons.emoji_events_rounded
                          : Icons.celebration_rounded,
                      size: 20,
                      color: c.textLink),
                  const SizedBox(width: RedesignSpacing.s8),
                  Expanded(
                    child: Text(context.tr(e.en, e.bn),
                        style: RedesignTypography.labelButton(c.textPrimary)),
                  ),
                  const SizedBox(width: RedesignSpacing.s8),
                  Expanded(
                    child: Text(what,
                        textAlign: TextAlign.end,
                        style: RedesignTypography.bodyRegular(
                            e.done ? c.textLink : c.textSecondary)),
                  ),
                  Icon(Icons.chevron_right_rounded,
                      size: 20, color: c.textSecondary),
                ]),
              ),
            ),
          );
        },
      );

  /// The next step with today's goal under it, then the blocks and the exam
  /// countdown. Side by side when there is room.
  Widget _nextStep(RedesignColors c, bool isWide) {
    if (_loaded == null) {
      final placeholder = Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 200),
        decoration: BoxDecoration(
          color: c.surfaceCard,
          borderRadius: BorderRadius.circular(RedesignRadii.lg),
          border: Border.all(color: c.borderDefault),
        ),
        child: _isLoading
            ? const Padding(
                padding: EdgeInsets.all(RedesignSpacing.s20),
                child: PrepInlineSkeleton())
            : RedesignRetry(
                title:
                    context.tr('Couldn’t load today', 'আজকের তথ্য লোড করা গেল না'),
                message: context.tr('Check your connection and try again.',
                    'ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করো।'),
                action: context.tr('Try again', 'আবার চেষ্টা করো'),
                onRetry: _refresh,
              ),
      );
      return _layout(isWide, placeholder, _blocks(c));
    }
    final goal = _snapshot.goal;
    final isFirstDay = _isFirstDay;
    final exam = widget.profile?.announcedExams.firstOrNull;

    final heroCard = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(RedesignSpacing.s20),
      decoration: BoxDecoration(
        color: c.surfacePrimarySoft,
        borderRadius: BorderRadius.circular(RedesignRadii.lg),
        border: Border.all(color: c.actionPrimary.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PandaSays(_moment),
          _nextStepWords(c, isFirstDay),
          PandaTourTarget(
            name: 'start',
            child: RedesignButton(
              label: isFirstDay
                  ? context.tr('Start check-in', 'চেক-ইন শুরু করো')
                  : context.tr('Start session', 'সেশন শুরু করো'),
              loadingLabel: context.tr('Opening…', 'খোলা হচ্ছে…'),
              isLoading: _isStarting,
              onPressed: _start,
            ),
          ),
          const SizedBox(height: RedesignSpacing.s8),
          PandaTourTarget(
            name: 'goal',
            child: InkWell(
              onTap: widget.onOpenGoalPicker == null
                  ? null
                  : () => widget.onOpenGoalPicker!(goal),
              borderRadius: BorderRadius.circular(RedesignRadii.md),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: RedesignSpacing.s8),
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
                        Expanded(
                          child: Text(
                            textAlign: TextAlign.end,
                            context.tr(
                                '${goal.doneMinutes} of ${goal.dailyMinutes} min',
                                '${goal.dailyMinutes} মিনিটের ${goal.doneMinutes}'),
                            style: RedesignTypography.bodyRegular(c.textSecondary),
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded,
                            size: 20, color: c.textSecondary),
                      ],
                    ),
                    const SizedBox(height: RedesignSpacing.s8),
                    RedesignProgressBar(
                      value: goal.dailyMinutes > 0
                          ? goal.doneMinutes / goal.dailyMinutes
                          : 0,
                    ),
                    if (goal.met) ...[
                      const SizedBox(height: RedesignSpacing.s8),
                      Text(
                        context.tr('Today’s goal is done.',
                            'আজকের লক্ষ্য পূরণ হয়েছে।'),
                        style: RedesignTypography.bodyCaption(c.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          // A first day has enough to look at.
          if (!isFirstDay) _eventNote(c),
        ],
      ),
    ).animate().fadeIn(delay: 60.ms, duration: 280.ms).slideY(begin: 0.05, end: 0);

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
                        ? context.tr('${exam.university.code} admission test is today',
                            'আজ ${exam.university.code} ভর্তি পরীক্ষা')
                        : context.tr(
                            '${exam.university.code} admission test in ${exam.days} ${exam.days == 1 ? 'day' : 'days'}',
                            '${exam.university.code} ভর্তি পরীক্ষা ${exam.days} দিন পরে'),
                    style: RedesignTypography.bodyRegular(c.textSecondary),
                  ),
                ),
              ],
            ),
          )
        : null;

    final beside = Column(
      children: [
        _blocks(c),
        if (examCountdown != null) ...[
          const SizedBox(height: RedesignSpacing.s12),
          examCountdown,
        ],
      ],
    );
    return _layout(isWide, heroCard, beside);
  }

  bool get _isFirstDay =>
      _loaded != null &&
      _snapshot.nextStep.reason == 'getting_started' &&
      _snapshot.goal.doneMinutes == 0 &&
      _snapshot.review.due == 0;

  Widget _header(RedesignColors c, bool isWide) {
    final name = widget.profile?.name.trim() ?? '';
    final hello = _isFirstDay
        ? context.tr('Welcome to Prep404', 'Prep404-এ স্বাগতম')
        : _greetingText();
    final greeting = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name.isEmpty ? '$hello 👋' : '$hello, $name! 👋',
            style: RedesignTypography.displayH2(c.textPrimary)),
        const SizedBox(height: RedesignSpacing.s4),
        Text(_formattedDate(),
            style: RedesignTypography.bodyCaption(c.textMuted)),
      ],
    );
    if (isWide && widget.actions.isEmpty) {
      return Row(children: [Expanded(child: greeting), _streakPill(c)]);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 48,
          child: NavigationToolbar(
            leading: Center(widthFactor: 1, child: _streakPill(c)),
            middle: const Prep404Logo(height: 30),
            trailing: Row(
                mainAxisSize: MainAxisSize.min, children: widget.actions),
          ),
        ),
        const SizedBox(height: RedesignSpacing.s12),
        greeting,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final profile = widget.profile;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 680;
        final nextStep = _nextStep(c, isWide);
        return RefreshIndicator(
          onRefresh: _refresh,
          color: c.actionPrimary,
          child: ListView(
            padding: EdgeInsets.symmetric(
              horizontal: isWide ? RedesignSpacing.s32 : RedesignSpacing.s16,
              vertical: isWide ? RedesignSpacing.s24 : RedesignSpacing.s12,
            ),
            children: [
              _header(c, isWide)
                  .animate()
                  .fadeIn(duration: 240.ms)
                  .slideY(begin: 0.04, end: 0),
              if (_loaded?.isOfflineFallback ?? false) ...[
                const SizedBox(height: RedesignSpacing.s12),
                RedesignBanner(
                  tone: RedesignBannerTone.offline,
                  message: context.tr(
                      'Couldn’t refresh just now. This is what we last loaded for you.',
                      'এখন নতুন তথ্য আনা যায়নি। এগুলো শেষবার লোড হওয়া তথ্য।'),
                ),
              ],
              const SizedBox(height: RedesignSpacing.s16),
              if (profile == null)
                nextStep
              else
                DashboardHomeSections(
                  profile: profile,
                  onStartBattle: () => widget.onStartBattle?.call(),
                  onOpenPlan: widget.onOpenPlan,
                  onEditTargets: widget.onEditTargets,
                  nextStep: nextStep,
                ),
              const SizedBox(height: 80),
            ],
          ),
        );
      },
    );
  }
}
