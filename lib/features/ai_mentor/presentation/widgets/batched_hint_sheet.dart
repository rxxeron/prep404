import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/v2_redesign_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../redesign/presentation/widgets/question_text.dart';
import '../screens/ai_mentor_chat_screen.dart';

/// Compute-efficient progressive Socratic hint sheet ("Ask Bhaiya").
///
/// Strategy to minimize AI GPU compute cost:
/// 1. Uses pre-stored DB [preloadedHints] when available (0 AI calls).
/// 2. Checks an in-memory session cache keyed by [cacheKey] (0 AI calls on repeat opens).
/// 3. Otherwise makes ONE single batched AI call requesting 3 progressive hints
///    at once (`HINT 1:`, `HINT 2:`, `HINT 3:`) without spoiling the final answer,
///    caches all 3, and reveals them one by one as the learner taps "Next hint".
class BatchedHintSheet extends StatefulWidget {
  final String cacheKey;
  final String questionStem;
  final List<String> options;
  final List<String> preloadedHints;
  final String? topic;
  final V2RedesignRepository? repository;

  const BatchedHintSheet({
    super.key,
    required this.cacheKey,
    required this.questionStem,
    this.options = const [],
    this.preloadedHints = const [],
    this.topic,
    this.repository,
  });

  /// A learner in the middle of a question should not wait longer than this.
  static const waitLimit = Duration(seconds: 20);

  /// Session-scoped cache so reopening hints for the same question costs 0 AI calls.
  static final Map<String, List<String>> _hintCache = {};

  @visibleForTesting
  static void clearCache() => _hintCache.clear();

