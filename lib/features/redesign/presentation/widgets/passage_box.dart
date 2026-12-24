import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/redesign_tokens.dart';
import 'question_text.dart';

/// The text a reading or fill-in-the-blank question is about, above the
/// question. It can be folded away once it is read.
class PassageBox extends StatefulWidget {
  final String text;

  const PassageBox(this.text, {super.key});

  @override
  State<PassageBox> createState() => _PassageBoxState();
}

class _PassageBoxState extends State<PassageBox> {
  bool _open = true;

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: RedesignSpacing.s20),
      child: Material(
        color: c.surfacePlumSoft,
        borderRadius: BorderRadius.circular(RedesignRadii.lg),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: () => setState(() => _open = !_open),
              child: Semantics(
                button: true,
                expanded: _open,
                child: Padding(
                  padding: const EdgeInsets.all(RedesignSpacing.s16),
                  child: Row(children: [
                    Icon(Icons.menu_book_rounded, color: c.textBrand),
                    const SizedBox(width: RedesignSpacing.s12),
                    Expanded(
                      child: Text(
                          context.tr('Read this first', 'আগে এটা পড়ো'),
                          style: RedesignTypography.labelButton(c.textBrand)),
                    ),
                    Icon(
                        _open
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        color: c.textBrand),
                  ]),
                ),
              ),
            ),
            if (_open)
              Padding(
                padding: const EdgeInsets.fromLTRB(RedesignSpacing.s16, 0,
                    RedesignSpacing.s16, RedesignSpacing.s16),
                child: QuestionText(widget.text,
                    style: RedesignTypography.bodyRegular(c.textPrimary)),
              ),
          ],
        ),
      ),
    );
  }
}
