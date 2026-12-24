import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/university_roadmap_service.dart';
import '../../../printable_omr/services/printable_omr_launcher.dart';
import 'exam_tiles.dart';

/// Exams that are over, to practise: the chosen university's papers and model
/// tests, and the daily exams everybody shares.
class PastExamsView extends StatefulWidget {
  /// Null when they could not be loaded.
  final Future<List<Map<String, dynamic>>?>? pastExamsFuture;
  final UniversityRoadmapData activeUni;
  final AppColors colors;
  final VoidCallback onRetry;

  const PastExamsView({
    super.key,
    required this.pastExamsFuture,
    required this.activeUni,
    required this.colors,
    required this.onRetry,
  });

  @override
  State<PastExamsView> createState() => _PastExamsViewState();
}

class _PastExamsViewState extends State<PastExamsView> {
  static const _firstShown = 5;

  /// Headings whose whole list is open.
  final _open = <String>{};

  List<Widget> _group(String heading, List<Map<String, dynamic>> exams) {
    if (exams.isEmpty) return const [];
    final colors = widget.colors;
    final all = _open.contains(heading) || exams.length <= _firstShown;
    return [
      Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 12),
        child: Text(
          '$heading (${exams.length})',
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            color: colors.textSecondary,
          ),
        ),
      ),
      for (final exam in all ? exams : exams.take(_firstShown))
        ClosedExamTile(
          exam: exam,
          // A daily exam has a different paper for everyone, so none to print.
          extra: exam['category_slug'] == 'daily_live'
              ? null
              : IconButton(
                  tooltip: 'Print with an answer sheet',
                  icon: Icon(Icons.print_outlined, color: colors.textSecondary),
                  onPressed: () => PrintableOmrLauncher.generateAndPrintPdf(
                    context,
                    examId: '${exam['id']}',
                  ),
                ),
        ),
      if (!all)
        TextButton(
          onPressed: () => setState(() => _open.add(heading)),
          child: Text('Show all ${exams.length}'),
        ),
    ];
  }

  Widget _message(String text, {Widget? action}) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: widget.colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: widget.colors.border),
        ),
        child: Column(children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 13.5, height: 1.4, color: widget.colors.textSecondary),
          ),
          if (action != null) action,
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    return FutureBuilder<List<Map<String, dynamic>>?>(
      future: widget.pastExamsFuture,
      builder: (context, snapshot) {
        final exams = snapshot.data;
        final daily = [
          for (final e in exams ?? const <Map<String, dynamic>>[])
            if (e['category_slug'] == 'daily_live') e
        ];
        final papers = [
          for (final e in exams ?? const <Map<String, dynamic>>[])
            if (e['category_slug'] != 'daily_live') e
        ];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Past exams',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => PrintableOmrLauncher.openQrScanner(context),
                  icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                  label: const Text('Scan OMR QR'),
                ),
              ],
            ),
            Text(
              'Practise any of them as often as you like. Your ranking stays the same.',
              style: TextStyle(
                  fontSize: 13.5, height: 1.4, color: colors.textSecondary),
            ),
            if (snapshot.connectionState == ConnectionState.waiting)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child:
                    Center(child: CircularProgressIndicator(strokeWidth: 2)),
              )
            else if (exams == null)
              _message(
                'Couldn’t load the past exams. Check your connection and try again.',
                action: TextButton(
                    onPressed: widget.onRetry, child: const Text('Try again')),
              )
            else if (exams.isEmpty)
              _message(
                  'No exam for ${widget.activeUni.shortCode} has closed yet. Each one shows up here to practise once it is over.')
            else ...[
              ..._group(
                  '${widget.activeUni.shortCode} papers and model tests',
                  papers),
              ..._group('Daily exams of the last 30 days', daily),
            ],
          ],
        );
      },
    );
  }
}
