import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/class_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/prep_skeleton.dart';
import '../../../../core/widgets/redesign_components.dart';
import '../../../redesign/presentation/screens/practice_session_screen.dart';

/// Join a teacher's class with its code, see the work set there, or leave.
class MyClassesScreen extends StatefulWidget {
  final ClassRepository? repository;

  /// Opens a class practice; the practice screen when null.
  final ValueChanged<PracticeRequest>? onStartPractice;

  const MyClassesScreen({super.key, this.repository, this.onStartPractice});

  @override
  State<MyClassesScreen> createState() => _MyClassesScreenState();
}

class _MyClassesScreenState extends State<MyClassesScreen> {
  late final _repo = widget.repository ?? ClassRepository();
  final _code = TextEditingController();
  List<LearnerClass>? _classes;
  bool _loading = true;
  bool _agreed = false;
  bool _joining = false;
  String? _error;
  int _latestLoad = 0;

  /// Redraws the list when the next piece of work opens or closes.
  Timer? _nextChange;
  late final AppLifecycleListener _resumed;

  @override
  void initState() {
    super.initState();
    _resumed = AppLifecycleListener(onResume: _load);
    _load();
  }

  @override
  void dispose() {
    _nextChange?.cancel();
    _resumed.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final load = ++_latestLoad;
    setState(() => _loading = true);
    final classes = await _repo.fetchMine();
    // A slower, older load must not replace a newer one.
    if (!mounted || load != _latestLoad) return;
    setState(() {
      _loading = false;
      _classes = classes ?? _classes;
    });
    _watchDates();
  }

  void _watchDates() {
    _nextChange?.cancel();
    final now = DateTime.now();
    final changes = [
      for (final cls in _classes ?? const <LearnerClass>[])
        for (final work in cls.assignments) ...[work.opensAt, work.dueAt],
    ].whereType<DateTime>().where((t) => t.isAfter(now)).toList()
      ..sort();
    if (changes.isEmpty) return;
    // At most an hour at a time: browsers cut very long timers short.
    final wait = changes.first.difference(now) + const Duration(seconds: 1);
    const hour = Duration(hours: 1);
    _nextChange = Timer(wait < hour ? wait : hour, () {
      if (!mounted) return;
      setState(() {});
      _watchDates();
    });
  }

