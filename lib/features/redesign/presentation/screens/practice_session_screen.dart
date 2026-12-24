import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/learning_insights_repository.dart';
import '../../../../core/repositories/v2_redesign_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/prep_skeleton.dart';
import '../../../../core/widgets/redesign_components.dart';
import '../../../ai_mentor/presentation/screens/ai_mentor_chat_screen.dart';
import '../../../ai_mentor/presentation/widgets/batched_hint_sheet.dart';
import '../../../companion/data/companion.dart';
import '../../../companion/presentation/panda_peek.dart';
import '../../learner_refresh.dart';
import '../widgets/passage_box.dart';
import '../widgets/question_text.dart';
import 'session_result_view.dart';

/// What to practise: the body of POST /api/v2/practice/sessions and its title.
class PracticeRequest {
  final String title;
  final Map<String, dynamic> body;

  const PracticeRequest._(this.title, this.body);

  PracticeRequest.topic(int topicId, String title, {int size = 10})
      : this._(title, {'mode': 'topic', 'topicId': topicId, 'size': size});

  PracticeRequest.mixed(List<int> topicIds, String title, {int size = 10})
      : this._(title, {'mode': 'mixed', 'topicIds': topicIds, 'size': size});

  /// Fixing mistakes: the server gives a new question on the same topic for
  /// each of these.
  PracticeRequest.questions(List<String> questionIds, String title)
      : this._(title, {
          'mode': 'vault',
          'questionIds': questionIds,
          'newQuestions': true
        });

  /// The whole paper of an exam that is over.
  PracticeRequest.paper(String examId, String title)
      : this._(title, {'mode': 'paper', 'examId': examId});

  bool get isPaper => body['mode'] == 'paper';
}

enum _Stage {
  opening,
  openFailed,
  noQuestions,
  answering,
  saving,
  saveFailed,
  done,
}

/// R04 answer feedback and R05 session result, on a graded v2 session: the
/// server marks every answer and the result.
class PracticeSessionScreen extends StatefulWidget {
  final PracticeRequest request;
  final LearningInsightsRepository? insights;
  final V2RedesignRepository? repository;

  const PracticeSessionScreen({
    super.key,
    required this.request,
    this.insights,
    this.repository,
  });

  @override
  State<PracticeSessionScreen> createState() => _PracticeSessionScreenState();
}

class _PracticeSessionScreenState extends State<PracticeSessionScreen> {
  late final _insights = widget.insights ?? LearningInsightsRepository();
  late final _repo = widget.repository ?? V2RedesignRepository();

  /// One key per screen: trying again reopens the same session.
  final _key = const Uuid().v4();
  final _clock = Stopwatch();

  _Stage _stage = _Stage.opening;
  PracticeSession? _session;
  PracticeSession? _graded;
  Map<int, CurriculumTopic> _topics = const {};
  final Map<int, PracticeVerdict> _verdicts = {};
  final Map<int, int> _ms = {};
  int _index = 0;
  int? _selected;
  bool _checking = false;
  bool _checkFailed = false;
  int? _goalMinutesMet;
  int _streak = 0;
  PandaAct? _pandaAct;

