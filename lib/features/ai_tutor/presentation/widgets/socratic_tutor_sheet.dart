import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/models/question.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../ai_mentor/presentation/screens/ai_mentor_chat_screen.dart';
import '../../../ai_mentor/presentation/widgets/prep_markdown_math_view.dart';
import '../../services/ai_socratic_tutor.dart';

/// Per-tier state kept while the sheet is open so learners can flip back to an
/// earlier tier without re-requesting it.
class _TierState {
  final StringBuffer text = StringBuffer();
  TutorHintSource source = TutorHintSource.unknown;
  bool streaming = false;
  bool done = false;
  bool hintAvailable = true;
  String? notice;
  String? error;
  String? responseId;
  bool reportable = false;
  bool requiresSignIn = false;
  bool stopped = false;
  int redactions = 0;
  bool reported = false;
  bool alreadyReported = false;

  /// Finished on its own (not stopped by the learner) → next tier unlocks.
  bool get completed => done && !stopped;
}

/// Bottom sheet that streams Socratic L1 → L2 → L3 hints from the AI tutor
/// (`/api/v1/ai/doubt-solver`), labels where every hint came from, lets the
/// learner report a hint, and hands off to Bhaiya chat in Socratic mode.
class SocraticTutorSheet extends StatefulWidget {
  final Question question;
  final String? studentChosenOptionId;
  final SocraticStudyHintService studyHintService;

  const SocraticTutorSheet({
    super.key,
    required this.question,
    required this.studyHintService,
    this.studentChosenOptionId,
  });

  /// Shows the tutor as a modal bottom sheet.
  static Future<void> show(
    BuildContext context, {
    required Question question,
    required SocraticStudyHintService studyHintService,
    String? studentChosenOptionId,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SocraticTutorSheet(
        question: question,
        studyHintService: studyHintService,
        studentChosenOptionId: studentChosenOptionId,
      ),
    );
  }

  /// Question context understood by the mentor chat's Socratic mode.
  static Map<String, dynamic> questionContextFor(Question question,
          {SocraticTier? tier}) =>
      {
        'questionId': question.id,
        if (tier != null) 'hintLevel': tier.level,
        'questionText': question.text,
        'options': [
          for (final option in question.options)
            {'id': option.id, 'text': option.text},
        ],
        if (question.explanation.trim().isNotEmpty)
          'solution': question.explanation.trim(),
      };

  @override
  State<SocraticTutorSheet> createState() => _SocraticTutorSheetState();
}

class _SocraticTutorSheetState extends State<SocraticTutorSheet> {
  final Map<SocraticTier, _TierState> _tiers = {
    for (final tier in SocraticTier.values) tier: _TierState(),
  };
  SocraticTier _active = SocraticTier.intuition;
  SocraticTier _highestUnlocked = SocraticTier.intuition;
  StreamSubscription<TutorHintEvent>? _sub;
  bool _isReporting = false;
  String? _reportError;

  _TierState get _current => _tiers[_active]!;

