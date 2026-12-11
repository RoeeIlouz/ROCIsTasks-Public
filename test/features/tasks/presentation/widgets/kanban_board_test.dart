import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:rocis_tasks/core/services/schedule_firestore_service.dart';
import 'package:rocis_tasks/features/calendar/presentation/providers/schedule_assignments_provider.dart';
import 'package:rocis_tasks/features/tasks/domain/models/task.dart';
import 'package:rocis_tasks/features/tasks/domain/models/sub_task.dart';
import 'package:rocis_tasks/features/categories/domain/models/category.dart';
import 'package:rocis_tasks/features/tasks/presentation/providers/task_provider.dart';
import 'package:rocis_tasks/features/tasks/presentation/widgets/kanban/kanban_board_view.dart';
import 'package:rocis_tasks/features/tasks/presentation/widgets/kanban/kanban_column.dart';
import 'package:rocis_tasks/shared/ui/theme/theme_service.dart';
import 'package:rocis_tasks/shared/ui/theme/app_theme.dart';
import 'package:rocis_tasks/core/services/subscription_service.dart';
import 'package:rocis_tasks/core/services/security_service.dart';
import 'package:rocis_tasks/l10n/app_localizations.dart';

class MockTaskProvider extends Mock implements TaskProvider {}

class MockThemeService extends Mock implements ThemeService {}

class MockSubscriptionService extends Mock implements SubscriptionService {}

class MockPrivateModeService extends Mock implements PrivateModeService {}

