import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/v2_redesign_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/prep404_logo.dart';
import '../../../../core/widgets/redesign_components.dart';

class _BhaiyaMessage {
  final bool isUser;
  final String text;

  const _BhaiyaMessage({required this.isUser, required this.text});
}

/// Figma L09 — Ask Bhaiya Socratic AI Tutor screen (redesign tokens + quick prompts).
class AskBhaiyaRedesignScreen extends StatefulWidget {
  final Future<String> Function(String prompt)? onAsk;
  final V2RedesignRepository? repository;
  final String? initialTopic;

  const AskBhaiyaRedesignScreen({
    super.key,
    this.onAsk,
    this.repository,
    this.initialTopic,
  });

  @override
  State<AskBhaiyaRedesignScreen> createState() =>
      _AskBhaiyaRedesignScreenState();
}

class _AskBhaiyaRedesignScreenState extends State<AskBhaiyaRedesignScreen> {
  final _inputController = TextEditingController();
  late final V2RedesignRepository _repo =
      widget.repository ?? V2RedesignRepository();
  final List<_BhaiyaMessage> _messages = [];
  bool _sending = false;

  static const _quickPrompts = [
    'Explain why my option was wrong',
    'Give me a 1-line exam shortcut',
    'Quiz me with a similar BUET question',
  ];

  @override
  void initState() {
    super.initState();
    final topic = widget.initialTopic;
    _messages.add(
      _BhaiyaMessage(
        isUser: false,
        text: topic != null
            ? 'Assalamu Alaikum! Let’s break down $topic step by step. Tell me which step felt confusing.'
            : 'Assalamu Alaikum! I’m Bhaiya — ask any HSC or university admission question and I’ll guide you step by step.',
      ),
    );
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  Future<void> _send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || _sending) return;
    _inputController.clear();
    setState(() {
      _messages.add(_BhaiyaMessage(isUser: true, text: text));
      _sending = true;
    });

    String? answer;
    try {
      answer = await (widget.onAsk?.call(text) ??
          _repo.askBhaiya(text, topic: widget.initialTopic));
    } catch (_) {}

    if (!mounted) return;
    final reply = answer ??
        context.tr('Bhaiya can’t answer right now. Try again in a moment.',
            'ভাইয়া এখন উত্তর দিতে পারছে না। একটু পরে আবার চেষ্টা করো।');
    setState(() {
      _messages.add(_BhaiyaMessage(isUser: false, text: reply));
      _sending = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    return Scaffold(
      backgroundColor: c.bgPage,
      appBar: AppBar(
        backgroundColor: c.bgPage,
        elevation: 0,
        title: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: c.surfaceHero,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.auto_awesome_rounded,
                size: 16,
                color: c.accentSunshine,
              ),
            ),
            const SizedBox(width: RedesignSpacing.s8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ask Bhaiya',
                  style: RedesignTypography.displayH3(c.textPrimary),
                ),
                Text(
                  'Socratic admission tutor',
                  style: RedesignTypography.bodyCaption(c.textMuted),
                ),
              ],
            ),
          ],
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: RedesignSpacing.s16),
            child: Center(child: Prep404Logo(height: 20)),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(RedesignSpacing.s20),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final msg = _messages[index];
                  return Align(
                    alignment: msg.isUser
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: RedesignSpacing.s12),
                      padding: const EdgeInsets.all(RedesignSpacing.s16),
                      constraints: const BoxConstraints(maxWidth: 320),
                      decoration: BoxDecoration(
                        color: msg.isUser ? c.surfaceHero : c.bgSubtle,
                        borderRadius: BorderRadius.circular(RedesignRadii.md),
                        border: msg.isUser
                            ? null
                            : Border.all(color: c.borderDefault),
                      ),
                      child: Text(
                        msg.text,
                        style: RedesignTypography.bodyRegular(
                          msg.isUser ? c.textOnDark : c.textPrimary,
                        ),
                      ),
                    ),
                  ).animate().fadeIn(duration: 200.ms);
                },
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(
                  horizontal: RedesignSpacing.s20,
                ),
                scrollDirection: Axis.horizontal,
                itemCount: _quickPrompts.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(width: RedesignSpacing.s8),
                itemBuilder: (context, index) {
                  final prompt = _quickPrompts[index];
                  return ActionChip(
                    label: Text(prompt),
                    backgroundColor: c.surfacePlumSoft,
                    side: BorderSide(color: c.borderDefault),
                    labelStyle: RedesignTypography.bodyCaption(c.textBrand),
                    onPressed: _sending ? null : () => _send(prompt),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(RedesignSpacing.s16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      style: RedesignTypography.bodyRegular(c.textPrimary),
                      decoration: InputDecoration(
                        hintText: 'Ask a concept, shortcut, or doubt…',
                        filled: true,
                        fillColor: c.bgSubtle,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: RedesignSpacing.s16,
                          vertical: RedesignSpacing.s12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(RedesignRadii.md),
                          borderSide: BorderSide(color: c.borderDefault),
                        ),
                      ),
                      onSubmitted: _send,
                    ),
                  ),
                  const SizedBox(width: RedesignSpacing.s8),
                  RedesignButton(
                    label: 'Ask',
                    loadingLabel: '…',
                    isLoading: _sending,
                    expand: false,
                    onPressed: () => _send(_inputController.text),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
