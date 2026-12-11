import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:rocis_tasks/core/models/schedule_assignment.dart';
import 'package:rocis_tasks/core/services/schedule_bridge_service.dart';
import 'package:rocis_tasks/core/services/schedule_firestore_service.dart';
import 'package:rocis_tasks/core/utils/app_date_formats.dart';
import 'package:rocis_tasks/core/utils/bidi_utils.dart';
import 'package:rocis_tasks/features/calendar/presentation/providers/calendar_provider.dart';
import 'package:rocis_tasks/features/calendar/presentation/providers/schedule_assignments_provider.dart';
import 'package:rocis_tasks/features/calendar/presentation/screens/schedule_assignments_screen.dart';
import 'package:rocis_tasks/l10n/app_localizations.dart';
import 'package:rocis_tasks/shared/ui/theme/theme_service.dart';
import 'package:rocis_tasks/shared/ui/widgets/glass_container.dart';

/// Today's class and what is due, from ROCIs Schedule.
@immutable
class TodayPlan {
  const TodayPlan({
    this.lecture,
    this.lectureStart,
    this.lectureEnd,
    this.isNow = false,
    this.dueToday = 0,
  });

  /// The class going on now, else the next one today.
  final SyncedScheduleEvent? lecture;

  /// Its start and end today (a weekly class keeps its first date's times).
  final DateTime? lectureStart;
  final DateTime? lectureEnd;

  /// Whether [lecture] is going on at the moment.
  final bool isNow;

  /// Unfinished assignments due today.
  final int dueToday;

  bool get isEmpty => lecture == null && dueToday == 0;

  static DateTime _onDay(DateTime day, DateTime time) =>
      DateTime(day.year, day.month, day.day, time.hour, time.minute);

  static TodayPlan from({
    required List<SyncedScheduleEvent> events,
    required List<ScheduleAssignment> assignments,
    required DateTime now,
  }) {
    final today = DateTime(now.year, now.month, now.day);
    SyncedScheduleEvent? best;
    DateTime? bestStart;
    DateTime? bestEnd;
    for (final e in events) {
      if (!e.occursOnDay(today)) continue;
      final start = _onDay(today, e.startTime);
      var end = _onDay(today, e.endTime);
      if (!end.isAfter(start)) end = start.add(const Duration(hours: 1));
      if (!end.isAfter(now)) continue; // Over already.
      if (bestStart == null || start.isBefore(bestStart)) {
        best = e;
        bestStart = start;
        bestEnd = end;
      }
    }
    final due = assignments.where(
      (a) =>
          !a.isCompleted &&
          a.dueDate.year == today.year &&
          a.dueDate.month == today.month &&
          a.dueDate.day == today.day,
    );
    return TodayPlan(
      lecture: best,
      lectureStart: bestStart,
      lectureEnd: bestEnd,
      isNow: bestStart != null && !bestStart.isAfter(now),
      dueToday: due.length,
    );
  }
}

/// A one-line "today" summary above the task list for ROCIs Schedule users:
/// the class going on now or next, and how many assignments are due today.
/// Hidden when Schedule is turned off in the calendar or nothing is left.
class TodayScheduleStrip extends StatelessWidget {
  const TodayScheduleStrip({super.key});

  @override
  Widget build(BuildContext context) {
    // Absent providers (some screens in tests, a trimmed web shell) mean
    // there is no schedule to show.
    final calendar = context.watch<CalendarProvider?>();
    final assignments = context.watch<ScheduleAssignmentsProvider?>();
    if (calendar == null || assignments == null) {
      return const SizedBox.shrink();
    }
    if (!calendar.showRocisSchedule) return const SizedBox.shrink();
    final now = DateTime.now();
    final plan = TodayPlan.from(
      events: calendar.scheduleEvents,
      assignments: assignments.items,
      now: now,
    );
    if (plan.isEmpty) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final use24h = context.watch<ThemeService?>()?.use24HourFormat ?? false;
    final time = AppDateFormats.time(context, use24h: use24h);
    final lecture = plan.lecture;
    final color = lecture?.color ?? theme.colorScheme.primary;
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.65);

    String? lectureLine;
    if (lecture != null) {
      final title = lecture.title.isNotEmpty
          ? lecture.title
          : lecture.courseName;
      lectureLine = plan.isNow
          ? l10n.todayClassNow(title, time.format(plan.lectureEnd!))
          : l10n.todayClassNext(title, time.format(plan.lectureStart!));
    }

    void openAssignments() {
      HapticFeedback.lightImpact();
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const ScheduleAssignmentsScreen()),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: GlassContainer(
        tintColor: color,
        borderRadius: BorderRadius.circular(16),
        padding: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          // Without a class to open, the strip leads to what is due.
          onTap: lecture == null
              ? (plan.dueToday > 0 ? openAssignments : null)
              : () {
                  HapticFeedback.lightImpact();
                  ScheduleBridgeService.openScheduleEvent(
                    eventId: lecture.id,
                    day: now,
                  );
                },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Icon(
                  plan.isNow ? Icons.school_rounded : Icons.schedule_rounded,
                  size: 20,
                  color: color,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (lectureLine != null)
                        Text(
                          lectureLine,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textDirection: BidiUtils.of(context, lectureLine),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      if (lecture != null && lecture.location.isNotEmpty)
                        Text(
                          lecture.location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: muted,
                          ),
                        ),
                      if (lecture == null)
                        Text(
                          l10n.todayNoMoreClasses,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
                if (plan.dueToday > 0) ...[
                  const SizedBox(width: 8),
                  // Its own tap target, so it opens the assignments even
                  // when the rest of the strip opens the class.
                  Material(
                    color: theme.colorScheme.error.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: openAssignments,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Text(
                          l10n.todayAssignmentsDue(plan.dueToday),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
