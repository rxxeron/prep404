import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/user_profile.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/repositories/v2_redesign_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/redesign_components.dart';
import '../../../ai_mentor/presentation/screens/ai_mentor_chat_screen.dart';
import '../../../ai_tutor/services/ai_socratic_tutor.dart';
import '../../../dashboard/presentation/screens/profile_settings_screen.dart';
import '../../../practice/presentation/widgets/dynamic_practice_view.dart';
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
  late int _tabIndex = widget.initialTab.clamp(0, 3);
  int _todayRefreshNonce = 0;
  int _practiceSessionNonce = 0;
  String? _practiceSubjectId;
  final SocraticStudyHintService _studyHints = SocraticStudyHintService();

  void _handleStartNextStep(TodayNextStep step) {
    setState(() {
      if (step.mode == 'review') {
        _tabIndex = 2;
      } else {
        _practiceSubjectId = step.topicId?.toString();
        _practiceSessionNonce++;
        _tabIndex = 1;
      }
    });
  }

  void _openBhaiyaChat() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AiMentorChatScreen(),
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
    if (profile == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfileSettingsScreen(
          profile: profile,
          onLogOut: widget.onResetProfile ?? () {},
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final profile = ref.watch(userProfileProvider);

    return Scaffold(
      backgroundColor: c.bgPage,
      body: SafeArea(
        bottom: false,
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
            DynamicPracticeView(
              key: ValueKey('practice_${_practiceSubjectId ?? 'all'}_$_practiceSessionNonce'),
              studyHintService: _studyHints,
              initialSubjectId: _practiceSubjectId,
            ),
            const ReviewScreen(),
            ProgressScreen(
              profile: profile,
              onOpenProfile: () => _openProfile(profile),
            ),
          ],
        ),
      ),
      floatingActionButton: Semantics(
        button: true,
        label: 'Ask Bhaiya',
        child: FloatingActionButton(
          backgroundColor: c.surfaceHero,
          foregroundColor: c.textOnDark,
          shape: const CircleBorder(),
          elevation: 4,
          onPressed: _openBhaiyaChat,
          child: const Icon(Icons.chat_bubble_outline_rounded, size: 24),
        ),
      ),
      bottomNavigationBar: RedesignBottomNav(
        selectedIndex: _tabIndex,
        onItemSelected: (index) => setState(() => _tabIndex = index),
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
