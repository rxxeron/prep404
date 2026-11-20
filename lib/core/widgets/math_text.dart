import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';

/// Compact KaTeX renderer for inline or display mathematical expressions.
class MathText extends StatelessWidget {
  final String expression;
  final TextStyle? style;
  final bool display;

  const MathText(
    this.expression, {
    super.key,
    this.style,
    this.display = false,
  });

  @override
  Widget build(BuildContext context) => Math.tex(
        expression,
        textStyle: style ?? DefaultTextStyle.of(context).style,
        mathStyle: display ? MathStyle.display : MathStyle.text,
        onErrorFallback: (error) => Text(expression, style: style),
      );
}
