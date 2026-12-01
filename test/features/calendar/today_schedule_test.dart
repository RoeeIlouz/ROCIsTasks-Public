import 'package:flutter_test/flutter_test.dart';
import 'package:rocis_tasks/core/models/schedule_assignment.dart';
import 'package:rocis_tasks/core/services/schedule_bridge_service.dart';
import 'package:rocis_tasks/core/services/schedule_firestore_service.dart';
import 'package:rocis_tasks/features/calendar/presentation/widgets/today_schedule_strip.dart';
import 'package:rocis_tasks/features/categories/domain/models/category.dart';

// Wednesday 2 December 2026.
final _wed = DateTime(2026, 12, 2);

SyncedScheduleEvent _weekly(String id, int startHour, int endHour) =>
    SyncedScheduleEvent.fromMap(
      {
        'id': id,
        'title': 'Class $id',
        'startTime': DateTime(2026, 10, 19, startHour).toIso8601String(),
        'endTime': DateTime(2026, 10, 19, endHour).toIso8601String(),
        'daysOfWeek': '3',
        'recurring': 1,
      },
      semesterMap: {
        'startDate': '2026-10-18T00:00:00.000',
        'endDate': '2027-01-22T00:00:00.000',
      },
    );

ScheduleAssignment _assignment(DateTime due, {bool done = false}) =>
    ScheduleAssignment.fromMap({
      'id': 'a$due',
      'title': 'A',
      'dueDate': due.toIso8601String(),
      'isCompleted': done ? 1 : 0,
    });

void main() {
  group('TodayPlan', () {
    final events = [_weekly('late', 14, 16), _weekly('early', 10, 12)];

    test('before classes, the first class today is next', () {
      final plan = TodayPlan.from(
        events: events,
        assignments: const [],
        now: _wed.add(const Duration(hours: 8)),
      );
      expect(plan.lecture?.id, 'early');
      expect(plan.isNow, isFalse);
      expect(plan.lectureStart, DateTime(2026, 12, 2, 10));
    });

    test('during a class, that class is now and ends on time', () {
      final plan = TodayPlan.from(
        events: events,
        assignments: const [],
        now: _wed.add(const Duration(hours: 11)),
      );
      expect(plan.lecture?.id, 'early');
      expect(plan.isNow, isTrue);
      expect(plan.lectureEnd, DateTime(2026, 12, 2, 12));
    });

    test('between classes, the later one is next', () {
      final plan = TodayPlan.from(
        events: events,
        assignments: const [],
        now: _wed.add(const Duration(hours: 13)),
      );
      expect(plan.lecture?.id, 'late');
      expect(plan.isNow, isFalse);
    });

    test('after classes, only what is due today is left', () {
      final plan = TodayPlan.from(
        events: events,
        assignments: [
          _assignment(_wed.add(const Duration(hours: 23))),
          _assignment(_wed, done: true),
          _assignment(_wed.add(const Duration(days: 1))),
        ],
        now: _wed.add(const Duration(hours: 17)),
      );
      expect(plan.lecture, isNull);
      expect(plan.dueToday, 1);
      expect(plan.isEmpty, isFalse);
    });

    test('a day without classes or deadlines is empty', () {
      final plan = TodayPlan.from(
        events: events,
        assignments: const [],
        now: DateTime(2026, 12, 3, 9), // Thursday
      );
      expect(plan.isEmpty, isTrue);
    });
  });

  group('ScheduleBridgeService', () {
    test('event links carry the id and the session date', () {
      final uri = ScheduleBridgeService.eventUri(
        eventId: 'e 1',
        day: DateTime(2026, 12, 2, 15),
      );
      expect(uri.scheme, 'rocisschedule');
      expect(uri.host, 'event');
      expect(uri.queryParameters, {'id': 'e 1', 'date': '2026-12-02'});
    });

    test('a course name finds its category regardless of case and spaces', () {
      final categories = [
        Category(id: 'x', name: 'Work', colorValue: 0, iconCode: 0),
        Category(id: 'p', name: 'Physics  1', colorValue: 0, iconCode: 0),
      ];
      expect(
        ScheduleBridgeService.categoryIdForCourse(categories, ' physics 1 '),
        'p',
      );
      expect(
        ScheduleBridgeService.categoryIdForCourse(categories, 'Calculus'),
        isNull,
      );
      expect(ScheduleBridgeService.categoryIdForCourse(categories, ''), isNull);
    });
  });
}
