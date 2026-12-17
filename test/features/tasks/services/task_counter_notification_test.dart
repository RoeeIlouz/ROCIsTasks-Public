import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rocis_tasks/core/models/schedule_assignment.dart';
import 'package:rocis_tasks/features/tasks/services/task_counter_notification.dart';
import 'package:rocis_tasks/l10n/app_localizations.dart';

ScheduleAssignment _assignment({
  String courseName = 'Physics',
  String title = 'Lab 2',
  int priority = 1,
  bool isCompleted = false,
}) {
  return ScheduleAssignment(
    id: 'a-$title',
    courseId: 'c1',
    courseName: courseName,
    courseCode: 'PH101',
    color: const Color(0xFFFF9800),
    title: title,
    description: '',
    dueDate: DateTime(2026, 12, 20),
    isCompleted: isCompleted,
    priority: priority,
  );
}

void main() {
  late AppLocalizations l10n;

  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('en'));
  });

  group('assignmentCounterLine', () {
    test('shows priority, course and title', () {
      final line = assignmentCounterLine(
        _assignment(priority: 2),
        l10n,
      );
      expect(line, '${l10n.high} • Physics: Lab 2');
    });

    test('maps priority 0 to low and 1 to medium', () {
      expect(
        assignmentCounterLine(_assignment(priority: 0), l10n),
        startsWith('${l10n.low} • '),
      );
      expect(
        assignmentCounterLine(_assignment(priority: 1), l10n),
        startsWith('${l10n.medium} • '),
      );
    });

    test('uses the title alone when there is no course', () {
      final line = assignmentCounterLine(
        _assignment(courseName: '', priority: 1),
        l10n,
      );
      expect(line, '${l10n.medium} • Lab 2');
    });
  });

  group('TaskCounterNotificationText.build', () {
    test('puts tasks first, then assignments after a blank line', () {
      final text = TaskCounterNotificationText.build(
        taskLines: const ['T1', 'T2'],
        assignmentLines: const ['A1'],
        l10n: l10n,
      );

      expect(text.total, 3);
      expect(text.lines, [
        l10n.notificationTasksSummary(2),
        'T1',
        'T2',
        '',
        l10n.scheduleAssignmentsSection('1'),
        'A1',
      ]);
      expect(
        text.summary,
        '${l10n.notificationTasksSummary(2)} · '
        '${l10n.scheduleAssignmentsSection('1')}',
      );
    });

    test('shows only the tasks section when there are no assignments', () {
      final text = TaskCounterNotificationText.build(
        taskLines: const ['T1'],
        assignmentLines: const [],
        l10n: l10n,
      );

      expect(text.total, 1);
      expect(text.lines, [l10n.notificationTasksSummary(1), 'T1']);
      expect(text.summary, l10n.notificationTasksSummary(1));
    });

    test('shows only the assignments section when there are no tasks', () {
      final text = TaskCounterNotificationText.build(
        taskLines: const [],
        assignmentLines: const ['A1', 'A2'],
        l10n: l10n,
      );

      expect(text.total, 2);
      expect(text.lines, [
        l10n.scheduleAssignmentsSection('2'),
        'A1',
        'A2',
      ]);
    });
  });
}
