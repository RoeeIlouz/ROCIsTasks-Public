import 'dart:math';
import 'package:flutter/material.dart';

/// One arc of a ring: [value] items drawn in [color].
class ChartSlice {
  final int value;
  final Color color;

  const ChartSlice(this.value, this.color);
}

/// Two concentric rings. The outer ring is the tasks by priority (red, orange,
/// green). The inner ring is the ROCIs Schedule assignments, one arc per course
/// in that course's color.
class CircularTaskChart extends StatelessWidget {
  final int high;
  final int medium;
  final int low;
  final List<ChartSlice> assignmentSlices;
  final double size;

  const CircularTaskChart({
    super.key,
    required this.high,
    required this.medium,
    required this.low,
    this.assignmentSlices = const [],
    this.size = 100,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CircularChartPainter(
          tasks: [
            _ChartSegment(low, _colorLow),
            _ChartSegment(medium, _colorMedium),
            _ChartSegment(high, _colorHigh),
          ],
          assignments: [
            for (final s in assignmentSlices) _ChartSegment(s.value, s.color),
          ],
        ),
      ),
    );
  }
}

// Task colors
const _colorHigh = Color(0xFFFF5252); // Red Accent
const _colorMedium = Color(0xFFFFAB40); // Orange Accent
const _colorLow = Color(0xFF69F0AE); // Green Accent

class _CircularChartPainter extends CustomPainter {
  final List<_ChartSegment> tasks;
  final List<_ChartSegment> assignments;

  _CircularChartPainter({required this.tasks, required this.assignments});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final outerWidth = size.width * 0.12;
    final innerWidth = size.width * 0.09;
    final gap = size.width * 0.03;

    final outerRadius = radius - outerWidth / 2;
    final innerRadius = radius - outerWidth - gap - innerWidth / 2;

    final tasksEmpty = _total(tasks) == 0;
    _drawRing(
      canvas,
      center,
      outerRadius,
      outerWidth,
      tasks,
      // The grey empty circle only shows when there is nothing at all.
      drawEmptyTrack: tasksEmpty && _total(assignments) == 0,
    );
    _drawRing(canvas, center, innerRadius, innerWidth, assignments);
  }

  static int _total(List<_ChartSegment> segments) =>
      segments.fold(0, (sum, s) => sum + s.value);

  void _drawRing(
    Canvas canvas,
    Offset center,
    double ringRadius,
    double strokeWidth,
    List<_ChartSegment> segments, {
    bool drawEmptyTrack = false,
  }) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final total = _total(segments);
    if (total == 0) {
      if (drawEmptyTrack) {
        paint.color = const Color(0xFFEEEEEE);
        canvas.drawCircle(center, ringRadius, paint);
      }
      return;
    }

    final rect = Rect.fromCircle(center: center, radius: ringRadius);
    final activeSegments = segments.where((s) => s.value > 0).toList();

    if (activeSegments.length == 1) {
      // Single full circle
      paint.color = activeSegments.first.color;
      canvas.drawCircle(center, ringRadius, paint);
      return;
    }

    double startAngle = -pi / 2; // Start from top
    for (final segment in activeSegments) {
      final sweepAngle = (segment.value / total) * 2 * pi;
      paint.color = segment.color;
      canvas.drawArc(rect, startAngle, sweepAngle, false, paint);
      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _ChartSegment {
  final int value;
  final Color color;

  _ChartSegment(this.value, this.color);
}
