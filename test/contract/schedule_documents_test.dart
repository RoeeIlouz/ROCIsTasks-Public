// Contract between ROCIs Tasks and ROCIs Schedule.
//
// schedule_documents.json is a copy of the fixture ROCIs Schedule generates
// from its own models (ROCIs-Schedule/test/contract/): the courses, events,
// semesters and assignments it stores. These tests read it the way this app
// does, through the Firestore REST API, so a format change on that side fails
// here instead of in users' calendars.
//
// tasks_documents.json goes the other way: what this app stores for a task,
// which ROCIs Schedule reads. Regenerate it with
//   flutter test test/contract --dart-define=UPDATE_CONTRACT=true
// and copy it to ROCIs-Schedule/test/contract/.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rocis_tasks/core/models/schedule_assignment.dart';
import 'package:rocis_tasks/core/services/schedule_firestore_service.dart';
import 'package:rocis_tasks/features/tasks/domain/models/task.dart';

const _update = bool.fromEnvironment('UPDATE_CONTRACT');
final _scheduleFile = File('test/contract/schedule_documents.json');
final _tasksFile = File('test/contract/tasks_documents.json');
final _siblingScheduleFile = File(
  '../ROCIs-Schedule/test/contract/schedule_documents.json',
);
final _siblingTasksFile = File(
  '../ROCIs-Schedule/test/contract/tasks_documents.json',
);

/// A file's text with line endings normalized: git may check the copies out
/// with CRLF on Windows.
String _text(File f) => f.readAsStringSync().replaceAll('\r\n', '\n');

/// A value as the Firestore REST API returns it.
Map<String, dynamic> _rest(Object? v) => switch (v) {
  null => {'nullValue': null},
  bool b => {'booleanValue': b},
  int i => {'integerValue': '$i'},
  double d => {'doubleValue': d},
  String s => {'stringValue': s},
  List l => {
    'arrayValue': {'values': l.map(_rest).toList()},
  },
  Map m => {
    'mapValue': {'fields': _restFields(m)},
  },
  _ => throw ArgumentError('Unexpected value $v'),
};

Map<String, dynamic> _restFields(Map m) => {
  for (final e in m.entries) e.key as String: _rest(e.value),
};

/// One stored document of [collection], decoded as this app decodes REST
/// responses.
Map<String, dynamic> _doc(
  Map<String, dynamic> contract,
  String collection,
  String id,
) => ScheduleFirestoreService.decodeFirestoreFields(
  _restFields((contract[collection] as Map)[id] as Map),
);

/// Timestamps (Firestore stores DateTime as one) as {"__timestamp": iso}.
Object? _jsonSafe(Object? v) {
  if (v is DateTime) return {'__timestamp': v.toIso8601String()};
  if (v is Map) {
    return {for (final e in v.entries) e.key as String: _jsonSafe(e.value)};
  }
  if (v is List) return v.map(_jsonSafe).toList();
  return v;
}