  @override
  void initState() {
    super.initState();
    _request(SocraticTier.intuition);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _request(SocraticTier tier, {bool retry = false}) {
    _sub?.cancel();
    // A tier interrupted mid-stream by switching away is restarted next time.
    for (final state in _tiers.values) {
      if (state.streaming) {
        state
          ..streaming = false
          ..done = false
          ..text.clear();
      }
    }
    final state = _tiers[tier]!;
    setState(() {
      _active = tier;
      _reportError = null;
      if (tier.level > _highestUnlocked.level) _highestUnlocked = tier;
    });
    if (state.done && !retry) return; // cached

    setState(() {
      state
        ..text.clear()
        ..source = TutorHintSource.unknown
        ..streaming = true
        ..done = false
        ..hintAvailable = true
        ..notice = null
        ..error = null
        ..responseId = null
        ..reportable = false
        ..requiresSignIn = false
        ..stopped = false
        ..redactions = 0
        ..reported = false
        ..alreadyReported = false;
    });

    _sub = widget.studyHintService
        .streamHint(
          question: widget.question,
          tier: tier,
          studentChosenOptionId: widget.studentChosenOptionId,
        )
        .listen((event) {
      if (!mounted) return;
      setState(() {
        if (event.source != TutorHintSource.unknown) state.source = event.source;
        if (event.notice != null) state.notice = event.notice;
        if (event.responseId != null) state.responseId = event.responseId;
        if (event.requiresSignIn) state.requiresSignIn = true;
        if (event.delta.isNotEmpty) state.text.write(event.delta);
        if (event.done) {
          state
            ..streaming = false
            ..done = true
            ..hintAvailable = event.hintAvailable
            ..reportable = event.reportable
            ..redactions = event.redactions
            ..error = event.errorMessage;
        }
      });
    }, onError: (Object _) {
      if (!mounted) return;
      setState(() {
        state
          ..streaming = false
          ..done = true
          ..error = 'The tutor could not finish this hint.';
      });
    }, onDone: () {
      if (!mounted) return;
      if (state.streaming) setState(() => state.streaming = false);
    });
  }

  void _stop() {
    _sub?.cancel();
    final state = _current;
    setState(() {
      state
        ..streaming = false
        ..done = true
        ..stopped = true
        ..reportable = false
        ..error = state.text.isEmpty ? 'Stopped.' : 'Stopped before the hint finished.';
    });
  }

  Future<void> _report() async {
    final category = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Report this hint'),
        content: const Text(
            'Choose the main issue. We send the displayed hint and its question ID so moderators can review it. Your selected answer is not sent.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel')),
          for (final entry in const {
            'incorrect': 'Incorrect',
            'unsafe': 'Unsafe',
            'irrelevant': 'Irrelevant',
            'other': 'Other',
          }.entries)
            TextButton(
                onPressed: () => Navigator.pop(dialogContext, entry.key),
                child: Text(entry.value)),
        ],
      ),
    );
    if (category == null || !mounted) return;
    final state = _current;
    setState(() {
      _isReporting = true;
      _reportError = null;
    });
    try {
      await widget.studyHintService.reportHint(
        category: category,
        questionId: widget.question.id,
        responseId: state.responseId,
      );
      if (mounted) setState(() => state.reported = true);
    } on TutorReportException catch (error) {
      if (mounted) {
        setState(() {
          if (error.alreadyReported) {
            state
              ..reported = true
              ..alreadyReported = true;
          } else {
            _reportError = error.message;
          }
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() =>
            _reportError = error.toString().replaceFirst('Bad state: ', ''));
      }
    } finally {
      if (mounted) setState(() => _isReporting = false);
    }
  }

  void _openBhaiya() {
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(MaterialPageRoute<void>(
      builder: (_) => AiMentorChatScreen(
        contextType: 'question_help',
        contextRefId: widget.question.id,
        contextPayload: SocraticTutorSheet.questionContextFor(widget.question,
            tier: _active),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final state = _current;
    final text = state.text.toString();
    final isOffline = state.source == TutorHintSource.offlineAuthored ||
        state.source == TutorHintSource.serverAuthored;
    final next = _active.next;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            24, 20, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.auto_awesome, color: colors.accentPurple),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Socratic Study Hint',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  if (state.streaming)
                    IconButton(
                      tooltip: 'Stop',
                      onPressed: _stop,
                      icon: Icon(Icons.stop_circle_outlined,
                          color: colors.accentPurple),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final tier in SocraticTier.values) ...[
                    Expanded(child: _tierButton(tier, colors)),
                    if (tier != SocraticTier.resolution)
                      const SizedBox(width: 8),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              _sourceBadge(state, colors, isOffline),
              const SizedBox(height: 12),
              if (text.isNotEmpty)
                PrepMarkdownMathView(
                  data: text,
                  baseStyle: TextStyle(
                      fontSize: 15, height: 1.5, color: colors.textPrimary),
                )
              else
                Row(
                  children: [
                    if (state.streaming) ...[
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: colors.accentPurple),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Text(
                        state.streaming
                            ? 'Asking the tutor for a ${_active.code} ${_active.label.toLowerCase()} hint…'
                            : state.hintAvailable
                                ? ''
                                : 'No ${_active.code} hint is available for this question yet.',
                        style: TextStyle(
                            fontSize: 14, color: colors.textSecondary),
                      ),
                    ),
                  ],
                ),
              if (state.error != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(state.error!,
                          style:
                              TextStyle(color: colors.dangerRed, fontSize: 12)),
                    ),
                    TextButton(
                      onPressed: () => _request(_active, retry: true),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ],
              if (_reportError != null) ...[
                const SizedBox(height: 8),
                Text(_reportError!,
                    style: TextStyle(color: colors.dangerRed, fontSize: 12)),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (state.completed &&
                      state.reportable &&
                      text.trim().isNotEmpty)
                    TextButton.icon(
                      onPressed:
                          _isReporting || state.reported ? null : _report,
                      icon: Icon(
                          state.reported
                              ? Icons.check_circle_outline
                              : Icons.flag_outlined,
                          size: 18),
                      label: Text(state.alreadyReported
                          ? 'Already reported'
                          : state.reported
                              ? 'Report received'
                          : _isReporting
                              ? 'Sending report…'
                              : 'Report this hint'),
                    ),
                  TextButton.icon(
                    onPressed: _openBhaiya,
                    icon: const Icon(Icons.forum_outlined, size: 18),
                    label: const Text('Ask Bhaiya about this'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (next != null && state.completed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OutlinedButton(
                    onPressed: () => _request(next),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                      foregroundColor: colors.accentPurple,
                      side: BorderSide(color: colors.accentPurple),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text('Still stuck? Next: ${next.code} ${next.label}'),
                  ),
                ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  backgroundColor: colors.accentPurple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Got it!'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tierButton(SocraticTier tier, AppColors colors) {
    final selected = tier == _active;
    final unlocked = tier.level <= _highestUnlocked.level ||
        // The next tier unlocks once the current one has finished.
        (tier.level == _highestUnlocked.level + 1 &&
            _tiers[_highestUnlocked]!.completed);
    return Tooltip(
      message: unlocked
          ? '${tier.code} ${tier.label}'
          : 'Finish ${SocraticTier.fromLevel(tier.level - 1).code} first',
      child: ChoiceChip(
        selected: selected,
        showCheckmark: false,
        onSelected: unlocked && !selected ? (_) => _request(tier) : null,
        selectedColor: colors.accentPurple,
        labelPadding: EdgeInsets.zero,
        label: SizedBox(
          width: double.infinity,
          child: Column(
            children: [
              Text(tier.code,
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: selected ? Colors.white : colors.textPrimary)),
              Text(tier.label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 11,
                      color:
                          selected ? Colors.white70 : colors.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sourceBadge(_TierState state, AppColors colors, bool isOffline) {
    final color = state.source.isAiGenerated
        ? colors.accentEmerald
        : isOffline
            ? colors.accentAmber
            : colors.textSecondary;
    final caption = switch (state.source) {
      TutorHintSource.aiFleet || TutorHintSource.cloudLlm =>
        'AI-generated — double-check against the official solution.'
            '${state.redactions > 0 ? ' Parts that would give away the answer are shown as [answer hidden].' : ''}',
      TutorHintSource.serverAuthored =>
        'The AI tutor is offline, so this is the hint authored with the question.',
      TutorHintSource.offlineAuthored when state.requiresSignIn =>
        'Sign in or continue as a guest to get AI hints. Meanwhile, here is the hint authored with this question.',
      TutorHintSource.offlineAuthored =>
        'Could not reach the AI tutor${state.notice == null ? '' : ' (${state.notice})'}. Showing the hint authored with this question.',
      TutorHintSource.unknown => state.streaming
          ? 'Connecting to the AI tutor…'
          : 'AI tutor',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (state.source != TutorHintSource.unknown)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: color.withValues(alpha: 0.5)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                    state.source.isAiGenerated
                        ? Icons.auto_awesome
                        : Icons.cloud_off_outlined,
                    size: 13,
                    color: color),
                const SizedBox(width: 4),
                Text(state.source.badgeLabel,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: color)),
              ],
            ),
          ),
        const SizedBox(height: 4),
        Text(caption,
            style: TextStyle(fontSize: 11, color: colors.textSecondary)),
      ],
    );
  }
}
