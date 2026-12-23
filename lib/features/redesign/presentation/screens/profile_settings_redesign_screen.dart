import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/models/user_profile.dart';
import '../../../../core/repositories/v2_redesign_repository.dart';
import '../../../../core/services/analytics_service.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/prep404_logo.dart';
import '../../../../core/widgets/redesign_components.dart';
import 'onboarding_auth_reminder_screen.dart';
import 'payment_status_billing_screen.dart';
import 'paywall_checkout_screen.dart';
import 'redesign_utility_screens.dart';

/// Figma U01 — Profile & settings redesign, connecting reminders, billing, paywall, privacy, and account deletion.
class RedesignProfileSettingsScreen extends StatefulWidget {
  final UserProfile? profile;
  final VoidCallback? onSignOut;
  final V2RedesignRepository? repository;

  const RedesignProfileSettingsScreen({
    super.key,
    this.profile,
    this.onSignOut,
    this.repository,
  });

  @override
  State<RedesignProfileSettingsScreen> createState() =>
      _RedesignProfileSettingsScreenState();
}

class _RedesignProfileSettingsScreenState
    extends State<RedesignProfileSettingsScreen> {
  late bool _analyticsEnabled;
  late bool _trainingOptIn;

  @override
  void initState() {
    super.initState();
    _analyticsEnabled = AnalyticsService().enabled;
    _trainingOptIn = AnalyticsService().trainingOptIn;
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final name = widget.profile?.name ?? 'Prep404 Learner';
    final target = widget.profile?.hscGroup ??
        widget.profile?.institutionName ??
        'Admission Track';

    return Scaffold(
      backgroundColor: c.bgPage,
      appBar: AppBar(
        backgroundColor: c.bgPage,
        elevation: 0,
        title: Text(
          'Profile & settings',
          style: RedesignTypography.displayH3(c.textPrimary),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: RedesignSpacing.s16),
            child: Center(child: Prep404Logo(height: 22)),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.all(RedesignSpacing.s20),
              children: [
            Container(
              padding: const EdgeInsets.all(RedesignSpacing.s20),
              decoration: BoxDecoration(
                color: c.surfaceHero,
                borderRadius: BorderRadius.circular(RedesignRadii.lg),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: c.accentSunshine,
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : 'P',
                      style: RedesignTypography.displayH3(c.textOnPrimary),
                    ),
                  ),
                  const SizedBox(width: RedesignSpacing.s16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: RedesignTypography.displayH3(c.textOnDark),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          target,
                          style: RedesignTypography.bodyCaption(
                            c.textOnDark.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: RedesignSpacing.s24),
            Text(
              'STUDY & PLAN',
              style: RedesignTypography.labelOverline(c.textMuted),
            ),
            const SizedBox(height: RedesignSpacing.s8),
            _settingsTile(
              c,
              icon: Icons.alarm_rounded,
              title: 'Study rhythm & reminders',
              subtitle: 'Daily target minutes and quiet reminder time',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const RedesignStudyReminderScreen(),
                ),
              ),
            ),
            _settingsTile(
              c,
              icon: Icons.workspace_premium_rounded,
              title: 'Upgrade to Pro Season',
              subtitle: 'Unlimited drills, live ranks, and Ask Bhaiya',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const RedesignPaywallScreen(),
                ),
              ),
            ),
            _settingsTile(
              c,
              icon: Icons.receipt_long_rounded,
              title: 'Billing & payment history',
              subtitle: 'Plan status, SSLCommerz / bKash / Nagad receipts',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const RedesignBillingHistoryScreen(),
                ),
              ),
            ),
            const SizedBox(height: RedesignSpacing.s20),
            Text(
              'PRIVACY & DATA',
              style: RedesignTypography.labelOverline(c.textMuted),
            ),
            const SizedBox(height: RedesignSpacing.s8),
            Material(
              color: c.surfaceCard,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(RedesignRadii.md),
                side: BorderSide(color: c.borderDefault),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  SwitchListTile.adaptive(
                    title: Text(
                      'Learning analytics',
                      style: RedesignTypography.bodyRegular(c.textPrimary),
                    ),
                    subtitle: Text(
                      'Helps improve question difficulty calibration',
                      style: RedesignTypography.bodyCaption(c.textSecondary),
                    ),
                    value: _analyticsEnabled,
                    activeTrackColor: c.actionPrimary,
                    onChanged: (on) async {
                      setState(() => _analyticsEnabled = on);
                      await AnalyticsService().setEnabled(on);
                    },
                  ),
                  Divider(height: 1, color: c.borderDefault),
                  SwitchListTile.adaptive(
                    title: Text(
                      'Improve Prep404 AI with my activity',
                      style: RedesignTypography.bodyRegular(c.textPrimary),
                    ),
                    subtitle: Text(
                      'Optional — off by default',
                      style: RedesignTypography.bodyCaption(c.textSecondary),
                    ),
                    value: _trainingOptIn,
                    activeTrackColor: c.actionPrimary,
                    onChanged: !_analyticsEnabled
                        ? null
                        : (on) async {
                            setState(() => _trainingOptIn = on);
                            await AnalyticsService().setTrainingOptIn(on);
                          },
                  ),
                ],
              ),
            ),
            const SizedBox(height: RedesignSpacing.s20),
            Text(
              'ACCOUNT',
              style: RedesignTypography.labelOverline(c.textMuted),
            ),
            const SizedBox(height: RedesignSpacing.s8),
            _settingsTile(
              c,
              icon: Icons.delete_outline_rounded,
              title: 'Delete account',
              subtitle: 'Schedule permanent account removal',
              isDestructive: true,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => RedesignDeleteAccountScreen(
                    repository: widget.repository,
                    onDeleted: () {
                      Navigator.of(context).pop();
                      widget.onSignOut?.call();
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: RedesignSpacing.s16),
            if (widget.onSignOut != null)
              RedesignButton(
                label: 'Log out',
                variant: RedesignButtonVariant.secondary,
                onPressed: widget.onSignOut,
              ),
          ],
            ).animate().fadeIn(duration: 240.ms),
          ),
        ),
      ),
    );
  }

  Widget _settingsTile(
    RedesignColors c, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    final fg = isDestructive ? c.errorText : c.textPrimary;
    return Padding(
      padding: const EdgeInsets.only(bottom: RedesignSpacing.s8),
      child: Material(
        color: c.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(RedesignRadii.md),
          side: BorderSide(color: c.borderDefault),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          leading: Icon(icon, color: isDestructive ? c.errorText : c.textBrand),
          title: Text(title, style: RedesignTypography.labelButton(fg)),
          subtitle: Text(
            subtitle,
            style: RedesignTypography.bodyCaption(c.textSecondary),
          ),
          trailing: Icon(Icons.chevron_right_rounded, color: c.textMuted),
          onTap: onTap,
        ),
      ),
    );
  }
}
