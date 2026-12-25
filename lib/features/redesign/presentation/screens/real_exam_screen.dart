import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/admission_exam_repository.dart';
import '../../../../core/repositories/learning_insights_repository.dart';
import '../../../../core/repositories/real_exam_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/jump_list.dart';
import '../../../../core/widgets/redesign_components.dart';
import '../../../exam/presentation/widgets/question_navigator.dart';
import '../../learner_refresh.dart';
import '../widgets/exam_choice.dart';
import '../widgets/passage_box.dart';
import '../widgets/question_text.dart';

String _figure(num n) => n % 1 == 0 ? '${n.toInt()}' : n.toStringAsFixed(1);

/// A full mock of the learner's admission test: its sections, marks and time,
/// and nothing given away before it is handed in. The clock is the server's
/// and goes on when the learner leaves; the answers are kept there too.
class RealExamScreen extends StatefulWidget {
  final AdmissionExam exam;

  /// Opens this finished one instead of starting another.
  final String? finishedId;
  final RealExamRepository? repository;

  const RealExamScreen({
    super.key,
    required this.exam,
    this.finishedId,
    this.repository,
  });

  @override
  State<RealExamScreen> createState() => _RealExamScreenState();
}

class _RealExamScreenState extends State<RealExamScreen> {
  late final _repo = widget.repository ?? RealExamRepository();
  final _list = JumpListController();

  RealExam? _exam;

  /// Asking whether one is still running.
  bool _looking = true;
  bool _busy = false;
  bool _failed = false;
  bool _unsaved = false;
  bool _reviewing = false;
  String? _refused;

  /// Subjects the learner takes where the test lets them choose, by section.
  final Map<int, List<String>> _choices = {};

  List<int> _answers = const [];
  List<int> _ms = const [];
  final _sinceAnswer = Stopwatch()..start();

