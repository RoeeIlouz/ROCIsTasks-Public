import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:rocis_tasks/core/services/subscription_service.dart';
import 'package:rocis_tasks/features/tasks/presentation/widgets/task_sort_filter_sheet.dart';
import 'package:rocis_tasks/features/tasks/presentation/providers/task_provider.dart';
import 'package:rocis_tasks/features/categories/domain/models/category.dart';
import 'package:rocis_tasks/shared/ui/theme/theme_service.dart';
import 'package:rocis_tasks/l10n/app_localizations.dart';

class MockTaskProvider extends Mock implements TaskProvider {}

class MockThemeService extends Mock implements ThemeService {}

class MockSubscriptionService extends Mock implements SubscriptionService {}

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  late MockTaskProvider mockTaskProvider;
  late MockThemeService mockThemeService;
  late MockSubscriptionService mockSubscriptionService;

  setUp(() {
    mockTaskProvider = MockTaskProvider();
    mockThemeService = MockThemeService();
    mockSubscriptionService = MockSubscriptionService();

    when(() => mockTaskProvider.categories).thenReturn([
      Category(
        id: 'cat-1',
        name: 'Work',
        colorValue: 0xFF2196F3,
        iconCode: 58835,
      ),
    ]);
    when(
      () => mockTaskProvider.currentSortOption,
    ).thenReturn(TaskSortOption.dueDate);
    when(
      () => mockTaskProvider.currentDateFilter,
    ).thenReturn(DateTimeFilterOption.all);
    when(() => mockTaskProvider.selectedCategoryIds).thenReturn([]);
    when(() => mockTaskProvider.showCompleted).thenReturn(true);
    when(() => mockTaskProvider.showUpcomingRecurring).thenReturn(true);
    when(() => mockTaskProvider.showScheduleAssignments).thenReturn(true);
    when(
      () => mockTaskProvider.scheduleAssignmentsPlacement,
    ).thenReturn(ScheduleAssignmentsPlacement.top);
    when(() => mockTaskProvider.searchQuery).thenReturn('');
    when(() => mockThemeService.useGlassmorphism).thenReturn(false);
    when(() => mockThemeService.glassPreviewActive).thenReturn(false);
    when(() => mockThemeService.glassActive(any())).thenReturn(false);
    when(() => mockThemeService.useMaterialTheme).thenReturn(true);
    when(() => mockThemeService.isDarkMode).thenReturn(false);
    when(() => mockSubscriptionService.isPremium).thenReturn(true);
  });

  Widget buildTestWidget() {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<TaskProvider>.value(value: mockTaskProvider),
        ChangeNotifierProvider<ThemeService>.value(value: mockThemeService),
        ChangeNotifierProvider<SubscriptionService>.value(
          value: mockSubscriptionService,
        ),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: Stack(children: [TaskSortFilterSheet()])),
      ),
    );
  }

  testWidgets(
    'renders sort pills (Date, Date & Time, Priority, Title, Created Date)',
    (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Date'), findsWidgets);
      expect(find.text('Date & Time'), findsOneWidget);
      expect(find.text('Priority'), findsOneWidget);
      expect(find.text('Title'), findsOneWidget);
      expect(find.text('Created Date'), findsOneWidget);
    },
  );

  testWidgets('tapping Date & Time sort pill calls setSortOption', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    final dateTimePill = find.text('Date & Time');
    await tester.tap(dateTimePill);
    await tester.pumpAndSettle();

    verify(
      () => mockTaskProvider.setSortOption(TaskSortOption.dueDateTime),
    ).called(1);
  });

  testWidgets('tapping priority sort pill calls setSortOption', (tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    final priorityPill = find.text('Priority');
    await tester.tap(priorityPill);
    await tester.pumpAndSettle();

    verify(
      () => mockTaskProvider.setSortOption(TaskSortOption.priority),
    ).called(1);
  });

  testWidgets(
    'shows Reset All button when active filters exist and calls resetAllFilters',
    (tester) async {
      when(() => mockTaskProvider.selectedCategoryIds).thenReturn(['cat-1']);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      final resetButton = find.text('Reset All');
      expect(resetButton, findsOneWidget);

      await tester.tap(resetButton);
      await tester.pumpAndSettle();

      verify(() => mockTaskProvider.resetAllFilters()).called(1);
    },
  );

  testWidgets('assignments switch and position call the provider', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    Future<void> tapText(String text) async {
      final finder = find.text(text);
      await tester.scrollUntilVisible(
        finder,
        80,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tapText('Below');
    verify(
      () => mockTaskProvider.setScheduleAssignmentsPlacement(
        ScheduleAssignmentsPlacement.bottom,
      ),
    ).called(1);

    await tapText('Mixed in');
    verify(
      () => mockTaskProvider.setScheduleAssignmentsPlacement(
        ScheduleAssignmentsPlacement.mixed,
      ),
    ).called(1);

    await tapText('Show ROCIs Schedule assignments');
    verify(
      () => mockTaskProvider.toggleShowScheduleAssignments(false),
    ).called(1);
  });

  testWidgets('position choice is hidden while assignments are off', (
    tester,
  ) async {
    when(() => mockTaskProvider.showScheduleAssignments).thenReturn(false);
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Below'), findsNothing);
    expect(find.text('Reset All'), findsOneWidget);
  });
}
