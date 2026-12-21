import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/learning_insights_repository.dart';
import '../../../../core/repositories/v2_redesign_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/redesign_components.dart';
import '../../learner_refresh.dart';

/// R07 Progress · you first, then the league.
class ProgressScreen extends StatefulWidget {
  final V2RedesignRepository? repository;
  final LearningInsightsRepository? insights;
  final VoidCallback? onOpenProfile;
  final VoidCallback? onOpenRankings;
  final VoidCallback? onOpenInsights;

  const ProgressScreen({
    super.key,
    this.repository,
    this.insights,
    this.onOpenProfile,
    this.onOpenRankings,
    this.onOpenInsights,
  });

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  late final _repo = widget.repository ?? V2RedesignRepository();
  late final _insights = widget.insights ?? LearningInsightsRepository();
  ProgressSnapshot? _progress;
  List<TopicPractice> _practice = const [];
  Map<int, CurriculumTopic> _topics = const {};
  LeagueStanding? _league;
  bool _loading = false;
  bool _failed = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    LearnerRefresh.revision.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    LearnerRefresh.revision.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() => _loading = true);
    final (progress, practice, topics, league) = await (
      _repo.fetchProgress(),
      _insights.fetchPracticeMap(),
      _insights.fetchCurriculum(),
      _insights.fetchLeague(),
    ).wait;
    if (!mounted || generation != _generation) return;
    setState(() {
      _loading = false;
      _failed = progress == null;
      _progress = progress ?? _progress;
      _practice = practice ?? _practice;
      if (topics != null) _topics = {for (final t in topics) t.id: t};
      _league = league;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final progress = _progress;
    if (progress == null) {
      return _loading
          ? Center(child: CircularProgressIndicator(color: c.actionPrimary))
          : RedesignRetry(
              title: context.tr('Couldn’t load your progress',
                  'তোমার অগ্রগতি লোড করা গেল না'),
              message: context.tr('Check your connection and try again.',
                  'ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করো।'),
              action: context.tr('Try again', 'আবার চেষ্টা করো'),
              onRetry: _load,
            );
    }

    final mastery = _practice
        .where((p) => p.seen > 0 && _topics.containsKey(p.topicId))
        .toList()
      ..sort((a, b) => b.seen.compareTo(a.seen));
    final left = [
      _WeekCard(byDay: progress.questionsByDay),
      _MasteryCard(
        rows: [
          for (final p in mastery.take(6)) (_topics[p.topicId]!, p.mastery),
        ],
        onOpenInsights: widget.onOpenInsights,
      ),
    ];
    final right = [
      _StatsCard(progress: progress),
      if (_league != null)
        _LeagueCard(standing: _league!, onTap: widget.onOpenRankings),
    ];
    Widget column(List<Widget> cards) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final card in cards)
              Padding(
                padding: const EdgeInsets.only(bottom: RedesignSpacing.s16),
                child: card,
              ),
          ],
        );

    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 680;
      return RefreshIndicator(
        onRefresh: _load,
        color: c.actionPrimary,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
              wide ? 32 : 20, wide ? 24 : 16, wide ? 32 : 20, 80),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(context.tr('Progress', 'অগ্রগতি'),
                      style: RedesignTypography.displayH2(c.textPrimary)),
                ),
                if (widget.onOpenProfile != null)
                  IconButton(
                    icon:
                        Icon(Icons.person_outline_rounded, color: c.textPrimary),
                    tooltip: context.tr('Profile & settings', 'প্রোফাইল ও সেটিংস'),
                    onPressed: widget.onOpenProfile,
                  ),
              ],
            ),
            if (_failed) ...[
              const SizedBox(height: RedesignSpacing.s12),
              RedesignBanner(
                message: context.tr(
                    'Couldn’t refresh. These are your last loaded numbers.',
                    'রিফ্রেশ করা গেল না। এগুলো শেষবার লোড হওয়া তথ্য।'),
                tone: RedesignBannerTone.offline,
              ),
            ],
            const SizedBox(height: RedesignSpacing.s16),
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 7, child: column(left)),
                  const SizedBox(width: RedesignSpacing.s16),
                  Expanded(flex: 5, child: column(right)),
                ],
              )
            else
              column([...left, ...right]),
          ],
        ),
      );
    });
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  final Color? color;
  final VoidCallback? onTap;

  const _Card({required this.child, this.color, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    return Material(
      color: color ?? c.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(RedesignRadii.lg),
        side: BorderSide(color: c.borderDefault),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
            padding: const EdgeInsets.all(RedesignSpacing.s20), child: child),
      ),
    );
  }
}

/// Questions answered on each of the last seven days (Asia/Dhaka days, as the
/// server counts them).
class _WeekCard extends StatelessWidget {
  final Map<String, int> byDay;

