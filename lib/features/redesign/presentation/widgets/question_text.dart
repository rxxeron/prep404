import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';

import '../../../../core/utils/latex_sanitizer.dart';
import '../../../../core/widgets/inline_formula.dart';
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
    final cleaned = LatexSanitizer.normalizeGlyphs(text);
    if (LatexSanitizer.needsRichRender(cleaned)) {
      return PrepMarkdownMathView(data: cleaned, baseStyle: style);
    }
    final parts = LatexSanitizer.plainPowers(cleaned);
    if (!parts.any((p) => p.isTex)) return Text(cleaned, style: style);
    return Text.rich(
      TextSpan(children: [
        for (final p in parts)
          p.isTex
              ? WidgetSpan(
                  alignment: PlaceholderAlignment.baseline,
                  baseline: TextBaseline.alphabetic,
                  child: Math.tex(p.text,
                      mathStyle: MathStyle.text,
                      textStyle: TextStyle(
                          color: style.color,
                          fontSize:
                              (style.fontSize ?? 14) * InlineFormula.scale)),
                )
              : TextSpan(text: p.text),
      ]),
      style: style,
      // Read aloud as it was written.
      semanticsLabel: cleaned,
    );
  }
}
