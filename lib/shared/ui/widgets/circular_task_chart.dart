import 'dart:math';
import 'package:flutter/material.dart';

/// Two concentric rings. The outer ring is the tasks by priority (red, orange,
/// green). The inner ring is the ROCIs Schedule assignments by priority, in
/// blues, so they stand apart from the tasks at a glance.
class CircularTaskChart extends StatelessWidget {
  final int high;
  final int medium;
  final int low;
  final int assignmentHigh;
  final int assignmentMedium;
  final int assignmentLow;
  final double size;

  const CircularTaskChart({
    super.key,
    required this.high,
    required this.medium,
    required this.low,
    this.assignmentHigh = 0,
    this.assignmentMedium = 0,
    this.assignmentLow = 0,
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
            _ChartSegment(assignmentLow, _colorAssignmentLow),
            _ChartSegment(assignmentMedium, _colorAssignmentMedium),
            _ChartSegment(assignmentHigh, _colorAssignmentHigh),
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

// Assignment colors (blues, darkest = high priority)
const _colorAssignmentHigh = Color(0xFF0D47A1);
const _colorAssignmentMedium = Color(0xFF1E88E5);
const _colorAssignmentLow = Color(0xFF64B5F6);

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
