import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rocis_tasks/core/models/schedule_assignment.dart';
import 'package:rocis_tasks/features/tasks/domain/models/task.dart';
import 'package:rocis_tasks/features/tasks/presentation/providers/helpers/task_filter_service.dart';
import 'package:rocis_tasks/features/tasks/utils/schedule_assignments_view.dart';

ScheduleAssignment assignment(
  String id,
  DateTime due, {
  int priority = 1,
  bool done = false,
  String title = '',
  String course = 'Calculus',
}) => ScheduleAssignment(
  id: id,
  courseId: 'c',
  courseName: course,
  courseCode: 'MATH101',
  color: Colors.blue,
  title: title.isEmpty ? id : title,
  description: '',
  dueDate: due,
  isCompleted: done,
  priority: priority,
);

Task task(
  String title, {
  DateTime? due,
  TaskPriority priority = TaskPriority.medium,
  bool pinned = false,
}) => Task(title: title, dueDate: due, priority: priority, isPinned: pinned);

String label(Object item) =>
    item is Task ? 't:${item.title}' : 'a:${(item as ScheduleAssignment).id}';

void main() {
  final now = DateTime(2026, 12, 11, 10);

  group('visibleScheduleAssignments', () {
    final overdue = assignment('overdue', DateTime(2026, 12, 9));
    final today = assignment('today', DateTime(2026, 12, 11, 23, 59));
    final soon = assignment('soon', DateTime(2026, 12, 15));
    final later = assignment('later', DateTime(2027, 1, 20));
    final done = assignment('done', DateTime(2026, 12, 12), done: true);
    final all = [later, soon, done, today, overdue];

    List<String> ids(DateTimeFilterOption f, {String q = ''}) =>
        visibleScheduleAssignments(
          all,
          dateFilter: f,
          searchQuery: q,
          now: now,
        ).map((a) => a.id).toList();

    test('all keeps unfinished ones, soonest first', () {
      expect(ids(DateTimeFilterOption.all), [
        'overdue',
        'today',
        'soon',
        'later',
      ]);
    });

    test('date filters match the task list', () {
      expect(ids(DateTimeFilterOption.today), ['today']);
      expect(ids(DateTimeFilterOption.thisWeek), ['today', 'soon']);
      expect(ids(DateTimeFilterOption.overdue), ['overdue']);
      expect(ids(DateTimeFilterOption.noDate), isEmpty);
    });

    test('search matches title and course', () {
      expect(ids(DateTimeFilterOption.all, q: 'SOON'), ['soon']);
      expect(ids(DateTimeFilterOption.all, q: 'math101'), hasLength(4));
      expect(ids(DateTimeFilterOption.all, q: 'physics'), isEmpty);
    });
  });

  group('mixScheduleAssignments', () {
    test('date sort puts each assignment before later or undated tasks', () {
      final items = mixScheduleAssignments(
        [
          task('pinned', due: DateTime(2027), pinned: true),
          task('mon', due: DateTime(2026, 12, 14)),
          task('fri', due: DateTime(2026, 12, 18)),
          task('undated'),
        ],
        [
          assignment('a10', DateTime(2026, 12, 10)),
          assignment('a14', DateTime(2026, 12, 14, 9)),
          assignment('a16', DateTime(2026, 12, 16)),
          assignment('a30', DateTime(2026, 12, 30)),
        ],
        TaskSortOption.dueDate,
      );
      expect(items.map(label), [
        't:pinned',
        'a:a10',
        't:mon',
        'a:a14',
        'a:a16',
        't:fri',
        'a:a30',
        't:undated',
      ]);
    });

    test('date and time sort compares the exact time', () {
      final items = mixScheduleAssignments(
        [task('noon', due: DateTime(2026, 12, 14, 12))],
        [assignment('nine', DateTime(2026, 12, 14, 9))],
        TaskSortOption.dueDateTime,
      );
      expect(items.map(label), ['a:nine', 't:noon']);
    });

    test('priority sort places by priority, highest first', () {
      final items = mixScheduleAssignments(
        [
          task('high', priority: TaskPriority.high),
          task('low', priority: TaskPriority.low),
        ],
        [
          assignment('low', DateTime(2026, 12, 12), priority: 0),
          assignment('medium', DateTime(2026, 12, 13)),
        ],
        TaskSortOption.priority,
      );
      expect(items.map(label), ['t:high', 'a:medium', 't:low', 'a:low']);
    });

    test('title sort puts assignments after the tasks', () {
      final items = mixScheduleAssignments(
        [task('b'), task('c')],
        [assignment('a', DateTime(2026, 12, 1))],
        TaskSortOption.title,
      );
      expect(items.map(label), ['t:b', 't:c', 'a:a']);
    });

    test('no tasks leaves only the assignments', () {
      final items = mixScheduleAssignments(const [], [
        assignment('a', DateTime(2026, 12, 1)),
      ], TaskSortOption.dueDate);
      expect(items.map(label), ['a:a']);
    });
  });
}
