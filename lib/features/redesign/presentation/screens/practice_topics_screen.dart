import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/models/university_target.dart';
import '../../../../core/repositories/admission_exam_repository.dart';
import '../../../../core/repositories/learning_insights_repository.dart';
import '../../../../core/repositories/real_exam_repository.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/prep_skeleton.dart';
import '../../../../core/widgets/redesign_components.dart';
import '../../learner_refresh.dart';
import '../widgets/path_chapters.dart';
import '../widgets/exam_choice.dart';
import '../widgets/subject_chapters.dart';
import '../widgets/topic_blocks.dart';
import 'practice_session_screen.dart';
import 'real_exam_screen.dart';
import '../../../../core/widgets/feature_gate.dart';

typedef MoreDestination = ({String label, IconData icon, String route});

/// The rest of the learner app, listed in the Practice tab and the sidebar.
List<MoreDestination> moreDestinations(BuildContext context) => [
      (
        label: context.tr('Adaptive plan', 'অ্যাডাপ্টিভ প্ল্যান'),
        icon: Icons.trending_up_rounded,
        route: AppRoutes.dashboardPlan,
      ),
      (
        label: context.tr('Universities', 'বিশ্ববিদ্যালয়'),
        icon: Icons.account_balance_outlined,
        route: AppRoutes.dashboardBank,
      ),
      (
        label: context.tr('Live exams', 'লাইভ পরীক্ষা'),
        icon: Icons.bolt_rounded,
        route: AppRoutes.dashboardLive,
      ),
      (
        label: context.tr('Exam history', 'পরীক্ষার ইতিহাস'),
        icon: Icons.history_rounded,
        route: AppRoutes.dashboardHistory,
      ),
      (
        label: context.tr('Rankings', 'র‍্যাঙ্কিং'),
        icon: Icons.emoji_events_outlined,
        route: AppRoutes.dashboardRanks,
      ),
      (
        label: context.tr('1v1 battle', '১ বনাম ১ ব্যাটল'),
        icon: Icons.sports_kabaddi_rounded,
        route: AppRoutes.battle,
      ),
      (
        label: context.tr('My classes', 'আমার ক্লাস'),
        icon: Icons.groups_rounded,
        route: AppRoutes.myClasses,
      ),
    ];

/// L01 Practice · subjects, then the topics that have questions.
class RedesignPracticeTopicsScreen extends StatefulWidget {
  final LearningInsightsRepository? insights;
  final ValueChanged<PracticeRequest>? onStartCustomPractice;

  /// Opens another part of the app by route.
  final ValueChanged<String>? onOpen;

  /// The subject that is open, [picking] while topics are picked from all of
  /// them, or null for the list of subjects. Held by the app's frame, so that
  /// "back" can lead to the list.
  final ValueNotifier<String?>? subject;

  static const picking = '*';

  /// The learner's target programs, such as 'AUST_cse': they decide which
  /// admission tests can be chosen here.
  final List<String> programs;
  final AdmissionExamRepository? exams;
  final RealExamRepository? realExams;

  /// The private universities' syllabus is open.
  static const privatePath = '@private-university';

  const RedesignPracticeTopicsScreen({
    super.key,
    this.subject,
    this.insights,
    this.onStartCustomPractice,
    this.onOpen,
    this.programs = const [],
    this.exams,
    this.realExams,
  });

  @override
  State<RedesignPracticeTopicsScreen> createState() =>
      _RedesignPracticeTopicsScreenState();
}

