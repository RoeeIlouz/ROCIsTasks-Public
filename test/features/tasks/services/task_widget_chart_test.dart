import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rocis_tasks/core/models/schedule_assignment.dart';
import 'package:rocis_tasks/features/tasks/services/task_widget_service.dart';

ScheduleAssignment _assignment(
  String id, {
  required String courseId,
  required Color color,
  bool isCompleted = false,
}) {
  return ScheduleAssignment(
    id: id,
    courseId: courseId,
    courseName: courseId,
    courseCode: courseId,
    color: color,
    title: id,
    description: '',
    dueDate: DateTime(2026, 12, 20),
    isCompleted: isCompleted,
    priority: 1,
  );
}

void main() {
  const red = Color(0xFFE53935);
  const green = Color(0xFF43A047);

  group('TaskWidgetService.assignmentChartSlices', () {
    test('returns no slices when there are no open assignments', () {
      expect(TaskWidgetService.assignmentChartSlices([]), isEmpty);
      expect(
        TaskWidgetService.assignmentChartSlices([
          _assignment('a1', courseId: 'c1', color: red, isCompleted: true),
        ]),
        isEmpty,
      );
    });

    test('groups open assignments per course in the course color', () {
      final slices = TaskWidgetService.assignmentChartSlices([
        _assignment('a1', courseId: 'c1', color: red),
        _assignment('a2', courseId: 'c2', color: green),
        _assignment('a3', courseId: 'c1', color: red),
      ]);

      expect(slices.length, 2);
      expect(slices[0].value, 2);
      expect(slices[0].color, red);
      expect(slices[1].value, 1);
      expect(slices[1].color, green);
    });

    test('ignores completed assignments', () {
      final slices = TaskWidgetService.assignmentChartSlices([
        _assignment('a1', courseId: 'c1', color: red, isCompleted: true),
        _assignment('a2', courseId: 'c2', color: green),
      ]);

      expect(slices.map((s) => s.value), [1]);
      expect(slices.single.color, green);
    });
  });
}
