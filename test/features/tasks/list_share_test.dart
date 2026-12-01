import 'package:flutter_test/flutter_test.dart';
import 'package:rocis_tasks/features/tasks/domain/models/task.dart';
import 'package:rocis_tasks/features/tasks/services/task_share_service.dart';
import 'package:rocis_tasks/shared/ui/widgets/countdown_share_card.dart';

void main() {
  group('shared lists', () {
    test('only open, undeleted tasks are shared, at most 200', () {
      final tasks = [
        Task(id: 'a', title: 'Open'),
        Task(id: 'b', title: 'Done', isCompleted: true),
        Task(id: 'c', title: 'Deleted', isDeleted: true),
        for (var i = 0; i < 250; i++) Task(id: 'x$i', title: 'More $i'),
      ];
      final shared = TaskShareService.shareableTasks(tasks);
      expect(shared.first.id, 'a');
      expect(shared.length, TaskShareService.maxListTasks);
      expect(shared.any((t) => t.isCompleted || t.isDeleted == true), isFalse);
    });

    test('list links are told apart from single-task links', () {
      expect(
        TaskShareService.listIdOf(
          Uri.parse('https://tasks.rocisapps.com/share?list=abc123'),
        ),
        'abc123',
      );
      expect(
        TaskShareService.listIdOf(
          Uri.parse('https://tasks.rocisapps.com/share?id=abc123'),
        ),
        isNull,
      );
      expect(
        TaskShareService.listIdOf(
          Uri.parse('https://tasks.rocisapps.com/share?list='),
        ),
        isNull,
      );
    });

    test('a stored list becomes fresh, unfinished copies', () {
      final list = TaskShareService().parseList({
        'name': 'Groceries',
        'colorValue': 0xFF4CAF50,
        'iconCode': 123,
        'tasks': [
          {
            'title': 'Milk',
            'description': '2 liters',
            'priority': 2,
            'dueDate': null,
            'isGroceryList': true,
            'subTasks': [
              {'title': 'Oat', 'quantity': '1'},
            ],
          },
          {'title': 'Bread', 'priority': 0},
        ],
      });
      expect(list.name, 'Groceries');
      expect(list.colorValue, 0xFF4CAF50);
      expect(list.iconCode, 123);
      expect(list.tasks.map((t) => t.title), ['Milk', 'Bread']);
      final milk = list.tasks.first;
      expect(milk.priority, TaskPriority.high);
      expect(milk.isGroceryList, isTrue);
      expect(milk.isCompleted, isFalse);
      expect(milk.categoryId, isNull);
      expect(milk.subTasks!.single.isCompleted, isFalse);
      expect(list.tasks[0].id, isNot(list.tasks[1].id));
    });

    test('a malformed list is rejected', () {
      expect(() => TaskShareService().parseList('nope'), throwsStateError);
    });
  });

  test('countdown days follow the calendar date', () {
    final night = DateTime(2026, 12, 1, 23, 50);
    expect(daysUntil(DateTime(2026, 12, 2, 0, 5), night), 1);
    expect(daysUntil(DateTime(2026, 12, 1, 8), night), 0);
  });
}