class _RedesignPracticeTopicsScreenState
    extends State<RedesignPracticeTopicsScreen> {
  late final _insights = widget.insights ?? LearningInsightsRepository();
  List<CurriculumTopic>? _topics;

  /// null while unknown: a topic is never called "new" on a failed request.
  Map<int, TopicPractice>? _practice;

  /// The private universities' chapters; null while there are none to show.
  List<PathChapter>? _path;
  bool _loading = false;

  late final _exams = widget.exams ?? AdmissionExamRepository();

  /// null while unknown: Practice then shows every subject.
  LearnerExams? _mine;
  AdmissionExam? _exam;

  late final _real = widget.realExams ?? RealExamRepository();
  List<PastRealExam> _past = const [];

  int _generation = 0;
  late final _subject = widget.subject ?? ValueNotifier<String?>(null);

  @override
  void initState() {
    super.initState();
    LearnerRefresh.revision.addListener(_load);
    _subject.addListener(_showSubject);
    _load();
    _loadExams();
  }

  @override
  void didUpdateWidget(covariant RedesignPracticeTopicsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.programs, widget.programs)) _loadExams();
  }

  @override
  void dispose() {
    LearnerRefresh.revision.removeListener(_load);
    _subject.removeListener(_showSubject);
    if (widget.subject == null) _subject.dispose();
    super.dispose();
  }

  void _showSubject() => setState(() {});

  Future<void> _loadExams() async {
    final asked = widget.programs;
    final mine = await _exams.fetchFor(asked);
    if (!mounted || !listEquals(asked, widget.programs)) return;
    setState(() {
      _mine = mine;
      _exam = _exams.chosenOf(mine?.exams ?? const []);
    });
    if (mine?.exams.isNotEmpty ?? false) await _loadPast();
  }

  Future<void> _loadPast() async {
    final past = await _real.fetchPast();
    if (mounted) setState(() => _past = past);
  }

  Future<void> _openRealExam({String? finishedId}) async {
    await Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => RealExamScreen(
            exam: _exam!, finishedId: finishedId, repository: _real),
      ),
    );
    if (mounted) await _loadPast();
  }

  void _chooseExam(AdmissionExam? exam) {
    _exams.choose(exam);
    setState(() => _exam = exam);
  }

  /// The topics of the chosen exam's subjects.
  List<CurriculumTopic>? get _examTopics {
    final subjects = _exam?.subjects;
    return subjects == null
        ? _topics
        : _topics?.where((t) => subjects.contains(t.subjectCode)).toList();
  }

  /// Target programs whose test nobody has written down yet, by name.
  List<String> get _withoutExam => [
        for (final id in _mine?.unknown ?? const <String>[])
          for (final u in UniversityCatalog.universities)
            for (final d in u.disciplines)
              if (d.id.toLowerCase() == id.toLowerCase()) '${u.code}: ${d.name}'
      ];

  Future<void> _load({bool refresh = false}) async {
    final generation = ++_generation;
    setState(() => _loading = true);
    _loadPath(generation);
    final (topics, practice) = await (
      _insights.fetchCurriculum(refresh: refresh),
      _insights.fetchPracticeMap()
    ).wait;
    if (!mounted || generation != _generation) return;
    setState(() {
      _loading = false;
      _topics = topics ?? _topics;
      if (practice != null) {
        _practice = {for (final p in practice) p.topicId: p};
      }
    });
  }

  /// On its own: the subjects never wait for it.
  Future<void> _loadPath(int generation) async {
    final path = await _insights.fetchPath(privateUniversityPath);
    if (!mounted || generation != _generation || path == null) return;
    setState(() => _path = path);
    if (path.isEmpty &&
        _subject.value == RedesignPracticeTopicsScreen.privatePath) {
      _subject.value = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final topics = _topics;
    final subject = _subject.value;
    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 680;
      return RefreshIndicator(
        onRefresh: () => Future.wait([_load(refresh: true), _loadExams()]),
        color: c.actionPrimary,
        child: ListView(
          // Each list keeps its own place while the learner goes in and out.
          key: PageStorageKey('practice-$subject'),
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
              wide ? 32 : 20, wide ? 24 : 16, wide ? 32 : 20, 96),
          children: subject == RedesignPracticeTopicsScreen.privatePath &&
                  _path != null
              ? [
                  FeatureGate(
                    feature: 'questionBank',
                    onLeave: () => _subject.value = null,
                    builder: (context) => PathChapters(
                      chapters: _path!,
                      onBack: () => _subject.value = null,
                      onStart: (request) =>
                          widget.onStartCustomPractice?.call(request),
                    ),
                  ),
                ]
              : topics != null &&
                      subject != null &&
                      subject != RedesignPracticeTopicsScreen.privatePath
              ? [
                  FeatureGate(
                    feature: 'questionBank',
                    onLeave: () => _subject.value = null,
                    builder: (context) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: _inside(context, c, topics, subject, wide),
                    ),
                  ),
                ]
              : _subjects(context, c, topics),
        ),
      );
    });
  }

  /// Every subject, then the other ways to practise.
  List<Widget> _subjects(
          BuildContext context, RedesignColors c, List<CurriculumTopic>? topics) =>
      [
        Text(context.tr('Practice', 'অনুশীলন'),
            style: RedesignTypography.displayH2(c.textPrimary)),
        const SizedBox(height: RedesignSpacing.s4),
        Text(
            context.tr('Choose a subject to see its chapters.',
                'একটি বিষয় বেছে নাও, অধ্যায়গুলো দেখতে পাবে।'),
            style: RedesignTypography.bodyRegular(c.textSecondary)),
        const SizedBox(height: RedesignSpacing.s20),
        if (_mine?.exams.isNotEmpty ?? false) ...[
          ExamChoice(
              exams: _mine!.exams, selected: _exam, onSelect: _chooseExam),
          const SizedBox(height: RedesignSpacing.s12),
          if (_exam != null) ...[
            ExamRulesCard(exam: _exam!),
            const SizedBox(height: RedesignSpacing.s12),
            RealExamCard(
              exam: _exam!,
              past: _past.where((p) => p.examCode == _exam!.code).toList(),
              onStart: _openRealExam,
              onOpen: (id) => _openRealExam(finishedId: id),
            ),
          ],
          const SizedBox(height: RedesignSpacing.s20),
        ],
        if (_withoutExam.isNotEmpty) ...[
          Text(
              context.tr(
                  'No admission test here yet for ${_withoutExam.join(', ')}.',
                  'এখানে এখনো ভর্তি পরীক্ষা নেই: ${_withoutExam.join(', ')}।'),
              style: RedesignTypography.bodyCaption(c.textSecondary)),
          const SizedBox(height: RedesignSpacing.s20),
        ],
        if (_path case final path? when path.isNotEmpty) ...[
          PathCard(
            chapters: path,
            onOpen: () =>
                _subject.value = RedesignPracticeTopicsScreen.privatePath,
          ),
          const SizedBox(height: RedesignSpacing.s16),
        ],
        // Only the subjects: the other ways below stay open.
        FeatureGate(
          feature: 'questionBank',
          builder: (context) => topics == null
              ? _loading
                  ? const PrepInlineSkeleton(count: 5)
                  : RedesignRetry(
                      title: context.tr('Couldn’t load the topics',
                          'টপিকগুলো লোড করা গেল না'),
                      message: context.tr(
                          'Check your connection and try again.',
                          'ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করো।'),
                      action: context.tr('Try again', 'আবার চেষ্টা করো'),
                      onRetry: _load,
                    )
              : SubjectBlocks(
                  topics: _examTopics!,
                  practice: _practice,
                  onOpen: (code) => _subject.value = code,
                ),
        ),
        const SizedBox(height: RedesignSpacing.s32),
        Text(context.tr('MORE WAYS TO PRACTISE', 'আরও অনুশীলন'),
            style: RedesignTypography.labelOverline(c.textBrand)),
        const SizedBox(height: RedesignSpacing.s12),
        RedesignBlockGrid(children: [
          if (topics != null && widget.onStartCustomPractice != null)
            RedesignBlock(
              icon: Icons.tune_rounded,
              title: context.tr('Mix your own set', 'নিজের মতো সেট বানাও'),
              caption: _exam == null
                  ? context.tr('Topics from any subject',
                      'যেকোনো বিষয়ের টপিক একসাথে')
                  : context.tr('Topics from this exam’s subjects',
                      'এই পরীক্ষার বিষয়গুলোর টপিক একসাথে'),
              onTap: () =>
                  _subject.value = RedesignPracticeTopicsScreen.picking,
            ),
          for (final m in moreDestinations(context))
            RedesignBlock(
              icon: m.icon,
              title: m.label,
              onTap: () => widget.onOpen?.call(m.route),
            ),
        ]),
      ];

  /// One subject's chapters, or the picker over all of them.
  List<Widget> _inside(BuildContext context, RedesignColors c,
      List<CurriculumTopic> all, String subject, bool wide) {
    final picking = subject == RedesignPracticeTopicsScreen.picking;
    final topics = picking
        ? _examTopics ?? all
        : topicsBySubject(all)[subject] ?? const <CurriculumTopic>[];
    void start(PracticeRequest request) =>
        widget.onStartCustomPractice?.call(request);
    return [
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => _subject.value = null,
          style: TextButton.styleFrom(
            foregroundColor: c.textBrand,
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.only(right: RedesignSpacing.s12),
          ),
          icon: const Icon(Icons.arrow_back_rounded, size: 20),
          label: Text(context.tr('All subjects', 'সব বিষয়')),
        ),
      ),
      const SizedBox(height: RedesignSpacing.s4),
      Text(
          picking
              ? context.tr('Mix your own set', 'নিজের মতো সেট বানাও')
              : topics.firstOrNull?.subjectName ?? '',
          style: RedesignTypography.displayH2(c.textPrimary)),
      if (!picking) ...[
        const SizedBox(height: RedesignSpacing.s4),
        Text(chaptersAndTopics(context, topics),
            style: RedesignTypography.bodyRegular(c.textSecondary)),
      ],
      const SizedBox(height: RedesignSpacing.s20),
      if (picking)
        TopicBlocks(
          topics: topics,
          practice: _practice,
          wide: wide,
          onStartCustomPractice: (selected, count) =>
              start(customPractice(context, selected, count)),
          onExitCustom: () => _subject.value = null,
        )
      else
        SubjectChapters(
          topics: topics,
          practice: _practice,
          wide: wide,
          onStart: start,
        ),
    ];
  }
}

