import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final displayStreak = _activeStreakDays > 0
        ? _activeStreakDays
        : _currentProfile.studyStreakDays;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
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
                  Future.delayed(const Duration(milliseconds: 500), () {
                    if (mounted) _syncLiveStreak();
                  });
                },
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: colors.accentSunshine.withValues(alpha: 0.28),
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
                      : _currentProfile.name.trim()[0].toUpperCase(),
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
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: SizedBox.expand(child: widget.navigationShell),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'ask_bhaiya_fab',
        onPressed: () {
          HapticFeedback.lightImpact();
          Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute(builder: (_) => const AiMentorChatScreen()),
          );
        },
        backgroundColor: colors.deepPlum,
        foregroundColor: Colors.white,
        elevation: 4,
        icon: const Icon(Icons.psychology_alt_rounded, size: 20),
        label: const Text(
          'Ask Bhaiya',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
        ),
      ),
      bottomNavigationBar: SafeArea(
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
                  initialLocation: index == widget.navigationShell.currentIndex,
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