  void _say(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _join() async {
    if (_joining) return;
    final code = ClassRepository.cleanCode(_code.text);
    if (!ClassRepository.codePattern.hasMatch(code)) {
      setState(() => _error = context.tr(
          'A class code has 8 letters and numbers, without I, O, 0 or 1.',
          'ক্লাস কোডে ৮টি অক্ষর ও সংখ্যা থাকে; I, O, 0 বা 1 থাকে না।'));
      return;
    }
    setState(() {
      _joining = true;
      _error = null;
    });
    final outcome = await _repo.join(code);
    if (!mounted) return;
    setState(() {
      _joining = false;
      _error = switch (outcome) {
        JoinClassOutcome.joined => null,
        JoinClassOutcome.notFound => context.tr(
            'No class has this code. Check it with your teacher.',
            'এই কোডের কোনো ক্লাস নেই। শিক্ষকের কাছ থেকে কোডটি মিলিয়ে নাও।'),
        JoinClassOutcome.ownClass => context.tr(
            'You teach this class, so you can’t join it as a student.',
            'তুমি এই ক্লাসের শিক্ষক, তাই শিক্ষার্থী হিসেবে যোগ দেওয়া যাবে না।'),
        JoinClassOutcome.full => context.tr(
            'This class is full. Ask your teacher to make room.',
            'এই ক্লাসে আর জায়গা নেই। শিক্ষককে জানাও।'),
        JoinClassOutcome.removed => context.tr(
            'The teacher removed you from this class. Talk to them to come back.',
            'শিক্ষক তোমাকে এই ক্লাস থেকে সরিয়েছেন। ফিরতে তাঁর সঙ্গে কথা বলো।'),
        JoinClassOutcome.signInNeeded => context.tr(
            'Sign in with your own account to join a class.',
            'ক্লাসে যোগ দিতে নিজের অ্যাকাউন্টে সাইন ইন করো।'),
        JoinClassOutcome.failed => context.tr(
            'Couldn’t join. Check your connection and try again.',
            'যোগ দেওয়া গেল না। ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করো।'),
      };
    });
    if (outcome != JoinClassOutcome.joined) return;
    _code.clear();
    _agreed = false;
    _say(context.tr('You joined the class.', 'তুমি ক্লাসে যোগ দিয়েছ।'));
    await _load();
  }

  Future<void> _leave(LearnerClass cls) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(context.tr('Leave ${cls.name}?', '${cls.name} ছাড়বে?')),
        content: Text(context.tr(
            'Your teacher will no longer see your results, and your class work here is removed.',
            'শিক্ষক আর তোমার ফলাফল দেখবেন না, আর এখানকার ক্লাসের কাজ মুছে যাবে।')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(context.tr('Stay', 'থাকব'))),
          TextButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(context.tr('Leave class', 'ক্লাস ছাড়ব'))),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    final left = await _repo.leave(cls.id);
    if (!mounted) return;
    if (!left) {
      _say(context.tr('Couldn’t leave the class. Try again.',
          'ক্লাস ছাড়া গেল না। আবার চেষ্টা করো।'));
      return;
    }
    setState(() => _classes = [
          for (final c in _classes ?? const <LearnerClass>[])
            if (c.id != cls.id) c,
        ]);
    await _load();
  }

  static bool _notOpenYet(ClassAssignment work) =>
      work.opensAt != null && DateTime.now().isBefore(work.opensAt!);

  static bool _closed(ClassAssignment work) =>
      work.dueAt != null && DateTime.now().isAfter(work.dueAt!);

  static bool _canStart(ClassAssignment work) =>
      !work.completed &&
      !_closed(work) &&
      !_notOpenYet(work) &&
      (work.isExam || work.topicIds.isNotEmpty);

  /// Opening an exam uses the attempt and starts its clock, so ask first.
  Future<void> _openExam(ClassAssignment work) async {
    final start = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(
            context.tr('Start this exam now?', 'পরীক্ষাটি এখন শুরু করবে?')),
        content: Text(context.tr(
            'The clock starts as soon as it opens and keeps running if you leave.',
            'খোলার সঙ্গে সঙ্গে সময় গণনা শুরু হবে, বের হয়ে গেলেও চলতে থাকবে।')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(context.tr('Not yet', 'এখন না'))),
          TextButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(context.tr('Start exam', 'শুরু করো'))),
        ],
      ),
    );
    if (start != true || !mounted) return;
    if (!_canStart(work)) return setState(() {});
    await context.push('/exam/${Uri.encodeComponent(work.examId!)}');
    if (mounted) _load();
  }

  void _open(ClassAssignment work) {
    // The list may be older than the closing time.
    if (!_canStart(work)) return setState(() {});
    if (work.isExam) {
      _openExam(work);
      return;
    }
    final request = PracticeRequest.mixed(
        work.topicIds.take(20).toList(), work.title,
        size: (work.target - work.answered).clamp(5, 20));
    if (widget.onStartPractice != null) {
      widget.onStartPractice!(request);
      return;
    }
    Navigator.of(context, rootNavigator: true)
        .push(MaterialPageRoute<void>(
            builder: (_) => PracticeSessionScreen(request: request)))
        .then((_) {
      if (mounted) _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final classes = _classes;
    return Scaffold(
      backgroundColor: c.bgPage,
      appBar: RedesignAppBar(title: context.tr('My classes', 'আমার ক্লাস')),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          color: c.actionPrimary,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(RedesignSpacing.s20),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _joinCard(c),
                      const SizedBox(height: RedesignSpacing.s24),
                      if (classes == null)
                        _loading
                            ? const PrepInlineSkeleton()
                            : RedesignRetry(
                                title: context.tr('Couldn’t load your classes',
                                    'তোমার ক্লাসগুলো লোড করা গেল না'),
                                message: context.tr(
                                    'Check your connection and try again.',
                                    'ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করো।'),
                                action:
                                    context.tr('Try again', 'আবার চেষ্টা করো'),
                                onRetry: _load,
                              )
                      else if (classes.isEmpty)
                        Text(
                          context.tr(
                              'You are not in a class yet. Ask your teacher for the class code.',
                              'তুমি এখনো কোনো ক্লাসে নেই। শিক্ষকের কাছ থেকে ক্লাস কোড নাও।'),
                          textAlign: TextAlign.center,
                          style:
                              RedesignTypography.bodyRegular(c.textSecondary),
                        )
                      else
                        for (final cls in classes) ...[
                          _classCard(c, cls),
                          const SizedBox(height: RedesignSpacing.s16),
                        ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(RedesignColors c, Widget child) => Material(
        color: c.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(RedesignRadii.lg),
          side: BorderSide(color: c.borderDefault),
        ),
        child: Padding(
            padding: const EdgeInsets.all(RedesignSpacing.s16), child: child),
      );

  Widget _joinCard(RedesignColors c) => _card(
        c,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.tr('Join a class', 'ক্লাসে যোগ দাও'),
                style: RedesignTypography.displayH3(c.textPrimary)),
            const SizedBox(height: RedesignSpacing.s12),
            TextField(
              key: const ValueKey('class_code'),
              controller: _code,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              enableSuggestions: false,
              // Room for the spaces or dashes of a pasted code.
              inputFormatters: [LengthLimitingTextInputFormatter(12)],
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onSubmitted: (_) {
                if (_agreed) _join();
              },
              decoration: InputDecoration(
                labelText: context.tr('Class code', 'ক্লাস কোড'),
                helperText: context.tr(
                    '8 letters and numbers from your teacher',
                    'শিক্ষকের দেওয়া ৮টি অক্ষর ও সংখ্যা'),
                errorText: _error,
                errorMaxLines: 3,
                border: const OutlineInputBorder(),
              ),
            ),
            CheckboxListTile(
              value: _agreed,
              onChanged: (v) => setState(() => _agreed = v ?? false),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(
                context.tr(
                    'I agree that this teacher can see my name and my results for class work.',
                    'আমি রাজি যে এই শিক্ষক আমার নাম ও ক্লাসের কাজের ফলাফল দেখতে পারবেন।'),
                style: RedesignTypography.bodyCaption(c.textSecondary),
              ),
            ),
            const SizedBox(height: RedesignSpacing.s8),
            RedesignButton(
              label: context.tr('Join class', 'যোগ দাও'),
              loadingLabel: context.tr('Joining…', 'যোগ দেওয়া হচ্ছে…'),
              isLoading: _joining,
              onPressed: _agreed ? _join : null,
            ),
          ],
        ),
      );

  Widget _classCard(RedesignColors c, LearnerClass cls) => _card(
        c,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(cls.name, style: RedesignTypography.displayH3(c.textPrimary)),
            Text(
                context.tr('Teacher: ${cls.teacher}', 'শিক্ষক: ${cls.teacher}'),
                style: RedesignTypography.bodyCaption(c.textSecondary)),
            const SizedBox(height: RedesignSpacing.s8),
            if (cls.assignments.isEmpty)
              Text(context.tr('No work set right now.', 'এখন কোনো কাজ নেই।'),
                  style: RedesignTypography.bodyRegular(c.textSecondary))
            else
              for (final work in cls.assignments) _workRow(c, work),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => _leave(cls),
                style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: c.errorText),
                child: Text(context.tr('Leave class', 'ক্লাস ছাড়ো')),
              ),
            ),
          ],
        ),
      );

  Widget _workRow(RedesignColors c, ClassAssignment work) {
    String day(DateTime? d) {
      if (d == null) return '';
      final l = MaterialLocalizations.of(context);
      return '${l.formatShortMonthDay(d.toLocal())}, ${l.formatTimeOfDay(TimeOfDay.fromDateTime(d.toLocal()))}';
    }

    final status = work.completed
        ? context.tr('Done', 'শেষ')
        : _notOpenYet(work)
            ? context.tr(
                'Opens ${day(work.opensAt)}', '${day(work.opensAt)}-এ শুরু')
            : _closed(work)
                ? context.tr('Closed ${day(work.dueAt)}',
                    '${day(work.dueAt)}-এ বন্ধ হয়েছে')
                : context.tr(
                    'Due ${day(work.dueAt)}', 'শেষ সময় ${day(work.dueAt)}');
    final count = !work.isExam && work.target > 0
        ? ' · ${work.answered}/${work.target}'
        : '';
    final canStart = _canStart(work);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
          work.completed
              ? Icons.check_circle_rounded
              : work.isExam
                  ? Icons.assignment_outlined
                  : Icons.edit_note_rounded,
          color: work.completed ? c.successText : c.textLink),
      title: Text(work.title,
          style: RedesignTypography.labelButton(c.textPrimary)),
      subtitle: Text('$status$count',
          style: RedesignTypography.bodyCaption(c.textSecondary)),
      trailing: canStart ? const Icon(Icons.chevron_right_rounded) : null,
      onTap: canStart ? () => _open(work) : null,
    );
  }
}
