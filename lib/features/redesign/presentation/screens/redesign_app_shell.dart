import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/repositories/learning_insights_repository.dart';
import '../../../../core/repositories/v2_redesign_repository.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/prep404_logo.dart';
import '../../../../core/widgets/redesign_components.dart';
import '../../../ai_mentor/presentation/screens/ai_mentor_chat_screen.dart';
import '../../../dashboard/presentation/learner_shell_sync.dart';
import '../../learner_refresh.dart';
import 'goal_picker_sheet.dart';
import 'practice_session_screen.dart';
import 'practice_topics_screen.dart';
import 'progress_screen.dart';
import 'review_screen.dart';
import 'today_screen.dart';

/// The signed-in app: Today · Practice · Live · Review · Progress, with Bhaiya
/// one tap away. The other dashboard pages (exams, question bank, history, plan,
/// rankings) keep their own routes and open inside the same frame.
class RedesignAppShell extends ConsumerStatefulWidget {
  final int initialTab;

  /// The dashboard branches; branch 0 is this shell's own four tabs.
  final StatefulNavigationShell? navigationShell;
  final V2RedesignRepository? repository;
  final LearningInsightsRepository? insights;

  const RedesignAppShell({
    super.key,
    this.initialTab = 0,
    this.navigationShell,
    this.repository,
    this.insights,
  });

  @override
  ConsumerState<RedesignAppShell> createState() => _RedesignAppShellState();
}

