import 'package:flutter/material.dart';

import '../../../ai_mentor/presentation/widgets/prep_markdown_math_view.dart';

/// Question, option or explanation text. Formulas are typeset; plain text stays
/// a plain [Text].
class QuestionText extends StatelessWidget {
  final String text;
  final TextStyle style;

  const QuestionText(this.text, {super.key, required this.style});

  static final _markup = RegExp(r'\$|\\\(|\\\[|\*\*');

  /// Normalizes legacy Symbol-font Private Use Area glyphs (common in NCTB PDF OCR)
  /// so they never render as missing-glyph tofu boxes.
  static String normalizeGlyphs(String raw) => raw
      .replaceAll('\uF0B0', '°')
      .replaceAll('\uF0B1', '±')
      .replaceAll('\uF0D7', '×')
      .replaceAll('\uF0B8', '÷')
      .replaceAll('\uF02D', '−')
      .replaceAll('\uF03D', '=');

  @override
  Widget build(BuildContext context) {
    final cleaned = normalizeGlyphs(text);
    return _markup.hasMatch(cleaned)
        ? PrepMarkdownMathView(data: cleaned, baseStyle: style)
        : Text(cleaned, style: style);
  }
}
