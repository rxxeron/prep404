import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/repositories/learning_insights_repository.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/widgets/prep_skeleton.dart';
import '../../../../core/widgets/page_width.dart';

/// "Where you stand": subject-wise and topic-wise standing, what is weak, and a
/// step-by-step plan where every step starts a practice session in one tap.
class LearningInsightsScreen extends StatefulWidget {
  final LearningInsightsRepository? repository;
  const LearningInsightsScreen({super.key, this.repository});

  @override
  State<LearningInsightsScreen> createState() => _LearningInsightsScreenState();
}

class _LearningInsightsScreenState extends State<LearningInsightsScreen> {
  late final LearningInsightsRepository _repo =
      widget.repository ?? LearningInsightsRepository();
  LearnerInsights? _insights;
  List<CurriculumSubject> _subjects = const [];

  /// The server names only the topic; the subject comes from the curriculum.
  Map<int, String> _topicSubjects = const {};
  final Map<int, String> _topicNames = {};
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    final results = await Future.wait([_repo.fetchInsights(), _repo.fetchSubjects()]);
    final insights = results[0] as LearnerInsights?;
    final subjects = results[1] as List<CurriculumSubject>;
    // Load topic names across all subjects (insights can group legacy/mixed
    // topics under 'general', whose code does not match a single subject).
    final names = await Future.wait(
        subjects.map((s) => _repo.fetchTopicNames(s.id)));
    _topicSubjects = {
      for (final (n, s) in subjects.indexed)
        for (final id in names[n].keys) id: s.name,
    };
    if (!mounted) return;
    setState(() {
      _insights = insights;
      _subjects = subjects;
      for (final m in names) {
        _topicNames.addAll(m);
      }
      _failed = insights == null;
      _loading = false;
    });
  }

  String _subjectName(String code) =>
      _subjects.where((s) => s.code == code).map((s) => s.name).firstOrNull ??
      code.replaceAll('_', ' ');
  String _topicName(int id) => _topicNames[id] ?? 'Topic $id';

  void _practise(Map<String, dynamic> request, String title) {
    context.push(AppRoutes.insightsPractice,
        extra: {'request': request, 'title': title}).then((_) => _load());
  }

  void _run(Recommendation r) {
    if (r.practice == null) {
      context.push(AppRoutes.mistakeVault);
      return;
    }
    final title = r.kind == 'practice_subject'
        ? '${_subjectName(r.subjectCode ?? '')} practice'
        : r.topicId != null
            ? _topicName(r.topicId!)
            : 'Practice';
    _practise(r.practice!, title);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Where you stand',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        leading: IconButton(
            icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
      ),
      body: PageWidth(maxWidth: PageWidth.cards, child: _loading
          ? const PrepPageSkeleton()
          : RefreshIndicator(onRefresh: _load, child: _body(context))),
    );
  }

  Widget _body(BuildContext context) {
    final theme = Theme.of(context);
    final i = _insights;
    if (_failed || i == null) {
      return ListView(children: [
        const SizedBox(height: 120),
        const Center(child: Text("Couldn't load your progress.")),
        Center(
            child: TextButton(onPressed: _load, child: const Text('Try again'))),
      ]);
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (i.isEmpty) ...[
          Text('Answer a few practice questions and your strengths and weak spots will show up here.',
              style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
        ],
        if (i.recommendations.isNotEmpty) ...[
          _heading(context, 'Your plan'),
          for (final (n, r) in i.recommendations.indexed) _planCard(context, n + 1, r),
          const SizedBox(height: 20),
        ],
        if (i.subjects.isNotEmpty) ...[
          _heading(context, 'By subject'),
          for (final s in i.subjects) _subjectRow(context, s),
          const SizedBox(height: 20),
        ],
        if (i.weakTopics.isNotEmpty) ...[
          _heading(context, 'Needs work'),
          for (final t in i.weakTopics) _topicRow(context, t),
          const SizedBox(height: 20),
        ],
        if (i.strengths.isNotEmpty) ...[
          _heading(context, 'Your strengths'),
          for (final t in i.strengths) _topicRow(context, t, practise: false),
          const SizedBox(height: 20),
        ],
        _heading(context, 'Practise a subject'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in _subjects)
              ActionChip(
                label: Text(s.name),
                onPressed: () {
                  final weak = i.subjects
                          .where((x) => x.subjectCode == s.code)
                          .firstOrNull
                          ?.weakTopicIds ??
                      const <int>[];
                  _practise({
                    'mode': 'subject',
                    'subjectCode': s.code,
                    'size': 15,
                    if (weak.isNotEmpty) 'weakTopicIds': weak.take(20).toList(),
                  }, '${s.name} practice');
                },
              ),
          ],
        ),
      ],
    );
  }

  Widget _heading(BuildContext context, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.bold)),
      );

  Widget _planCard(BuildContext context, int step, Recommendation r) {
    final title = switch (r.kind) {
      'review_mistakes' => 'Fix your mistakes',
      'practice_topic' => 'Practise ${_topicName(r.topicId ?? 0)}',
      'practice_subject' => 'Strengthen ${_subjectName(r.subjectCode ?? '')}',
      'build_baseline' => 'Try new topics',
      _ => 'Practice',
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(child: Text('$step')),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(r.reason),
        trailing: const Icon(Icons.play_arrow_rounded),
        onTap: () => _run(r),
      ),
    );
  }

  Widget _subjectRow(BuildContext context, SubjectStanding s) {
    final color = _colorFor(s.mastery);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                  child: Text(_subjectName(s.subjectCode),
                      style: const TextStyle(fontWeight: FontWeight.w600))),
              Text('${s.mastery}%',
                  style: TextStyle(fontWeight: FontWeight.bold, color: color)),
            ]),
            const SizedBox(height: 6),
            LinearProgressIndicator(
                value: s.mastery / 100, color: color, minHeight: 6),
            const SizedBox(height: 6),
            Text(
              '${s.accuracy ?? 0}% correct · ${s.seen} answered · ${s.topicsPractised} topics'
              '${s.weakTopicIds.isNotEmpty ? ' · ${s.weakTopicIds.length} weak' : ''}'
              '${s.openMistakes > 0 ? ' · ${s.openMistakes} mistakes to fix' : ''}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _topicRow(BuildContext context, TopicStanding t, {bool practise = true}) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: _colorFor(t.mastery).withValues(alpha: 0.15),
        child: Text('${t.mastery}',
            style: TextStyle(
                color: _colorFor(t.mastery), fontWeight: FontWeight.bold, fontSize: 13.5)),
      ),
      title: Text(_topicName(t.topicId)),
      subtitle: Text(
          '${_topicSubjects[t.topicId] ?? _subjectName(t.subjectCode)} · ${t.accuracy ?? 0}% of ${t.seen} correct'),
      trailing: practise
          ? TextButton(
              onPressed: () => _practise(
                  {'mode': 'topic', 'topicId': t.topicId, 'size': 10},
                  _topicName(t.topicId)),
              child: const Text('Practise'))
          : null,
    );
  }

  Color _colorFor(int mastery) => mastery >= 85
      ? Colors.green
      : mastery >= 60
          ? Colors.teal
          : mastery >= 35
              ? Colors.orange
              : Colors.redAccent;
}
