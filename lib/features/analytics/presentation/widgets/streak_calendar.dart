import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

const _months = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July',
  'August', 'September', 'October', 'November', 'December',
];
const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _flame = Color(0xFFF59E0B);

String _dayLabel(DateTime day, bool studied) =>
    '${day.day} ${_months[day.month - 1]}, ${studied ? 'studied' : 'no study'}';

/// The seven days up to today, so a streak that began last week stays visible.
class StreakLastDays extends StatelessWidget {
  final Set<DateTime> studied;
  final DateTime? today;

  const StreakLastDays({super.key, required this.studied, this.today});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final now = today ?? DateTime.now();
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var ago = 6; ago >= 0; ago--)
          () {
            final day = DateTime(now.year, now.month, now.day - ago);
            return Column(
              children: [
                Text(ago == 0 ? 'Today' : _weekdays[day.weekday - 1],
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: colors.textSecondary)),
                const SizedBox(height: 6),
                _DayDot(
                    day: day,
                    studied: studied.contains(day),
                    isToday: ago == 0),
              ],
            );
          }(),
      ],
    );
  }
}

/// One month at a time, back to the first day we know about.
class StreakCalendar extends StatefulWidget {
  final Set<DateTime> studied;
  final DateTime? today;

  const StreakCalendar({super.key, required this.studied, this.today});

  @override
  State<StreakCalendar> createState() => _StreakCalendarState();
}

class _StreakCalendarState extends State<StreakCalendar> {
  int _monthsBack = 0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final now = widget.today ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final month = DateTime(today.year, today.month - _monthsBack);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final studiedCount = widget.studied
        .where((d) => d.year == month.year && d.month == month.month)
        .length;
    final hasEarlier = widget.studied.any((d) => d.isBefore(month));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous month',
                onPressed:
                    hasEarlier ? () => setState(() => _monthsBack++) : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text('${_months[month.month - 1]} ${month.year}',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: colors.textPrimary)),
                    Text(
                        '$studiedCount ${studiedCount == 1 ? 'day' : 'days'} studied',
                        style: TextStyle(
                            fontSize: 12, color: colors.textSecondary)),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                onPressed:
                    _monthsBack > 0 ? () => setState(() => _monthsBack--) : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final d in _weekdays)
                Expanded(
                  child: Center(
                    child: Text(d,
                        style: TextStyle(
                            fontSize: 11, color: colors.textSecondary)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          for (var first = 2 - month.weekday; first <= daysInMonth; first += 7)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  for (var n = first; n < first + 7; n++)
                    Expanded(
                      child: Center(
                        child: n < 1 || n > daysInMonth
                            ? const SizedBox(height: 32)
                            : _DayDot(
                                day: DateTime(month.year, month.month, n),
                                studied: widget.studied.contains(
                                    DateTime(month.year, month.month, n)),
                                isToday:
                                    DateTime(month.year, month.month, n) ==
                                        today,
                              ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DayDot extends StatelessWidget {
  final DateTime day;
  final bool studied;
  final bool isToday;

  const _DayDot(
      {required this.day, required this.studied, required this.isToday});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: _dayLabel(day, studied),
      excludeSemantics: true,
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: studied ? _flame : null,
          border: isToday ? Border.all(color: _flame, width: 2) : null,
        ),
        child: Text('${day.day}',
            style: TextStyle(
              fontSize: 12,
              fontWeight:
                  studied || isToday ? FontWeight.bold : FontWeight.normal,
              color: studied ? const Color(0xFF1F2937) : colors.textSecondary,
            )),
      ),
    );
  }
}