class _RedesignAppShellState extends ConsumerState<RedesignAppShell>
    with LearnerShellSync<RedesignAppShell> {
  static const double _desktopBreakpoint = 900.0;
  static const _branchRoutes = [
    AppRoutes.dashboardHome,
    AppRoutes.dashboardPlan,
    AppRoutes.dashboardBank,
    AppRoutes.dashboardLive,
    AppRoutes.dashboardHistory,
    AppRoutes.dashboardRanks,
  ];

  static final _liveBranch = _branchRoutes.indexOf(AppRoutes.dashboardLive);

  final GlobalKey _contentKey = GlobalKey();
  late final _insights = widget.insights ?? LearningInsightsRepository();
  late int _tab = widget.initialTab.clamp(0, 3);
  late final AppLifecycleListener _lifecycle;
  DateTime _lastRefresh = DateTime.now();

  int get _branch => widget.navigationShell?.currentIndex ?? 0;

  @override
  void initState() {
    super.initState();
    startShellSync(ref.read(userProfileProvider));
    // Back after a while (often the next day): the numbers have moved on.
    _lifecycle = AppLifecycleListener(onResume: () {
      if (DateTime.now().difference(_lastRefresh).inMinutes < 5) return;
      _lastRefresh = DateTime.now();
      LearnerRefresh.bump();
      syncUnreadNotifications();
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    setState(() => _tab = index);
    if (_branch != 0) widget.navigationShell!.goBranch(0);
  }

  void _open(String route) {
    if (_branchRoutes.contains(route)) {
      context.go(route);
    } else {
      context.push(route);
    }
  }

  void _openNotifications() {
    context.push(AppRoutes.notifications).then((_) => syncUnreadNotifications());
  }

  void _askBhaiya() {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(builder: (_) => const AiMentorChatScreen()),
    );
  }

  Future<void> _startSession(PracticeRequest request) =>
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(
          builder: (_) => PracticeSessionScreen(
            request: request,
            insights: widget.insights,
            repository: widget.repository,
          ),
        ),
      );

  void _startTopic(CurriculumTopic topic) {
    final name = topic.label(bangla: AppStrings.of(context).isBangla);
    unawaited(_startSession(
        PracticeRequest.topic(topic.id, '${topic.subjectName} · $name')));
  }

  /// Opens what /me/today suggested: open mistakes, the weakest topic, or a
  /// mixed set.
  Future<void> _startNextStep(TodayNextStep step) async {
    final topics = await _insights.fetchCurriculum();
    if (!mounted) return;
    if (topics == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(context.tr(
            'Couldn’t open the session. Check your connection and try again.',
            'সেশনটি খোলা গেল না। ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করো।')),
      ));
      return;
    }
    final bangla = AppStrings.of(context).isBangla;
    final topic = topics.where((t) => t.id == step.topicId).firstOrNull;
    PracticeRequest? request;
    if (step.mode == 'vault') {
      final ids = await _insights.fetchMistakeIds(
          topicId: step.topicId, limit: step.questions);
      if (!mounted) return;
      if (ids.isNotEmpty) {
        request = PracticeRequest.questions(
            ids,
            topic?.label(bangla: bangla) ??
                context.tr('Fix your mistakes', 'ভুলগুলো ঠিক করো'));
      }
    }
    if (request == null && topic != null) {
      request = PracticeRequest.topic(
          topic.id, '${topic.subjectName} · ${topic.label(bangla: bangla)}',
          size: step.questions);
    }
    request ??= PracticeRequest.mixed(
        _mixedTopics(topics), context.tr('Mixed practice', 'মিশ্র অনুশীলন'),
        size: step.questions);
    await _startSession(request);
  }

  /// Up to 20 topics (the API's limit), taken from every subject in turn.
  static List<int> _mixedTopics(List<CurriculumTopic> topics) {
    final bySubject = <String, List<int>>{};
    for (final t in topics) {
      (bySubject[t.subjectCode] ??= []).add(t.id);
    }
    return [
      for (var round = 0; round < topics.length; round++)
        for (final ids in bySubject.values)
          if (round < ids.length) ids[round]
    ].take(20).toList();
  }

  void _openGoalPicker(TodayGoal goal) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          GoalPickerSheet(goal: goal, repository: widget.repository),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    ref.listen(userProfileProvider, (_, next) {
      if (next != null && next != shellProfile) updateShellProfile(next);
    });
    final profile = ref.watch(userProfileProvider);
    final more = moreDestinations(context);

    Widget contentFor(bool desktop) => KeyedSubtree(
          key: _contentKey,
          child: IndexedStack(
            index: _branch == 0 ? _tab : 4,
            children: [
              TodayScreen(
                profile: profile,
                repository: widget.repository,
                insights: widget.insights,
                onStartNextStep: _startNextStep,
                onOpenReview: () => _selectTab(2),
                onOpenGoalPicker: _openGoalPicker,
                onStartBattle: () => context.push(AppRoutes.battle),
                onOpenPlan: () => _open(AppRoutes.dashboardPlan),
                onEditTargets: () =>
                    context.push(AppRoutes.onboarding, extra: profile),
                onOpenStreak: () => context.push(AppRoutes.streakModal),
                actions: desktop
                    ? const []
                    : [
                        const ThemeToggleIconButton(),
                        _NotificationsButton(
                          unread: unreadNotificationCount,
                          color: c.textPrimary,
                          onPressed: _openNotifications,
                        ),
                        IconButton(
                          tooltip: context.tr(
                              'Profile & settings', 'প্রোফাইল ও সেটিংস'),
                          icon: CircleAvatar(
                            radius: 16,
                            backgroundColor: c.surfaceHero,
                            child: Text(
                              (profile?.name.trim().isEmpty ?? true)
                                  ? 'P'
                                  : profile!.name
                                      .trim()
                                      .characters
                                      .first
                                      .toUpperCase(),
                              style: RedesignTypography.labelButton(
                                  c.textOnDark),
                            ),
                          ),
                          onPressed: () => context.push(AppRoutes.profile),
                        ),
                      ],
              ),
              RedesignPracticeTopicsScreen(
                insights: widget.insights,
                onStartTopic: _startTopic,
                onOpen: _open,
              ),
              ReviewScreen(repository: widget.repository),
              ProgressScreen(
                repository: widget.repository,
                insights: widget.insights,
                onOpenProfile:
                    desktop ? null : () => context.push(AppRoutes.profile),
                onOpenRankings: () => _open(AppRoutes.dashboardRanks),
                onOpenInsights: () => context.push(AppRoutes.insights),
              ),
              if (widget.navigationShell != null)
                Column(
                  children: [
                    if (!desktop && _branch != 0 && _branch != _liveBranch)
                      _BranchHeader(
                        title: more
                                .where((m) => m.route == _branchRoutes[_branch])
                                .firstOrNull
                                ?.label ??
                            '',
                        onBack: () => _selectTab(_tab),
                      ),
                    Expanded(child: widget.navigationShell!),
                  ],
                ),
            ],
          ),
        );

    return PopScope(
      // System back returns to Today before it leaves the app.
      canPop: _branch == 0 && _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _selectTab(_branch == 0 ? 0 : _tab);
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final desktop = constraints.maxWidth >= _desktopBreakpoint;
          final content = contentFor(desktop);
          return Scaffold(
            backgroundColor: c.bgPage,
            body: SafeArea(
              bottom: false,
              child: desktop
                  ? Row(
                      children: [
                        _DesktopNavSidebar(
                          selectedTab: _branch == 0 ? _tab : null,
                          selectedRoute:
                              _branch == 0 ? null : _branchRoutes[_branch],
                          more: more,
                          onSelect: _selectTab,
                          onOpen: _open,
                          onAskBhaiya: _askBhaiya,
                          onOpenProfile: () => context.push(AppRoutes.profile),
                          notifications: _NotificationsButton(
                            unread: unreadNotificationCount,
                            color: Colors.white,
                            onPressed: _openNotifications,
                          ),
                          profileName: profile?.name.trim() ?? '',
                        ),
                        Expanded(
                          child: Center(
                            child: ConstrainedBox(
                              constraints:
                                  const BoxConstraints(maxWidth: 1080),
                              child: content,
                            ),
                          ),
                        ),
                      ],
                    )
                  : content,
            ),
            floatingActionButton: desktop
                ? null
                : FloatingActionButton.extended(
                    heroTag: 'ask_bhaiya_fab',
                    tooltip: context.tr('Ask Bhaiya', 'ভাইয়াকে জিজ্ঞাসা করো'),
                    backgroundColor: c.surfaceHero,
                    foregroundColor: c.textOnDark,
                    elevation: 4,
                    onPressed: _askBhaiya,
                    icon: const Icon(Icons.psychology_alt_rounded, size: 20),
                    label: Text(context.tr('Ask Bhaiya', 'ভাইয়াকে জিজ্ঞাসা করো'),
                        style: RedesignTypography.labelButton(c.textOnDark)
                            .copyWith(fontSize: 13)),
                  ),
            bottomNavigationBar: desktop
                ? null
                : RedesignBottomNav(
                    selectedIndex: _tab,
                    onItemSelected: _selectTab,
                    liveSelected: _branch == _liveBranch,
                    onLive: () => _open(AppRoutes.dashboardLive),
                  ),
          );
        },
      ),
    );
  }
}

