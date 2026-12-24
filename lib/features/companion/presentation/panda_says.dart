import 'package:flutter/material.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/theme/redesign_tokens.dart';
import '../data/companion.dart';
import '../data/panda_moment.dart';

/// The panda's words above it, in a bubble that points down to where it
/// stands. Nothing when it has nothing to say or is switched off.
class PandaSays extends StatelessWidget {
  final PandaMoment? moment;

  /// From the right edge to the middle of the panda.
  final double pointAt;

  /// On the bare page, where a white bubble would hardly show.
  final bool onPage;

  const PandaSays(this.moment,
      {super.key, this.pointAt = 74, this.onPage = false});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Companion.changes,
        builder: (context, _) {
          final m = moment;
          final words = m == null || !m.isOn ? '' : context.tr(m.en, m.bn);
          if (words.isEmpty) return const SizedBox.shrink();
          final c = RedesignColors.of(context);
          final color = onPage ? c.surfacePrimarySoft : c.surfaceCard;
          return Padding(
            padding: const EdgeInsets.only(bottom: RedesignSpacing.s8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: RedesignSpacing.s16,
                      vertical: RedesignSpacing.s12),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(RedesignRadii.lg),
                  ),
                  child: Text(words,
                      style: RedesignTypography.bodyRegular(c.textPrimary)),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: EdgeInsets.only(right: pointAt - 9),
                    child: CustomPaint(
                        size: const Size(18, 9), painter: _Tail(color)),
                  ),
                ),
              ],
            ),
          );
        },
      );
}

class _Tail extends CustomPainter {
  final Color color;
  const _Tail(this.color);

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
        Path()
          ..lineTo(size.width, 0)
          ..lineTo(size.width / 2, size.height)
          ..close(),
        Paint()..color = color,
      );

  @override
  bool shouldRepaint(_Tail old) => old.color != color;
}