  const _WeekCard({required this.byDay});

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final dhaka = DateTime.now().toUtc().add(const Duration(hours: 6));
    final days = [
      for (var i = 6; i >= 0; i--)
        DateTime.utc(dhaka.year, dhaka.month, dhaka.day - i)
    ];
    final counts = [
      for (final d in days) byDay[d.toIso8601String().substring(0, 10)] ?? 0
    ];
    final max = counts.fold(0, (a, b) => a > b ? a : b);
    final total = counts.fold(0, (a, b) => a + b);
    final names = context
        .tr('Mon,Tue,Wed,Thu,Fri,Sat,Sun', 'সোম,মঙ্গল,বুধ,বৃহঃ,শুক্র,শনি,রবি')
        .split(',');

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(context.tr('This week', 'এই সপ্তাহ'),
                    style: RedesignTypography.labelButton(c.textPrimary)),
              ),
              Text(
                context.tr(total == 1 ? '1 question' : '$total questions',
                    '$total টি প্রশ্ন'),
                style: RedesignTypography.bodyRegular(c.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: RedesignSpacing.s16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Semantics(
                    label: '${names[days[i].weekday - 1]}: ${counts[i]}',
                    excludeSemantics: true,
                    child: Column(
                      children: [
                        Text(counts[i] == 0 ? '' : '${counts[i]}',
                            style: RedesignTypography.bodyCaption(c.textMuted)),
                        const SizedBox(height: RedesignSpacing.s4),
                        Container(
                          width: 20,
                          height: max == 0 ? 4 : 4 + 76 * counts[i] / max,
                          decoration: BoxDecoration(
                            color: counts[i] == 0
                                ? c.neutralTrack
                                : (i == 6 ? c.actionPrimary : c.surfaceHero),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(height: RedesignSpacing.s8),
                        Text(names[days[i].weekday - 1],
                            style: RedesignTypography.bodyCaption(
                                i == 6 ? c.textPrimary : c.textMuted)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MasteryCard extends StatelessWidget {
  final List<(CurriculumTopic, int)> rows;
  final VoidCallback? onOpenInsights;

  const _MasteryCard({required this.rows, this.onOpenInsights});

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final bangla = AppStrings.of(context).isBangla;
    return _Card(
      onTap: rows.isEmpty ? null : onOpenInsights,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(context.tr('Topic mastery', 'টপিকে দক্ষতা'),
                    style: RedesignTypography.labelButton(c.textPrimary)),
              ),
              if (rows.isNotEmpty && onOpenInsights != null)
                Icon(Icons.chevron_right_rounded, color: c.textSecondary),
            ],
          ),
          if (rows.isEmpty) ...[
            const SizedBox(height: RedesignSpacing.s8),
            Text(
              context.tr('Practise a topic and your mastery shows here.',
                  'কোনো টপিক অনুশীলন করলে তোমার দক্ষতা এখানে দেখা যাবে।'),
              style: RedesignTypography.bodyRegular(c.textSecondary),
            ),
          ],
          for (final (topic, mastery) in rows) ...[
            const SizedBox(height: RedesignSpacing.s16),
            Row(
              children: [
                Expanded(
                  child: Text(topic.label(bangla: bangla),
                      style: RedesignTypography.bodyRegular(c.textPrimary)),
                ),
                Text('$mastery%',
                    style: RedesignTypography.bodyRegular(c.textSecondary)),
              ],
            ),
            const SizedBox(height: RedesignSpacing.s8),
            RedesignProgressBar(
                value: mastery / 100, tone: RedesignProgressTone.brand),
          ],
        ],
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  final ProgressSnapshot progress;

  const _StatsCard({required this.progress});

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final p = progress;
    final accuracy =
        p.answered > 0 ? '${(p.correct / p.answered * 100).round()}%' : '–';
    Widget cell(String value, String label) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: RedesignTypography.displayH3(c.textPrimary)),
              const SizedBox(height: RedesignSpacing.s4),
              Text(label, style: RedesignTypography.bodyCaption(c.textMuted)),
            ],
          ),
        );
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.tr('ALL TIME', 'সব মিলিয়ে'),
              style: RedesignTypography.labelOverline(c.textBrand)),
          const SizedBox(height: RedesignSpacing.s12),
          Row(
            children: [
              cell('${p.answered}', context.tr('Answered', 'উত্তর')),
              cell(accuracy, context.tr('Right', 'সঠিক')),
              cell('${p.xp}', 'XP'),
            ],
          ),
          const SizedBox(height: RedesignSpacing.s16),
          Text(
            context.tr(
                'Streak ${p.currentStreak} · longest ${p.longestStreak}',
                'স্ট্রিক ${p.currentStreak} · সর্বোচ্চ ${p.longestStreak}'),
            style: RedesignTypography.bodyCaption(c.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _LeagueCard extends StatelessWidget {
  final LeagueStanding standing;
  final VoidCallback? onTap;

  const _LeagueCard({required this.standing, this.onTap});

  static String _ordinal(int n) {
    if (n % 100 >= 11 && n % 100 <= 13) return '${n}th';
    return switch (n % 10) {
      1 => '${n}st',
      2 => '${n}nd',
      3 => '${n}rd',
      _ => '${n}th',
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final s = standing;
    final gap = s.xpToNext;
    final String line;
    if (gap == null) {
      line = context.tr('You’re in first place with ${s.weeklyXp} XP this week.',
          'এই সপ্তাহে ${s.weeklyXp} XP নিয়ে তুমি প্রথম।');
    } else {
      line = context.tr(
          '${gap + 1} XP to pass the learner above you. The week ends Saturday night.',
          'উপরের জনকে পেরোতে আর ${gap + 1} XP। সপ্তাহ শেষ শনিবার রাতে।');
    }
    return _Card(
      color: c.surfacePlumSoft,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr(
                      '${_ordinal(s.rank)} of ${s.size} in your league',
                      'তোমার লিগে ${s.size} জনের মধ্যে ${s.rank} নম্বর'),
                  style: RedesignTypography.labelButton(c.textPrimary),
                ),
              ),
              if (onTap != null)
                Icon(Icons.chevron_right_rounded, color: c.textSecondary),
            ],
          ),
          const SizedBox(height: RedesignSpacing.s4),
          Text(line, style: RedesignTypography.bodyCaption(c.textSecondary)),
        ],
      ),
    );
  }
}
