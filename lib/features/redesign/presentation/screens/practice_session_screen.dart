import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/learning_insights_repository.dart';
import '../../../../core/repositories/mistake_check_repository.dart';
import '../../../../core/repositories/translation_repository.dart';
import '../../../../core/repositories/v2_redesign_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/utils/question_language.dart';
import '../../../../core/widgets/jump_list.dart';
import '../../../../core/widgets/prep_skeleton.dart';
import '../../../../core/widgets/redesign_components.dart';
import '../../../../core/widgets/translated_question.dart';
import '../../../ai_mentor/presentation/screens/ai_mentor_chat_screen.dart';
import '../../../ai_mentor/presentation/widgets/batched_hint_sheet.dart';
import '../../../companion/data/companion.dart';
import '../../../companion/data/panda_game.dart';
import '../../../companion/data/panda_moment.dart';
import '../../../companion/presentation/panda_game_screen.dart';
import '../../../companion/presentation/panda_peek.dart';
import '../../../exam/presentation/widgets/question_navigator.dart';
import '../../learner_refresh.dart';
import '../widgets/mistake_causes.dart';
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

  /// One chapter of a practice path, such as the private universities'.
  PracticeRequest.path(String path, String chapter, String title,
      {int size = 10})
      : this._(title,
            {'mode': 'path', 'path': path, 'chapter': chapter, 'size': size});

  /// Fixing mistakes: the server gives a new question on the same topic for
  /// each of these.
  PracticeRequest.questions(List<String> questionIds, String title)
      : this._(title, {
          'mode': 'vault',
          'questionIds': questionIds,
          'newQuestions': true
        });

  /// The paper of an exam that is over, or one subject of it.
  PracticeRequest.paper(String examId, String title,
      {String? subjectCode, int? section})
      : this._(title, {
          'mode': 'paper',
          'examId': examId,
          if (subjectCode != null) 'subjectCode': subjectCode,
          if (section != null) 'section': section,
        });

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
  final MistakeCheckRepository? checks;

  const PracticeSessionScreen({
    super.key,
    required this.request,
    this.insights,
    this.repository,
    this.checks,
  });

  @override
  State<PracticeSessionScreen> createState() => _PracticeSessionScreenState();
}

class _PracticeSessionScreenState extends State<PracticeSessionScreen> {
  late final _insights = widget.insights ?? LearningInsightsRepository();
  late final _repo = widget.repository ?? V2RedesignRepository();

  /// One key per screen: trying again reopens the same session.
  final _key = const Uuid().v4();

  /// Runs since the last thing the learner did. What they do next is about the
  /// question they were reading, so that one gets the time.
  final _clock = Stopwatch();
  final _list = JumpListController();

  _Stage _stage = _Stage.opening;
  PracticeSession? _session;
  PracticeSession? _graded;
  Map<int, CurriculumTopic> _topics = const {};
  final Map<int, PracticeVerdict> _verdicts = {};
  final Map<int, int> _ms = {};
  final Map<int, int> _selected = {};

  /// The first question to show.
  int _first = 0;

  /// Positions: the answer being checked, the one that could not be checked,
  /// and the last one that was.
  int? _checking;
  int? _checkFailed;
  int? _lastChecked;

  /// What comes under the options of the question touched last: the button to
  /// check it, or its answer.
  final _under = GlobalKey();
  int? _touched;
  int? _goalMinutesMet;
  int _streak = 0;
  PandaAct? _pandaAct;
  PandaMoment? _pandaMoment;

