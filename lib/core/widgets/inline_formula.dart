import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';

import '../utils/latex_sanitizer.dart';

/// A formula in a line of text. When it is wider than the line it scrolls
/// sideways, and what can't be drawn is written as readable text.
class InlineFormula extends StatelessWidget {
  /// The letters of the formula font are smaller than those of the text at the
  /// same size. KaTeX makes up for it on web pages in the same way.
  static const double scale = 1.15;

  final String tex;
  final TextStyle style;

  /// Nothing else is on the line, as in most options: fractions, integrals and
  /// limits get their full height.
  final bool alone;

  const InlineFormula(this.tex,
      {super.key, required this.style, this.alone = false});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Math.tex(
          LatexSanitizer.sanitizeTexExpression(tex),
          mathStyle: alone ? MathStyle.display : MathStyle.text,
          // In bold the letters would lose the slant that says "variable".
          textStyle: TextStyle(
              color: style.color, fontSize: (style.fontSize ?? 14) * scale),
          onErrorFallback: (_) =>
              Text(LatexSanitizer.readableMathFallback(tex), style: style),
        ),
      );
}
