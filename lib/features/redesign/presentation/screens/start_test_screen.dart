import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/learning_insights_repository.dart';
import '../../../../core/repositories/plan_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/prep_skeleton.dart';
import '../../../../core/widgets/redesign_components.dart';
import '../../learner_refresh.dart';
import '../widgets/plan_levels.dart';
import '../widgets/question_text.dart';
import '../../../../core/widgets/feature_gate.dart';

/// "Find your starting point": a short test for one exam that gets harder or
/// easier with the answers. No negative marking, no rank, no pass or fail.
/// Length, subjects, levels and the exams on offer all come from the server.
class StartTestScreen extends StatefulWidget {
  /// Codes of the universities the learner aims at, first choice first.
  final List<String> institutions;

  /// Right after onboarding the page leaves by itself when there is no test
  /// for these universities yet.
  final bool afterOnboarding;
  final PlanRepository? repository;
  final LearningInsightsRepository? insights;

  /// Leaves the page; true when the learner wants to see their plan.
  final ValueChanged<bool> onDone;

  const StartTestScreen({
    super.key,
    required this.institutions,
    this.afterOnboarding = false,
    this.repository,
    this.insights,
    required this.onDone,
  });

  @override
  State<StartTestScreen> createState() => _StartTestScreenState();
}

class _StartTestScreenState extends State<StartTestScreen> {
  late final _repo = widget.repository ?? PlanRepository();
  late final _insights = widget.insights ?? LearningInsightsRepository();
  bool _loading = true;
  bool _busy = false;
  bool _failed = false;
  List<StartExam>? _exams;
  String? _picked;
  StartTest? _test;

  /// An unfinished test from before, offered instead of started by itself.
  StartTest? _open;
  int? _selected;