void main() {
  late Map<String, dynamic> contract;
  setUpAll(() {
    contract = jsonDecode(_scheduleFile.readAsStringSync());
  });

  test('the copy matches ROCIs Schedule when both repos are checked out', () {
    if (!_siblingScheduleFile.existsSync()) {
      markTestSkipped('ROCIs-Schedule is not next to this repo');
      return;
    }
    expect(
      _text(_scheduleFile),
      _text(_siblingScheduleFile),
      reason: 'Copy ROCIs-Schedule/test/contract/schedule_documents.json here.',
    );
  });

  test('assignments keep their course, lecture, priority and files', () {
    final a = ScheduleAssignment.fromMap(
      _doc(contract, 'assignments', 'a1'),
      course: _doc(contract, 'courses', 'c1'),
    );
    expect(a.id, 'a1');
    expect(a.courseId, 'c1');
    expect(a.courseName, 'פיזיקה 1');
    expect(a.courseCode, '10234');
    expect(a.color, const Color(0xFF3F51B5));
    expect(a.title, 'Problem set 4');
    expect(a.description, 'Questions 1-5');
    expect(a.dueDate, DateTime(2026, 12, 3, 23, 59));
    expect(a.isCompleted, isFalse);
    expect(a.priority, 2);
    expect(a.lectureEventId, 'e1');
    expect(a.lectureDate, DateTime(2026, 11, 30));
    expect(a.attachments.single.name, 'board.jpg');
    expect(a.attachments.single.size, 654321);
    expect(a.attachments.single.gzipped, isFalse);

    final done = ScheduleAssignment.fromMap(
      _doc(contract, 'assignments', 'a2'),
      course: _doc(contract, 'courses', 'c1'),
    );
    expect(done.isCompleted, isTrue);
    expect(done.priority, 0);
    expect(done.lectureEventId, isNull);
    expect(done.attachments, isEmpty);
  });

  test('a weekly class meets on its days within its semester', () {
    final e = SyncedScheduleEvent.fromMap(
      _doc(contract, 'events', 'e1'),
      courseMap: _doc(contract, 'courses', 'c1'),
      semesterMap: _doc(contract, 'semesters', 'sem-a'),
    );
    expect(e.title, 'Physics lecture');
    expect(e.courseName, 'פיזיקה 1');
    expect(e.location, 'Building 2, room 204');
    expect(e.typeIndex, 0);
    expect(e.recurring, isTrue);
    expect(e.daysOfWeek, [1, 3]);
    expect(e.color, const Color(0xFF3F51B5));
    expect(e.semesterId, 'sem-a');
    expect(e.semesterStartDate, DateTime(2026, 10, 18));
    expect(e.semesterEndDate, DateTime(2027, 1, 22));
    expect(e.occursOnDay(DateTime(2026, 12, 2)), isTrue); // Wednesday
    expect(e.occursOnDay(DateTime(2026, 12, 3)), isFalse); // Thursday
    expect(e.occursOnDay(DateTime(2027, 2, 1)), isFalse); // After semester
  });

  test("a one-time exam keeps its own color over the course's", () {
    final e = SyncedScheduleEvent.fromMap(
      _doc(contract, 'events', 'e2'),
      courseMap: _doc(contract, 'courses', 'c1'),
      semesterMap: _doc(contract, 'semesters', 'sem-a'),
    );
    expect(e.typeIndex, 1);
    expect(e.recurring, isFalse);
    expect(e.startTime, DateTime(2026, 12, 7, 9));
    expect(e.endTime, DateTime(2026, 12, 7, 12));
    expect(e.color, const Color(0xFFE53935));
    expect(e.occursOnDay(DateTime(2026, 12, 7)), isTrue);
  });

  test('stored tasks match the contract ROCIs Schedule reads', () {
    final open = Task(
      id: 't1',
      title: 'Read chapter 3',
      description: 'Pages 40-62',
      dueDate: DateTime(2026, 12, 3, 18),
      priority: TaskPriority.high,
    );
    final done = Task(
      id: 't2',
      title: 'Buy a calculator',
      isCompleted: true,
      priority: TaskPriority.low,
    );
    // Only the fields ROCIs Schedule reads: the rest may change freely.
    const read = ['id', 'title', 'description', 'dueDate', 'isCompleted',
      'priority', 'isDeleted'];
    Map<String, dynamic> stored(Task t) {
      final map = t.toFirestoreMap();
      return {for (final k in read) k: _jsonSafe(map[k])};
    }

    final documents = {
      'tasks': {'t1': stored(open), 't2': stored(done)},
    };
    if (_update) {
      _tasksFile.writeAsStringSync(
        '${const JsonEncoder.withIndent('  ').convert(documents)}\n',
      );
    }
    expect(
      documents,
      jsonDecode(_tasksFile.readAsStringSync()),
      reason:
          'The stored task format changed: update the contract (see the top '
          'of this file) and check ROCIs Schedule still reads it.',
    );
    if (_siblingTasksFile.existsSync()) {
      expect(
        _text(_tasksFile),
        _text(_siblingTasksFile),
        reason: 'Copy tasks_documents.json to ROCIs-Schedule/test/contract/.',
      );
    }
  });
}