/// A session over the topics a learner picked, or over a whole chapter.
PracticeRequest customPractice(
    BuildContext context, List<CurriculumTopic> selected, int questionCount) {
  final bangla = AppStrings.of(context).isBangla;
  if (selected.length == 1) {
    final t = selected.first;
    return PracticeRequest.topic(
      t.id,
      '${t.subjectName} · ${t.label(bangla: bangla)}',
      size: questionCount,
    );
  }
  final ids = selected.map((t) => t.id).take(20).toList();
  final uniqueChapters = selected
      .map((t) => t.chapterLabel(bangla: bangla))
      .where((name) => name.isNotEmpty)
      .toSet();
  final uniqueSubjects = selected.map((t) => t.subjectName).toSet();
  final String title;
  if (uniqueChapters.length == 1 && uniqueSubjects.length == 1) {
    title = '${uniqueSubjects.first} · ${uniqueChapters.first}';
  } else if (uniqueSubjects.length == 1) {
    title = context.tr(
      '${uniqueSubjects.first} · Custom (${ids.length} topics)',
      '${uniqueSubjects.first} · কাস্টম (${ids.length} টপিক)',
    );
  } else {
    title = context.tr(
      'Custom Practice (${ids.length} topics)',
      'কাস্টম অনুশীলন (${ids.length} টপিক)',
    );
  }
  return PracticeRequest.mixed(ids, title, size: questionCount);
}
