import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/human_mentor_repository.dart';
import '../../../../core/theme/app_theme.dart';

/// Opens the "Ask a mentor" sheet. Returns the new request id when sent.
Future<String?> showAskMentorSheet(
  BuildContext context, {
  String? initialSubject,
  String? questionId,
  int hintsSeen = 0,
  HumanMentorRepository? repository,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.colors.surface,
    builder: (_) => AskMentorSheet(
      initialSubject: initialSubject,
      questionId: questionId,
      hintsSeen: hintsSeen,
      repository: repository,
    ),
  );
}

/// Validation shared by the sheet and its tests. Returns null when valid.
String? validateMentorSubject(String? v, AppStrings s) {
  final t = (v ?? '').trim();
  if (t.length < 3) return s.mentorSubjectTooShort;
  if (mentorContactPattern.hasMatch(t)) return s.mentorHasContact;
  return null;
}

String? validateMentorMessage(String? v, AppStrings s) {
  final t = (v ?? '').trim();
  if (t.length < 10) return s.mentorMessageTooShort;
  if (mentorContactPattern.hasMatch(t)) return s.mentorHasContact;
  return null;
}

class AskMentorSheet extends StatefulWidget {
  final String? initialSubject;
  final String? questionId;
  final int hintsSeen;
  final HumanMentorRepository? repository;

  const AskMentorSheet({
    super.key,
    this.initialSubject,
    this.questionId,
    this.hintsSeen = 0,
    this.repository,
  });

  @override
  State<AskMentorSheet> createState() => _AskMentorSheetState();
}

class _AskMentorSheetState extends State<AskMentorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _subject =
      TextEditingController(text: widget.initialSubject ?? '');
  final _message = TextEditingController();
  final _tried = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    _tried.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final s = AppStrings.of(context);
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final id = await (widget.repository ?? HumanMentorRepository()).createRequest(
        subject: _subject.text,
        message: _message.text,
        myAttempt: _tried.text,
        questionId: widget.questionId,
        hintsSeen: widget.hintsSeen,
        language: s.isBangla ? 'bn' : 'en',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.mentorSent)));
      Navigator.of(context).pop(id);
    } on MentorApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final s = AppStrings.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(children: [
                Icon(Icons.support_agent_rounded, color: colors.primary),
                const SizedBox(width: 8),
                Text(s.mentorAsk,
                    style: TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700, color: colors.textPrimary)),
              ]),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('mentor_subject'),
                controller: _subject,
                maxLength: 80,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: s.mentorSubject, hintText: s.mentorSubjectHint),
                validator: (v) => validateMentorSubject(v, s),
              ),
              const SizedBox(height: 8),
              TextFormField(
                key: const Key('mentor_message'),
                controller: _message,
                minLines: 3,
                maxLines: 6,
                maxLength: 2000,
                decoration: InputDecoration(labelText: s.mentorMessage, hintText: s.mentorMessageHint),
                validator: (v) => validateMentorMessage(v, s),
              ),
              const SizedBox(height: 8),
              TextFormField(
                key: const Key('mentor_tried'),
                controller: _tried,
                minLines: 2,
                maxLines: 4,
                maxLength: 1000,
                decoration: InputDecoration(labelText: s.mentorTried),
                validator: (v) => mentorContactPattern.hasMatch(v ?? '') ? s.mentorHasContact : null,
              ),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.lock_outline_rounded, size: 16, color: colors.textSecondary),
                const SizedBox(width: 6),
                Expanded(
                    child: Text(s.mentorNoContact,
                        style: TextStyle(fontSize: 13, color: colors.textSecondary))),
              ]),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: TextStyle(color: colors.dangerRed, fontSize: 13.5)),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('mentor_send'),
                onPressed: _sending ? null : _send,
                style: FilledButton.styleFrom(
                  backgroundColor: colors.primary,
                  minimumSize: const Size.fromHeight(52),
                ),
                icon: _sending
                    ? const SizedBox(
                        width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.send_rounded),
                label: Text(s.mentorSend),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
