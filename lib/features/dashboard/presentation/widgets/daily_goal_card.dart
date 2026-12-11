import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/services/daily_goal_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/prep_motion.dart';

const _orange = Color(0xFFFF7A36);
const _plum = Color(0xFF542747);
const _cream = Color(0xFFFFF3E6);

/// Home row: a ring that fills toward today's study goal. Before a goal is
/// set it invites the student to pick one. Tap opens the goal sheet.
class DailyGoalCard extends StatelessWidget {
  final int streakDays;
  final DailyGoalService? service;

  const DailyGoalCard({super.key, this.streakDays = 0, this.service});

  @override
  Widget build(BuildContext context) {
    final goal = service ?? DailyGoalService.instance;
    final colors = context.colors;
    return ListenableBuilder(
      listenable: goal,
      builder: (context, _) {
        final title = !goal.hasGoal
            ? 'Set a daily study goal'
            : goal.goalMet
                ? 'Goal done · ${goal.minutesToday} / ${goal.goalMinutes} min 🎉'
                : 'Daily goal · ${goal.minutesToday} / ${goal.goalMinutes} min';
        final sub = !goal.hasGoal
            ? 'Small and steady beats big and rare. Takes 5 seconds.'
            : goal.goalMet
                ? 'Nice — anything extra today is a bonus.'
                : streakDays > 0
                    ? '${goal.minutesLeft} more min keeps your $streakDays-day streak 🔥'
                    : '${goal.minutesLeft} more min to hit today\'s goal';
        return Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Material(
            color: colors.surface,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => showDailyGoalSheet(context, service: goal),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  children: [
                    _GoalRing(
                      progress: goal.hasGoal ? goal.progress : 0,
                      label: goal.hasGoal ? '${goal.minutesToday}m' : '+',
                      done: goal.goalMet,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title,
                              style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: colors.textPrimary)),
                          const SizedBox(height: 2),
                          Text(sub,
                              style: TextStyle(
                                  fontSize: 12, color: colors.textSecondary)),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded,
                        color: colors.textSecondary),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GoalRing extends StatelessWidget {
  final double progress;
  final String label;
  final bool done;
  const _GoalRing(
      {required this.progress, required this.label, required this.done});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 56,
      height: 56,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: progress),
        duration: PrepMotion.of(context, PrepMotion.slower),
        curve: PrepMotion.enter,
        builder: (context, v, _) => Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: v,
                strokeWidth: 6,
                strokeCap: StrokeCap.round,
                backgroundColor: _orange.withValues(alpha: 0.15),
                color: done ? const Color(0xFF059669) : _orange,
              ),
            ),
            done
                ? const Icon(Icons.check_rounded,
                    color: Color(0xFF059669), size: 24)
                : Text(label,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

/// Goal + reminder picker. Also usable from settings.
Future<void> showDailyGoalSheet(BuildContext context,
    {DailyGoalService? service}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => _GoalSheet(service: service ?? DailyGoalService.instance),
  );
}

class _GoalSheet extends StatefulWidget {
  final DailyGoalService service;
  const _GoalSheet({required this.service});

  @override
  State<_GoalSheet> createState() => _GoalSheetState();
}

class _GoalSheetState extends State<_GoalSheet> {
  static const _labels = {
    10: 'Casual',
    20: 'Regular · recommended',
    40: 'Serious',
    60: 'Exam mode',
  };
  static const _presets = [
    ('Morning', TimeOfDay(hour: 7, minute: 0)),
    ('After college', TimeOfDay(hour: 16, minute: 30)),
    ('Night', TimeOfDay(hour: 21, minute: 0)),
  ];

  late int _goal = widget.service.goalMinutes;
  late TimeOfDay? _reminder = widget.service.reminderTime;

  bool _same(TimeOfDay? a, TimeOfDay? b) =>
      a != null && b != null && a.hour == b.hour && a.minute == b.minute;

  Future<void> _pickCustom() async {
    final t = await showTimePicker(
      context: context,
      initialTime: _reminder ?? const TimeOfDay(hour: 20, minute: 0),
    );
    if (t != null) setState(() => _reminder = t);
  }

  Future<void> _save() async {
    HapticFeedback.mediumImpact();
    await widget.service.setGoal(_goal);
    await widget.service.setReminder(_reminder);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final customSelected =
        _reminder != null && !_presets.any((p) => _same(p.$2, _reminder));
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pick your daily goal',
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: colors.textPrimary)),
            const SizedBox(height: 4),
            Text('You can change it any time.',
                style: TextStyle(color: colors.textSecondary)),
            const SizedBox(height: 14),
            for (final m in DailyGoalService.goalOptions)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _OptionTile(
                  selected: _goal == m,
                  title: '$m min',
                  trailing: _labels[m] ?? '',
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _goal = m);
                  },
                ),
              ),
            const SizedBox(height: 10),
            Text('WHEN DO YOU USUALLY STUDY?',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.9,
                    color: colors.textSecondary)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in _presets)
                  ChoiceChip(
                    label: Text('${p.$1} · ${p.$2.format(context)}'),
                    selected: _same(p.$2, _reminder),
                    onSelected: (_) => setState(() => _reminder = p.$2),
                  ),
                ChoiceChip(
                  label: Text(customSelected
                      ? 'Custom · ${_reminder!.format(context)}'
                      : 'Custom…'),
                  selected: customSelected,
                  onSelected: (_) => _pickCustom(),
                ),
                ChoiceChip(
                  label: const Text('No reminder'),
                  selected: _reminder == null,
                  onSelected: (_) => setState(() => _reminder = null),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text('One reminder a day at that time — never spam.',
                style: TextStyle(fontSize: 12, color: colors.textSecondary)),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _orange,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  textStyle: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 15),
                ),
                child: const Text('Save goal'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final bool selected;
  final String title;
  final String trailing;
  final VoidCallback onTap;
  const _OptionTile(
      {required this.selected,
      required this.title,
      required this.trailing,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: PrepMotion.fast,
          curve: PrepMotion.enter,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: selected ? _cream : colors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: selected ? _orange : colors.border,
                width: selected ? 2 : 1),
          ),
          child: Row(
            children: [
              Text(title,
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: selected ? _plum : colors.textPrimary)),
              const Spacer(),
              Text(trailing,
                  style: TextStyle(
                      fontSize: 12,
                      color: selected ? _orange : colors.textSecondary)),
              if (selected) ...[
                const SizedBox(width: 6),
                const Icon(Icons.check_circle_rounded,
                    color: _orange, size: 18),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
