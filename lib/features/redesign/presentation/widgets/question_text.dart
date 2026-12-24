import 'package:flutter/material.dart';

import '../../../../core/utils/latex_sanitizer.dart';
import '../../../ai_mentor/presentation/widgets/prep_markdown_math_view.dart';

/// Question, option or explanation text. Formulas are typeset; plain text stays
/// a plain [Text].
class QuestionText extends StatelessWidget {
  final String text;
  final TextStyle style;

  const QuestionText(this.text, {super.key, required this.style});

  static String normalizeGlyphs(String raw) =>
      LatexSanitizer.normalizeGlyphs(raw);

  @override
  Widget build(BuildContext context) {
    final cleaned =
        LatexSanitizer.typesetPlainPowers(LatexSanitizer.normalizeGlyphs(text));
    return LatexSanitizer.needsRichRender(cleaned)
        ? PrepMarkdownMathView(data: cleaned, baseStyle: style)
        : Text(cleaned, style: style);
  }
}
