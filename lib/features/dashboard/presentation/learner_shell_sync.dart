import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/user_profile.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/repositories/exam_repository.dart';
import '../../../core/services/api_client.dart';
import '../../../core/services/cache_service.dart';
import '../../../core/services/fcm_service.dart';
import '../../../core/services/supabase_service.dart';

/// What a signed-in shell does besides drawing: record the app open, ask once
/// for notification permission, and keep the streak and unread dot current.
/// Used by both the redesign shell and the classic one.
mixin LearnerShellSync<T extends StatefulWidget> on State<T> {
  UserProfile? shellProfile;
  int activeStreakDays = 0;
  int unreadNotificationCount = 0;

  void startShellSync(UserProfile? profile) {
    shellProfile = profile;
    final cached = ExamRepository.cachedStreak;
    activeStreakDays = cached != null && cached['streak'] is Map
        ? (cached['streak']['currentStreak'] as num?)?.toInt() ??
            profile?.studyStreakDays ??
            0
        : profile?.studyStreakDays ?? 0;
    if (profile == null) return;
    syncLiveStreak();
    syncUnreadNotifications();
    ApiClient().recordAppOpen();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) FcmService().showPermissionPromptIfNeeded(context);
      });
    });
  }

  void updateShellProfile(UserProfile profile) {
    shellProfile = profile;
    activeStreakDays = profile.studyStreakDays;
    syncLiveStreak();
    syncUnreadNotifications();
  }

  Future<void> syncUnreadNotifications() async {
    try {
      final id = shellProfile?.id ?? '';
      final list = await ExamRepository()
          .fetchUserNotifications(userId: id.isNotEmpty ? id : null);
      if (!mounted) return;
      final unread = list.where((n) => !n.isRead).length;
      if (unread != unreadNotificationCount) {
        setState(() => unreadNotificationCount = unread);
      }
    } catch (_) {}
  }

  Future<void> syncLiveStreak() async {
    final profile = shellProfile;
    if (profile == null) return;
    try {
      final uid = profile.id.isNotEmpty
          ? profile.id
          : (SupabaseService().currentUser?.id ??
              CacheService().loadProfile()?.id);
      final res = await ExamRepository().fetchUserStreakDetails(userId: uid);
      if (res == null || res['success'] != true || res['streak'] is! Map) {
        return;
      }
      final cur = (res['streak']['currentStreak'] as num?)?.toInt() ?? 0;
      // The profile may have changed while waiting: only the streak is new.
      final current = shellProfile;
      if (!mounted || current == null || current.id != profile.id) return;
      if (cur == activeStreakDays && current.studyStreakDays == cur) return;
      final updated = current.copyWith(studyStreakDays: cur);
      setState(() {
        activeStreakDays = cur;
        shellProfile = updated;
      });
      CacheService().saveProfile(updated);
      try {
        ProviderScope.containerOf(context, listen: false)
            .read(userProfileProvider.notifier)
            .setProfile(updated);
      } catch (_) {}
    } catch (_) {}
  }
}
