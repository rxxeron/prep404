import 'dart:async';

import 'package:flutter/material.dart';

import '../localization/app_strings.dart';
import '../repositories/translation_repository.dart';
import '../services/remote_config_service.dart';
import '../theme/redesign_tokens.dart';

/// Lets the learner read one question in the other language, and back.
///
/// [builder] gets the text to show, the button for the question's header and a
/// note to put under it (null when there is nothing to say).
class TranslatedQuestion extends StatefulWidget {
  final String stem;
  final List<String> options;

  /// Name or code of the subject. Questions about English or Bangla itself get
  /// no button.
  final String subject;
  final Widget Function(BuildContext context, TranslatedText text,
      Widget? button, Widget? note) builder;

  const TranslatedQuestion({
    super.key,
    required this.stem,
    required this.options,
    this.subject = '',
    required this.builder,
  });

  @override
  State<TranslatedQuestion> createState() => _TranslatedQuestionState();
}

class _TranslatedQuestionState extends State<TranslatedQuestion> {
  TranslationRepository get _repo => TranslationRepository.instance;
  bool _loading = false;
  bool _slow = false;
  TranslationProblem? _problem;
  Timer? _slowTimer;

  @override
  void dispose() {
    _slowTimer?.cancel();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_repo.shown(widget.stem, widget.options) != null) {
      setState(() => _repo.hide(widget.stem, widget.options));
      return;
    }
    setState(() {
      _loading = true;
      _slow = false;
      _problem = null;
    });
    _slowTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) setState(() => _slow = true);
    });
    final problem = await _repo.show(widget.stem, widget.options);
    _slowTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _loading = false;
      _problem = problem;
    });
  }

  @override
  Widget build(BuildContext context) {
    final original = (stem: widget.stem, options: widget.options);
    // The same model as the tutor, so the same switch in admin.
    if (TranslationRepository.isLanguageSubject(widget.subject) ||
        !RemoteConfigService().isFeatureEnabled('aiBhaiya')) {
      return widget.builder(context, original, null, null);
    }
    final c = RedesignColors.of(context);
    final shown = _repo.shown(widget.stem, widget.options);
    final toEnglish = TranslationRepository.isBangla(widget.stem);
    final label = shown != null
        ? context.tr('Original', 'মূল প্রশ্ন')
        : toEnglish
            ? 'English'
            : 'বাংলা';
    final button = TextButton.icon(
      onPressed: _loading ? null : _toggle,
      icon: _loading
          ? SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: c.actionPrimary),
            )
          : const Icon(Icons.translate_rounded, size: 18),
      label: Semantics(
        label: shown != null
            ? context.tr('Show the original', 'মূল প্রশ্ন দেখাও')
            : context.tr(toEnglish ? 'Read in English' : 'Read in Bangla',
                toEnglish ? 'ইংরেজিতে পড়ো' : 'বাংলায় পড়ো'),
        excludeSemantics: true,
        child: Text(label),
      ),
    );
    final String? says = _loading
        ? (_slow
            ? context.tr('Translating. The first one can take about a minute.',
                'অনুবাদ হচ্ছে। প্রথমবার প্রায় এক মিনিট লাগতে পারে।')
            : null)
        : shown != null
            ? context.tr(
                'Translated by AI. If something is unclear, the original counts.',
                'এআই দিয়ে অনুবাদ করা। কিছু অস্পষ্ট হলে মূল প্রশ্নটিই ঠিক।')
            : switch (_problem) {
                null => null,
                TranslationProblem.examRunning => context.tr(
                    'You can translate again after your ranked exam.',
                    'র‍্যাঙ্কড পরীক্ষা শেষ হলে আবার অনুবাদ করতে পারবে।'),
                TranslationProblem.limitReached => context.tr(
                    'That was today’s last translation. More tomorrow.',
                    'আজকের অনুবাদ শেষ। কাল আবার পাবে।'),
                TranslationProblem.notGoodEnough => context.tr(
                    'This question can’t be translated well enough, so here is the original.',
                    'এই প্রশ্নের ভালো অনুবাদ হয়নি, তাই মূল প্রশ্নটিই থাকছে।'),
                TranslationProblem.unavailable => context.tr(
                    'Couldn’t translate right now. Try again in a minute.',
                    'এখন অনুবাদ করা গেল না। একটু পরে আবার চেষ্টা করো।'),
              };
    final note = says == null
        ? null
        : Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.only(bottom: RedesignSpacing.s8),
              child: Text(says,
                  style: RedesignTypography.bodyCaption(c.textMuted)),
            ),
          );
    return widget.builder(context, shown ?? original, button, note);
  }
}
