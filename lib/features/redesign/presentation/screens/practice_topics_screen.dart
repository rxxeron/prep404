import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/repositories/v2_redesign_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/prep404_logo.dart';
import '../../../../core/widgets/redesign_components.dart';
import 'practice_feedback_screen.dart';

class PracticeTopicSummary {
  final String id;
  final String subject;
  final String title;
  final double mastery;
  final int dueMistakes;
  final int questionCount;

  const PracticeTopicSummary({
    required this.id,
    required this.subject,
    required this.title,
    required this.mastery,
    required this.dueMistakes,
    required this.questionCount,
  });
}

/// Figma L01 — Practice topics browser with subject chips, mastery bars, and quick drill launch.
class RedesignPracticeTopicsScreen extends StatefulWidget {
  final List<PracticeTopicSummary>? topics;
  final V2RedesignRepository? repository;
  final ValueChanged<PracticeTopicSummary>? onStartTopic;

  const RedesignPracticeTopicsScreen({
    super.key,
    this.topics,
    this.repository,
    this.onStartTopic,
  });

  @override
  State<RedesignPracticeTopicsScreen> createState() =>
      _RedesignPracticeTopicsScreenState();
}

class _RedesignPracticeTopicsScreenState
    extends State<RedesignPracticeTopicsScreen> {
  late final V2RedesignRepository _repo =
      widget.repository ?? V2RedesignRepository();
  String _selectedSubject = 'All';
  List<PracticeTopicSummary>? _liveTopics;

  @override
  void initState() {
    super.initState();
    if (widget.topics == null) {
      _loadTopics();
    }
  }

  Future<void> _loadTopics() async {
    final raw = await _repo.fetchPracticeTopicsRaw();
    if (!mounted || raw.isEmpty) return;
    setState(() {
      _liveTopics = raw
          .map(
            (m) {
              final id = m['id']?.toString() ?? m['topicId']?.toString() ?? '';
              final topicNum = m['topicId'];
              return PracticeTopicSummary(
                id: id,
                subject: m['subject']?.toString() ?? 'Mixed',
                title: m['title']?.toString() ??
                    (topicNum != null ? 'Topic #$topicNum' : 'Topic Drill'),
                mastery: ((m['mastery'] as num?)?.toDouble() ?? 0.0)
                    .clamp(0.0, 1.0),
                dueMistakes: (m['dueMistakes'] as num?)?.toInt() ??
                    (m['openMistakes'] as num?)?.toInt() ??
                    0,
                questionCount: (m['questionCount'] as num?)?.toInt() ??
                    (m['seen'] as num?)?.toInt() ??
                    20,
              );
            },
          )
          .where((t) => t.id.isNotEmpty)
          .toList();
    });
  }

  static const _subjects = ['All', 'Physics', 'Math', 'Chemistry', 'English'];

  static const _defaultTopics = [
    PracticeTopicSummary(
      id: 'phy-vectors',
      subject: 'Physics',
      title: 'Vectors & Kinematics',
      mastery: 0.72,
      dueMistakes: 3,
      questionCount: 42,
    ),
    PracticeTopicSummary(
      id: 'math-calculus',
      subject: 'Math',
      title: 'Differential Calculus',
      mastery: 0.48,
      dueMistakes: 5,
      questionCount: 58,
    ),
    PracticeTopicSummary(
      id: 'chem-organic',
      subject: 'Chemistry',
      title: 'Organic Reaction Mechanisms',
      mastery: 0.61,
      dueMistakes: 2,
      questionCount: 36,
    ),
    PracticeTopicSummary(
      id: 'eng-grammar',
      subject: 'English',
      title: 'Admission Grammar & Idioms',
      mastery: 0.85,
      dueMistakes: 0,
      questionCount: 50,
    ),
  ];

  List<PracticeTopicSummary> get _visibleTopics {
    final all = widget.topics ?? _liveTopics ?? _defaultTopics;
    if (_selectedSubject == 'All') return all;
    return all.where((t) => t.subject == _selectedSubject).toList();
  }

  void _launchTopic(PracticeTopicSummary topic) {
    if (widget.onStartTopic != null) {
      widget.onStartTopic!(topic);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PracticeFeedbackScreen(
          title: '${topic.subject} · ${topic.title}',
          items: [
            PracticeFeedbackItem(
              id: '${topic.id}-1',
              stem: 'Quick drill on ${topic.title}: choose the best answer.',
              options: const [
                'Apply conservation law directly',
                'Differentiate with respect to time',
                'Check boundary conditions first',
                'Use dimensional consistency',
              ],
              correctIndex: 0,
              explanation:
                  'Starting from the governing invariant avoids extra algebra under timed admission exam pressure.',
              topicTag: topic.title,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final items = _visibleTopics;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 680;
        return ListView(
          padding: EdgeInsets.fromLTRB(
            isWide ? RedesignSpacing.s32 : RedesignSpacing.s20,
            isWide ? RedesignSpacing.s24 : RedesignSpacing.s16,
            isWide ? RedesignSpacing.s32 : RedesignSpacing.s20,
            RedesignSpacing.s32,
          ),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Practice topics',
                      style: RedesignTypography.displayH2(c.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Pick one weak topic for a focused 10-question drill.',
                      style: RedesignTypography.bodyCaption(c.textSecondary),
                    ),
                  ],
                ),
                const Prep404Logo(height: 22),
              ],
            ),
            const SizedBox(height: RedesignSpacing.s16),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _subjects.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(width: RedesignSpacing.s8),
                itemBuilder: (context, index) {
                  final subj = _subjects[index];
                  final selected = _selectedSubject == subj;
                  return ChoiceChip(
                    label: Text(subj),
                    selected: selected,
                    selectedColor: c.surfaceHero,
                    backgroundColor: c.bgSubtle,
                    side: BorderSide(
                      color: selected ? c.surfaceHero : c.borderDefault,
                    ),
                    labelStyle: RedesignTypography.bodyCaption(
                      selected ? c.textOnDark : c.textSecondary,
                    ),
                    onSelected: (_) => setState(() => _selectedSubject = subj),
                  );
                },
              ),
            ),
            const SizedBox(height: RedesignSpacing.s20),
            if (isWide)
              for (var i = 0; i < items.length; i += 2)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _buildTopicCard(c, items[i])),
                    const SizedBox(width: RedesignSpacing.s16),
                    Expanded(
                      child: i + 1 < items.length
                          ? _buildTopicCard(c, items[i + 1])
                          : const SizedBox.shrink(),
                    ),
                  ],
                )
            else
              ...items.map((topic) => _buildTopicCard(c, topic)),
          ],
        ).animate().fadeIn(duration: 240.ms);
      },
    );
  }

  Widget _buildTopicCard(RedesignColors c, PracticeTopicSummary topic) {
    final pct = (topic.mastery * 100).round();
    return Container(
      margin: const EdgeInsets.only(bottom: RedesignSpacing.s12),
      padding: const EdgeInsets.all(RedesignSpacing.s16),
      decoration: BoxDecoration(
        color: c.surfaceCard,
        borderRadius: BorderRadius.circular(RedesignRadii.md),
        border: Border.all(color: c.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: c.surfacePlumSoft,
                  borderRadius: BorderRadius.circular(RedesignRadii.full),
                ),
                child: Text(
                  topic.subject.toUpperCase(),
                  style: RedesignTypography.labelOverline(c.textBrand),
                ),
              ),
              const Spacer(),
              if (topic.dueMistakes > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: c.surfaceReviewSoft,
                    borderRadius: BorderRadius.circular(RedesignRadii.full),
                  ),
                  child: Text(
                    '${topic.dueMistakes} due',
                    style: RedesignTypography.bodyCaption(c.textReview),
                  ),
                ),
            ],
          ),
          const SizedBox(height: RedesignSpacing.s8),
          Text(
            topic.title,
            style: RedesignTypography.displayH3(c.textPrimary),
          ),
          const SizedBox(height: RedesignSpacing.s8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Mastery $pct%',
                style: RedesignTypography.bodyCaption(c.textSecondary),
              ),
              Text(
                '${topic.questionCount} questions',
                style: RedesignTypography.bodyCaption(c.textMuted),
              ),
            ],
          ),
          const SizedBox(height: RedesignSpacing.s8),
          RedesignProgressBar(
            value: topic.mastery,
            tone: topic.mastery >= 0.75
                ? RedesignProgressTone.review
                : RedesignProgressTone.primary,
          ),
          const SizedBox(height: RedesignSpacing.s12),
          RedesignButton(
            label: 'Start 10-question drill',
            variant: RedesignButtonVariant.secondary,
            onPressed: () => _launchTopic(topic),
          ),
        ],
      ),
    );
  }
}
