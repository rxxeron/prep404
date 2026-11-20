import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/prep404_palette.dart';

/// Radar profile for subject mastery values in the inclusive range 0–100.
class KnowledgeRadarChart extends StatelessWidget {
  final Map<String, double> subjectScores;
  final double size;

  const KnowledgeRadarChart({
    super.key,
    required this.subjectScores,
    this.size = 220,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final entries = subjectScores.entries.toList();
    if (entries.length < 3) {
      return SizedBox.square(
        dimension: size,
        child: Center(
          child: Text('Practice at least 3 subjects to see your profile',
              textAlign: TextAlign.center,
              style: TextStyle(color: palette.textSecondary)),
        ),
      );
    }
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RadarPainter(
          labels: entries.map((entry) => entry.key).toList(),
          values:
              entries.map((entry) => entry.value.clamp(0, 100) / 100).toList(),
          gridColor: palette.border,
          fillColor: palette.primary.withValues(alpha: 0.18),
          lineColor: palette.primary,
          labelColor: palette.textSecondary,
        ),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  final List<String> labels;
  final List<double> values;
  final Color gridColor;
  final Color fillColor;
  final Color lineColor;
  final Color labelColor;

  const _RadarPainter({
    required this.labels,
    required this.values,
    required this.gridColor,
    required this.fillColor,
    required this.lineColor,
    required this.labelColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.31;
    final count = labels.length;
    Offset point(int index, double scale) {
      final angle = -math.pi / 2 + 2 * math.pi * index / count;
      return center + Offset(math.cos(angle), math.sin(angle)) * radius * scale;
    }

    final gridPaint = Paint()
      ..color = gridColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var level = 1; level <= 4; level++) {
      final path = Path();
      for (var index = 0; index < count; index++) {
        final p = point(index, level / 4);
        index == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      path.close();
      canvas.drawPath(path, gridPaint);
    }
    final valuePath = Path();
    for (var index = 0; index < count; index++) {
      final p = point(index, values[index]);
      index == 0 ? valuePath.moveTo(p.dx, p.dy) : valuePath.lineTo(p.dx, p.dy);
    }
    valuePath.close();
    canvas.drawPath(valuePath, Paint()..color = fillColor);
    canvas.drawPath(
      valuePath,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    for (var index = 0; index < count; index++) {
      final axis = point(index, 1);
      canvas.drawLine(center, axis, gridPaint);
      final labelPoint = point(index, 1.28);
      final painter = TextPainter(
        text: TextSpan(
          text: labels[index],
          style: TextStyle(color: labelColor, fontSize: 11),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: 68);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: labelPoint,
            width: painter.width,
            height: painter.height,
          ),
          const Radius.circular(3),
        ),
        Paint()..color = Colors.transparent,
      );
      painter.paint(
        canvas,
        labelPoint - Offset(painter.width / 2, painter.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.labels != labels ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.lineColor != lineColor;
}

/// Compact accuracy history chart. Values are percentages from 0 to 100.
class SubjectAccuracyTrendChart extends StatelessWidget {
  final List<double> values;
  final double height;

  const SubjectAccuracyTrendChart({
    super.key,
    required this.values,
    this.height = 144,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      label:
          'Subject accuracy trend: ${values.map((v) => '${v.round()}%').join(', ')}',
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _AccuracyTrendPainter(
            values: values.map((v) => v.clamp(0, 100) / 100).toList(),
            gridColor: palette.border,
            lineColor: palette.chartBlue,
            fillColor: palette.chartBlue.withValues(alpha: 0.12),
          ),
        ),
      ),
    );
  }
}

class _AccuracyTrendPainter extends CustomPainter {
  final List<double> values;
  final Color gridColor;
  final Color lineColor;
  final Color fillColor;

  const _AccuracyTrendPainter({
    required this.values,
    required this.gridColor,
    required this.lineColor,
    required this.fillColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 8.0;
    final chart =
        Rect.fromLTRB(inset, inset, size.width - inset, size.height - inset);
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var line = 0; line <= 4; line++) {
      final y = chart.top + chart.height * line / 4;
      canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), gridPaint);
    }
    if (values.length < 2) return;
    final points = [
      for (var i = 0; i < values.length; i++)
        Offset(
          chart.left + chart.width * i / (values.length - 1),
          chart.bottom - chart.height * values[i],
        ),
    ];
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    final area = Path.from(path)
      ..lineTo(points.last.dx, chart.bottom)
      ..lineTo(points.first.dx, chart.bottom)
      ..close();
    canvas.drawPath(area, Paint()..color = fillColor);
    canvas.drawPath(
      path,
      Paint()
        ..color = lineColor
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
    for (final point in points) {
      canvas.drawCircle(point, 3.5, Paint()..color = lineColor);
    }
  }

  @override
  bool shouldRepaint(covariant _AccuracyTrendPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.lineColor != lineColor;
}
