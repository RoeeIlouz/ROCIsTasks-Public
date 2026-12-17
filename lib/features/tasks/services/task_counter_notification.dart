import 'package:rocis_tasks/core/models/schedule_assignment.dart';
import 'package:rocis_tasks/l10n/app_localizations.dart';

/// One ROCIs Schedule assignment as a line of the task counter notification,
/// in the same shape as a task line: "priority • Course: Title".
String assignmentCounterLine(ScheduleAssignment a, AppLocalizations l10n) {
  final priority = a.priority >= 2
      ? l10n.high
      : (a.priority <= 0 ? l10n.low : l10n.medium);
  final course = a.courseName.trim();
  final title = a.title.trim();
  final label = course.isEmpty
      ? (title.isNotEmpty ? title : l10n.noTitle)
      : (title.isEmpty ? course : '$course: $title');
  return [priority, label].join(' • ');
}

/// Text of the task counter notification: the drawer lines and the summary.
///
/// Tasks come first, then assignments under their own header, with a blank
/// line between the two sections. [total] is the number shown on the icon.
class TaskCounterNotificationText {
  const TaskCounterNotificationText({
    required this.lines,
    required this.summary,
    required this.total,
  });

  final List<String> lines;
  final String summary;
  final int total;

  factory TaskCounterNotificationText.build({
    required List<String> taskLines,
    required List<String> assignmentLines,
    required AppLocalizations l10n,
  }) {
    final taskCount = taskLines.length;
    final assignmentCount = assignmentLines.length;
    final taskHeader = taskCount > 0
        ? l10n.notificationTasksSummary(taskCount)
        : null;
    final assignmentHeader = assignmentCount > 0
        ? l10n.scheduleAssignmentsSection('$assignmentCount')
        : null;

    return TaskCounterNotificationText(
      lines: [
        ?taskHeader,
        ...taskLines,
        if (taskHeader != null && assignmentHeader != null) '',
        ?assignmentHeader,
        ...assignmentLines,
      ],
      summary: [
        ?taskHeader,
        ?assignmentHeader,
      ].join(' · '),
      total: taskCount + assignmentCount,
    );
  }
}