  PracticeItem get _item => _session!.items[_index];
  PracticeVerdict? get _verdict => _verdicts[_item.position];

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    setState(() => _stage = _Stage.opening);
    final names = _insights.fetchCurriculum();
    final res = await _insights.openPractice(widget.request.body, _key);
    if (!mounted) return;
    final session = res.session;
    setState(() {
      _session = session;
      if (res.noQuestions || (session != null && session.items.isEmpty)) {
        _stage = _Stage.noQuestions;
      } else {
        _stage = session == null ? _Stage.openFailed : _Stage.answering;
      }
      for (final v in session?.answered ?? const <PracticeVerdict>[]) {
        _verdicts[v.position] = v;
      }
      // On with the question after the last one that was answered.
      _index = (session?.items ?? const <PracticeItem>[])
              .lastIndexWhere((i) => _verdicts.containsKey(i.position)) +
          1;
    });
    if (_stage == _Stage.answering && _index >= session!.items.length) {
      await _submit();
      return;
    }
    if (_stage == _Stage.answering) {
      _clock.start();
      if (Companion.isOn) {
        // Fetched now, so the panda can appear the moment an answer is marked.
        final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
        Companion.clip(right: true, still: still);
        Companion.clip(right: false, still: still);
      }
    }
    final topics = await names;
    if (mounted && topics != null) {
      setState(() => _topics = {for (final t in topics) t.id: t});
    }
  }

  Future<void> _check() async {
    final chosen = _selected;
    if (chosen == null || _checking) return;
    final item = _item;
    setState(() {
      _checking = true;
      _checkFailed = false;
    });
    _ms[item.position] ??= _clock.elapsedMilliseconds.clamp(0, 3600000);
    final verdict = await _insights.answerPractice(
        _session!.id, item.position, chosen, _ms[item.position]!);
    if (!mounted) return;
    HapticFeedback.selectionClick();
    setState(() {
      _checking = false;
      if (verdict == null) {
        _checkFailed = true;
      } else {
        _verdicts[item.position] = verdict;
        _selected = verdict.chosen;
      }
    });
  }

  void _next() {
    if (_index + 1 >= _session!.items.length) {
      _submit();
      return;
    }
    setState(() {
      _index++;
      _selected = null;
      _checkFailed = false;
    });
    _clock
      ..reset()
      ..start();
  }

  Future<void> _submit() async {
    _clock.stop();
    setState(() => _stage = _Stage.saving);
    final items = _session!.items;
    final graded = await _insights.submitPractice(
      _session!.id,
      [for (final i in items) _verdicts[i.position]?.chosen ?? 0],
      [for (final i in items) _ms[i.position] ?? 0],
    );
    if (mounted) {
      setState(() {
        _graded = graded;
        _stage = graded == null ? _Stage.saveFailed : _Stage.done;
      });
    }
    // Also when the learner left while it was saving: the session counts.
    if (graded != null) await _loadGoal();
  }

  /// The day's minutes are counted a moment after the session is graded.
  Future<void> _loadGoal() async {
    for (final wait in const [400, 1600]) {
      await Future<void>.delayed(Duration(milliseconds: wait));
      // Other screens still need the new numbers when this one was closed.
      if (!mounted) break;
      final today = await _repo.fetchToday();
      if (!mounted) break;
      if (today.isOfflineFallback) continue;
      setState(() => _streak = today.streak.current);
      if (today.goal.met) {
        setState(() {
          _goalMinutesMet = today.goal.dailyMinutes;
          // A flip for the session that met the goal, not for later ones.
          if (Companion.isOn && Companion.firstTime('goal', today.day)) {
            _pandaAct = PandaAct.react('goal_met');
          }
        });
        break;
      }
    }
    LearnerRefresh.bump();
  }

  Future<void> _leave() async {
    if (_checking) return;
    if (_stage != _Stage.answering || _verdicts.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    final paper = widget.request.isPaper;
    final finish = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(paper
            ? ctx.tr('Leave this paper?', 'প্রশ্নপত্রটি রেখে যাবে?')
            : ctx.tr('End this session?', 'সেশন শেষ করবে?')),
        content: Text(paper
            ? ctx.tr(
                'Your answers are kept. Open this paper again to go on from here. If you end it now, the rest are marked as skipped.',
                'তোমার উত্তরগুলো জমা থাকবে। প্রশ্নপত্রটি আবার খুললে এখান থেকেই শুরু হবে। এখন শেষ করলে বাকিগুলো বাদ দেওয়া হিসেবে থাকবে।')
            : ctx.tr(
                'The answers you checked will count. The rest are marked as skipped.',
                'যেগুলোর উত্তর দেখেছ সেগুলো গণনা হবে। বাকিগুলো বাদ দেওয়া হিসেবে থাকবে।',
              )),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(ctx.tr('Keep going', 'চালিয়ে যাই')),
          ),
          if (paper)
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(ctx.tr('Leave for now', 'পরে করব')),
            ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(ctx.tr('End session', 'শেষ করি')),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (finish == true) await _submit();
    if (finish == false && mounted) Navigator.of(context).pop();
  }

  void _askBhaiya() {
    final item = _item;
    final options = [
      for (final o in item.options) '${_letter(item, o.pos)}) ${o.body}'
    ].join('\n');
    final chosen =
        _selected == null ? '' : '\nI chose ${_letter(item, _selected!)}.';
    final prompt =
        'Help me understand this question.\n${item.stem}\n$options$chosen';
    Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
      builder: (_) => AiMentorChatScreen(
        initialPrompt:
            prompt.length > 1900 ? prompt.substring(0, 1900) : prompt,
      ),
    ));
  }

  static String _letter(PracticeItem item, int pos) {
    final bangla = RegExp('[\u0980-\u09FF]').hasMatch(item.stem);
    final letters = bangla ? 'কখগঘঙচ' : 'ABCDEF';
    return pos >= 1 && pos <= letters.length ? letters[pos - 1] : '$pos';
  }

  void _fixMistakes(List<String> ids) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => PracticeSessionScreen(
          request: PracticeRequest.questions(
              ids, context.tr('Fix your mistakes', 'ভুলগুলো ঠিক করো')),
          insights: widget.insights,
          repository: widget.repository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final retry = context.tr('Try again', 'আবার চেষ্টা করো');
    final Widget body = switch (_stage) {
      _Stage.opening => const PrepPageSkeleton(cardCount: 1),
      _Stage.saving => Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            CircularProgressIndicator(color: c.actionPrimary),
            const SizedBox(height: RedesignSpacing.s16),
            Semantics(
              liveRegion: true,
              child: Text(
                  context.tr(
                      'Saving your answers…', 'তোমার উত্তর সেভ হচ্ছে…'),
                  style: RedesignTypography.bodyRegular(c.textSecondary)),
            ),
          ]),
        ),
      _Stage.openFailed => RedesignRetry(
          title: context.tr('Couldn’t open this session', 'সেশনটি খোলা গেল না'),
          message: context.tr('Check your connection and try again.',
              'ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করো।'),
          action: retry,
          onRetry: _open,
        ),
      _Stage.noQuestions => RedesignRetry(
          icon: Icons.inbox_outlined,
          title: context.tr('No questions to practise right now',
              'এখন অনুশীলনের প্রশ্ন নেই'),
          message: widget.request.isPaper
              ? context.tr(
                  'The questions of this paper are in an exam that is still open. You can practise it when that exam closes.',
                  'এই প্রশ্নপত্রের প্রশ্নগুলো একটি চলমান পরীক্ষায় আছে। সেই পরীক্ষা শেষ হলে অনুশীলন করতে পারবে।')
              : context.tr(
                  'There may be none here yet, or they may be locked while a model test that uses them is open. Pick another topic for now.',
                  'এখানে হয়তো এখনো প্রশ্ন নেই, অথবা চলমান কোনো মডেল টেস্টে থাকায় সেগুলো বন্ধ আছে। আপাতত অন্য একটি টপিক বেছে নাও।'),
          action: context.tr('Go back', 'ফিরে যাও'),
          onRetry: () => Navigator.of(context).pop(),
        ),
      _Stage.saveFailed => RedesignRetry(
          title:
              context.tr('Couldn’t save this session', 'সেশনটি সেভ করা গেল না'),
          message: context.tr(
              'The answers you checked are safe. Try again to see your result.',
              'তোমার দেওয়া উত্তরগুলো জমা আছে। ফল দেখতে আবার চেষ্টা করো।'),
          action: retry,
          onRetry: _submit,
        ),
      _Stage.answering => _question(context, c),
      _Stage.done => SessionResultView(
          title: widget.request.title,
          session: _graded!,
          topics: _topics,
          elapsed: Duration(milliseconds: _ms.values.fold(0, (a, b) => a + b)),
          goalMinutesMet: _goalMinutesMet,
          streak: _streak,
          pandaAct: _pandaAct,
          onFix: _fixMistakes,
          onBack: () => Navigator.of(context).pop(),
        ),
    };

    return PopScope(
      canPop: _stage != _Stage.answering || _verdicts.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        backgroundColor: c.bgPage,
        appBar: _stage == _Stage.done
            ? null
            : RedesignAppBar(title: widget.request.title, onBack: _leave),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: body,
            ),
          ),
        ),
      ),
    );
  }

  RedesignOptionState _optionState(int pos) {
    final v = _verdict;
    if (v == null) {
      return pos == _selected
          ? RedesignOptionState.selected
          : RedesignOptionState.normal;
    }
    if (pos == v.correctOption) return RedesignOptionState.correct;
    if (pos == v.chosen) {
      return v.correct == null
          ? RedesignOptionState.selected
          : RedesignOptionState.wrong;
    }
    return RedesignOptionState.disabled;
  }

  Widget _question(BuildContext context, RedesignColors c) {
    final count = _session!.items.length;
    final item = _item;
    final verdict = _verdict;
    return Column(
      children: [
        Expanded(
          key: _questionAreaKey,
          child: ListView(
            key: ValueKey(item.position),
            padding: const EdgeInsets.all(RedesignSpacing.s20),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('Question ${_index + 1} of $count',
                          'প্রশ্ন ${_index + 1} / $count'),
                      style: RedesignTypography.bodyCaption(c.textMuted),
                    ),
                  ),
                  // Keeps its place, so nothing jumps when the answer shows.
                  Visibility(
                    visible: verdict == null,
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: TextButton(
                      onPressed: _checking ? null : _next,
                      child: Text(context.tr('Skip', 'বাদ দাও')),
                    ),
                  ),
                ],
              ),
              RedesignProgressBar(
                value: (_index + 1) / count,
                tone: RedesignProgressTone.brand,
              ),
              const SizedBox(height: RedesignSpacing.s24),
              if (item.passage case final text?) PassageBox(text),
              QuestionText(item.stem,
                  style: RedesignTypography.banglaTitle(c.textPrimary)),
              const SizedBox(height: RedesignSpacing.s20),
              for (final o in item.options)
                Padding(
                  key: o == item.options.last ? _lastOptionKey : null,
                  padding: const EdgeInsets.only(bottom: RedesignSpacing.s12),
                  child: RedesignOptionTile(
                    letter: _letter(item, o.pos),
                    option: o.body,
                    contentBuilder: (style) =>
                        QuestionText(o.body, style: style),
                    state: _optionState(o.pos),
                    onTap: verdict != null || _checking
                        ? null
                        : () => setState(() => _selected = o.pos),
                  ),
                ),
            ],
          ),
        ),
        if (verdict == null)
          _checkBar(context)
        else
          _withPanda(item, verdict, _feedbackSheet(context, c, item, verdict)),
      ],
    );
  }

  void _openHints() {
    final item = _item;
    BatchedHintSheet.show(
      context,
      cacheKey: 'practice_${item.questionId}',
      questionStem: item.stem,
      options: item.options.map((o) => o.body).toList(),
      topic: widget.request.title,
    );
  }

  Widget _checkBar(BuildContext context) {
    final c = RedesignColors.of(context);
    return Padding(
      padding: const EdgeInsets.all(RedesignSpacing.s20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_checkFailed) ...[
            RedesignBanner(
              tone: RedesignBannerTone.warning,
              message: context.tr('Couldn’t check that answer. Try again.',
                  'উত্তরটি যাচাই করা গেল না। আবার চেষ্টা করো।'),
            ),
            const SizedBox(height: RedesignSpacing.s12),
          ],
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: _openHints,
                style: OutlinedButton.styleFrom(
                  foregroundColor: c.textBrand,
                  side: BorderSide(color: c.borderDefault),
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(RedesignRadii.md),
                  ),
                ),
                icon: const Icon(Icons.lightbulb_outline_rounded, size: 18),
                label: Text(
                  context.tr('Hint', 'হিন্ট'),
                  style: RedesignTypography.labelButton(c.textBrand)
                      .copyWith(fontSize: 13.5),
                ),
              ),
              const SizedBox(width: RedesignSpacing.s12),
              Expanded(
                child: RedesignButton(
                  label: context.tr('Check answer', 'উত্তর দেখো'),
                  loadingLabel: context.tr('Checking…', 'দেখা হচ্ছে…'),
                  isLoading: _checking,
                  onPressed: _selected == null ? null : _check,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  final GlobalKey _questionAreaKey = GlobalKey();
  final GlobalKey _lastOptionKey = GlobalKey();

  /// The question whose answer sheet has room for the panda above it.
  int? _pandaAt;

  /// Lets the panda look over the top of the answer sheet, but only where it
  /// covers no answer.
  Widget _withPanda(PracticeItem item, PracticeVerdict verdict, Widget sheet) {
    final right = verdict.correct;
    if (right == null || !Companion.isOn) return sheet;
    // Measured again when the window or the text size changes.
    MediaQuery.sizeOf(context);
    MediaQuery.textScalerOf(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _verdict == null || _item.position != item.position) {
        return;
      }
      final area = _questionAreaKey.currentContext?.findRenderObject();
      final last = _lastOptionKey.currentContext?.findRenderObject();
      if (area is! RenderBox || last is! RenderBox) return;
      final areaEnd = area.localToGlobal(Offset(0, area.size.height)).dy;
      final lastEnd = last.localToGlobal(Offset(0, last.size.height)).dy;
      final fits = areaEnd - lastEnd >= PandaPeek.above(right);
      final at = fits ? item.position : null;
      if (at != _pandaAt) setState(() => _pandaAt = at);
    });
    if (_pandaAt != item.position) return sheet;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        sheet,
        Positioned(
          top: -PandaPeek.above(right),
          right: RedesignSpacing.s16,
          child: PandaPeek(key: ValueKey(item.position), right: right),
        ),
      ],
    );
  }

  Widget _feedbackSheet(BuildContext context, RedesignColors c,
      PracticeItem item, PracticeVerdict verdict) {
    final last = _index + 1 >= _session!.items.length;
    final right = verdict.correct;
    final answer = item.options
        .where((o) => o.pos == verdict.correctOption)
        .map((o) => '${_letter(item, o.pos)}) ${o.body}')
        .firstOrNull;
    final (Color bg, Color fg, String headline) = switch (right) {
      true => (
          c.successContainer,
          c.successText,
          context.tr('Right.', 'ঠিক হয়েছে।'),
        ),
      false => (
          c.errorContainer,
          c.errorText,
          answer == null
              ? context.tr('Not quite.', 'ঠিক হয়নি।')
              : context.tr('Not quite. The answer is $answer',
                  'ঠিক হয়নি। সঠিক উত্তর $answer'),
        ),
      null => (
          c.infoContainer,
          c.infoText,
          context.tr(
              'Saved. This question is in an exam that is still open, so its answer shows after the exam closes.',
              'জমা হয়েছে। প্রশ্নটি একটি চলমান পরীক্ষায় আছে, তাই পরীক্ষা শেষ হলে উত্তর দেখা যাবে।'),
        ),
    };
    final explanation = verdict.explanation?.trim() ?? '';

    return Container(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.5),
      decoration: BoxDecoration(
        color: c.surfaceCard,
        borderRadius: const BorderRadius.vertical(
            top: Radius.circular(RedesignRadii.lg)),
        boxShadow: RedesignShadows.raised,
      ),
      padding: const EdgeInsets.all(RedesignSpacing.s20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Container(
                      padding: const EdgeInsets.all(RedesignSpacing.s12),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(RedesignRadii.md),
                      ),
                      child: QuestionText(headline,
                          style: RedesignTypography.labelButton(fg)),
                    ),
                  ),
                  if (explanation.isNotEmpty) ...[
                    const SizedBox(height: RedesignSpacing.s12),
                    QuestionText(explanation,
                        style: RedesignTypography.banglaBody(c.textSecondary)),
                  ],
                  if (right == false) ...[
                    const SizedBox(height: RedesignSpacing.s12),
                    Text(
                      context.tr(
                          'We’ll bring this one back in your review list.',
                          'এটি তোমার রিভিউ তালিকায় আবার আসবে।'),
                      style: RedesignTypography.bodyCaption(c.infoText),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: RedesignSpacing.s16),
          Row(
            children: [
              if (right == false) ...[
                Expanded(
                  child: RedesignButton(
                    label: context.tr('Ask Bhaiya', 'ভাইয়াকে বলো'),
                    variant: RedesignButtonVariant.secondary,
                    onPressed: _askBhaiya,
                  ),
                ),
                const SizedBox(width: RedesignSpacing.s12),
              ],
              Expanded(
                child: RedesignButton(
                  label: last
                      ? context.tr('See result', 'ফল দেখো')
                      : context.tr('Next question', 'পরের প্রশ্ন'),
                  onPressed: _next,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
