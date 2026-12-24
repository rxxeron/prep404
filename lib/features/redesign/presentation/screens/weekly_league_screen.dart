import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/repositories/v2_redesign_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/prep404_logo.dart';
import '../../../../core/widgets/page_width.dart';

class LeagueEntry {
  final int rank;
  final String displayName;
  final int xp;
  final bool isCurrentUser;

  const LeagueEntry({
    required this.rank,
    required this.displayName,
    required this.xp,
    this.isCurrentUser = false,
  });
}

/// Figma L10 — Full Weekly League standings with promotion zone and privacy-first opt-out note.
class RedesignWeeklyLeagueScreen extends StatefulWidget {
  final String tierName;
  final int promotionCutoff;
  final List<LeagueEntry> entries;
  final V2RedesignRepository? repository;

  const RedesignWeeklyLeagueScreen({
    super.key,
    this.tierName = 'Silver League',
    this.promotionCutoff = 3,
    required this.entries,
    this.repository,
  });

  @override
  State<RedesignWeeklyLeagueScreen> createState() =>
      _RedesignWeeklyLeagueScreenState();
}

class _RedesignWeeklyLeagueScreenState
    extends State<RedesignWeeklyLeagueScreen> {
  late final V2RedesignRepository _repo =
      widget.repository ?? V2RedesignRepository();
  List<LeagueEntry>? _liveEntries;

  @override
  void initState() {
    super.initState();
    if (widget.entries.isEmpty || widget.repository != null) {
      _loadLeague();
    }
  }

  Future<void> _loadLeague() async {
    final raw = await _repo.fetchWeeklyLeagueRaw();
    if (!mounted || raw.isEmpty) return;
    setState(() {
      _liveEntries = List.generate(raw.length, (i) {
        final m = raw[i];
        return LeagueEntry(
          rank: (m['rank'] as num?)?.toInt() ?? (i + 1),
          displayName: m['displayName']?.toString() ??
              m['name']?.toString() ??
              m['user_id']?.toString() ??
              'Learner',
          xp: (m['xp'] as num?)?.toInt() ??
              (m['weekly_xp'] as num?)?.toInt() ??
              0,
          isCurrentUser: m['isCurrentUser'] == true,
        );
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final displayEntries = _liveEntries ?? widget.entries;
    return Scaffold(
      backgroundColor: c.bgPage,
      appBar: AppBar(
        backgroundColor: c.bgPage,
        elevation: 0,
        title: Text(
          'Weekly league',
          style: RedesignTypography.displayH3(c.textPrimary),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: RedesignSpacing.s16),
            child: Center(child: Prep404Logo(height: 22)),
          ),
        ],
      ),
      body: PageWidth(child: SafeArea(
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
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: c.accentSunshine,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.leaderboard_rounded,
                      color: c.textOnPrimary,
                    ),
                  ),
                  const SizedBox(width: RedesignSpacing.s16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.tierName.toUpperCase(),
                          style:
                              RedesignTypography.labelOverline(c.accentSunshine),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Top ${widget.promotionCutoff} learners promote next Sunday',
                          style: RedesignTypography.bodyRegular(c.textOnDark),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: RedesignSpacing.s20),
            ...displayEntries.map((entry) {
              final promoted = entry.rank <= widget.promotionCutoff;
              return Container(
                margin: const EdgeInsets.only(bottom: RedesignSpacing.s8),
                padding: const EdgeInsets.symmetric(
                  horizontal: RedesignSpacing.s16,
                  vertical: RedesignSpacing.s12,
                ),
                decoration: BoxDecoration(
                  color: entry.isCurrentUser
                      ? c.surfacePrimarySoft
                      : c.surfaceCard,
                  borderRadius: BorderRadius.circular(RedesignRadii.md),
                  border: Border.all(
                    color: entry.isCurrentUser
                        ? c.actionPrimary
                        : c.borderDefault,
                    width: entry.isCurrentUser ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 32,
                      child: Text(
                        '#${entry.rank}',
                        style: RedesignTypography.labelButton(
                          promoted ? c.textReview : c.textSecondary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        entry.isCurrentUser
                            ? '${entry.displayName} (You)'
                            : entry.displayName,
                        style: RedesignTypography.bodyRegular(c.textPrimary),
                      ),
                    ),
                    Text(
                      '${entry.xp} XP',
                      style: RedesignTypography.labelButton(c.textBrand),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: RedesignSpacing.s12),
            Text(
              'Leagues are optional — your personal accuracy and review streak always come first.',
              textAlign: TextAlign.center,
              style: RedesignTypography.bodyCaption(c.textMuted),
            ),
          ],
        ).animate().fadeIn(duration: 240.ms),
      )),
    );
  }
}
