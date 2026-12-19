import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/user_profile.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/repositories/v2_redesign_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/prep404_logo.dart';
import '../../../../core/widgets/redesign_components.dart';
import 'ask_bhaiya_redesign_screen.dart';
import 'practice_topics_screen.dart';
import 'profile_settings_redesign_screen.dart';
import 'progress_screen.dart';
import 'review_screen.dart';
import 'today_screen.dart';

/// 4-Tab Redesign App Shell (Today · Practice · Review · Progress) + Bhaiya FAB.
class RedesignAppShell extends ConsumerStatefulWidget {
  final int initialTab;
  final VoidCallback? onResetProfile;

  const RedesignAppShell({
    super.key,
    this.initialTab = 0,
    this.onResetProfile,
  });

  @override
  ConsumerState<RedesignAppShell> createState() => _RedesignAppShellState();
}

class _RedesignAppShellState extends ConsumerState<RedesignAppShell> {
  final GlobalKey _tabContentKey = GlobalKey();
  late int _tabIndex = widget.initialTab.clamp(0, 3);
  int _todayRefreshNonce = 0;
  int _practiceSessionNonce = 0;

  void _handleStartNextStep(TodayNextStep step) {
    setState(() {
      if (step.mode == 'review') {
        _tabIndex = 2;
      } else {
        _practiceSessionNonce++;
        _tabIndex = 1;
      }
    });
  }

  void _openBhaiyaChat() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AskBhaiyaRedesignScreen(),
      ),
    );
  }

  void _openGoalPicker() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _GoalPickerSheet(
        onSaved: () {
          if (mounted) setState(() => _todayRefreshNonce++);
        },
      ),
    );
  }

  void _openProfile(UserProfile? profile) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RedesignProfileSettingsScreen(
          profile: profile,
          onSignOut: widget.onResetProfile,
        ),
      ),
    );
  }

  static const double _desktopBreakpoint = 900.0;

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final profile = ref.watch(userProfileProvider);

    final tabContent = KeyedSubtree(
      key: _tabContentKey,
      child: IndexedStack(
        index: _tabIndex,
        children: [
          TodayScreen(
            profile: profile,
            refreshNonce: _todayRefreshNonce,
            onStartSession: () => setState(() => _tabIndex = 1),
            onStartNextStep: _handleStartNextStep,
            onOpenReview: () => setState(() => _tabIndex = 2),
            onOpenGoalPicker: _openGoalPicker,
          ),
          RedesignPracticeTopicsScreen(
            key: ValueKey('practice_$_practiceSessionNonce'),
          ),
          const ReviewScreen(),
          ProgressScreen(
            profile: profile,
            onOpenProfile: () => _openProfile(profile),
          ),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= _desktopBreakpoint;
        return Scaffold(
          backgroundColor: c.bgPage,
          body: SafeArea(
            bottom: false,
            child: isDesktop
                ? Row(
                    children: [
                      _DesktopNavSidebar(
                        selectedIndex: _tabIndex,
                        onSelect: (index) => setState(() => _tabIndex = index),
                        onAskBhaiya: _openBhaiyaChat,
                        onOpenProfile: () => _openProfile(profile),
                        profileName: profile?.name ?? 'Candidate',
                      ),
                      Expanded(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1080),
                            child: tabContent,
                          ),
                        ),
                      ),
                    ],
                  )
                : tabContent,
          ),
          floatingActionButton: isDesktop
              ? null
              : Semantics(
                  button: true,
                  label: 'Ask Bhaiya',
                  child: FloatingActionButton(
                    backgroundColor: c.surfaceHero,
                    foregroundColor: c.textOnDark,
                    shape: const CircleBorder(),
                    elevation: 4,
                    onPressed: _openBhaiyaChat,
                    child:
                        const Icon(Icons.chat_bubble_outline_rounded, size: 24),
                  ),
                ),
          bottomNavigationBar: isDesktop
              ? null
              : RedesignBottomNav(
                  selectedIndex: _tabIndex,
                  onItemSelected: (index) => setState(() => _tabIndex = index),
                ),
        );
      },
    );
  }
}

