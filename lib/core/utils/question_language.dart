import 'latex_sanitizer.dart';

/// Which language a question is written in. Bangla questions hold English terms
/// and the other way round, so the words decide, not a single letter.
class QuestionLanguage {
  QuestionLanguage._();

  static final RegExp _formula = RegExp(
      r'\$\$[\s\S]+?\$\$|\$[^$\n]+\$|\\\(.+?\\\)|\\\[[\s\S]+?\\\]|\\[A-Za-z]+');
  static final RegExp _word = RegExp(
      r'[\u0980-\u09FF]{2,}|(?<![A-Za-z0-9])[A-Za-z]{2,}(?![A-Za-z0-9₀-₉])');
  static final RegExp _bangla = RegExp(r'[\u0980-\u09FF]');

  /// NaOH, DNA and "sin x" are the same in both languages.
  static final RegExp _sign = RegExp(
      r'^[A-Za-z]+[A-Z]|^(?:sin|cos|tan|cot|sec|cosec|log|ln|lim|dx|dy)$');

  /// A title or a term: "'The Fall of Hyperion' কার লেখা?" is asked in Bangla.
  static final RegExp _aside = RegExp(
      r'''\([^()]*\)|\[[^\[\]]*\]|"[^"]*"|“[^”]*”|‘[^’]*’|(?<!\w)'[^']{3,}'(?!\w)''');

  /// The words of a text in order: true for Bangla, false for English.
  static List<bool> _words(String text) => [
        for (final w in _word.allMatches(
            LatexSanitizer.preprocessDocument(text).replaceAll(_formula, ' ')))
          if (!_sign.hasMatch(w.group(0)!)) _bangla.hasMatch(w.group(0)!)
      ];

  /// A term in brackets, however long, is no sentence.
  static final RegExp _sentence = RegExp(
      r'\b(?:is|are|was|were|be|do|does|did|can|will|has|have|what|which|how|who|whose|where|when|why|find|calculate|determine|if|then)\b',
      caseSensitive: false);

  /// Whether a text says the same in both languages.
  static bool _isBoth(String text, List<bool> words) {
    final bangla = words.where((b) => b).length;
    final english = words.length - bangla;
    final less = bangla < english ? bangla : english;
    return less >= 4 && less * 3 >= words.length && _sentence.hasMatch(text);
  }

  static bool isBangla(String text) {
    if (!_bangla.hasMatch(text)) return false;
    final all = _words(text);
    if (_isBoth(text, all)) return all.first;
    // What the sentence itself is written in, without its titles and terms.
    final outside = _words(text.replaceAll(_aside, ' '));
    final words = outside.length < 2 ? all : outside;
    return words.where((b) => b).length * 2 >= words.length;
  }

  /// 'en' or 'bn', or null when a translation adds nothing: the question says
  /// everything in both languages already ("The unit of force is … [বলের একক
  /// হলো …]"), or it has hardly any words.
  static String? other(String stem, List<String> options) {
    final words = _words(stem);
    final below = [for (final o in options) ..._words(o)];
    if (_isBoth(stem, words)) {
      // The options may still be in one language only. "Both a & b" is not
      // worth a translation.
      if (below.length < 8 || below.toSet().length > 1) return null;
      return below.first ? 'en' : 'bn';
    }
    final bangla =
        words.isEmpty ? options.any(_bangla.hasMatch) : isBangla(stem);
    if ([...words, ...below].where((b) => b == bangla).length < 2) return null;
    return bangla ? 'en' : 'bn';
  }
}