  /// Parses a batched AI response containing `HINT 1:`, `HINT 2:`, `HINT 3:`
  /// (or numbered lines `1.`, `2.`, `3.`) into 1–3 clean progressive hints.
  static List<String> parseBatchedHints(String raw) {
    final cleaned = raw.trim();
    if (cleaned.isEmpty) return const [];

    final hintRegex = RegExp(
      r'(?:^|\n)\s*(?:\*{0,2})?(?:HINT\s*[1-3]|হিন্ট\s*[১-৩1-3]|[1-3][\.\)])\s*(?:\*{0,2})?[:\-]?\s*',
      caseSensitive: false,
    );
    final matches = hintRegex.allMatches(cleaned).toList();
    if (matches.length >= 2) {
      final results = <String>[];
      for (var i = 0; i < matches.length && results.length < 3; i++) {
        final start = matches[i].end;
        final end =
            i + 1 < matches.length ? matches[i + 1].start : cleaned.length;
        final part = cleaned.substring(start, end).trim();
        if (part.isNotEmpty) results.add(part);
      }
      if (results.isNotEmpty) return results;
    }

    // Fallback: split by double newlines or return as single hint.
    final paragraphs = cleaned
        .split(RegExp(r'\n\s*\n'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .take(3)
        .toList();
    return paragraphs.isEmpty ? [cleaned] : paragraphs;
  }

  static Future<void> show(
    BuildContext context, {
    required String cacheKey,
    required String questionStem,
    List<String> options = const [],
    List<String> preloadedHints = const [],
    String? topic,
    V2RedesignRepository? repository,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BatchedHintSheet(
        cacheKey: cacheKey,
        questionStem: questionStem,
        options: options,
        preloadedHints: preloadedHints,
        topic: topic,
        repository: repository,
      ),
    );
  }

  @override
  State<BatchedHintSheet> createState() => _BatchedHintSheetState();
}

class _BatchedHintSheetState extends State<BatchedHintSheet> {
  late final V2RedesignRepository _repo =
      widget.repository ?? V2RedesignRepository();

  List<String> _hints = const [];
  int _revealed = 1;
  bool _loading = false;
  bool _fromDatabase = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadHints();
  }

  Future<void> _loadHints() async {
    final dbHints = widget.preloadedHints
        .map((h) => h.trim())
        .where((h) => h.isNotEmpty)
        .toList();
    if (dbHints.isNotEmpty) {
      setState(() {
        _hints = dbHints;
        _revealed = 1;
        _fromDatabase = true;
      });
      return;
    }

    final cached = BatchedHintSheet._hintCache[widget.cacheKey];
    if (cached != null && cached.isNotEmpty) {
      setState(() {
        _hints = cached;
        _revealed = 1;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final optLines = widget.options.isEmpty
          ? ''
          : '\nOptions:\n${widget.options.asMap().entries.map((e) => '${String.fromCharCode(65 + e.key)}) ${e.value}').join('\n')}';
      final prompt =
          'Give exactly 3 short, progressive Socratic hints for this HSC/admission question '
          'in the same language as the question (Bangla or English). '
          'Do NOT reveal the final correct option letter or final numerical answer.\n'
          'Format strictly as:\n'
          'HINT 1: (gentle concept nudge)\n'
          'HINT 2: (key formula or principle to apply)\n'
          'HINT 3: (first concrete setup step without the final answer)\n\n'
          'Question:\n${widget.questionStem}$optLines';

      final reply = await _repo
          .askBhaiya(prompt, topic: widget.topic)
          .timeout(BatchedHintSheet.waitLimit);
      final parsed = BatchedHintSheet.parseBatchedHints(reply);
      if (!mounted) return;
      if (parsed.isEmpty) {
        setState(() {
          _loading = false;
          _error = context.tr(
            'Bhaiya couldn’t prepare hints right now. Try again.',
            'ভাইয়া এখন হিন্ট তৈরি করতে পারেনি। আবার চেষ্টা করো।',
          );
        });
        return;
      }
      BatchedHintSheet._hintCache[widget.cacheKey] = parsed;
      setState(() {
        _hints = parsed;
        _revealed = 1;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = context.tr(
          'No hint right now. Try again, or check your answer to read the explanation.',
          'এখন হিন্ট পাওয়া গেল না। আবার চেষ্টা করো, অথবা উত্তর দিয়ে ব্যাখ্যা পড়ো।',
        );
      });
    }
  }

  void _openFullChat() {
    Navigator.of(context).pop();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AiMentorChatScreen(
          contextType: 'question',
          initialPrompt: context.tr(
            'Give me a Socratic hint for this question without spoiling the answer:\n\n${widget.questionStem}',
            'উত্তর না বলে এই প্রশ্নটির জন্য একটি ধাপে ধাপে হিন্ট দাও:\n\n${widget.questionStem}',
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final total = _hints.length;
    final hasMore = _revealed < total;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.72,
      ),
      decoration: BoxDecoration(
        color: c.surfaceCard,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(RedesignRadii.lg),
        ),
        boxShadow: RedesignShadows.raised,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.borderDefault,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: c.surfacePlumSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.psychology_alt_rounded,
                      color: c.textBrand,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('Ask Bhaiya · Hints', 'ভাইয়ার হিন্ট'),
                          style: RedesignTypography.displayH3(c.textPrimary),
                        ),
                        Text(
                          _fromDatabase
                              ? context.tr(
                                  'Verified progressive hints',
                                  'যাচাইকৃত ধাপে ধাপে হিন্ট',
                                )
                              : context.tr(
                                  '3 progressive hints generated in 1 batch',
                                  'একবারে ৩টি ধাপে ধাপে হিন্ট তৈরি',
                                ),
                          style: RedesignTypography.bodyCaption(c.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: c.textSecondary),
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: context.tr('Close', 'বন্ধ করো'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (_loading)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Column(
                    children: [
                      CircularProgressIndicator(color: c.actionPrimary),
                      const SizedBox(height: 12),
                      Text(
                        context.tr(
                          'Bhaiya is preparing 3 progressive hints…',
                          'ভাইয়া ৩টি ধাপে ধাপে হিন্ট তৈরি করছে…',
                        ),
                        style: RedesignTypography.bodyCaption(c.textSecondary),
                      ),
                    ],
                  ),
                )
              else if (_error != null)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: c.warningContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _error!,
                        style: RedesignTypography.bodyRegular(c.warningText),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _loadHints,
                        child: Text(
                          context.tr('Try again', 'আবার চেষ্টা করো'),
                          style: RedesignTypography.labelButton(c.textBrand),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < _revealed && i < total; i++)
                          Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: c.surfacePrimarySoft,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: c.actionPrimary.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.tr(
                                    'HINT ${i + 1} OF $total',
                                    'হিন্ট ${i + 1} / $total',
                                  ),
                                  style: RedesignTypography.labelOverline(
                                    c.textLink,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                QuestionText(
                                  _hints[i],
                                  style: RedesignTypography.banglaBody(
                                    c.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _openFullChat,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: c.textBrand,
                      side: BorderSide(color: c.borderDefault),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                    label: Text(
                      context.tr('Full Chat', 'চ্যাট'),
                      style: RedesignTypography.bodyCaption(c.textBrand)
                          .copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: hasMore
                          ? () => setState(() => _revealed++)
                          : () => Navigator.of(context).pop(),
                      style: FilledButton.styleFrom(
                        backgroundColor: c.actionPrimary,
                        foregroundColor: c.textOnPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        hasMore
                            ? context.tr(
                                'Next hint (${_revealed + 1}/$total)',
                                'পরের হিন্ট (${_revealed + 1}/$total)',
                              )
                            : context.tr('Got it', 'বুঝেছি'),
                        style: RedesignTypography.labelButton(c.textOnPrimary),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
