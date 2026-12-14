import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/models/user_profile.dart';
import '../../../../core/repositories/v2_redesign_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/redesign_components.dart';

/// R07 Progress · you first, then league (plus L10 Weekly league & U01 Profile access).
class ProgressScreen extends StatefulWidget {
  final UserProfile? profile;
  final ProgressSnapshot? initialProgress;
  final VoidCallback? onOpenProfile;

  const ProgressScreen({
    super.key,
    this.profile,
    this.initialProgress,
    this.onOpenProfile,
  });

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  final V2RedesignRepository _repo = V2RedesignRepository();
  ProgressSnapshot _progress = const ProgressSnapshot(
    xp: 0,
    currentStreak: 0,
    longestStreak: 0,
    freezes: 0,
    consistency: 'developing',
    answered: 0,
    correct: 0,
  );
  bool _loading = false;
  bool _loadFailed = false;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    if (widget.initialProgress != null) {
      _progress = widget.initialProgress!;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    final generation = ++_loadGeneration;
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    final res = await _repo.fetchProgress();
    if (!mounted || generation != _loadGeneration) return;
    setState(() {
      if (res != null) {
        _progress = res;
      } else {
        _loadFailed = true;
      }
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final accuracy = _progress.answered > 0
        ? ((_progress.correct / _progress.answered) * 100).round()
        : 0;

    final statsCard = Container(
      padding: const EdgeInsets.all(RedesignSpacing.s20),
      decoration: BoxDecoration(
        color: c.surfaceCard,
        borderRadius: BorderRadius.circular(RedesignRadii.lg),
        border: Border.all(color: c.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'YOUR PROGRESS',
            style: RedesignTypography.labelOverline(c.textBrand),
          ),
          const SizedBox(height: RedesignSpacing.s12),
          Row(
            children: [
              _StatCell(
                label: 'Streak',
                value: '${_progress.currentStreak}d',
              ),
              _StatCell(
                label: 'Accuracy',
                value: '$accuracy%',
              ),
              _StatCell(
                label: 'Answered',
                value: '${_progress.answered}',
              ),
              _StatCell(
                label: 'XP',
                value: '${_progress.xp}',
              ),
            ],
          ),
          const SizedBox(height: RedesignSpacing.s12),
          Text(
            'Longest streak: ${_progress.longestStreak} days · ${_progress.freezes} freeze(s) ready',
            style: RedesignTypography.bodyCaption(c.textSecondary),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 240.ms).slideY(begin: 0.03, end: 0);

    final leagueCard = Container(
      padding: const EdgeInsets.all(RedesignSpacing.s20),
      decoration: BoxDecoration(
        color: c.surfacePlumSoft,
        borderRadius: BorderRadius.circular(RedesignRadii.lg),
        border: Border.all(color: c.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'THIS WEEK’S LEAGUE',
            style: RedesignTypography.labelOverline(c.textBrand),
          ),
          const SizedBox(height: RedesignSpacing.s8),
          Text(
            'Top 10 move up on Sunday night',
            style: RedesignTypography.labelButton(c.textPrimary),
          ),
          const SizedBox(height: RedesignSpacing.s4),
          Text(
            'Points come from correct answers, not time spent.',
            style: RedesignTypography.bodyCaption(c.textSecondary),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 80.ms, duration: 240.ms);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 680;
        return RefreshIndicator(
          onRefresh: _load,
          color: c.actionPrimary,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(
              horizontal: isWide ? RedesignSpacing.s32 : RedesignSpacing.s20,
              vertical: isWide ? RedesignSpacing.s24 : RedesignSpacing.s16,
            ),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Progress',
                      style: RedesignTypography.displayH2(c.textPrimary),
                    ),
                  ),
                  if (widget.onOpenProfile != null)
                    IconButton(
                      icon: Icon(Icons.person_outline_rounded,
                          color: c.textPrimary),
                      tooltip: 'Profile & settings',
                      onPressed: widget.onOpenProfile,
                    ),
                ],
              ),
              if (_loadFailed) ...[
                const SizedBox(height: RedesignSpacing.s12),
                const RedesignBanner(
                  message:
                      'Could not refresh your progress. Pull down to retry.',
                  tone: RedesignBannerTone.offline,
                ),
              ],
              if (_loading) ...[
                const SizedBox(height: RedesignSpacing.s8),
                const RedesignProgressBar(
                    value: 0.4, tone: RedesignProgressTone.brand),
              ],
              const SizedBox(height: RedesignSpacing.s16),
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 7, child: statsCard),
                    const SizedBox(width: RedesignSpacing.s16),
                    Expanded(flex: 5, child: leagueCard),
                  ],
                )
              else ...[
                statsCard,
                const SizedBox(height: RedesignSpacing.s16),
                leagueCard,
              ],
            ],
          ),
        );
      },
    );
  }
}

class _StatCell extends StatelessWidget {
  final String label;
  final String value;

  const _StatCell({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: RedesignTypography.displayH3(c.textPrimary)),
          const SizedBox(height: RedesignSpacing.s4),
          Text(label, style: RedesignTypography.bodyCaption(c.textMuted)),
        ],
      ),
    );
  }
}