class _DesktopNavSidebar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onAskBhaiya;
  final VoidCallback onOpenProfile;
  final String profileName;

  const _DesktopNavSidebar({
    required this.selectedIndex,
    required this.onSelect,
    required this.onAskBhaiya,
    required this.onOpenProfile,
    required this.profileName,
  });

  static const _items = [
    (label: 'Today', icon: Icons.wb_sunny_outlined, activeIcon: Icons.wb_sunny_rounded),
    (label: 'Practice', icon: Icons.menu_book_outlined, activeIcon: Icons.menu_book_rounded),
    (label: 'Review', icon: Icons.replay_circle_filled_outlined, activeIcon: Icons.replay_circle_filled_rounded),
    (label: 'Progress', icon: Icons.insights_outlined, activeIcon: Icons.insights_rounded),
  ];

  @override
  Widget build(BuildContext context) {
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
                    for (var i = 0; i < _items.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: _SidebarNavTile(
                          label: _items[i].label,
                          icon: selectedIndex == i
                              ? _items[i].activeIcon
                              : _items[i].icon,
                          selected: selectedIndex == i,
                          onTap: () => onSelect(i),
                        ),
                      ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: onAskBhaiya,
                      icon: const Icon(Icons.chat_bubble_outline_rounded,
                          size: 18),
                      label: const Text('Ask Bhaiya AI'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFFF7A36),
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
                InkWell(
                  onTap: onOpenProfile,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: const Color(0xFFFF7A36),
                          child: Text(
                            profileName.trim().isEmpty
                                ? 'S'
                                : profileName.trim()[0].toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            profileName.trim().isEmpty
                                ? 'Candidate'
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
                        const Icon(
                          Icons.settings_outlined,
                          color: Color(0xFFC4B5C0),
                          size: 18,
                        ),
                      ],
                    ),
                  ),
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFF7A36) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 19,
              color: selected ? Colors.white : const Color(0xFFE5DCE2),
            ),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : const Color(0xFFE5DCE2),
                fontSize: 13.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalPickerSheet extends StatefulWidget {
  final VoidCallback onSaved;

  const _GoalPickerSheet({required this.onSaved});

  @override
  State<_GoalPickerSheet> createState() => _GoalPickerSheetState();
}

class _GoalPickerSheetState extends State<_GoalPickerSheet> {
  final V2RedesignRepository _repo = V2RedesignRepository();
  int _selectedMinutes = 20;
  bool _saving = false;
  String? _saveError;

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    const options = [
      (minutes: 10, subtitle: 'About 10 questions'),
      (minutes: 20, subtitle: 'Recommended · about 20 questions'),
      (minutes: 30, subtitle: 'Steady daily practice'),
      (minutes: 45, subtitle: 'Intensive exam sprint'),
    ];

    return Container(
      padding: EdgeInsets.only(
        left: RedesignSpacing.s20,
        right: RedesignSpacing.s20,
        top: RedesignSpacing.s20,
        bottom: MediaQuery.of(context).viewInsets.bottom + RedesignSpacing.s24,
      ),
      decoration: BoxDecoration(
        color: c.surfaceCard,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(RedesignRadii.lg),
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          Text(
            'How much time can you give each day?',
            style: RedesignTypography.displayH2(c.textPrimary),
          ),
          const SizedBox(height: RedesignSpacing.s4),
          Text(
            'You can change this any time. Small and steady beats big and rare.',
            style: RedesignTypography.bodyRegular(c.textSecondary),
          ),
          const SizedBox(height: RedesignSpacing.s16),
          ...options.map((opt) {
            final selected = _selectedMinutes == opt.minutes;
            return Padding(
              padding: const EdgeInsets.only(bottom: RedesignSpacing.s8),
              child: InkWell(
                onTap: () => setState(() => _selectedMinutes = opt.minutes),
                borderRadius: BorderRadius.circular(RedesignRadii.md),
                child: Container(
                  padding: const EdgeInsets.all(RedesignSpacing.s16),
                  decoration: BoxDecoration(
                    color: selected ? c.surfacePlumSoft : c.surfaceCard,
                    borderRadius: BorderRadius.circular(RedesignRadii.md),
                    border: Border.all(
                      color: selected ? c.borderFocus : c.borderDefault,
                      width: selected ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        selected
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_off_rounded,
                        color: selected ? c.borderFocus : c.borderStrong,
                      ),
                      const SizedBox(width: RedesignSpacing.s12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${opt.minutes} min',
                              style:
                                  RedesignTypography.labelButton(c.textPrimary),
                            ),
                            Text(
                              opt.subtitle,
                              style: RedesignTypography.bodyRegular(
                                  c.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: RedesignSpacing.s12),
          if (_saveError != null) ...[
            RedesignBanner(
              message: _saveError!,
              tone: RedesignBannerTone.warning,
            ),
            const SizedBox(height: RedesignSpacing.s12),
          ],
          RedesignButton(
            label: 'Save daily goal',
            isLoading: _saving,
            onPressed: () async {
              setState(() {
                _saving = true;
                _saveError = null;
              });
              final ok = await _repo.updateGoal(dailyMinutes: _selectedMinutes);
              if (!context.mounted) return;
              if (ok) {
                widget.onSaved();
                Navigator.of(context).pop();
              } else {
                setState(() {
                  _saving = false;
                  _saveError = 'Could not save your daily goal. Try again.';
                });
              }
            },
          ),
        ],
      ),
      ),
    );
  }
}
