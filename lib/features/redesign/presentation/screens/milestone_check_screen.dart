import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/learning_insights_repository.dart';
import '../../../../core/repositories/plan_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/redesign_components.dart';
import '../../learner_refresh.dart';
import '../widgets/question_text.dart';

/// The check of one milestone: timed, one question at a time, handed in as a
/// whole. The right answers are never shown, because the questions are used
/// again for others.
class MilestoneCheckScreen extends StatefulWidget {
  final String examCode;
  final PlanStage stage;
  final PlanRepository? repository;
  final LearningInsightsRepository? insights;

  const MilestoneCheckScreen({
    super.key,
    required this.examCode,
    required this.stage,
    this.repository,
    this.insights,
  });

  @override
  State<MilestoneCheckScreen> createState() => _MilestoneCheckScreenState();
}

class _MilestoneCheckScreenState extends State<MilestoneCheckScreen> {
  late final _repo = widget.repository ?? PlanRepository();
  late final _insights = widget.insights ?? LearningInsightsRepository();

  MilestoneCheck? _check;
  Map<int, CurriculumTopic> _topics = const {};
  List<int> _answers = const [];
  List<int> _ms = const [];
  int _index = 0;
  final _onQuestion = Stopwatch();

  /// Counted here, so a wrong clock on the phone takes no time away.
  final _sinceStart = Stopwatch();
  Duration _left = Duration.zero;
  Duration _leftAtStart = Duration.zero;
  Timer? _tick;
  bool _busy = false;
  bool _failed = false;
  String? _refused;

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() {
      _busy = true;
      _failed = false;
      _refused = null;
    });
    final (out, topics) = await (
      _repo.startCheck(widget.examCode, widget.stage.id),
      _insights.fetchCurriculum(),
    ).wait;
    if (!mounted) return;
    final check = out.check;
    setState(() {
      _busy = false;
      _refused = out.refused;
      _failed = check == null && out.refused == null;
      _topics = {for (final t in topics ?? const <CurriculumTopic>[]) t.id: t};
      if (check == null) return;
      _check = check;
      _answers = List.filled(check.questions.length, 0);
      _ms = List.filled(check.questions.length, 0);
    });
    if (check == null || check.isOver) return;
    final left = check.deadline.difference(DateTime.now());
    _leftAtStart = _left = left > check.time ? check.time : left;
    _sinceStart.start();
    _onQuestion.start();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _left = _leftAtStart - _sinceStart.elapsed);
      if (_left <= Duration.zero) {
        _tick?.cancel();
        _submit();
      }
    });
  }

  void _goTo(int index) {
    _ms[_index] += _onQuestion.elapsedMilliseconds;
    _onQuestion.reset();
    setState(() => _index = index);
  }

  Future<void> _submit() async {
    if (_busy) return;
    _ms[_index] += _onQuestion.elapsedMilliseconds;
    _onQuestion.reset();
    setState(() {
      _busy = true;
      _failed = false;
    });
    final done = await _repo.submitCheck(_check!.id, _answers, _ms);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _failed = done == null;
      if (done != null) _check = done;
    });
    if (done != null) {
      _tick?.cancel();
      LearnerRefresh.bump();
    }
  }

  Future<void> _confirmSubmit() async {
    final open = _answers.where((a) => a == 0).length;
    if (open > 0) {
      final yes = await _ask(
          context.tr('Hand it in now?', 'এখনই জমা দেবে?'),
          context.tr('$open without an answer. They count as wrong.',
              '$openটির উত্তর দাওনি। সেগুলো ভুল ধরা হবে।'),
          context.tr('Hand in', 'জমা দাও'));
      if (!yes || !mounted) return;
    }
    await _submit();
  }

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
        context.tr('Leave the check?', 'চেক ছেড়ে যাবে?'),
        context.tr('Your answers so far are lost and the clock goes on.',
            'এ পর্যন্ত দেওয়া উত্তর থাকবে না, আর সময় চলতে থাকবে।'),
        context.tr('Leave', 'ছেড়ে যাও'));
    if (yes && mounted) Navigator.pop(context);
  }

  String _why(String code) => switch (code) {
        'too_soon' => context.tr(
            'The next try opens a day after the last one. Practise the weak topics until then.',
            'শেষ চেষ্টার এক দিন পর আবার দেওয়া যাবে। ততক্ষণ দুর্বল টপিকগুলো অনুশীলন করো।'),
        'practise_first' => context.tr(
            'Practise the weak topics a bit more first, then this check opens again.',
            'আগে দুর্বল টপিকগুলো আরেকটু অনুশীলন করো, তারপর এই চেক আবার খুলবে।'),
        'not_enough_questions' => context.tr(
            'There are not enough new questions for this milestone yet. We are adding more.',
            'এই মাইলস্টোনের জন্য এখনো যথেষ্ট নতুন প্রশ্ন নেই। আমরা আরও যোগ করছি।'),
        'check_open' => context.tr('Finish the check you started first.',
            'আগে শুরু করা চেকটা শেষ করো।'),
        'nothing_to_check' => context.tr(
            'This milestone is done. Well done!', 'এই মাইলস্টোন শেষ। দারুণ!'),
        _ => context.tr('This check is not available right now.',
            'এই চেক এখন দেওয়া যাচ্ছে না।'),
      };

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final check = _check;
    final asking = check != null && !check.isOver;
    final bangla = AppStrings.of(context).isBangla;
    String two(int n) => n.toString().padLeft(2, '0');
    final left = _left.isNegative ? Duration.zero : _left;
    return PopScope(
      canPop: !asking,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _leave();
      },
      child: Scaffold(
        backgroundColor: c.bgPage,
        appBar: AppBar(
          backgroundColor: c.bgPage,
          surfaceTintColor: Colors.transparent,
          title: Text(bangla ? widget.stage.titleBn : widget.stage.title,
              style: RedesignTypography.displayH3(c.textPrimary)),
          actions: [
            if (asking)
              Padding(
                padding: const EdgeInsets.only(right: RedesignSpacing.s20),
                child: Center(
                  child: Text(
                      '${two(left.inMinutes)}:${two(left.inSeconds % 60)}',
                      semanticsLabel: context.tr(
                          '${left.inMinutes} minutes left',
                          '${left.inMinutes} মিনিট বাকি'),
                      style: RedesignTypography.labelButton(
                          left.inSeconds < 60 ? c.errorText : c.textBrand)),
                ),
              ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: check == null
                  ? _intro(c)
                  : asking
                      ? _question(c, check)
                      : _result(c, check),
            ),
          ),
        ),
      ),
    );
  }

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

  Widget _intro(RedesignColors c) => _page([
        for (final text in [
          switch (widget.stage.check) {
            CheckMode.recheck => context.tr(
                'A few questions to see that it is still there.',
                'কয়েকটা প্রশ্ন, দেখি এখনো মনে আছে কি না।'),
            CheckMode.recovery => context.tr(
                'Questions only on the topics that slipped.',
                'শুধু যে টপিকগুলো পিছিয়ে গেছে সেগুলোর প্রশ্ন।'),
            CheckMode.testOut => context.tr(
                'Show that you know these topics already. It has more questions than the usual check.',
                'দেখাও যে এই টপিকগুলো তুমি পারো। সাধারণ চেকের চেয়ে প্রশ্ন বেশি।'),
            _ => context.tr('New questions on every topic of this milestone.',
                'এই মাইলস্টোনের প্রতিটি টপিকের নতুন প্রশ্ন।'),
          },
          context.tr('No negative marking, no rank.',
              'নেগেটিভ মার্কিং নেই, র‍্যাঙ্কও নেই।'),
          context.tr(
              'The clock runs until you hand it in. Stay on this page: leaving loses your answers.',
              'জমা দেওয়া পর্যন্ত সময় চলবে। এই পেজেই থেকো: বের হলে উত্তর হারিয়ে যাবে।'),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: RedesignSpacing.s16),
            child: Text(text,
                style: RedesignTypography.bodyRegular(c.textPrimary)),
          ),
      ], [
        if (_refused != null) _warning(_why(_refused!)),
        if (_failed)
          _warning(context.tr('Couldn’t start. Check your connection.',
              'শুরু করা গেল না। ইন্টারনেট সংযোগ দেখো।')),
        RedesignButton(
          label: context.tr('Start the check', 'চেক শুরু করো'),
          loadingLabel: context.tr('Starting…', 'শুরু হচ্ছে…'),
          isLoading: _busy,
          onPressed: _refused == null ? _start : null,
        ),
      ]);

  Widget _question(RedesignColors c, MilestoneCheck check) {
    final q = check.questions[_index];
    final last = _index == check.questions.length - 1;
    final timeUp = _left <= Duration.zero;
    return _page([
      Text(
          context.tr('Question ${_index + 1} of ${check.questions.length}',
              'প্রশ্ন ${_index + 1} / ${check.questions.length}'),
          style: RedesignTypography.bodyCaption(c.textMuted)),
      const SizedBox(height: RedesignSpacing.s8),
      RedesignProgressBar(
          value: _answers.where((a) => a != 0).length / check.questions.length,
          tone: RedesignProgressTone.brand),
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
            contentBuilder: (style) => QuestionText(o.body, style: style),
            state: _answers[_index] == o.pos
                ? RedesignOptionState.selected
                : RedesignOptionState.normal,
            onTap: _busy || timeUp
                ? null
                : () => setState(() =>
                    _answers[_index] = _answers[_index] == o.pos ? 0 : o.pos),
          ),
        ),
    ], [
      if (_failed)
        _warning(context.tr(
            'Couldn’t hand it in. Your answers are still here: try again.',
            'জমা দেওয়া গেল না। তোমার উত্তর এখানেই আছে: আবার চেষ্টা করো।')),
      Row(children: [
        if (_index > 0)
          TextButton(
            onPressed: _busy ? null : () => _goTo(_index - 1),
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            child: Text(context.tr('Back', 'আগের প্রশ্ন')),
          ),
        const SizedBox(width: RedesignSpacing.s12),
        Expanded(
          child: RedesignButton(
            label: last || timeUp
                ? context.tr('Hand in', 'জমা দাও')
                : context.tr('Next', 'পরের প্রশ্ন'),
            loadingLabel: context.tr('Handing in…', 'জমা হচ্ছে…'),
            isLoading: _busy,
            onPressed: timeUp
                ? _submit
                : last
                    ? _confirmSubmit
                    : () => _goTo(_index + 1),
          ),
        ),
      ]),
    ]);
  }

  Widget _result(RedesignColors c, MilestoneCheck check) {
    final bangla = AppStrings.of(context).isBangla;
    final (title, text) = check.isVoid
        ? (
            context.tr('This one does not count', 'এটা গোনা হয়নি'),
            context.tr(
                'Too many answers came faster than the questions can be read. Take your time in the next one.',
                'অনেক উত্তর প্রশ্ন পড়ার চেয়েও দ্রুত এসেছে। পরেরবার সময় নিয়ে দাও।')
          )
        : check.passed
            ? (
                context.tr('Milestone done!', 'মাইলস্টোন শেষ!'),
                context.tr(
                    'We will ask again in a while, so that it stays with you.',
                    'কিছুদিন পর আবার একটু দেখে নেব, যাতে মনে থাকে।')
              )
            : (
                context.tr('Not yet', 'এখনো না'),
                context.tr(
                    'You keep everything you have proven. Practise the topics marked below, then try again.',
                    'যা প্রমাণ করেছ সব থাকছে। নিচে দাগ দেওয়া টপিকগুলো অনুশীলন করে আবার চেষ্টা করো।')
              );
    return _page([
      Text(title, style: RedesignTypography.displayH2(c.textPrimary)),
      const SizedBox(height: RedesignSpacing.s8),
      Text(text, style: RedesignTypography.bodyRegular(c.textPrimary)),
      const SizedBox(height: RedesignSpacing.s24),
      if (!check.isVoid)
        for (final t in check.topics)
          Padding(
            padding: const EdgeInsets.only(bottom: RedesignSpacing.s12),
            child: Row(children: [
              Icon(
                  check.weakTopics.contains(t.topicId)
                      ? Icons.flag_rounded
                      : Icons.check_circle_rounded,
                  color: check.weakTopics.contains(t.topicId)
                      ? c.errorText
                      : c.successText,
                  semanticLabel: check.weakTopics.contains(t.topicId)
                      ? context.tr('Practise this', 'এটা অনুশীলন করো')
                      : context.tr('Fine', 'ঠিক আছে')),
              const SizedBox(width: RedesignSpacing.s12),
              Expanded(
                  child: Text(
                      _topics[t.topicId]?.label(bangla: bangla) ??
                          context.tr('A topic', 'একটি টপিক'),
                      style: RedesignTypography.bodyRegular(c.textPrimary))),
              Text('${t.right}/${t.asked}',
                  style: RedesignTypography.labelButton(c.textPrimary)),
            ]),
          ),
    ], [
      RedesignButton(
        label: context.tr('Back to my plan', 'প্ল্যানে ফিরে যাও'),
        onPressed: () => Navigator.pop(context),
      ),
    ]);
  }
}
