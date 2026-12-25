import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/dhaka_time.dart';
import '../../../redesign/presentation/screens/practice_session_screen.dart';
import 'question_navigator.dart' show subjectLabel;

/// '45 questions · 56 min · no negative marks', from an exam in the feed.
String examFacts(Map<String, dynamic> exam) {
  final negative = exam['negativeMark'] as num? ?? 0;
  return [
    if (exam['questionCount'] != null) '${exam['questionCount']} questions',
    if (exam['durationMinutes'] != null) '${exam['durationMinutes']} min',
    negative > 0 ? '-$negative per wrong answer' : 'no negative marks',
  ].join(' · ');
}

/// The sections printed on a past paper: number, title, how many questions were
/// printed and how many of them can be practised. Empty for other exams.
List<Map> _printed(Map<String, dynamic> exam) => [
      for (final s in exam['sections'] as List? ?? const [])
        if (s is Map && (s['count'] as num? ?? 0) > 0) s,
    ];

/// '42 of 55 questions' for a past paper. Its time and negative marks are left
/// out: practice has neither, and many universities do not publish them.
String _paperFacts(Map<String, dynamic> exam, List<Map> sections) {
  num sum(String key) =>
      sections.fold<num>(0, (n, s) => n + (s[key] as num? ?? 0));
  final have = sum('count'), printed = sum('printed');
  return [
    printed > have ? '$have of $printed questions' : '$have questions',
    if (exam['note'] != null) '${exam['note']}',
  ].join('\n');
}

/// Name, facts and one note, with the buttons beside them on a wide screen and
/// below them on a phone.
class _ExamCard extends StatelessWidget {
  final String title;
  final String facts;
  final String? note;
  final Color noteColor;

  /// The first one fills the row on a phone.
  final List<Widget> actions;

  /// Under everything else, over the full width.
  final Widget? below;

  const _ExamCard({
    required this.title,
    required this.facts,
    required this.note,
    required this.noteColor,
    required this.actions,
    this.below,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final about = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 15,
            height: 1.35,
            fontWeight: FontWeight.bold,
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          facts,
          style:
              TextStyle(fontSize: 13.5, height: 1.4, color: colors.textSecondary),
        ),
        if (note != null) ...[
          const SizedBox(height: 6),
          Text(
            note!,
            style: TextStyle(
                fontSize: 13.5, fontWeight: FontWeight.w600, color: noteColor),
          ),
        ],
      ],
    );
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          LayoutBuilder(
            builder: (context, box) => box.maxWidth >= 520
                ? Row(spacing: 12, children: [
                    Expanded(child: about),
                    ...actions.reversed,
                  ])
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 14,
                    children: [
                      about,
                      Row(spacing: 12, children: [
                        Expanded(child: actions.first),
                        ...actions.skip(1),
                      ]),
                    ],
                  ),
          ),
          if (below != null) below!,
        ],
      ),
    );
  }
}

/// An exam that is over: what it was, the learner's own result, and a button
/// to practise its questions as often as they like.
class ClosedExamTile extends StatelessWidget {
  final Map<String, dynamic> exam;

  /// A second action beside the button.
  final Widget? extra;

  const ClosedExamTile({super.key, required this.exam, this.extra});

  static String _n(num v) => v == v.roundToDouble() ? '${v.round()}' : '$v';

  void _practise(BuildContext context, String title,
          {String? part, String? subject, int? section}) =>
      Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
        builder: (_) => PracticeSessionScreen(
          request: PracticeRequest.paper(
            '${exam['id']}',
            part == null ? title : '$title: $part',
            subjectCode: subject,
            section: section,
          ),
        ),
      ));

  /// The printed sections of the paper, or its subjects when those are not
  /// known, each to practise by itself. One alone leaves nothing to choose.
  Widget? _parts(BuildContext context, String title, List<Map> sections) {
    final list = sections.isNotEmpty
        ? [
            for (final s in sections)
              (
                name: '${s['title']}',
                count: s['count'],
                subject: null as String?,
                section: s['section'] as int?,
              )
          ]
        : [
            for (final s in (exam['subjects'] as List? ?? const [])
                .whereType<Map>())
              (
                name: subjectLabel('${s['subjectCode']}'),
                count: s['count'],
                subject: '${s['subjectCode']}' as String?,
                section: null as int?,
              )
          ];
    if (list.length < 2) return null;
    final colors = context.colors;
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(sections.isNotEmpty ? 'One section:' : 'One subject:',
            style: TextStyle(fontSize: 13.5, color: colors.textSecondary)),
        for (final p in list)
          ActionChip(
            label: Text('${p.name} (${p.count})'),
            labelStyle: TextStyle(fontSize: 13.5, color: colors.textPrimary),
            backgroundColor: colors.surface,
            side: BorderSide(color: colors.border),
            onPressed: () => _practise(context, title,
                part: p.name, subject: p.subject, section: p.section),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final title = exam['title']?.toString() ?? 'Past exam';
    final mine = exam['mine'];
    final score = mine is Map ? mine['score'] as num? : null;
    final total = exam['totalMarks'] as num?;
    final sections = _printed(exam);

    return _ExamCard(
      title: title,
      facts:
          sections.isEmpty ? examFacts(exam) : _paperFacts(exam, sections),
      note: score == null
          ? null
          : total == null
              ? 'Your score: ${_n(score)}'
              : 'Your score: ${_n(score)} of ${_n(total)}',
      noteColor: colors.accentEmerald,
      below: _parts(context, title, sections),
      actions: [
        OutlinedButton(
          onPressed: () => _practise(context, title),
          style: OutlinedButton.styleFrom(
            foregroundColor: colors.primary,
            side: BorderSide(color: colors.primary),
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: const Text('Practise',
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold)),
        ),
        if (extra != null) extra!,
      ],
    );
  }
}

/// An exam that is open now, or the time it opens.
class OpenExamTile extends StatelessWidget {
  final Map<String, dynamic> exam;
  final VoidCallback onStart;

  const OpenExamTile({super.key, required this.exam, required this.onStart});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final open = exam['state'] == 'live';
    final at = DhakaTime.label(open ? exam['closes_at'] : exam['opens_at']);
    return _ExamCard(
      title: exam['title']?.toString() ?? 'Exam',
      facts: examFacts(exam),
      note: at == null ? null : (open ? 'Open until $at' : 'Opens $at'),
      noteColor: open ? colors.accentEmerald : colors.textSecondary,
      actions: [
        FilledButton(
          onPressed: open ? onStart : null,
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: Text(open ? 'Start exam' : 'Not open yet',
              style:
                  const TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}

/// Opening an exam uses the learner's attempt and starts its clock, so ask
/// first. True when they want to begin now.
Future<bool> confirmExamStart(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Start this exam now?'),
        content: const Text(
            'The clock starts as soon as it opens and keeps running if you leave.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Not yet')),
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Start exam')),
        ],
      ),
    ) ??
    false;
