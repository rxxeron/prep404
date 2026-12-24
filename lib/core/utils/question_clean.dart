/// About 2% of the bank was printed with the answer beside the question, and
/// the scanner took it along: "7 [Ans: b]", "উত্তর: গ", or the start of the
/// explanation behind the last option. A learner must not see that before
/// answering, so it is taken out of every question that enters the app.
class QuestionClean {
  QuestionClean._();

  static const _word = r'\**(?:(?:সঠিক|correct)\s+)?(?:Ans(?:wers?)?|উত্তর)';
  static const _letter = r'\(?(?:[a-eA-E]|[ক-ঙ])(?![A-Za-z\u0980-\u09FF])\)?';
  static const _sign = r'\s*[:.ঃ=]+\**';

  static const _heading =
      r'(?:correct|options?|answers?|explanation|step|comprehensive|gramma(?:r|tical)|solution|solve|page|derivation|rules?|analytical|tags|ব্যাখ্যা|সমাধান|উত্তর)(?![A-Za-z])';

  static RegExp _re(String s) => RegExp(s, caseSensitive: false, dotAll: true);

  /// What each of them is replaced with: '' or the bracket it takes along.
  static final List<(RegExp, String)> _marks = [
    // "[Ans]: c)"
    (_re('\\[\\s*$_word\\s*\\]$_sign\\s*(?:$_letter)?'), ''),
    // "[Ctg.B'22] | Ans: b]"
    (_re('\\]\\s*\\|+\\s*$_word$_sign[^\\[\\]|]{0,14}\\]'), ']'),
    // "[JU'22 | Ans: b]"
    (_re('\\s*\\|+\\s*$_word$_sign[^\\[\\]|]{0,14}\\]'), ']'),
    // "[Ans: b]", "[Ans b]", "(উত্তর: খ)", but not "[Answer in SI units]"
    (_re('\\[\\s*$_word(?:$_sign[^\\[\\]]{0,30}|\\s+$_letter\\s*)\\]'), ''),
    (_re('\\(\\s*$_word$_sign[^()]{0,14}\\)'), ''),
    // "… is- Ans c][11-12]"
    (_re('[\\s,;।\\[(]+$_word\\s*[:.ঃ=]*\\**\\s*$_letter\\s*\\]'), ''),
    // "… | উত্তরঃ (d) গোলাকার।", "… নির্ণয় কর। উত্তর: 5"
    (_re('(?:\\s*\\|+|(?<=[।?]))\\s*$_word\\s*[:ঃ].*\$'), ''),
    // "## Solve …"
    (
      _re('\\s*#{2,}\\s*(?:correct\\s+)?(?:$_word|solve|solution|explanation)(?![A-Za-z]).*\$'),
      ''
    ),
    // "3x+2y=5 Ans: A"
    (
      _re('[\\s,;।\\[(]+$_word(?:\\s*[:ঃ=)\\]]+\\**\\s*(?:$_letter)?|\\s*\\.?\\s*$_letter)[\\s\\].)।*]*\$'),
      ''
    ),
  ];

  /// Behind an option nothing else belongs to it.
  static final List<(RegExp, String)> _behind = [
    (_re('[\\s,;।.|*]+#{3,}[\\s*]*$_heading.*\$'), ''),
    (
      _re('[\\s,;।.|#*]+(?:ব্যাখ্যা|সমাধান|explanation|solution|solve)\\s*[:ঃ].*\$'),
      ''
    ),
    (_re('[\\s,;।\\[(]+$_word$_sign\\s*$_letter.*\$'), ''),
    (_re(r'\s+-{3,}\s*$'), ''),
  ];

  static String _without(String text, List<(RegExp, String)> what) {
    var out = text;
    for (final (mark, instead) in what) {
      out = out.replaceAll(mark, instead);
    }
    out = out.trimRight();
    // Nothing left: then it was the text itself.
    return out.trim().isEmpty ? text : out;
  }

  static final RegExp _suspect =
      _re('ans|উত্তর|ব্যাখ্যা|সমাধান|explan|sol|###');

  static String stem(String text) =>
      _suspect.hasMatch(text) ? _without(text, _marks) : text;

  static String option(String text) => _suspect.hasMatch(text)
      ? _without(_without(text, _behind), _marks)
      : text;
}
