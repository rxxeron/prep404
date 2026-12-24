import 'package:flutter/material.dart';
import '../../../../core/models/user_profile.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/dhaka_time.dart';
import '../widgets/dashboard_home_sections.dart';

/// Modern Prep404 Target-University Centric Dashboard
class PrivateUniDashboardScreen extends StatelessWidget {
  final UserProfile profile;
  final void Function({String? topicId, String? subjectId}) onStartPractice;
  final VoidCallback onStartBattle;
  final void Function(int tabIndex)? onSwitchTab;
  final void Function(int step)? onEditProfile;
  final bool isEnglish;

  const PrivateUniDashboardScreen({
    super.key,
    required this.profile,
    required this.onStartPractice,
    required this.onStartBattle,
    this.onSwitchTab,
    this.onEditProfile,
    this.isEnglish = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.background,
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 6),

            // Greeting Header
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${DhakaTime.greeting()}, ${profile.name}! 👋',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: colors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Track your target university admissions prep',
                        style: TextStyle(
                            fontSize: 13, color: colors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            DashboardHomeSections(
              profile: profile,
              onStartBattle: onStartBattle,
              onOpenPlan: () => onSwitchTab?.call(1),
              onEditTargets:
                  onEditProfile != null ? () => onEditProfile!(2) : null,
            ),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }
}