class FakeTask extends Fake implements Task {}

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  setUpAll(() {
    registerFallbackValue(FakeTask());
    registerFallbackValue(TaskPriority.medium);
  });

  late MockTaskProvider mockTaskProvider;
  late MockThemeService mockThemeService;
  late MockSubscriptionService mockSubscriptionService;
  late MockPrivateModeService mockPrivateModeService;

  final sampleCategory = Category(
    id: 'cat-1',
    name: 'Work',
    colorValue: 0xFF2196F3,
    iconCode: 0,
  );

  final sampleTodoTask = Task(
    id: 'task-1',
    title: 'Future Backlog Task',
    description: 'Some details',
    priority: TaskPriority.low,
    categoryId: 'cat-1',
    categoryIds: ['cat-1'],
    dueDate: DateTime.now().add(const Duration(days: 5)),
    subTasks: [
      SubTask(title: 'Subtask 1', isCompleted: true),
      SubTask(title: 'Subtask 2', isCompleted: false),
    ],
  );

  final sampleInFocusTask = Task(
    id: 'task-2',
    title: 'Today Task',
    priority: TaskPriority.high,
    categoryId: 'cat-1',
    categoryIds: ['cat-1'],
    dueDate: DateTime.now(),
  );

  final sampleDoneTask = Task(
    id: 'task-3',
    title: 'Done Task',
    priority: TaskPriority.medium,
    isCompleted: true,
  );

  setUp(() {
    mockTaskProvider = MockTaskProvider();
    mockThemeService = MockThemeService();
    mockSubscriptionService = MockSubscriptionService();
    mockPrivateModeService = MockPrivateModeService();

    when(
      () => mockTaskProvider.tasks,
    ).thenReturn([sampleTodoTask, sampleInFocusTask, sampleDoneTask]);
    when(
      () => mockTaskProvider.allTasks,
    ).thenReturn([sampleTodoTask, sampleInFocusTask, sampleDoneTask]);
    when(() => mockTaskProvider.categories).thenReturn([sampleCategory]);
    when(
      () => mockTaskProvider.getCategoryById('cat-1'),
    ).thenReturn(sampleCategory);
    when(
      () => mockTaskProvider.getCategoryById(any(that: isNot('cat-1'))),
    ).thenReturn(null);
    when(() => mockTaskProvider.isLoading).thenReturn(false);
    when(() => mockTaskProvider.showScheduleAssignments).thenReturn(true);
    when(
      () => mockTaskProvider.scheduleAssignmentsPlacement,
    ).thenReturn(ScheduleAssignmentsPlacement.top);
    when(() => mockTaskProvider.searchQuery).thenReturn('');
    when(
      () => mockTaskProvider.currentDateFilter,
    ).thenReturn(DateTimeFilterOption.all);
    when(() => mockTaskProvider.errorMessage).thenReturn(null);
    when(
      () => mockTaskProvider.toggleTaskCompletion(any()),
    ).thenAnswer((_) async => true);
    when(() => mockTaskProvider.updateTask(any())).thenAnswer((_) async {});
    when(
      () => mockTaskProvider.addTask(
        any(),
        any(),
        any(),
        any(),
        any(),
        categoryIds: any(named: 'categoryIds'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => mockTaskProvider.addTask(any(), any(), any(), any(), any()),
    ).thenAnswer((_) async {});

    when(() => mockThemeService.useGlassmorphism).thenReturn(true);

    when(() => mockThemeService.glassPreviewActive).thenReturn(false);

    when(() => mockThemeService.glassActive(any())).thenReturn(true);
    when(() => mockThemeService.useMaterialTheme).thenReturn(false);
    when(() => mockThemeService.useCustomSeedColor).thenReturn(false);
    when(() => mockThemeService.customSeedColorValue).thenReturn(null);

    when(() => mockSubscriptionService.isPremium).thenReturn(true);
    when(() => mockPrivateModeService.hasPin).thenReturn(false);
  });

  Widget buildTestWidget() {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<TaskProvider>.value(value: mockTaskProvider),
        ChangeNotifierProvider<ScheduleAssignmentsProvider>(
          create: (_) =>
              ScheduleAssignmentsProvider(ScheduleFirestoreService()),
        ),
        ChangeNotifierProvider<ThemeService>.value(value: mockThemeService),
        ChangeNotifierProvider<SubscriptionService>.value(
          value: mockSubscriptionService,
        ),
        ChangeNotifierProvider<PrivateModeService>.value(
          value: mockPrivateModeService,
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: KanbanBoardView()),
      ),
    );
  }

  testWidgets(
    'renders KanbanBoardView with Status columns (To Do, In Focus, Done)',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.byType(KanbanBoardView), findsOneWidget);
      expect(find.byType(KanbanColumn), findsNWidgets(3));
      expect(find.text('To Do'), findsOneWidget);
      expect(find.text('In Focus'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);

      expect(find.text('Future Backlog Task'), findsOneWidget);
      expect(find.text('Today Task'), findsOneWidget);
      expect(find.text('Done Task'), findsOneWidget);
    },
  );

  testWidgets(
    'switches grouping mode to Priority and shows High, Medium, Low columns',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Tap Priority grouping chip
      final priorityChip = find.text('Priority');
      expect(priorityChip, findsOneWidget);
      await tester.tap(priorityChip);
      await tester.pumpAndSettle();

      expect(find.text('High Priority'), findsOneWidget);
      expect(find.text('Medium Priority'), findsOneWidget);
      expect(find.text('Low Priority'), findsOneWidget);
    },
  );

  testWidgets('switches grouping mode to Category and shows Category columns', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // Tap Category grouping chip
    final categoryChip = find.text('Category');
    expect(categoryChip, findsOneWidget);
    await tester.tap(categoryChip);
    await tester.pumpAndSettle();

    expect(find.text('Work'), findsAtLeastNWidgets(1));
    expect(find.text('Uncategorized'), findsOneWidget);
  });

  testWidgets('toggling checkmark on KanbanCard toggles task completion', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // Find the check icon in Done Task and tap it
    final doneCheck = find.byIcon(Icons.check);
    expect(doneCheck, findsOneWidget);

    await tester.tap(doneCheck);
    await tester.pumpAndSettle();

    verify(
      () => mockTaskProvider.toggleTaskCompletion(sampleDoneTask),
    ).called(1);
  });

  testWidgets('renders subtasks indicator on KanbanCard', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // sampleTodoTask has 2 subtasks, 1 completed -> "1/2"
    expect(find.text('1/2'), findsOneWidget);
  });

  testWidgets(
    'quick inline card addition in To Do column creates task via taskProvider',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Tap the "+ New Task" bottom button on the first column (To Do)
      final newTaskButtons = find.text('New Task');
      expect(newTaskButtons, findsWidgets);
      await tester.tap(newTaskButtons.first);
      await tester.pumpAndSettle();

      // The inline textfield should now be displayed
      final textField = find.byType(TextField);
      expect(textField, findsOneWidget);

      // Enter a task title and tap 'Add'
      await tester.enterText(textField, 'New Backlog Item');
      await tester.pumpAndSettle();

      final addButton = find.widgetWithText(ElevatedButton, 'Add');
      expect(addButton, findsOneWidget);
      await tester.tap(addButton);
      await tester.pumpAndSettle();

      // Verify task was added
      verify(
        () => mockTaskProvider.addTask(
          'New Backlog Item',
          any(),
          any(),
          any(),
          any(),
        ),
      ).called(1);
    },
  );

  testWidgets(
    'renders category accent stripe on KanbanCard when task has category',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Find Container widgets with width 3.5 representing the vertical category accent stripe
      final stripeFinder = find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.constraints?.maxWidth == 3.5 &&
            widget.constraints?.minWidth == 3.5,
      );
      expect(stripeFinder, findsWidgets);
    },
  );

  testWidgets(
    'dropping task into To Do keeps dueDate and retains task in To Do column',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Today Task has dueDate = now
      final todayDateBefore = sampleInFocusTask.dueDate;
      expect(todayDateBefore, isNotNull);

      // Find the KanbanColumn for 'todo' and simulate onTaskDropped
      final kanbanColumns = tester
          .widgetList<KanbanColumn>(find.byType(KanbanColumn))
          .toList();
      final todoColumn = kanbanColumns.firstWhere((col) => col.id == 'todo');

      // Call onTaskDropped with sampleInFocusTask
      todoColumn.onTaskDropped(sampleInFocusTask);
      await tester.pumpAndSettle();

      // Ensure dueDate was kept completely intact
      expect(sampleInFocusTask.dueDate, equals(todayDateBefore));

      // After dropping, sampleInFocusTask is categorized in To Do column
      final updatedColumns = tester
          .widgetList<KanbanColumn>(find.byType(KanbanColumn))
          .toList();
      final updatedTodoColumn = updatedColumns.firstWhere(
        (col) => col.id == 'todo',
      );
      expect(updatedTodoColumn.tasks.any((t) => t.id == 'task-2'), isTrue);
    },
  );
}
