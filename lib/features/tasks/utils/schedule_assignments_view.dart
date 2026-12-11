import 'package:rocis_tasks/core/models/schedule_assignment.dart';
import 'package:rocis_tasks/features/tasks/domain/models/task.dart';
import 'package:rocis_tasks/features/tasks/presentation/providers/helpers/task_filter_service.dart';

/// Where the ROCIs Schedule assignments appear on My Tasks.
enum ScheduleAssignmentsPlacement {
  /// In a collapsible drawer above the task list.
  top,

  /// In a collapsible drawer below the active tasks.
  bottom,

  /// One by one among the active tasks, in the list's sort order.
  mixed,
}

/// The unfinished assignments that pass the task list's date filter and
/// search, soonest due first. Assignments always have a due date, so the
/// "No Date" filter leaves none.
List<ScheduleAssignment> visibleScheduleAssignments(
  List<ScheduleAssignment> pending, {
  required DateTimeFilterOption dateFilter,
  String searchQuery = '',
  required DateTime now,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final weekEnd = today.add(const Duration(days: 7));
  final query = searchQuery.trim().toLowerCase();

  bool matchesDate(ScheduleAssignment a) {
    final d = a.dueDate;
    switch (dateFilter) {
      case DateTimeFilterOption.all:
        return true;
      case DateTimeFilterOption.today:
        return d.year == today.year &&
            d.month == today.month &&
            d.day == today.day;
      case DateTimeFilterOption.thisWeek:
        return !d.isBefore(today) && d.isBefore(weekEnd);
      case DateTimeFilterOption.overdue:
        return a.isOverdue(now);
      case DateTimeFilterOption.noDate:
        return false;
    }
  }

  bool matchesSearch(ScheduleAssignment a) {
    if (query.isEmpty) return true;
    return [
      a.title,
      a.courseName,
      a.courseCode,
      a.description,
    ].any((field) => field.toLowerCase().contains(query));
  }

  return pending
      .where((a) => !a.isCompleted && matchesDate(a) && matchesSearch(a))
      .toList()
    ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
}

/// Mixes [assignments] (soonest due first) into [activeTasks] (already in
/// the list's sort order), returning [Task]s and [ScheduleAssignment]s.
///
/// Pinned tasks stay on top. With a date sort an assignment goes before the
/// first task due later or without a date; with the priority sort it goes
/// before the first task of lower priority. Sorts that assignments have no
/// value for (title, date created) put them after the tasks.
List<Object> mixScheduleAssignments(
  List<Task> activeTasks,
  List<ScheduleAssignment> assignments,
  TaskSortOption sort,
) {
  if (assignments.isEmpty) return List<Object>.of(activeTasks);

  int dayKey(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

  bool goesBefore(ScheduleAssignment a, Task t) {
    if (t.isPinned ?? false) return false;
    switch (sort) {
      case TaskSortOption.dueDate:
        final due = t.dueDate;
        return due == null || dayKey(a.dueDate) < dayKey(due);
      case TaskSortOption.dueDateTime:
        final due = t.dueDate;
        return due == null || a.dueDate.isBefore(due);
      case TaskSortOption.priority:
        return a.priority > t.priority.index;
      case TaskSortOption.title:
      case TaskSortOption.dateCreated:
        return false;
    }
  }

  // With the priority sort, the highest priority assignment goes first.
  final queue = [...assignments];
  if (sort == TaskSortOption.priority) {
    queue.sort((a, b) {
      final byPriority = b.priority.compareTo(a.priority);
      return byPriority != 0 ? byPriority : a.dueDate.compareTo(b.dueDate);
    });
  }

  final result = <Object>[];
  var next = 0;
  for (final task in activeTasks) {
    while (next < queue.length && goesBefore(queue[next], task)) {
      result.add(queue[next++]);
    }
    result.add(task);
  }
  result.addAll(queue.skip(next));
  return result;
}