class _NotificationsButton extends StatelessWidget {
  final int unread;
  final Color color;
  final VoidCallback onPressed;

  const _NotificationsButton({
    required this.unread,
    required this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: unread > 0
            ? context.tr('Notifications, $unread unread',
                'নোটিফিকেশন, $unread টি না-পড়া')
            : context.tr('Notifications', 'নোটিফিকেশন'),
        color: color,
        onPressed: onPressed,
        icon: Badge(
          isLabelVisible: unread > 0,
          smallSize: 8,
          child: const Icon(Icons.notifications_outlined),
        ),
      );
}

/// Title and way back for a page opened from Practice.
class _BranchHeader extends StatelessWidget {
  final String title;
  final VoidCallback onBack;

  const _BranchHeader({required this.title, required this.onBack});

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          const SizedBox(width: RedesignSpacing.s4),
          IconButton(
            tooltip: context.tr('Back', 'ফিরে যাও'),
            icon: Icon(Icons.arrow_back_rounded, color: c.textPrimary),
            onPressed: onBack,
          ),
          Expanded(
            child: Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: RedesignTypography.displayH3(c.textPrimary)),
          ),
        ],
      ),
    );
  }
}

class _DesktopNavSidebar extends StatelessWidget {
  final int? selectedTab;
  final String? selectedRoute;
  final List<MoreDestination> more;
  final ValueChanged<int> onSelect;
  final ValueChanged<String> onOpen;
  final VoidCallback onAskBhaiya;
  final VoidCallback onOpenProfile;
  final Widget notifications;
  final String profileName;

  const _DesktopNavSidebar({
    required this.selectedTab,
    required this.selectedRoute,
    required this.more,
    required this.onSelect,
    required this.onOpen,
    required this.onAskBhaiya,
    required this.onOpenProfile,
    required this.notifications,
    required this.profileName,
  });

  @override
  Widget build(BuildContext context) {
    final tabs = [
      (context.tr('Today', 'আজ'), Icons.home_outlined),
      (context.tr('Practice', 'অনুশীলন'), Icons.menu_book_outlined),
      (context.tr('Review', 'রিভিউ'), Icons.repeat_rounded),
      (context.tr('Progress', 'অগ্রগতি'), Icons.bar_chart_outlined),
    ];
    return Container(
      width: 244,
      color: const Color(0xFF2E1426),
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight:
                  (constraints.maxHeight - 48).clamp(0.0, double.infinity),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Prep404Logo(height: 36, onDark: true),
                          SizedBox(height: 6),
                          Text(
                            kIsWeb
                                ? 'Student Web App · app.prep404.app'
                                : 'Student Workspace · Prep404',
                            style: TextStyle(
                              color: Color(0xFFC4B5C0),
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    for (final (i, t) in tabs.indexed)
                      _SidebarNavTile(
                        label: t.$1,
                        icon: t.$2,
                        selected: selectedTab == i,
                        onTap: () => onSelect(i),
                      ),
                    const Divider(height: 24, color: Color(0x33FFFFFF)),
                    for (final m in more)
                      _SidebarNavTile(
                        label: m.label,
                        icon: m.icon,
                        selected: selectedRoute == m.route,
                        onTap: () => onOpen(m.route),
                      ),
                    const SizedBox(height: 12),
                    RedesignButton(
                      label: context.tr('Ask Bhaiya', 'ভাইয়াকে জিজ্ঞাসা করো'),
                      onPressed: onAskBhaiya,
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const ThemeToggleIconButton(color: Colors.white),
                        notifications,
                      ],
                    ),
                    const SizedBox(height: 8),
                    Material(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      child: ListTile(
                        onTap: onOpenProfile,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        leading: const Icon(Icons.account_circle_outlined,
                            color: Colors.white),
                        title: Text(
                          profileName.isEmpty
                              ? context.tr('Account', 'অ্যাকাউন্ট')
                              : profileName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarNavTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _SidebarNavTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? RedesignColors.light.textOnPrimary
        : const Color(0xFFE5DCE2);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected
              ? RedesignColors.light.actionPrimary
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Icon(icon, size: 19, color: color),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        color: color,
                        fontSize: 13.5,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
