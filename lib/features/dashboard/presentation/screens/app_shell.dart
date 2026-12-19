import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/models/user_profile.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/repositories/exam_repository.dart';
import '../../../../core/services/api_client.dart';
import '../../../../core/services/cache_service.dart';
import '../../../../core/services/fcm_service.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/prep404_logo.dart';
import '../../../ai_mentor/presentation/screens/ai_mentor_chat_screen.dart';
import '../widgets/prep_bottom_nav_bar.dart';

/// Persistent six-branch learner shell. Each branch keeps its own navigator
/// stack and tab state through GoRouter's StatefulShellRoute.
class AppShell extends StatefulWidget {
  final StatefulNavigationShell navigationShell;
  final UserProfile profile;
  final VoidCallback onOpenStreak;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenProfile;

  const AppShell({
    super.key,
    required this.navigationShell,
    required this.profile,
    required this.onOpenStreak,
    required this.onOpenNotifications,
    required this.onOpenProfile,
  });

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final GlobalKey _shellHostKey = GlobalKey();
  late UserProfile _currentProfile;
  int _activeStreakDays = 0;
  int _unreadNotificationCount = 0;

  @override
  void initState() {
    super.initState();
    _currentProfile = widget.profile;
    final cached = ExamRepository.cachedStreak;
    if (cached != null && cached['streak'] is Map) {
      _activeStreakDays =
          (cached['streak']['currentStreak'] as num?)?.toInt() ??
              widget.profile.studyStreakDays;
    } else {
      _activeStreakDays = widget.profile.studyStreakDays;
    }
    _syncLiveStreak();
    _syncUnreadNotifications();
    ApiClient().recordAppOpen();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) {
          FcmService().showPermissionPromptIfNeeded(context);
        }
      });
    });
  }

  @override
  void didUpdateWidget(covariant AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.profile != oldWidget.profile) {
      _currentProfile = widget.profile;
      _activeStreakDays = widget.profile.studyStreakDays;
      _syncLiveStreak();
      _syncUnreadNotifications();
    }
  }

  Future<void> _syncUnreadNotifications() async {
    try {
      final list = await ExamRepository().fetchUserNotifications(
        userId: _currentProfile.id.isNotEmpty ? _currentProfile.id : null,
      );
      if (mounted) {
        final unread = list.where((n) => !n.isRead).length;
        if (unread != _unreadNotificationCount) {
          setState(() => _unreadNotificationCount = unread);
        }
      }
    } catch (_) {}
  }

  Future<void> _syncLiveStreak() async {
    try {
      final effectiveUid = _currentProfile.id.isNotEmpty
          ? _currentProfile.id
          : (SupabaseService().currentUser?.id ??
              CacheService().loadProfile()?.id);
      final res = await ExamRepository().fetchUserStreakDetails(
        userId: effectiveUid,
      );
      if (res != null && res['success'] == true && res['streak'] is Map) {
        final cur = (res['streak']['currentStreak'] as num?)?.toInt() ?? 0;
        if (mounted &&
            (cur != _activeStreakDays ||
                _currentProfile.studyStreakDays != cur)) {
          setState(() {
            _activeStreakDays = cur;
            _currentProfile = _currentProfile.copyWith(studyStreakDays: cur);
          });
          CacheService().saveProfile(_currentProfile);
          try {
            final container = ProviderScope.containerOf(context, listen: false);
            container
                .read(userProfileProvider.notifier)
                .setProfile(_currentProfile);
          } catch (_) {}
        }
      }
    } catch (_) {}
  }

  static const double _desktopBreakpoint = 900.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final strings = AppStrings.of(context);
    final displayStreak = _activeStreakDays > 0
        ? _activeStreakDays
        : _currentProfile.studyStreakDays;
    final navItems = [
      (label: strings.navHome, icon: Icons.home_rounded),
      (label: strings.navPlan, icon: Icons.trending_up_rounded),
      (label: strings.navQuestionBank, icon: Icons.inventory_2_rounded),
      (label: strings.navLive, icon: Icons.bolt_rounded),
      (label: strings.navHistory, icon: Icons.history_rounded),
      (label: 'Ranks', icon: Icons.emoji_events_rounded),
    ];

    final shellContent = KeyedSubtree(
      key: _shellHostKey,
      child: widget.navigationShell,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= _desktopBreakpoint;
        return Scaffold(
          backgroundColor: colors.background,
          appBar: isDesktop
              ? null
              : AppBar(
                  backgroundColor: colors.surface,
                  surfaceTintColor: Colors.transparent,
                  centerTitle: true,
                  leadingWidth: 92,
                  leading: Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: Center(
                      child: Tooltip(
                        message:
                            'Study streak: $displayStreak day${displayStreak == 1 ? '' : 's'}',
                        child: InkWell(
                          onTap: () {
                            widget.onOpenStreak();
                            Future.delayed(const Duration(milliseconds: 500),
                                () {
                              if (mounted) _syncLiveStreak();
                            });
                          },
                          borderRadius: BorderRadius.circular(24),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 44),
                            padding:
                                const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: colors.accentSunshine
                                  .withValues(alpha: 0.28),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.local_fire_department_rounded,
                                    color: colors.deepPlum, size: 18),
                                const SizedBox(width: 4),
                                Text(
                                  '$displayStreak',
                                  style: TextStyle(
                                    color: colors.deepPlum,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  title: const Prep404Logo(height: 32),
                  actions: [
                    const ThemeToggleIconButton(),
                    IconButton(
                      tooltip: 'Notifications',
                      onPressed: () {
                        widget.onOpenNotifications();
                        Future.delayed(const Duration(milliseconds: 500), () {
                          if (mounted) _syncUnreadNotifications();
                        });
                      },
                      icon: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          const Icon(Icons.notifications_outlined),
                          if (_unreadNotificationCount > 0)
                            Positioned(
                              top: -2,
                              right: -2,
                              child: Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  color: colors.tangerine,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: IconButton(
                        tooltip: 'Profile and account',
                        onPressed: widget.onOpenProfile,
                        icon: CircleAvatar(
                          radius: 16,
                          backgroundColor: colors.deepPlum,
                          child: Text(
                            _currentProfile.name.trim().isEmpty
                                ? 'P'
                                : _currentProfile.name
                                    .trim()[0]
                                    .toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
          body: isDesktop
              ? Row(
                  children: [
                    Container(
                      width: 244,
                      color: const Color(0xFF2E1426),
                      child: LayoutBuilder(
                        builder: (context, sidebarConstraints) =>
                            SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 22),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: (sidebarConstraints.maxHeight - 44)
                                  .clamp(0.0, double.infinity),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    const Padding(
                                      padding:
                                          EdgeInsets.symmetric(horizontal: 8),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Prep404Logo(height: 34, onDark: true),
                                          SizedBox(height: 6),
                                          Text(
                                            kIsWeb
                                                ? 'Web · app.prep404.app'
                                                : 'Admission Prep Workspace',
                                            style: TextStyle(
                                              color: Color(0xFFC4B5C0),
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    for (var i = 0; i < navItems.length; i++)
                                      Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 4),
                                        child: InkWell(
                                          onTap: () {
                                            HapticFeedback.selectionClick();
                                            widget.navigationShell.goBranch(
                                              i,
                                              initialLocation: i ==
                                                  widget.navigationShell
                                                      .currentIndex,
                                            );
                                          },
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          child: Container(
                                            height: 42,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12),
                                            decoration: BoxDecoration(
                                              color: widget.navigationShell
                                                          .currentIndex ==
                                                      i
                                                  ? const Color(0xFFFF7A36)
                                                  : Colors.transparent,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Row(
                                              children: [
                                                Icon(
                                                  navItems[i].icon,
                                                  size: 18,
                                                  color: widget.navigationShell
                                                              .currentIndex ==
                                                          i
                                                      ? Colors.white
                                                      : const Color(0xFFE5DCE2),
                                                ),
                                                const SizedBox(width: 10),
                                                Text(
                                                  navItems[i].label,
                                                  style: TextStyle(
                                                    color: widget
                                                                .navigationShell
                                                                .currentIndex ==
                                                            i
                                                        ? Colors.white
                                                        : const Color(
                                                            0xFFE5DCE2),
                                                    fontWeight: widget
                                                                .navigationShell
                                                                .currentIndex ==
                                                            i
                                                        ? FontWeight.w700
                                                        : FontWeight.w500,
                                                    fontSize: 13.5,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    const SizedBox(height: 10),
                                    FilledButton.icon(
                                      onPressed: () {
                                        HapticFeedback.lightImpact();
                                        Navigator.of(context,
                                                rootNavigator: true)
                                            .push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                const AiMentorChatScreen(),
                                          ),
                                        );
                                      },
                                      icon: const Icon(
                                          Icons.psychology_alt_rounded,
                                          size: 18),
                                      label: const Text('Ask Bhaiya AI'),
                                      style: FilledButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFFFF7A36),
                                        foregroundColor: Colors.white,
                                        minimumSize: const Size.fromHeight(42),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      children: [
                                        const ThemeToggleIconButton(),
                                        const SizedBox(width: 6),
                                        IconButton(
                                          tooltip: 'Notifications',
                                          color: Colors.white,
                                          onPressed:
                                              widget.onOpenNotifications,
                                          icon: const Icon(
                                            Icons.notifications_outlined,
                                            size: 20,
                                          ),
                                        ),
                                        const Spacer(),
                                        TextButton.icon(
                                          onPressed: widget.onOpenStreak,
                                          icon: const Icon(
                                            Icons.local_fire_department_rounded,
                                            color: Color(0xFFFFD166),
                                            size: 18,
                                          ),
                                          label: Text(
                                            '$displayStreak',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    OutlinedButton.icon(
                                      onPressed: widget.onOpenProfile,
                                      icon: const Icon(
                                          Icons.person_outline_rounded,
                                          size: 18),
                                      label: Text(
                                        _currentProfile.name.trim().isEmpty
                                            ? 'Account'
                                            : _currentProfile.name,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.white,
                                        side: BorderSide(
                                          color: Colors.white
                                              .withValues(alpha: 0.2),
                                        ),
                                        minimumSize: const Size.fromHeight(40),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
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
                    ),
                    Expanded(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1080),
                          child: SizedBox.expand(child: shellContent),
                        ),
                      ),
                    ),
                  ],
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: SizedBox.expand(child: shellContent),
                  ),
                ),
          floatingActionButton: isDesktop
              ? null
              : FloatingActionButton.extended(
                  heroTag: 'ask_bhaiya_fab',
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    Navigator.of(context, rootNavigator: true).push(
                      MaterialPageRoute(
                        builder: (_) => const AiMentorChatScreen(),
                      ),
                    );
                  },
                  backgroundColor: colors.deepPlum,
                  foregroundColor: Colors.white,
                  elevation: 4,
                  icon: const Icon(Icons.psychology_alt_rounded, size: 20),
                  label: const Text(
                    'Ask Bhaiya',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                  ),
                ),
          bottomNavigationBar: isDesktop
              ? null
              : SafeArea(
                  bottom: true,
                  minimum: const EdgeInsets.only(bottom: 8),
                  child: Center(
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 960),
                      child: PrepBottomNavBar(
                        selectedIndex: widget.navigationShell.currentIndex,
                        onItemSelected: (index) {
                          HapticFeedback.selectionClick();
                          widget.navigationShell.goBranch(
                            index,
                            initialLocation:
                                index == widget.navigationShell.currentIndex,
                          );
                        },
                      ),
                    ),
                  ),
                ),
        );
      },
    );
  }
}
