import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/v2_redesign_repository.dart';
import '../../../../core/theme/redesign_tokens.dart';
import '../../../../core/widgets/redesign_components.dart';
import '../../learner_refresh.dart';

/// Daily goal, starting from the saved one. Saving keeps the reminder time:
/// PUT /me/goal replaces both.
class GoalPickerSheet extends StatefulWidget {
  final TodayGoal goal;
  final V2RedesignRepository? repository;

  const GoalPickerSheet({super.key, required this.goal, this.repository});

  @override
  State<GoalPickerSheet> createState() => _GoalPickerSheetState();
}

class _GoalPickerSheetState extends State<GoalPickerSheet> {
  late final _repo = widget.repository ?? V2RedesignRepository();
  late int _minutes = widget.goal.dailyMinutes;
  bool _saving = false;
  bool _failed = false;

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _failed = false;
    });
    final ok = await _repo.updateGoal(
      dailyMinutes: _minutes,
      reminderAt: widget.goal.reminderAt,
    );
    if (ok) LearnerRefresh.bump();
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _saving = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final notes = {
      10: context.tr('A quick daily habit', 'প্রতিদিনের ছোট অভ্যাস'),
      20: context.tr('Recommended', 'আমাদের পরামর্শ'),
      30: context.tr('Steady daily practice', 'নিয়মিত অনুশীলন'),
      45: context.tr('For the last weeks before an exam',
          'পরীক্ষার আগের শেষ কয়েক সপ্তাহের জন্য'),
    };
    // A goal set elsewhere (5–180 min) stays selectable.
    final options = {...notes.keys, widget.goal.dailyMinutes}.toList()..sort();

    return Container(
      padding: const EdgeInsets.all(RedesignSpacing.s20),
      decoration: BoxDecoration(
        color: c.surfaceCard,
        borderRadius: const BorderRadius.vertical(
            top: Radius.circular(RedesignRadii.lg)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.tr('How much time can you give each day?',
                    'প্রতিদিন কতটা সময় দিতে পারবে?'),
                style: RedesignTypography.displayH2(c.textPrimary),
              ),
              const SizedBox(height: RedesignSpacing.s4),
              Text(
                context.tr('You can change this any time.',
                    'যেকোনো সময় এটি বদলাতে পারবে।'),
                style: RedesignTypography.bodyRegular(c.textSecondary),
              ),
              const SizedBox(height: RedesignSpacing.s16),
              for (final m in options)
                Padding(
                  padding: const EdgeInsets.only(bottom: RedesignSpacing.s8),
                  child: Semantics(
                    selected: m == _minutes,
                    button: true,
                    child: InkWell(
                      onTap: _saving ? null : () => setState(() => _minutes = m),
                      borderRadius: BorderRadius.circular(RedesignRadii.md),
                      child: Container(
                        padding: const EdgeInsets.all(RedesignSpacing.s16),
                        decoration: BoxDecoration(
                          color:
                              m == _minutes ? c.surfacePlumSoft : c.surfaceCard,
                          borderRadius: BorderRadius.circular(RedesignRadii.md),
                          border: Border.all(
                            color:
                                m == _minutes ? c.borderFocus : c.borderDefault,
                            width: m == _minutes ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Text(context.tr('$m min', '$m মিনিট'),
                                style:
                                    RedesignTypography.labelButton(c.textPrimary)),
                            const SizedBox(width: RedesignSpacing.s12),
                            Expanded(
                              child: Text(
                                notes[m] ?? '',
                                textAlign: TextAlign.end,
                                style: RedesignTypography.bodyRegular(
                                    c.textSecondary),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: RedesignSpacing.s8),
              if (_failed) ...[
                RedesignBanner(
                  message: context.tr(
                      'Could not save your daily goal. Try again.',
                      'লক্ষ্যটি সেভ করা গেল না। আবার চেষ্টা করো।'),
                  tone: RedesignBannerTone.warning,
                ),
                const SizedBox(height: RedesignSpacing.s12),
              ],
              RedesignButton(
                label: context.tr('Save daily goal', 'লক্ষ্য সেভ করো'),
                isLoading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
