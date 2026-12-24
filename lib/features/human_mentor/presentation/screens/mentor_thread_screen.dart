import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/human_mentor_repository.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/latex_sanitizer.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../../exam/presentation/widgets/katex_question_view.dart';
import 'mentor_requests_screen.dart';
import '../../../../core/widgets/page_width.dart';

class MentorThreadScreen extends StatefulWidget {
  final String requestId;
  const MentorThreadScreen({super.key, required this.requestId});

  @override
  State<MentorThreadScreen> createState() => _MentorThreadScreenState();
}

class _MentorThreadScreenState extends State<MentorThreadScreen> {
  final _input = TextEditingController();
  MentorThread? _thread;
  String? _error;
  bool _sending = false;
  /// Known from the last rating or reconnect, until the server's copy arrives.
  bool? _ended;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  /// Counts loads: only the newest may change the screen.
  int _loads = 0;

  Future<void> _load() async {
    final load = ++_loads;
    try {
      final t = await HumanMentorRepository().fetchThread(widget.requestId);
      if (!mounted || load != _loads) return;
      setState(() {
        _thread = t;
        if (_ended == false) _ended = null;
        _error = null;
      });
    } on MentorApiException catch (e) {
      if (mounted && load == _loads) setState(() => _error = e.message);
    }
  }

  Future<void> _send({required bool reconnect}) async {
    final s = AppStrings.of(context);
    final text = _input.text.trim();
    if (text.isEmpty) return;
    if (mentorContactPattern.hasMatch(text)) {
      setState(() => _error = s.mentorHasContact);
      return;
    }
    setState(() => _sending = true);
    try {
      if (reconnect) {
        final same =
            await HumanMentorRepository().reconnect(widget.requestId, text);
        _ended = false;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 88),
              content: Text(
                  same ? s.mentorReconnectedSame : s.mentorReconnectedOther)));
        }
      } else {
        await HumanMentorRepository().sendFollowUp(widget.requestId, text);
      }
      if (_input.text.trim() == text) {
        _input.clear();
      }
      await _load();
    } on MentorApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _rate(int stars) async {
    final s = AppStrings.of(context);
    try {
      await HumanMentorRepository().rate(widget.requestId, stars);
      if (!mounted) return;
      setState(() => _ended = true);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 88),
          content: Text(s.mentorThanks)));
      await _load();
    } on MentorApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  String _time(DateTime d) =>
      '${d.day}/${d.month} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final s = AppStrings.of(context);
    final t = _thread;
    final req = t?.request;
    final closed = _ended ?? req?.status == MentorRequestStatus.closed;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(req?.subject ?? s.mentorMyQuestions, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (req != null)
            Padding(padding: const EdgeInsets.only(right: 12), child: Center(child: MentorStatusChip(req.status))),
        ],
      ),
      body: PageWidth(child: Column(children: [
        if (req?.mentor != null) _MentorHeader(req!.mentor!),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            color: colors.primary,
            child: t == null
                ? ListView(children: [
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: _error != null
                          ? Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: colors.textSecondary))
                          : Center(child: CircularProgressIndicator(color: colors.primary)),
                    ),
                  ])
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: t.messages.length + 1,
                    itemBuilder: (_, i) {
                      if (i == t.messages.length) {
                        final hasMentorReply =
                            t.messages.any((m) => m.fromMentor);
                        if (req!.canRate && hasMentorReply && _ended != true) {
                          return _RatingRow(onRate: _rate);
                        }
                        return const SizedBox.shrink();
                      }
                      final m = t.messages[i];
                      final mine = !m.fromMentor;
                      final bubble = Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.all(12),
                        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
                        decoration: BoxDecoration(
                          color: mine ? colors.primary.withValues(alpha: 0.14) : colors.surface,
                          border: mine ? null : Border.all(color: colors.deepPlum.withValues(alpha: 0.25)),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${mine ? s.mentorYou : m.authorName} · ${_time(m.createdAt)}',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: mine ? colors.textSecondary : colors.deepPlum)),
                          const SizedBox(height: 4),
                          _MessageText(m.body),
                        ]),
                      );
                      return Row(
                        mainAxisAlignment: mine
                            ? MainAxisAlignment.end
                            : MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (!mine) ...[
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: PersonAvatar(
                                  url: m.mentor?.photoUrl,
                                  name: m.authorName,
                                  size: 32),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Flexible(child: bubble),
                        ],
                      );
                    },
                  ),
          ),
        ),
        if (_error != null && t != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(_error!, style: TextStyle(color: colors.dangerRed, fontSize: 13)),
          ),
        if (t != null && closed)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(s.mentorEnded,
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.textSecondary, fontSize: 13.5)),
          ),
        if (t != null)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: 2000,
                    decoration: InputDecoration(
                        hintText: closed
                            ? s.mentorReconnectHint
                            : s.mentorFollowUpHint,
                        counterText: ''),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: closed ? s.mentorReconnect : s.mentorSend,
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  style: IconButton.styleFrom(backgroundColor: colors.primary),
                  onPressed:
                      _sending ? null : () => _send(reconnect: closed),
                  icon: const Icon(Icons.send_rounded, color: Colors.white),
                ),
              ]),
            ),
          ),
      ])),
    );
  }
}

class _MentorHeader extends StatelessWidget {
  final MentorCard mentor;
  const _MentorHeader(this.mentor);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      color: colors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(children: [
        PersonAvatar(url: mentor.photoUrl, name: mentor.name, size: 44),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(mentor.name,
                style: TextStyle(
                    fontWeight: FontWeight.w700, color: colors.textPrimary)),
            if (mentor.university != null)
              Text(mentor.university!,
                  style: TextStyle(color: colors.textSecondary, fontSize: 13.5)),
          ]),
        ),
      ]),
    );
  }
}

/// Mentors write formulas between dollar signs, like the learner's questions.
class _MessageText extends StatelessWidget {
  final String body;
  const _MessageText(this.body);

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(color: context.colors.textPrimary, height: 1.4);
    return LatexSanitizer.needsRichRender(body)
        // Not the markdown view: a person's "- x" is a minus, not a list.
        ? SelectionArea(
            child: MathTextSpan(
                text: body,
                fontSize: 14,
                color: context.colors.textPrimary,
                height: 1.4))
        : SelectableText(body, style: style);
  }
}

class _RatingRow extends StatelessWidget {
  final ValueChanged<int> onRate;
  const _RatingRow({required this.onRate});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final s = AppStrings.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(children: [
        Text(s.mentorRatePrompt, style: TextStyle(color: colors.textSecondary, fontSize: 13.5)),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                tooltip: '$i',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: () => onRate(i),
                icon: Icon(Icons.star_rounded, color: colors.accentSunshine, size: 32),
              ),
          ],
        ),
      ]),
    );
  }
}
