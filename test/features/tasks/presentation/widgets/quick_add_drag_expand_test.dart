import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:rocis_tasks/core/services/auth_service.dart';
import 'package:rocis_tasks/core/services/subscription_service.dart';
import 'package:rocis_tasks/features/categories/domain/models/category.dart';
import 'package:rocis_tasks/features/tasks/presentation/providers/task_provider.dart';
import 'package:rocis_tasks/features/tasks/presentation/screens/add_task_screen.dart';
import 'package:rocis_tasks/features/tasks/presentation/widgets/quick_add_task_bottom_sheet.dart';
import 'package:rocis_tasks/l10n/app_localizations.dart';
import 'package:rocis_tasks/shared/ui/theme/theme_service.dart';

class MockTaskProvider extends Mock implements TaskProvider {}

class MockThemeService extends Mock implements ThemeService {}

class MockSubscriptionService extends Mock implements SubscriptionService {}

class MockAuthService extends Mock implements AuthService {}

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  late MockTaskProvider taskProvider;
  late MockThemeService themeService;
  late MockSubscriptionService subscriptionService;
  late MockAuthService authService;

  setUp(() {
    taskProvider = MockTaskProvider();
    themeService = MockThemeService();
    subscriptionService = MockSubscriptionService();
    authService = MockAuthService();

    when(() => themeService.use24HourFormat).thenReturn(true);
    when(() => themeService.isDarkMode).thenReturn(false);
    when(() => themeService.useGlassmorphism).thenReturn(true);
    when(() => themeService.glassPreviewActive).thenReturn(false);
    when(() => themeService.glassActive(any())).thenReturn(true);
    when(() => themeService.useMaterialTheme).thenReturn(true);
    when(() => themeService.autoRemoveNlpDates).thenReturn(true);
    when(() => subscriptionService.isPremium).thenReturn(true);
    when(() => taskProvider.categories).thenReturn([
      Category(
        id: 'cat_1',
        name: 'General',
        colorValue: 0xFF2196F3,
        iconCode: 1,
      ),
    ]);
  });

  Future<void> openSheet(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<TaskProvider>.value(value: taskProvider),
          ChangeNotifierProvider<ThemeService>.value(value: themeService),
          ChangeNotifierProvider<SubscriptionService>.value(
            value: subscriptionService,
          ),
          ChangeNotifierProvider<AuthService>.value(value: authService),
        ],
        child: MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en', '')],
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => const QuickAddTaskBottomSheet(),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('dragging the handle up opens the full screen with the title', (
    tester,
  ) async {
    await openSheet(tester);
    await tester.enterText(find.byType(TextField).first, 'Buy milk');
    await tester.pump();

    await tester.drag(
      find.byKey(QuickAddTaskBottomSheet.dragHandleKey),
      const Offset(0, -150),
    );
    await tester.pumpAndSettle();

    expect(find.byType(QuickAddTaskBottomSheet), findsNothing);
    expect(find.byType(AddTaskScreen), findsOneWidget);
    expect(find.text('Buy milk'), findsOneWidget);
  });

  testWidgets('a short drag up snaps back and keeps the sheet', (tester) async {
    await openSheet(tester);

    await tester.timedDrag(
      find.byKey(QuickAddTaskBottomSheet.dragHandleKey),
      const Offset(0, -20),
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();

    expect(find.byType(QuickAddTaskBottomSheet), findsOneWidget);
    expect(find.byType(AddTaskScreen), findsNothing);
  });

  testWidgets('dragging the handle down dismisses the sheet', (tester) async {
    await openSheet(tester);

    await tester.drag(
      find.byKey(QuickAddTaskBottomSheet.dragHandleKey),
      const Offset(0, 200),
    );
    await tester.pumpAndSettle();

    expect(find.byType(QuickAddTaskBottomSheet), findsNothing);
    expect(find.byType(AddTaskScreen), findsNothing);
  });
}