  /// The answer on its way, kept so that a retry sends the same one.
  ({int position, int chosen, int ms})? _sending;
  final _clock = Stopwatch();
  Map<int, CurriculumTopic> _topics = const {};
  Map<String, String> _subjects = const {};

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
    final (exams, last, topics) = await (
      _repo.fetchExams(widget.institutions),
      _repo.fetchTest(),
      _insights.fetchCurriculum(),
    ).wait;
    if (!mounted) return;
    final open = last?.test?.question == null ? null : last!.test;
    if (widget.afterOnboarding && open == null && (exams?.isEmpty ?? true)) {
      // Nothing to offer: the learner goes on to Home as before.
      widget.onDone(false);
      return;
    }
    setState(() {
      _loading = false;
      _exams = exams;
      _open = open;
      _picked = exams?.length == 1 ? exams!.first.code : null;
      _names(topics);
    });
  }

  void _names(List<CurriculumTopic>? topics) {
    if (topics == null) return;
    _topics = {for (final t in topics) t.id: t};
    _subjects = {for (final t in topics) t.subjectCode: t.subjectName};
  }

  /// The names of the topics did not come: the result is there, so only they
  /// are asked for again.
  Future<void> _loadNames() async {
    final topics = await _insights.fetchCurriculum();
    if (mounted) setState(() => _names(topics));
  }

  void _show(StartTest? test) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _failed = test == null;
      if (test != null) {
        _test = test;
        _selected = null;
        _sending = null;
        _clock
          ..reset()
          ..start();
      }
    });
    // The plan and Home follow the result.
    if (test?.result != null) LearnerRefresh.bump();
  }

  Future<void> _start(String code) async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    _show(await _repo.start(code));
  }

  Future<void> _answer(int chosen) async {
    final q = _test!.question!;
    final answer = _sending ??=
        (position: q.position, chosen: chosen, ms: _clock.elapsedMilliseconds);
    setState(() {
      _busy = true;
      _failed = false;
    });
    _show(await _repo.answer(
        _test!.id, answer.position, answer.chosen, answer.ms));
  }

  String _subject(String code) => _subjects[code] ?? code;

  @override
  Widget build(BuildContext context) =>
      FeatureGate(feature: 'studyPlan', builder: _page);

  Widget _page(BuildContext context) {
    final c = RedesignColors.of(context);
    final test = _test;
    final asking = test?.question != null;
    return PopScope(
      // After onboarding there is nothing to go back to: Back leads to Home.
      canPop: !widget.afterOnboarding,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) widget.onDone(false);
      },
      child: Scaffold(
        backgroundColor: c.bgPage,
        appBar: AppBar(
          backgroundColor: c.bgPage,
          surfaceTintColor: Colors.transparent,
          automaticallyImplyLeading: false,
          title: Text(
              asking
                  ? _subject(test!.question!.subjectCode)
                  : context.tr(
                      'Find your starting point', 'শুরুটা কোথায়, দেখো'),
              style: RedesignTypography.displayH3(c.textPrimary)),
          actions: [
            if (test?.result == null)
              TextButton(
                onPressed: () => widget.onDone(false),
                child: Text(
                    asking
                        ? context.tr('Pause', 'থামাও')
                        : context.tr('Skip for now', 'এখন না'),
                    style: RedesignTypography.labelButton(c.textBrand)),
              ),
            const SizedBox(width: RedesignSpacing.s8),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: _loading
                  ? const PrepPageSkeleton()
                  : test?.result != null
                      ? _result(c, test!)
                      : asking
                          ? _question(c, test!)
                          : _intro(c),
            ),
          ),
        ),
      ),
    );
  }

  Widget _warning() => Padding(
        padding: const EdgeInsets.only(bottom: RedesignSpacing.s12),
        child: RedesignBanner(
          tone: RedesignBannerTone.warning,
          message: context.tr(
              'That didn’t reach us. Check your connection and try again.',
              'আমাদের কাছে পৌঁছায়নি। ইন্টারনেট দেখে আবার চেষ্টা করো।'),
        ),
      );

  Widget _intro(RedesignColors c) {
    final exams = _exams;
    if (exams == null && _open == null) {
      return RedesignRetry(
        title: context.tr('Couldn’t load the test', 'টেস্ট লোড করা গেল না'),
        message: context.tr('Check your connection and try again.',
            'ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করো।'),
        action: context.tr('Try again', 'আবার চেষ্টা করো'),
        onRetry: _load,
      );
    }
    final open = _open;
    final picked = exams?.where((e) => e.code == _picked).firstOrNull;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(RedesignSpacing.s20),
            children: [
              Text(
                context.tr(
                    'A short test shows where you stand in every subject, and builds your plan from it.',
                    'ছোট একটা টেস্টে বোঝা যাবে কোন বিষয়ে তুমি কোথায় আছ, আর সেখান থেকে তোমার প্ল্যান তৈরি হবে।'),
                style: RedesignTypography.bodyRegular(c.textPrimary),
              ),
              const SizedBox(height: RedesignSpacing.s20),
              for (final (icon, text) in [
                (
                  Icons.tune_rounded,
                  context.tr('It gets harder or easier with your answers.',
                      'তোমার উত্তর দেখে প্রশ্ন কঠিন বা সহজ হয়।')
                ),
                (
                  Icons.favorite_outline_rounded,
                  context.tr('No negative marking, no rank, no pass or fail.',
                      'নেগেটিভ মার্কিং নেই, র‍্যাঙ্ক নেই, পাশ-ফেলও নেই।')
                ),
                (
                  Icons.pause_circle_outline_rounded,
                  context.tr('Pause any time and go on later.',
                      'যেকোনো সময় থামিয়ে পরে শুরু করা যায়।')
                ),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: RedesignSpacing.s16),
                  child: Row(
                    children: [
                      Icon(icon, color: c.textBrand),
                      const SizedBox(width: RedesignSpacing.s12),
                      Expanded(
                          child: Text(text,
                              style: RedesignTypography.bodyRegular(
                                  c.textPrimary))),
                    ],
                  ),
                ),
              if (open == null) ...[
                const SizedBox(height: RedesignSpacing.s12),
                if (exams!.isEmpty)
                  Text(
                    context.tr(
                        'There is no starting test for your universities yet.',
                        'তোমার বিশ্ববিদ্যালয়ের জন্য এখনো কোনো স্টার্টিং টেস্ট নেই।'),
                    style: RedesignTypography.bodyRegular(c.textSecondary),
                  )
                else ...[
                  Text(
                      context.tr('Which exam are you preparing for?',
                          'কোন পরীক্ষার প্রস্তুতি নিচ্ছ?'),
                      style: RedesignTypography.displayH3(c.textPrimary)),
                  const SizedBox(height: RedesignSpacing.s12),
                  for (final e in exams)
                    Padding(
                      padding:
                          const EdgeInsets.only(bottom: RedesignSpacing.s12),
                      child: _exam(c, e),
                    ),
                ],
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(RedesignSpacing.s20),
          child: Column(
            children: [
              if (_failed) _warning(),
              if (open != null)
                RedesignButton(
                  label: context.tr(
                      'Go on: ${open.answered} of ${open.questions} done',
                      'চালিয়ে যাও: ${open.questions}টির মধ্যে ${open.answered}টি শেষ'),
                  onPressed: () => _show(open),
                )
              else if (exams!.isEmpty)
                RedesignButton(
                  label: context.tr('Back', 'ফিরে যাও'),
                  onPressed: () => widget.onDone(false),
                )
              else
                RedesignButton(
                  label: picked == null
                      ? context.tr('Choose an exam', 'একটি পরীক্ষা বেছে নাও')
                      : context.tr(
                          'Start: ${picked.questions} questions, about ${picked.minutes} min',
                          'শুরু করো: ${picked.questions}টি প্রশ্ন, প্রায় ${picked.minutes} মিনিট'),
                  loadingLabel: context.tr('Starting…', 'শুরু হচ্ছে…'),
                  isLoading: _busy,
                  onPressed: picked == null ? null : () => _start(picked.code),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _exam(RedesignColors c, StartExam e) {
    final on = e.code == _picked;
    return Semantics(
      selected: on,
      button: true,
      child: Material(
        color: on ? c.surfacePlumSoft : c.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(RedesignRadii.lg),
          side: BorderSide(
              color: on ? c.textBrand : c.borderDefault, width: on ? 2 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _busy ? null : () => setState(() => _picked = e.code),
          child: Padding(
            padding: const EdgeInsets.all(RedesignSpacing.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.name,
                    style: RedesignTypography.labelButton(c.textPrimary)),
                const SizedBox(height: RedesignSpacing.s4),
                Text(e.subjects.map(_subject).join(' · '),
                    style: RedesignTypography.bodyCaption(c.textSecondary)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _question(RedesignColors c, StartTest test) {
    final q = test.question!;
    // While an answer is on its way it can't be changed: the server may
    // already have it.
    final locked = _busy || _sending != null;
    return Column(
      children: [
        Expanded(
          child: ListView(
            key: ValueKey(q.position),
            padding: const EdgeInsets.all(RedesignSpacing.s20),
            children: [
              Text(
                  context.tr('Question ${q.position} of ${test.questions}',
                      'প্রশ্ন ${q.position} / ${test.questions}'),
                  style: RedesignTypography.bodyCaption(c.textMuted)),
              const SizedBox(height: RedesignSpacing.s8),
              RedesignProgressBar(
                value: test.questions == 0 ? 0 : test.answered / test.questions,
                tone: RedesignProgressTone.brand,
              ),
              const SizedBox(height: RedesignSpacing.s24),
              QuestionText(q.stem,
                  style: RedesignTypography.banglaTitle(c.textPrimary)),
              const SizedBox(height: RedesignSpacing.s20),
              for (final (i, o) in q.options.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: RedesignSpacing.s12),
                  child: RedesignOptionTile(
                    letter: String.fromCharCode(65 + i),
                    option: o.body,
                    contentBuilder: (style) =>
                        QuestionText(o.body, style: style),
                    state: _selected == o.pos
                        ? RedesignOptionState.selected
                        : RedesignOptionState.normal,
                    onTap:
                        locked ? null : () => setState(() => _selected = o.pos),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(RedesignSpacing.s20),
          child: Column(
            children: [
              if (_failed) _warning(),
              Row(
                children: [
                  if (_sending == null || _busy)
                    TextButton(
                      onPressed: locked ? null : () => _answer(0),
                      style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          foregroundColor: c.textBrand),
                      child: Text(context.tr('I don’t know', 'জানি না')),
                    ),
                  const SizedBox(width: RedesignSpacing.s12),
                  Expanded(
                    child: RedesignButton(
                      label: _failed
                          ? context.tr('Try again', 'আবার চেষ্টা করো')
                          : q.position == test.questions
                              ? context.tr('Finish', 'শেষ করো')
                              : context.tr('Next', 'পরের প্রশ্ন'),
                      loadingLabel: context.tr('Saving…', 'সেভ হচ্ছে…'),
                      isLoading: _busy,
                      onPressed: _sending != null || _selected != null
                          ? () => _answer(_selected ?? 0)
                          : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _result(RedesignColors c, StartTest test) {
    final r = test.result!;
    final bangla = AppStrings.of(context).isBangla;
    final weak = [
      for (final t in r.weakTopics)
        if (_topics[t.topicId] != null) (_topics[t.topicId]!, t),
    ];
    Widget card(List<Widget> children) => Container(
          padding: const EdgeInsets.all(RedesignSpacing.s20),
          decoration: BoxDecoration(
            color: c.surfaceCard,
            borderRadius: BorderRadius.circular(RedesignRadii.lg),
            border: Border.all(color: c.borderDefault),
          ),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children),
        );
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(RedesignSpacing.s20),
            children: [
              Text(
                  context.tr('This is where you start', 'এখান থেকে তোমার শুরু'),
                  style: RedesignTypography.displayH2(c.textPrimary)),
              const SizedBox(height: RedesignSpacing.s4),
              Text(
                  context.tr('${test.name} · ${r.right} of ${r.asked} right',
                      '${test.name} · ${r.asked}টির মধ্যে ${r.right}টি ঠিক'),
                  style: RedesignTypography.bodyRegular(c.textSecondary)),
              const SizedBox(height: RedesignSpacing.s20),
              card([
                SubjectLevels(
                    subjects: r.subjects, target: r.target, nameOf: _subject),
              ]),
              const SizedBox(height: RedesignSpacing.s24),
              Text(
                  r.weakTopics.isEmpty
                      ? context.tr('No weak topic showed up',
                          'কোনো দুর্বল টপিক পাওয়া যায়নি')
                      : context.tr(
                          'Topics to work on', 'যে টপিকে কাজ করতে হবে'),
                  style: RedesignTypography.displayH3(c.textPrimary)),
              const SizedBox(height: RedesignSpacing.s12),
              if (weak.isEmpty && r.weakTopics.isNotEmpty)
                RedesignRetry(
                  title: context.tr('Couldn’t load the topic names',
                      'টপিকের নামগুলো লোড করা গেল না'),
                  message: context.tr(
                      'Your result is saved.', 'তোমার ফলাফল সেভ হয়েছে।'),
                  action: context.tr('Try again', 'আবার চেষ্টা করো'),
                  onRetry: _loadNames,
                ),
              if (weak.isNotEmpty)
                card([
                  for (final (i, (topic, t)) in weak.indexed) ...[
                    if (i > 0) const Divider(height: RedesignSpacing.s24),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(topic.label(bangla: bangla),
                                  style: RedesignTypography.labelButton(
                                      c.textPrimary)),
                              Text(topic.subjectName,
                                  style: RedesignTypography.bodyCaption(
                                      c.textSecondary)),
                            ],
                          ),
                        ),
                        Text('${t.right}/${t.asked}',
                            style: RedesignTypography.labelButton(c.errorText)),
                      ],
                    ),
                  ],
                ]),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(RedesignSpacing.s20),
          child: RedesignButton(
            label: context.tr('See my plan', 'আমার প্ল্যান দেখো'),
            onPressed: () => widget.onDone(true),
          ),
        ),
      ],
    );
  }
}