  final _sinceClock = Stopwatch();
  RealExamClock? _clock;
  Timer? _tick;
  Timer? _saveSoon;
  bool _saving = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onPause: _save,
      // The phone may have stopped counting while the app was away.
      onResume: () {
        if (_running) _reload();
      },
    );
    _look();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _tick?.cancel();
    if (_saveSoon?.isActive ?? false) {
      _saveSoon!.cancel();
      _save();
    }
    super.dispose();
  }

  bool get _running => _exam != null && !_exam!.clock.isOver;

  Duration _rest(Duration d) {
    final left = d - _sinceClock.elapsed;
    return left.isNegative ? Duration.zero : left;
  }

  Duration get _left {
    final c = _clock;
    return c == null ? Duration.zero : _rest(c.sectionLeft ?? c.left);
  }

  Future<void> _look() async {
    setState(() {
      _looking = true;
      _failed = false;
    });
    if (widget.finishedId != null) {
      final r = await _repo.fetch(widget.finishedId!);
      if (!mounted) return;
      setState(() {
        _looking = false;
        _failed = r.exam == null;
      });
      if (r.exam != null) _show(r.exam!);
      return;
    }
    final open = await _repo.fetchOpen();
    if (!mounted) return;
    setState(() => _looking = false);
    if (open.exam != null) _show(open.exam!);
  }

  void _show(RealExam e) {
    final other = _exam?.id != e.id || _exam?.clock.section != e.clock.section;
    setState(() {
      _exam = e;
      _answers = [...e.answers];
      if (_ms.length != e.answers.length) {
        _ms = List.filled(e.answers.length, 0);
      }
      _busy = false;
      _failed = false;
      _refused = null;
      _unsaved = false;
    });
    _setClock(e.clock);
    if (e.clock.isOver) {
      _tick?.cancel();
      LearnerRefresh.bump();
    } else if (other) {
      _list.jumpTo(0);
    }
  }

  void _setClock(RealExamClock c) {
    _clock = c;
    _sinceClock
      ..reset()
      ..start();
    _tick?.cancel();
    if (c.isOver) return;
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {});
      if (_left > Duration.zero || _busy) return;
      final last =
          !_exam!.timed || _exam!.clock.section == _exam!.sections.length - 1;
      last ? _submit() : _sectionOver();
    });
  }

  Future<void> _start() async {
    setState(() {
      _busy = true;
      _failed = false;
      _refused = null;
    });
    final r = await _repo.start(widget.exam.code, _choices);
    if (!mounted) return;
    if (r.exam != null) return _show(r.exam!);
    setState(() {
      _busy = false;
      _refused = r.refused;
      _failed = r.refused == null;
    });
  }

  Future<void> _reload() async {
    final r = await _repo.fetch(_exam!.id);
    if (mounted && r.exam != null) _show(r.exam!);
  }

  void _answer(PracticeItem q, int pos) {
    final i = q.position - 1;
    setState(() {
      _answers[i] = _answers[i] == pos ? 0 : pos;
      // The time since the last answer; long pauses are not this question's.
      _ms[i] += _sinceAnswer.elapsedMilliseconds.clamp(0, 300000);
      _unsaved = true;
    });
    _sinceAnswer.reset();
    _saveSoon?.cancel();
    _saveSoon = Timer(const Duration(seconds: 2), _save);
  }

  Future<void> _save() async {
    if (!_running || _busy || _saving) return;
    _saving = true;
    final sent = [..._answers];
    final clock = await _repo.save(_exam!.id, sent, [..._ms]);
    _saving = false;
    if (!mounted || !_running || _busy) return;
    if (clock == null) {
      // Shown to the learner; tried again until it arrives.
      setState(() => _unsaved = true);
      _saveSoon?.cancel();
      _saveSoon = Timer(const Duration(seconds: 10), _save);
      return;
    }
    if (clock.isOver || clock.section != _exam!.clock.section) {
      return _reload();
    }
    _setClock(clock);
    var same = true;
    for (var i = 0; i < sent.length; i++) {
      if (sent[i] != _answers[i]) same = false;
    }
    setState(() => _unsaved = !same);
  }

  Future<void> _do(Future<RealExamReply> Function() ask) async {
    if (_busy) return;
    _saveSoon?.cancel();
    setState(() {
      _busy = true;
      _failed = false;
    });
    final r = await ask();
    if (!mounted) return;
    if (r.exam != null) return _show(r.exam!);
    setState(() {
      _busy = false;
      _failed = true;
    });
  }

  Future<void> _submit() =>
      _do(() => _repo.submit(_exam!.id, [..._answers], [..._ms]));

  Future<void> _nextSection() => _do(() =>
      _repo.next(_exam!.id, _exam!.clock.section!, [..._answers], [..._ms]));

  /// Its time is over: send what is there, then see what the server opened.
  Future<void> _sectionOver() => _do(() async {
        await _repo.save(_exam!.id, [..._answers], [..._ms]);
        return _repo.fetch(_exam!.id);
      });

  Future<bool> _ask(String title, String text, String yes) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(text),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(context.tr('Go on', 'চালিয়ে যাও'))),
            TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(yes)),
          ],
        ),
      ) ??
      false;

  Future<void> _leave() async {
    final yes = await _ask(
        context.tr('Leave the exam?', 'পরীক্ষা ছেড়ে যাবে?'),
        context.tr(
            'The clock goes on. Your answers are kept, and you can come back until the time is over.',
            'সময় চলতে থাকবে। উত্তরগুলো থাকবে, আর সময় শেষ হওয়ার আগে ফিরে আসতে পারবে।'),
        context.tr('Leave', 'ছেড়ে যাও'));
    if (!yes || !mounted) return;
    unawaited(_save());
    Navigator.pop(context);
  }

  bool get _lastSection =>
      !_exam!.timed || _exam!.clock.section == _exam!.sections.length - 1;

  Future<void> _finish() async {
    final open =
        _exam!.items.where((q) => _answers[q.position - 1] == 0).length;
    final last = _lastSection;
    final yes = await _ask(
        last
            ? context.tr('Hand it in now?', 'এখনই জমা দেবে?')
            : context.tr('Close this section?', 'এই অংশ শেষ করবে?'),
        [
          if (open > 0)
            context.tr('$open without an answer.', '$openটির উত্তর দাওনি।'),
          if (!last)
            context.tr(
                'You cannot come back to it, and its remaining time is gone.',
                'এখানে আর ফেরা যাবে না, আর বাকি সময়টা চলে যাবে।'),
          if (last)
            context.tr('You see your marks right after.',
                'জমা দিলেই নম্বর দেখতে পাবে।'),
        ].join(' '),
        last
            ? context.tr('Hand in', 'জমা দাও')
            : context.tr('Next section', 'পরের অংশ'));
    if (!yes || !mounted || !_running) return;
    await (last ? _submit() : _nextSection());
  }

  String _why(String code) => switch (code) {
        'not_enough_questions' => context.tr(
            'We do not have enough questions for this exam yet. We are adding more.',
            'এই পরীক্ষার জন্য এখনো যথেষ্ট প্রশ্ন নেই। আমরা আরও যোগ করছি।'),
        'exam_running' => context.tr(
            'Another real exam is still running. Finish it first.',
            'আরেকটা আসল পরীক্ষা এখনো চলছে। আগে সেটা শেষ করো।'),
        'too_many_today' => context.tr(
            'You have taken many real exams today. Go over your mistakes, and come back tomorrow.',
            'আজ অনেকগুলো আসল পরীক্ষা দিয়েছ। ভুলগুলো দেখে নাও, কাল আবার এসো।'),
        'feature_off' => context.tr(
            'Exams are switched off for the moment. Please try again later.',
            'পরীক্ষা এখন সাময়িকভাবে বন্ধ আছে। পরে আবার চেষ্টা করো।'),
        _ => context.tr('This exam is not available right now.',
            'এই পরীক্ষা এখন দেওয়া যাচ্ছে না।'),
      };

  // ---------- pages ----------
  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final e = _exam;
    // Rounded up: 0:00 means that it is over.
    final left = Duration(seconds: (_left.inMilliseconds / 1000).ceil());
    String two(int n) => n.toString().padLeft(2, '0');
    final navigation = [
      if (_running)
        for (final q in e!.items)
          (
            subject: e.sections
                .firstWhere((s) => q.position >= s.from && q.position <= s.to)
                .name,
            mark: _answers[q.position - 1] != 0
                ? QuestionMark.answered
                : QuestionMark.notYet
          )
    ];
    return PopScope(
      canPop: !_running && !_reviewing,
      onPopInvokedWithResult: (popped, _) {
        if (popped) return;
        _reviewing ? setState(() => _reviewing = false) : _leave();
      },
      child: Scaffold(
        backgroundColor: c.bgPage,
        appBar: AppBar(
          backgroundColor: c.bgPage,
          surfaceTintColor: Colors.transparent,
          title: Text(e?.name ?? widget.exam.name,
              style: RedesignTypography.displayH3(c.textPrimary)),
          actions: [
            if (_running) ...[
              if (navigation.isNotEmpty &&
                  !QuestionsWithNavigator.hasRoom(context))
                IconButton(
                  icon: Icon(Icons.grid_view_rounded, color: c.textBrand),
                  tooltip: context.tr('All questions', 'সব প্রশ্ন'),
                  onPressed: () => showQuestionNavigator(context,
                      questions: navigation, onOpen: _openQuestion),
                ),
              Padding(
                padding: const EdgeInsets.only(
                    left: RedesignSpacing.s8, right: RedesignSpacing.s20),
                child: Center(
                  child: Text(
                      '${left.inHours > 0 ? '${left.inHours}:' : ''}${two(left.inMinutes % 60)}:${two(left.inSeconds % 60)}',
                      semanticsLabel: context.tr(
                          '${left.inMinutes} minutes left',
                          '${left.inMinutes} মিনিট বাকি'),
                      style: RedesignTypography.labelButton(
                              left.inMinutes < 5 ? c.errorText : c.textBrand)
                          .copyWith(fontFeatures: const [
                        FontFeature.tabularFigures()
                      ])),
                ),
              ),
            ],
          ],
        ),
        body: SafeArea(
          child: _looking
              ? const Center(child: CircularProgressIndicator())
              : e == null
                  ? _narrow(widget.finishedId != null
                      ? RedesignRetry(
                          title: context.tr('Couldn’t load the exam',
                              'পরীক্ষাটি লোড করা গেল না'),
                          message: context.tr(
                              'Check your connection and try again.',
                              'ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করো।'),
                          action: context.tr('Try again', 'আবার চেষ্টা করো'),
                          onRetry: _look)
                      : _intro(c))
                  : e.clock.isOver
                      ? _narrow(_reviewing ? _review(c, e) : _result(c, e))
                      : navigation.isEmpty
                          ? _narrow(_paper(c, e))
                          : QuestionsWithNavigator(
                              questions: navigation,
                              onOpen: _openQuestion,
                              builder: (_) => _paper(c, e)),
        ),
      ),
    );
  }

  Widget _narrow(Widget child) => Center(
      child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720), child: child));

  Widget _page(List<Widget> content, List<Widget> bottom) => Column(children: [
        Expanded(
            child: ListView(
                padding: const EdgeInsets.all(RedesignSpacing.s20),
                children: content)),
        Padding(
            padding: const EdgeInsets.all(RedesignSpacing.s20),
            child: Column(mainAxisSize: MainAxisSize.min, children: bottom)),
      ]);

  Widget _warning(String text) => Padding(
        padding: const EdgeInsets.only(bottom: RedesignSpacing.s12),
        child: RedesignBanner(message: text, tone: RedesignBannerTone.offline),
      );

  Widget _intro(RedesignColors c) {
    final exam = widget.exam;
    final byHand =
        exam.sections.any((s) => s.kind == 'written' || s.kind == 'drawing');
    final choosing = [
      for (final (i, s) in exam.sections.indexed)
        if (s.choose != null) (i + 1, s)
    ];
    final ready =
        choosing.every((x) => (_choices[x.$1]?.length ?? 0) == x.$2.choose);
    Widget point(IconData icon, String text) => Padding(
          padding: const EdgeInsets.only(bottom: RedesignSpacing.s16),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: c.textBrand, size: 22),
            const SizedBox(width: RedesignSpacing.s12),
            Expanded(
                child: Text(text,
                    style: RedesignTypography.bodyRegular(c.textPrimary))),
          ]),
        );
    return _page([
      point(
          Icons.timer_outlined,
          exam.minutes == null
              ? context.tr(
                  'The university does not publish the time, so the exam sets one for you.',
                  'বিশ্ববিদ্যালয় সময় জানায় না, তাই পরীক্ষা নিজে একটা সময় ঠিক করে দেবে।')
              : context.tr(
                  'It takes ${examTime(context, exam.minutes!)}. The clock does not stop when you leave.',
                  'সময় ${examTime(context, exam.minutes!)}। বের হয়ে গেলেও সময় থামবে না।')),
      if (exam.timedSections)
        point(
            Icons.view_agenda_outlined,
            context.tr(
                'Each section has its own time. When it is over, the next one opens and you cannot go back.',
                'প্রতিটি অংশের আলাদা সময়। শেষ হলে পরের অংশ খুলবে, আর ফেরা যাবে না।')),
      point(
          Icons.visibility_off_outlined,
          context.tr('No answers, hints or translations until you hand it in.',
              'জমা দেওয়ার আগে কোনো উত্তর, হিন্ট বা অনুবাদ নেই।')),
      if (byHand)
        point(
            Icons.edit_outlined,
            context.tr(
                'Keep paper and a pen ready: you write or draw that part yourself. It has no marks here.',
                'কাগজ-কলম রেখো: লেখা বা আঁকার অংশ নিজে করবে। এখানে তার নম্বর নেই।')),
      if (exam.sections.any((s) => s.questions == null && s.kind == 'mcq'))
        point(
            Icons.info_outline_rounded,
            context.tr(
                'The university does not publish the number of questions, so that number is ours.',
                'বিশ্ববিদ্যালয় প্রশ্নের সংখ্যা জানায় না, তাই সংখ্যাটা আমাদের ঠিক করা।')),
      for (final (n, s) in choosing) ...[
        const SizedBox(height: RedesignSpacing.s8),
        Text(
            context.tr(
                'Choose ${s.choose} subjects', '${s.choose}টি বিষয় বেছে নাও'),
            style: RedesignTypography.labelButton(c.textPrimary)),
        const SizedBox(height: RedesignSpacing.s8),
        Wrap(
            spacing: RedesignSpacing.s8,
            runSpacing: RedesignSpacing.s8,
            children: [
              for (final subject in s.subjects)
                FilterChip(
                  label: Text(subjectLabel(subject)),
                  selected: _choices[n]?.contains(subject) ?? false,
                  selectedColor: c.surfacePrimarySoft,
                  backgroundColor: c.surfaceCard,
                  onSelected: (on) => setState(() {
                    final mine = [...?_choices[n]]..remove(subject);
                    if (on) mine.add(subject);
                    // One more than allowed: the first one goes.
                    if (mine.length > s.choose!) mine.removeAt(0);
                    _choices[n] = mine;
                  }),
                ),
            ]),
        const SizedBox(height: RedesignSpacing.s16),
      ],
      ExamRulesCard(exam: exam),
    ], [
      if (_refused != null) _warning(_why(_refused!)),
      if (_failed)
        _warning(context.tr('Couldn’t start. Check your connection.',
            'শুরু করা গেল না। ইন্টারনেট সংযোগ দেখো।')),
      RedesignButton(
        label: context.tr('Start the exam', 'পরীক্ষা শুরু করো'),
        loadingLabel:
            context.tr('Making your paper…', 'প্রশ্নপত্র তৈরি হচ্ছে…'),
        isLoading: _busy,
        onPressed: ready ? _start : null,
      ),
    ]);
  }

  /// What the list shows: section headings, tasks and questions.
  List<Object> _rows(RealExam e) => [
        for (final (i, s) in e.sections.indexed)
          if (!e.timed || i == e.clock.section) ...[
            s,
            for (final q in e.items)
              if (q.position >= s.from && q.position <= s.to) q
          ]
      ];

  void _openQuestion(int index) => _list.jumpTo(
      _rows(_exam!).indexWhere((r) => identical(r, _exam!.items[index])));

  Widget _paper(RedesignColors c, RealExam e) {
    final rows = _rows(e);
    final last = _lastSection;
    final answered = e.items.where((q) => _answers[q.position - 1] != 0).length;
    return Column(children: [
      Expanded(
        child: JumpList(
          key: ValueKey('${e.id}-${e.clock.section}'),
          controller: _list,
          itemCount: rows.length,
          gap: RedesignSpacing.s24,
          padding: const EdgeInsets.all(RedesignSpacing.s20),
          itemBuilder: (context, i) => switch (rows[i]) {
            final RealExamSection s => _heading(c, e, s),
            final PracticeItem q => _question(c, e, q,
                newText: i == 0 ||
                    rows[i - 1] is! PracticeItem ||
                    (rows[i - 1] as PracticeItem).passage != q.passage),
            _ => const SizedBox.shrink(),
          },
        ),
      ),
      Container(
        padding: const EdgeInsets.fromLTRB(RedesignSpacing.s20,
            RedesignSpacing.s12, RedesignSpacing.s20, RedesignSpacing.s16),
        decoration: BoxDecoration(
            color: c.surfaceCard,
            border: Border(top: BorderSide(color: c.borderDefault))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (_failed)
            _warning(context.tr(
                'It didn’t arrive. Your answers are still here: try again.',
                'পৌঁছায়নি। তোমার উত্তর এখানেই আছে: আবার চেষ্টা করো।')),
          Row(children: [
            if (e.items.isNotEmpty)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        context.tr('$answered of ${e.items.length} answered',
                            '${e.items.length}টির মধ্যে $answeredটি দেওয়া'),
                        style: RedesignTypography.bodyCaption(c.textPrimary)),
                    Text(
                        _unsaved
                            ? context.tr('Saving…', 'সংরক্ষণ হচ্ছে…')
                            : context.tr('Saved', 'সংরক্ষিত'),
                        style: RedesignTypography.bodyCaption(c.textSecondary)),
                  ],
                ),
              ),
            const SizedBox(width: RedesignSpacing.s12),
            Expanded(
              child: RedesignButton(
                label: last
                    ? context.tr('Hand in', 'জমা দাও')
                    : context.tr('Next section', 'পরের অংশ'),
                loadingLabel: context.tr('Sending…', 'পাঠানো হচ্ছে…'),
                isLoading: _busy,
                onPressed: _finish,
              ),
            ),
          ]),
        ]),
      ),
    ]);
  }

  Widget _heading(RedesignColors c, RealExam e, RealExamSection s) {
    final facts = [
      if (e.timed)
        context.tr(
            'Section ${e.sections.indexOf(s) + 1} of ${e.sections.length}',
            'অংশ ${e.sections.indexOf(s) + 1} / ${e.sections.length}'),
      if (s.questions > 0)
        context.tr('${s.questions} questions', '${s.questions}টি প্রশ্ন'),
      if (s.marks != null)
        context.tr('${_figure(s.marks!)} marks', '${_figure(s.marks!)} নম্বর'),
      if (s.minutes != null) examTime(context, s.minutes!),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(s.name, style: RedesignTypography.displayH2(c.textPrimary)),
      const SizedBox(height: RedesignSpacing.s4),
      Text(facts.join(' · '),
          style: RedesignTypography.bodyCaption(c.textSecondary)),
      if (s.task != null) ...[
        const SizedBox(height: RedesignSpacing.s16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(RedesignSpacing.s20),
          decoration: BoxDecoration(
              color: c.surfacePlumSoft,
              borderRadius: BorderRadius.circular(RedesignRadii.lg)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.task!,
                  style: RedesignTypography.bodyRegular(c.textPrimary)),
              const SizedBox(height: RedesignSpacing.s12),
              Text(
                  context.tr('Do this on paper. It gets no marks here.',
                      'এটা কাগজে করো। এখানে এর নম্বর নেই।'),
                  style: RedesignTypography.bodyCaption(c.textSecondary)),
            ],
          ),
        ),
      ],
    ]);
  }

  Widget _question(RedesignColors c, RealExam e, PracticeItem q,
      {required bool newText}) {
    final review = e.review[q.position];
    final chosen = review?.chosen ?? _answers[q.position - 1];
    final first = e.items.first.position;
    RedesignOptionState state(int pos) {
      if (review?.correctOption == null) {
        return chosen == pos
            ? RedesignOptionState.selected
            : RedesignOptionState.normal;
      }
      if (pos == review!.correctOption) return RedesignOptionState.correct;
      return pos == chosen
          ? RedesignOptionState.wrong
          : RedesignOptionState.normal;
    }

    final why = review?.explanation?.trim() ?? '';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (q.passage != null && newText) PassageBox(q.passage!),
      Text(
          [
            context.tr('Question ${q.position - first + 1}',
                'প্রশ্ন ${q.position - first + 1}'),
            if (review != null && chosen == 0)
              context.tr('no answer', 'উত্তর দাওনি'),
          ].join(' · '),
          style: RedesignTypography.bodyCaption(c.textMuted)),
      const SizedBox(height: RedesignSpacing.s8),
      QuestionText(q.stem,
          style: RedesignTypography.bodyRegular(c.textPrimary)
              .copyWith(fontWeight: FontWeight.w600)),
      const SizedBox(height: RedesignSpacing.s12),
      for (final (i, o) in q.options.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: RedesignSpacing.s8),
          child: RedesignOptionTile(
            letter: String.fromCharCode(65 + i),
            option: o.body,
            contentBuilder: (style) => QuestionText(o.body, style: style),
            state: state(o.pos),
            onTap: review != null || _busy || _left <= Duration.zero
                ? null
                : () => _answer(q, o.pos),
          ),
        ),
      if (why.isNotEmpty) ...[
        const SizedBox(height: RedesignSpacing.s8),
        QuestionText(why,
            style: RedesignTypography.bodyRegular(c.textSecondary)),
      ],
    ]);
  }

  Widget _result(RedesignColors c, RealExam e) {
    final share = (e.outOf ?? 0) == 0 ? 0.0 : (e.marks ?? 0) / e.outOf!;
    return _page([
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(RedesignSpacing.s24),
        decoration: BoxDecoration(
            color: c.surfaceHero,
            borderRadius: BorderRadius.circular(RedesignRadii.lg)),
        child: Column(children: [
          Text(context.tr('YOUR MARKS', 'তোমার নম্বর'),
              style: RedesignTypography.labelOverline(c.accentSunshine)),
          const SizedBox(height: RedesignSpacing.s8),
          Text('${_figure(e.marks ?? 0)} / ${_figure(e.outOf ?? 0)}',
              style: RedesignTypography.displayH2(c.textOnDark)
                  .copyWith(fontSize: 36)),
          const SizedBox(height: RedesignSpacing.s4),
          Text('${(share.clamp(0, 1) * 100).round()}%',
              style: RedesignTypography.bodyRegular(c.textOnDark)),
        ]),
      ),
      const SizedBox(height: RedesignSpacing.s24),
      for (final s in e.scores)
        Padding(
          padding: const EdgeInsets.only(bottom: RedesignSpacing.s20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                  child: Text(s.name,
                      style: RedesignTypography.labelButton(c.textPrimary))),
              const SizedBox(width: RedesignSpacing.s12),
              Text(
                  s.marks == null
                      ? context.tr('Not marked', 'নম্বর নেই')
                      : '${_figure(s.marks!)} / ${_figure(s.outOf!)}',
                  style: RedesignTypography.labelButton(
                      s.marks == null ? c.textSecondary : c.textPrimary)),
            ]),
            if (s.marks != null) ...[
              const SizedBox(height: RedesignSpacing.s8),
              RedesignProgressBar(
                  value: (s.marks! / s.outOf!).clamp(0, 1).toDouble(),
                  tone: RedesignProgressTone.brand),
              const SizedBox(height: RedesignSpacing.s4),
              Text(
                  context.tr(
                      '${s.right} right · ${s.wrong} wrong · ${s.skipped} left out',
                      '${s.right}টি ঠিক · ${s.wrong}টি ভুল · ${s.skipped}টি বাদ'),
                  style: RedesignTypography.bodyCaption(c.textSecondary)),
            ],
          ]),
        ),
      Text(
          context.tr(
              'Your mistakes are in Review now, and your progress has moved on.',
              'ভুলগুলো এখন রিভিউতে আছে, আর তোমার অগ্রগতিও হালনাগাদ হয়েছে।'),
          style: RedesignTypography.bodyRegular(c.textSecondary)),
    ], [
      RedesignButton(
        label: context.tr('See all answers', 'সব উত্তর দেখো'),
        onPressed: () => setState(() => _reviewing = true),
      ),
      const SizedBox(height: RedesignSpacing.s12),
      RedesignButton(
        label: context.tr('Done', 'শেষ'),
        variant: RedesignButtonVariant.secondary,
        onPressed: () => Navigator.pop(context),
      ),
    ]);
  }

  Widget _review(RedesignColors c, RealExam e) => ListView.separated(
        padding: const EdgeInsets.all(RedesignSpacing.s20),
        itemCount: e.items.length,
        separatorBuilder: (_, __) =>
            const SizedBox(height: RedesignSpacing.s24),
        itemBuilder: (context, i) => _question(c, e, e.items[i],
            newText: i == 0 || e.items[i - 1].passage != e.items[i].passage),
      );
}
