import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Says why the right answers are not shown yet.
class AnswersLockedNotice extends StatelessWidget {
  final DateTime? opensAt;

  const AnswersLockedNotice({super.key, this.opensAt});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final at = opensAt?.toLocal();
    final when = at == null
        ? 'when this exam closes'
        : 'when this exam closes, at ${TimeOfDay.fromDateTime(at).format(context)}';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lock_clock_outlined, color: colors.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Right answers and explanations open $when. '
              'You will find them in History.',
              style: TextStyle(
                  color: colors.textPrimary, fontSize: 13.5, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
