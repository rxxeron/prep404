import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../localization/app_strings.dart';
import '../repositories/translation_repository.dart';
import '../services/remote_config_service.dart';
import '../theme/redesign_tokens.dart';
import '../utils/question_language.dart';

/// Lets the learner read one question in the other language, and back.
///
/// [builder] gets the text to show, the button for the question's header and a
/// note to put under it (null when there is nothing to say).
class TranslatedQuestion extends StatefulWidget {
  final String stem;
  final List<String> options;

  /// Name or code of the subject. Questions about English or Bangla itself get
  /// no button, and neither do those that are in both languages already.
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
  final TranslationRepository _repo = TranslationRepository.instance;
  bool _slow = false;
  Timer? _slowTimer;

  /// The language it can be read in as well, or null.
  late String? _to;

  bool get _working => _repo.isWorking(widget.stem, widget.options);

  @override
  void initState() {
    super.initState();
    _to = QuestionLanguage.other(widget.stem, widget.options);
    _repo.addListener(_changed);
    _watch();
  }

  @override
  void didUpdateWidget(TranslatedQuestion old) {
    super.didUpdateWidget(old);
    if (old.stem != widget.stem || !listEquals(old.options, widget.options)) {
      _to = QuestionLanguage.other(widget.stem, widget.options);
      _watch();
    }
  }

  @override
  void dispose() {
    _repo.removeListener(_changed);
    _slowTimer?.cancel();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(_watch);
  }

  /// A kept translation is there at once; only a new one needs a word about it.
  void _watch() {
    if (!_working) {
      _slowTimer?.cancel();
      _slowTimer = null;
      _slow = false;
    } else {
      _slowTimer ??= Timer(const Duration(seconds: 3), () {
        if (mounted) setState(() => _slow = true);
      });
    }
  }

  void _toggle() {
    if (_repo.shown(widget.stem, widget.options) != null) {
      _repo.hide(widget.stem, widget.options);
    } else {
      unawaited(_repo.show(widget.stem, widget.options, to: _to!));
    }
  }

  @override
  Widget build(BuildContext context) {
    final original = (stem: widget.stem, options: widget.options);
    // The same model as the tutor, so the same switch in admin.
    if (_to == null ||
        TranslationRepository.isLanguageSubject(widget.subject) ||
        !RemoteConfigService().isFeatureEnabled('aiBhaiya')) {
      return widget.builder(context, original, null, null);
    }
    final c = RedesignColors.of(context);
    final shown = _repo.shown(widget.stem, widget.options);
    final toEnglish = _to == 'en';
    final working = _working;
    // Shown in English, written in Bangla: then the Bangla is the original.
    final written = _repo.isWritten(widget.stem, widget.options);
    final label = shown != null
        ? (written ? 'English' : context.tr('Original', 'মূল প্রশ্ন'))
        : toEnglish
            ? 'English'
            : 'বাংলা';
    final button = TextButton.icon(
      onPressed: working ? null : _toggle,
      icon: working
          ? SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: c.actionPrimary),
            )
          : const Icon(Icons.translate_rounded, size: 18),
      label: Semantics(
        label: shown != null
            ? (written
                ? context.tr('Read in English', 'ইংরেজিতে পড়ো')
                : context.tr('Show the original', 'মূল প্রশ্ন দেখাও'))
            : context.tr(toEnglish ? 'Read in English' : 'Read in Bangla',
                toEnglish ? 'ইংরেজিতে পড়ো' : 'বাংলায় পড়ো'),
        excludeSemantics: true,
        child: Text(label),
      ),
    );
    final String? says = working
        ? (_slow
            ? context.tr(
                'Nobody asked for this one before, so it can take a minute or two. Go on meanwhile; it will appear here.',
                'এই প্রশ্নের অনুবাদ আগে কেউ চায়নি, তাই এক-দুই মিনিট লাগতে পারে। তুমি এগিয়ে যাও, হলে এখানেই দেখাবে।')
            : null)
        : shown != null && written
            ? context.tr('This is the question as it was written.',
                'প্রশ্নটি মূলে এভাবেই লেখা ছিল।')
            : shown != null
                ? context.tr(
                    'Translated by AI. If something is unclear, the original counts.',
                    'এআই দিয়ে অনুবাদ করা। কিছু অস্পষ্ট হলে মূল প্রশ্নটিই ঠিক।')
                : switch (_repo.problem(widget.stem, widget.options)) {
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