  /// One game for one session.
  bool _played = false;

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
      final items = session?.items ?? const <PracticeItem>[];
      final next =
          items.lastIndexWhere((i) => _verdicts.containsKey(i.position)) + 1;
      _first = next < items.length
          ? next
          : items.indexWhere((i) => !_verdicts.containsKey(i.position));
    });
    if (_stage == _Stage.answering && _left == 0) {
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

  int get _left => _session!.items.length - _verdicts.length;

  void _spend(int position) {
    _ms[position] = ((_ms[position] ?? 0) + _clock.elapsedMilliseconds)
        .clamp(0, 3600000);
    _clock
      ..reset()
      ..start();
  }

  void _choose(PracticeItem item, int pos) {
    _spend(item.position);
    setState(() {
      _selected[item.position] = pos;
      _touched = item.position;
    });
    _showUnder();
  }

  /// Scrolls just far enough to see it. A long explanation starts in the upper
  /// part of the screen instead, so that it can be read from the top.
  void _showUnder() => WidgetsBinding.instance.addPostFrameCallback((_) {
        final at = _under.currentContext;
        final box = at?.findRenderObject();
        if (!mounted || at == null || box is! RenderBox) return;
        final long =
            box.size.height > MediaQuery.sizeOf(context).height * 0.55;
        Scrollable.ensureVisible(
          at,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          alignment: long ? 0.2 : 0,
          alignmentPolicy: long
              ? ScrollPositionAlignmentPolicy.explicit
              : ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
      });

  Future<void> _check(PracticeItem item) async {
    final at = item.position;
    final chosen = _selected[at];
    if (chosen == null || _checking != null) return;
    _spend(at);
    setState(() {
      _checking = at;
      _checkFailed = null;
    });
    final verdict =
        await _insights.answerPractice(_session!.id, at, chosen, _ms[at]!);
    if (!mounted) return;
    HapticFeedback.selectionClick();
    setState(() {
      _checking = null;
      if (verdict == null) {
        _checkFailed = at;
      } else {
        _verdicts[at] = verdict;
        _selected[at] = verdict.chosen;
        _lastChecked = at;
        _touched = at;
      }
    });
    _showUnder();
  }

  /// The next question without an answer: after this one, or else from the top.
  int? _nextLeft(int position) {
    final items = _session!.items;
    bool blank(PracticeItem i) => !_verdicts.containsKey(i.position);
    final after = items.indexWhere((i) => i.position > position && blank(i));
    final any = after >= 0 ? after : items.indexWhere(blank);
    return any < 0 ? null : any;
  }

  Future<void> _finish() async {
    if (_checking != null) return;
    final left = _left;
    if (left > 0) {
      final sure = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(ctx.tr('Finish with $left left blank?',
              '$leftটি ফাঁকা রেখে শেষ করবে?')),
          content: Text(ctx.tr(
              'The blank ones are marked as skipped. You can’t answer them after this.',
              'ফাঁকাগুলো বাদ দেওয়া হিসেবে থাকবে। এরপর আর উত্তর দেওয়া যাবে না।')),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(ctx.tr('Keep going', 'চালিয়ে যাই'))),
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text(ctx.tr('Finish now', 'শেষ করি'))),
          ],
        ),
      );
      if (sure != true || !mounted) return;
    }
    await _submit();
  }

  List<NavQuestion> get _navigation {
    final items = _session!.items;
    final marks = blankMarks([
      for (final i in items)
        switch (_verdicts[i.position]) {
          null => null,
          PracticeVerdict(correct: true) => QuestionMark.right,
          PracticeVerdict(correct: false) => QuestionMark.wrong,
          _ => QuestionMark.answered,
        }
    ]);
    return [
      for (final (n, i) in items.indexed)
        (subject: _topics[i.topicId]?.subjectName ?? '', mark: marks[n]),
    ];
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
    TodaySnapshot? day;
    for (final wait in const [400, 1600]) {
      await Future<void>.delayed(Duration(milliseconds: wait));
      // Other screens still need the new numbers when this one was closed.
      if (!mounted) break;
      final today = await _repo.fetchToday();
      if (!mounted) break;
      if (today.isOfflineFallback) continue;
      day = today;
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
    if (mounted && Companion.isOn) {
      final moment = PandaMoment.afterSession(
        streak: _streak,
        first: day != null &&
            day.streak.activeToday &&
            Companion.firstTime('streak', day.day),
      );
      setState(() {
        _pandaMoment = moment;
        // The flip for the day's goal comes before anything else.
        _pandaAct ??= moment?.act;
      });
    }
    LearnerRefresh.bump();
  }

  Future<void> _play() async {
    final played = await PandaGameScreen.open(context);
    if (mounted && played) setState(() => _played = true);
  }

  Future<void> _leave() async {
    if (_checking != null) return;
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

  void _askBhaiya(PracticeItem item) {
    final options = [
      for (final o in item.options) '${_letter(item, o.pos)}) ${o.body}'
    ].join('\n');
    final chosen =
        '\nI chose ${_letter(item, _verdicts[item.position]!.chosen)}.';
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
    final letters =
        QuestionLanguage.isBangla(item.stem) ? 'কখগঘঙচ' : 'ABCDEF';
    return pos >= 1 && pos <= letters.length ? letters[pos - 1] : '$pos';
  }

  /// The topics of the questions answered wrong, not of the skipped ones; when
  /// mistakes were being fixed also those answered right.
  Set<int> get _topicsToWatch {
    if (widget.request.body['mode'] == 'vault') {
      return {for (final i in _graded!.items) i.topicId};
    }
    final wrong = {
      for (final r in _graded!.review)
        if (r.chosen > 0 && r.chosen != r.correctOption) r.position
    };
    return {
      for (final i in _graded!.items)
        if (wrong.contains(i.position)) i.topicId
    };
  }

  void _fixMistakes(List<String> ids, [String? topic]) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => PracticeSessionScreen(
          request: PracticeRequest.questions(
              ids, topic ?? context.tr('Fix your mistakes', 'ভুলগুলো ঠিক করো')),
          insights: widget.insights,
          repository: widget.repository,
          checks: widget.checks,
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
      _Stage.answering => _questions(context, c),
      _Stage.done => SessionResultView(
          title: widget.request.title,
          session: _graded!,
          topics: _topics,
          elapsed: Duration(milliseconds: _ms.values.fold(0, (a, b) => a + b)),
          goalMinutesMet: _goalMinutesMet,
          streak: _streak,
          pandaAct: _pandaAct,
          pandaMoment: _pandaMoment,
          onPlay: _played ||
                  (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ||
                  !PandaGame.offered(answered: _verdicts.length)
              ? null
              : _play,
          onFix: _fixMistakes,
          onBack: () => Navigator.of(context).pop(),
          // a stand-in for the other data without one for this: a test
          causes: (widget.insights != null && widget.checks == null) ||
                  _topicsToWatch.isEmpty
              ? null
              : MistakeCauses(
                  topicIds: _topicsToWatch,
                  onFix: _fixMistakes,
                  repository: widget.checks,
                  insights: widget.insights,
                ),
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
          child: _stage == _Stage.answering
              ? body
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: body,
                  ),
                ),
        ),
      ),
    );
  }

  RedesignOptionState _optionState(PracticeItem item, int pos) {
    final v = _verdicts[item.position];
    if (v == null) {
      return pos == _selected[item.position]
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

  Widget _questions(BuildContext context, RedesignColors c) {
    final items = _session!.items;
    final navigation = _navigation;
    return QuestionsWithNavigator(
      questions: navigation,
      onOpen: _list.jumpTo,
      builder: (listShown) => Column(
        children: [
          RedesignProgressBar(
            value: _verdicts.length / items.length,
            tone: RedesignProgressTone.brand,
          ),
          Expanded(
            child: JumpList(
              controller: _list,
              itemCount: items.length,
              initialIndex: _first,
              itemBuilder: (context, i) => _card(context, c, i),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: c.surfaceCard,
              border: Border(top: BorderSide(color: c.borderDefault)),
            ),
            padding: const EdgeInsets.symmetric(
                horizontal: RedesignSpacing.s16, vertical: RedesignSpacing.s12),
            child: Row(
              children: [
                Expanded(
                  child: listShown
                      ? Text(_progress(context),
                          style:
                              RedesignTypography.bodyRegular(c.textSecondary))
                      : Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () => showQuestionNavigator(context,
                                questions: navigation, onOpen: _list.jumpTo),
                            icon: const Icon(Icons.grid_view_rounded, size: 18),
                            label: Text(_progress(context)),
                          ),
                        ),
                ),
                const SizedBox(width: RedesignSpacing.s12),
                RedesignButton(
                  label: _left == 0
                      ? context.tr('See result', 'ফল দেখো')
                      : context.tr('Finish', 'শেষ করি'),
                  variant: _left == 0
                      ? RedesignButtonVariant.primary
                      : RedesignButtonVariant.secondary,
                  expand: false,
                  onPressed: _finish,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _progress(BuildContext context) {
    final count = _session!.items.length;
    return context.tr('${_verdicts.length} of $count answered',
        '$countটির মধ্যে ${_verdicts.length}টি শেষ');
  }

  Widget _card(BuildContext context, RedesignColors c, int i) {
    final item = _session!.items[i];
    return TranslatedQuestion(
      stem: item.stem,
      options: [for (final o in item.options) o.body],
      subject: _topics[item.topicId]?.subjectCode ?? '',
      builder: (context, text, button, note) =>
          _cardIn(context, c, i, text, button, note),
    );
  }

  Widget _cardIn(BuildContext context, RedesignColors c, int i,
      TranslatedText text, Widget? translate, Widget? note) {
    final items = _session!.items;
    final item = items[i];
    final at = item.position;
    final verdict = _verdicts[at];
    return Container(
      padding: const EdgeInsets.all(RedesignSpacing.s16),
      decoration: BoxDecoration(
        color: c.surfaceCard,
        borderRadius: BorderRadius.circular(RedesignRadii.lg),
        border: Border.all(color: c.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('Question ${i + 1} of ${items.length}',
                      'প্রশ্ন ${i + 1} / ${items.length}'),
                  style: RedesignTypography.bodyCaption(c.textMuted),
                ),
              ),
              if (translate != null) translate,
              if (verdict == null)
                TextButton.icon(
                  onPressed: () => _openHints(item),
                  icon: const Icon(Icons.lightbulb_outline_rounded, size: 18),
                  label: Text(context.tr('Hint', 'হিন্ট')),
                ),
            ],
          ),
          const SizedBox(height: RedesignSpacing.s8),
          if (note != null) note,
          if (item.passage case final passage?) PassageBox(passage),
          QuestionText(text.stem,
              style: RedesignTypography.banglaTitle(c.textPrimary)),
          const SizedBox(height: RedesignSpacing.s16),
          for (final (n, o) in item.options.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: RedesignSpacing.s12),
              child: RedesignOptionTile(
                letter: _letter(item, o.pos),
                option: text.options[n],
                contentBuilder: (style) =>
                    QuestionText(text.options[n], style: style),
                state: _optionState(item, o.pos),
                onTap: verdict != null || _checking == at
                    ? null
                    : () => _choose(item, o.pos),
              ),
            ),
          KeyedSubtree(
            key: _touched == at ? _under : null,
            child: verdict != null
                ? _withPanda(
                    item, verdict, _feedback(context, c, item, verdict, text))
                : _selected[at] == null
                    ? const SizedBox.shrink()
                    : _checkArea(context, item),
          ),
        ],
      ),
    );
  }

  Widget _checkArea(BuildContext context, PracticeItem item) {
    final at = item.position;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_checkFailed == at) ...[
          RedesignBanner(
            tone: RedesignBannerTone.warning,
            message: context.tr('Couldn’t check that answer. Try again.',
                'উত্তরটি যাচাই করা গেল না। আবার চেষ্টা করো।'),
          ),
          const SizedBox(height: RedesignSpacing.s12),
        ],
        RedesignButton(
          label: context.tr('Check answer', 'উত্তর দেখো'),
          loadingLabel: context.tr('Checking…', 'দেখা হচ্ছে…'),
          isLoading: _checking == at,
          onPressed: _checking != null ? null : () => _check(item),
        ),
      ],
    );
  }

  void _openHints(PracticeItem item) {
    BatchedHintSheet.show(
      context,
      cacheKey: 'practice_${item.questionId}',
      questionStem: item.stem,
      options: item.options.map((o) => o.body).toList(),
      topic: widget.request.title,
    );
  }

  /// The panda looks over the top of the newest answer, in a place of its own
  /// so that it covers no option. Not on a small window: it would push the
  /// answer off the screen.
  Widget _withPanda(PracticeItem item, PracticeVerdict verdict, Widget box) {
    final right = verdict.correct;
    if (right == null ||
        !Companion.isOn ||
        _lastChecked != item.position ||
        MediaQuery.sizeOf(context).height < 700) {
      return box;
    }
    return Stack(
      children: [
        Positioned(
          top: 0,
          right: RedesignSpacing.s16,
          child: PandaPeek(key: ValueKey(item.position), right: right),
        ),
        // Painted over the lower part of the panda, like the edge of a table.
        Padding(
          padding: EdgeInsets.only(top: PandaPeek.above(right)),
          child: ColoredBox(
              color: RedesignColors.of(context).surfaceCard, child: box),
        ),
      ],
    );
  }

  Widget _feedback(BuildContext context, RedesignColors c, PracticeItem item,
      PracticeVerdict verdict, TranslatedText text) {
    final next =
        _lastChecked == item.position ? _nextLeft(item.position) : null;
    final right = verdict.correct;
    final answer = item.options.indexed
        .where((o) => o.$2.pos == verdict.correctOption)
        .map((o) => '${_letter(item, o.$2.pos)}) ${text.options[o.$1]}')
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: _lastChecked == item.position,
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
            context.tr('We’ll bring this one back in your review list.',
                'এটি তোমার রিভিউ তালিকায় আবার আসবে।'),
            style: RedesignTypography.bodyCaption(c.infoText),
          ),
        ],
        if (right == false || next != null) ...[
          const SizedBox(height: RedesignSpacing.s16),
          Row(
            children: [
              if (right == false)
                Expanded(
                  child: RedesignButton(
                    label: context.tr('Ask Bhaiya', 'ভাইয়াকে বলো'),
                    variant: RedesignButtonVariant.secondary,
                    onPressed: () => _askBhaiya(item),
                  ),
                ),
              if (right == false && next != null)
                const SizedBox(width: RedesignSpacing.s12),
              if (next != null)
                Expanded(
                  child: RedesignButton(
                    label: context.tr('Next question', 'পরের প্রশ্ন'),
                    onPressed: () => _list.jumpTo(next),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
