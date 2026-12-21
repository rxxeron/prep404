import 'package:flutter/material.dart';

import '../../../ai_mentor/presentation/widgets/prep_markdown_math_view.dart';

/// Question, option or explanation text. Formulas are typeset; plain text stays
/// a plain [Text].
class QuestionText extends StatelessWidget {
  final String text;
  final TextStyle style;

  const QuestionText(this.text, {super.key, required this.style});

  static final _markup = RegExp(r'\$|\\\(|\\\[|\*\*');

  @override
  Widget build(BuildContext context) => _markup.hasMatch(text)
      ? PrepMarkdownMathView(data: text, baseStyle: style)
      : Text(text, style: style);
}
