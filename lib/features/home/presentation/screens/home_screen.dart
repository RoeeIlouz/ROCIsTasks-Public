import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:rocis_tasks/features/home/presentation/screens/web_home_screen.dart';
import 'package:rocis_tasks/features/calendar/presentation/screens/calendar_screen.dart';
import 'package:rocis_tasks/features/categories/presentation/screens/categories_screen.dart';
import 'package:rocis_tasks/features/tasks/presentation/screens/add_task_screen.dart';
import 'package:rocis_tasks/features/tasks/domain/models/task.dart';
import 'package:rocis_tasks/features/tasks/presentation/screens/task_detail_screen.dart';
import 'package:rocis_tasks/features/tasks/presentation/screens/task_list_screen.dart';
import 'package:rocis_tasks/features/tasks/presentation/screens/task_qr_scanner_screen.dart';
import 'package:rocis_tasks/features/tasks/presentation/widgets/task_sort_filter_sheet.dart';
import 'package:rocis_tasks/features/home/presentation/screens/settings_screen.dart';
import 'package:rocis_tasks/features/tasks/presentation/widgets/quick_add_task_bottom_sheet.dart';
import 'package:rocis_tasks/features/home/presentation/screens/app_guide_screen.dart';
import 'package:rocis_tasks/features/auth/presentation/screens/security_settings_screen.dart';
import 'package:home_widget/home_widget.dart' as hw;
import 'package:provider/provider.dart';
import 'package:rocis_tasks/features/calendar/presentation/providers/calendar_provider.dart';
import 'package:rocis_tasks/features/calendar/presentation/providers/schedule_assignments_provider.dart';
import 'package:rocis_tasks/features/calendar/presentation/screens/schedule_assignments_screen.dart';
import 'package:rocis_tasks/core/services/review_prompt_service.dart';
import 'package:rocis_tasks/core/services/notification_service.dart';
import 'package:rocis_tasks/core/services/schedule_bridge_service.dart';
import 'dart:async';
import 'package:rocis_tasks/l10n/app_localizations.dart';
import 'package:rocis_tasks/features/tasks/presentation/providers/task_provider.dart';
import 'package:rocis_tasks/core/services/connectivity_service.dart';
import 'package:rocis_tasks/core/utils/icon_utils.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:rocis_tasks/shared/ui/widgets/glass_container.dart';
import 'package:rocis_tasks/shared/ui/theme/theme_service.dart';
import 'package:rocis_tasks/shared/ui/widgets/easter_egg_spinner.dart';
import 'package:rocis_tasks/features/tasks/presentation/widgets/kanban/kanban_board_view.dart';
import 'package:rocis_tasks/core/services/subscription_service.dart';
import 'package:rocis_tasks/features/home/presentation/widgets/cookie_consent_banner.dart';
import 'package:rocis_tasks/shared/ui/widgets/sync_status_badge.dart';
import 'package:rocis_tasks/features/home/presentation/widgets/fab_speed_dial.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  late final PageController _pageController;
  StreamSubscription? _notificationActionSubscription;
  bool _isSearching = false;
  bool _isBoardView = false;
  final GlobalKey _fabKey = GlobalKey();
  final TextEditingController _searchController = TextEditingController();

  // Widget channel for receiving deep links from Android
  static const _widgetChannel = MethodChannel('com.rocisapps.tasks/widget');

  // Track last handled URI to prevent duplicate handling
  String? _lastHandledUri;
  DateTime? _lastHandledTime;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex);

    if (!kIsWeb) {
      // Handle Click Intents from Home Widgets (HomeWidget plugin)
      hw.HomeWidget.initiallyLaunchedFromHomeWidget().then(_handleWidgetLaunch);
      hw.HomeWidget.widgetClicked.listen(_handleWidgetLaunch);

      // Handle widget deep links via method channel (for fill-in intents)
      _widgetChannel.setMethodCallHandler(_handleWidgetMethodCall);

      // A rocistasks:// link (from ROCIs Schedule) that cold-started the app.
      _widgetChannel
          .invokeMethod<String>('getInitialLink')
          .then((link) {
            if (!mounted || link == null) return;
            _handleWidgetLaunch(Uri.tryParse(link));
          })
          .catchError((_) {});
    }

    // Handle Notification Actions
    _notificationActionSubscription = NotificationService().onAction.listen((
      action,
    ) {
      if (action == 'add_task') {
        _navigateToAddTask();
      }
    });
  }

  Future<dynamic> _handleWidgetMethodCall(MethodCall call) async {
    // Widget method call handled
    if (call.method == 'onWidgetClick') {
      final uriString = call.arguments as String?;
      if (uriString != null) {
        final uri = Uri.tryParse(uriString);
        if (uri != null) {
          _handleWidgetLaunch(uri);
        }
      }
    }
    return null;
  }

  Future<void> _openFabMenu(bool useGlass, AppLocalizations l10n) async {
    final action = await showFabSpeedDial<_FabAction>(
      context: context,
      fabKey: _fabKey,
      useGlass: useGlass,
      actions: [
        if (!kIsWeb)
          FabSpeedDialAction(
            value: _FabAction.scanQr,
            icon: Icons.qr_code_scanner_rounded,
            label: l10n.scanQrCode,
          ),
        FabSpeedDialAction(
          value: _FabAction.categories,
          icon: Icons.dashboard_customize_outlined,
          label: l10n.categories,
        ),
        FabSpeedDialAction(
          value: _FabAction.newTask,
          icon: Icons.edit_rounded,
          label: l10n.newTask,
        ),
      ],
    );
    if (!mounted || action == null) return;
    switch (action) {
      case _FabAction.newTask:
        _showQuickAddTask();
      case _FabAction.scanQr:
        TaskQrScannerScreen.open(context);
      case _FabAction.categories:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const CategoriesScreen()),
        );
    }
  }

  void _toggleSearch() {
    setState(() {
      if (_isSearching) {
        _searchController.clear();
        Provider.of<TaskProvider>(context, listen: false).setSearchQuery('');
      }
      _isSearching = !_isSearching;
    });
  }

  void _navigateToAddTask({
    String? initialTitle,
    String? initialDescription,
    DateTime? initialDueDate,
    TaskPriority? initialPriority,
    String? initialCategoryId,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddTaskScreen(
          initialTitle: initialTitle,
          initialDescription: initialDescription,
          initialDueDate: initialDueDate,
          initialPriority: initialPriority,
          initialCategoryId: initialCategoryId,
        ),
        fullscreenDialog: true,
      ),
    );
  }

  void _showQuickAddTask() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const QuickAddTaskBottomSheet(),
    );
  }

  /// A widget checkbox on a ROCIs Schedule assignment: mark it done there.
  Future<void> _completeAssignmentFromWidget(String assignmentId) async {
    final provider = Provider.of<ScheduleAssignmentsProvider>(
      context,
      listen: false,
    );
    final taskProvider = Provider.of<TaskProvider>(context, listen: false);
    if (!provider.hasLoaded) await provider.load();
    for (var i = 0; i < 40 && provider.isLoading; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    final matches = provider.items.where(
      (a) => a.id == assignmentId && !a.isCompleted,
    );
    if (matches.isEmpty) return;
    await provider.setCompleted(matches.first, true);
    taskProvider.updateAllWidgets();
  }

  Future<void> _completeFromWidget(String taskId) async {
    final taskProvider = Provider.of<TaskProvider>(context, listen: false);
    try {
      if (taskId.startsWith('sa:')) {
        await _completeAssignmentFromWidget(taskId.substring(3));
        return;
      }
      // On a cold start the tasks may still be loading.
      for (var i = 0; i < 40 && taskProvider.isLoading; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      final task = taskProvider.getTaskById(taskId);
      // The app is about to return to the home screen; no rating sheet now.
      ReviewPromptService().suppressFor(const Duration(seconds: 10));
      if (task != null && !task.isCompleted) {
        await taskProvider.toggleTaskCompletion(task);
      }
    } finally {
      try {
        await _widgetChannel.invokeMethod('finishWidgetAction');
      } catch (_) {}
    }
  }

  /// rocistasks://add_task, from the widgets and from ROCIs Schedule.
  ///
  /// ROCIs Schedule sends its assignment's id: when this app already lists
  /// that assignment (signed in to Schedule too), it opens it instead of
  /// making a copy. A course name picks, or creates, that course's category.
  Future<void> _handleAddTaskLink(Uri uri) async {
    final params = uri.queryParameters;
    final assignmentId = params['assignmentId'];
    if (assignmentId != null && assignmentId.isNotEmpty) {
      final assignments = Provider.of<ScheduleAssignmentsProvider>(
        context,
        listen: false,
      );
      if (!assignments.hasLoaded) await assignments.load();
      for (var i = 0; i < 40 && assignments.isLoading; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      if (!mounted) return;
      if (assignments.items.any((a) => a.id == assignmentId)) {
        final messenger = ScaffoldMessenger.of(context);
        final message = AppLocalizations.of(context)!.scheduleAssignmentAlreadyListed;
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ScheduleAssignmentsScreen()),
        );
        messenger.showSnackBar(
          SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
        );
        return;
      }
    }

    final dueDateStr = params['dueDate'];
    final priorityStr = params['priority']?.toLowerCase();
    final categoryId = await _categoryForCourse(params['category']);
    if (!mounted) return;
    _navigateToAddTask(
      initialTitle: params['title'],
      initialDescription: params['notes'] ?? params['description'],
      initialDueDate: dueDateStr == null ? null : DateTime.tryParse(dueDateStr),
      initialPriority: TaskPriority.values
          .where((p) => p.name.toLowerCase() == priorityStr)
          .firstOrNull,
      initialCategoryId: categoryId,
    );
  }

  /// The category for a course sent from ROCIs Schedule: an existing one with
  /// its name, else a new one when the plan allows another category.
  Future<String?> _categoryForCourse(String? courseName) async {
    final name = courseName?.trim() ?? '';
    if (name.isEmpty) return null;
    final tasks = Provider.of<TaskProvider>(context, listen: false);
    for (var i = 0; i < 40 && tasks.isLoading; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    final existing = ScheduleBridgeService.categoryIdForCourse(
      tasks.categories,
      name,
    );
    if (existing != null || !tasks.canAddCategory) return existing;
    try {
      await tasks.addCategory(
        name,
        Colors.indigo.toARGB32(),
        Icons.school_rounded.codePoint,
      );
    } catch (_) {
      return null;
    }
    return ScheduleBridgeService.categoryIdForCourse(tasks.categories, name);
  }

  void _handleWidgetLaunch(Uri? uri) {
    if (uri == null) return;

    // Prevent duplicate handling of the same URI within 1 second
    final now = DateTime.now();
    final uriString = uri.toString();
    if (_lastHandledUri == uriString &&
        _lastHandledTime != null &&
        now.difference(_lastHandledTime!).inMilliseconds < 1000) {
      // Ignoring duplicate widget launch
      return;
    }
    _lastHandledUri = uriString;
    _lastHandledTime = now;

    // Widget launch with uri handled

    if (uri.host == 'add_task') {
      unawaited(_handleAddTaskLink(uri));
      return;
    }

    if (uri.host == 'open_kanban' ||
        uri.path.contains('open_kanban') ||
        uri.host == 'kanban') {
      _onItemTapped(0);
      setState(() {
        _isBoardView = true;
      });
      return;
    }

    // Widget checkboxes: complete here (the running app owns the task store),
    // then let Android return to the home screen.
    if (uri.host == 'complete') {
      final taskId = uri.queryParameters['id'];
      if (taskId != null) _completeFromWidget(taskId);
      return;
    }

    // Widget "Get Pro" buttons and premium overlays.
    if (uri.host == 'paywall') {
      Provider.of<SubscriptionService>(
        context,
        listen: false,
      ).showPaywall(source: PaywallSource.widget);
      return;
    }

    // task_item is what the agenda widgets send for a row tap.
    if (uri.host == 'task_detail' || uri.host == 'task_item') {
      final taskId = uri.queryParameters['id'];
      if (taskId != null && taskId.startsWith('sa:')) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ScheduleAssignmentsScreen()),
        );
        return;
      }
      if (taskId != null) {
        final taskProvider = Provider.of<TaskProvider>(context, listen: false);
        // Look up by id, not in the filtered list: the task may be hidden by
        // the active search/category/date filters.
        final task = taskProvider.getTaskById(taskId);
        if (task != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => TaskDetailScreen(task: task),
            ),
          );
        }
      }
      return;
    }

    // Calendar tab; the FullCalendar widget adds ?date=yyyy-MM-dd for a tapped
    // day, handled together with the legacy selected_date parameter below.
    final dateStr =
        uri.queryParameters['date'] ?? uri.queryParameters['selected_date'];
    if (uri.host == 'calendar' && dateStr == null) {
      _onItemTapped(1);
      return;
    }
    if (dateStr != null) {
      try {
        final date = DateTime.parse(dateStr);
        _onItemTapped(1);

        WidgetsBinding.instance.addPostFrameCallback((_) {
          final calendarProvider = Provider.of<CalendarProvider>(
            context,
            listen: false,
          );
          calendarProvider.setSelectedDate(date);
        });
      } catch (e) {
        // Error parsing date from widget
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _searchController.dispose();
    _notificationActionSubscription?.cancel();
    super.dispose();
  }

  void _onPageChanged(int index) {
    if (_currentIndex != index) {
      HapticFeedback.selectionClick();
      setState(() {
        _currentIndex = index;
      });
    }
    if (index == 0) {
      Provider.of<TaskProvider>(
        context,
        listen: false,
      ).syncGoogleTasksToLocal();
    }
  }

  void _onItemTapped(int index) {
    if (_currentIndex != index) {
      HapticFeedback.selectionClick();
    }
    if (_isSearching) {
      setState(() {
        _isSearching = false;
        _searchController.clear();
      });
      Provider.of<TaskProvider>(context, listen: false).setSearchQuery('');
    }
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 350),
      curve: Curves.fastOutSlowIn,
    );
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('HomeScreen: build called');
    return Stack(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            debugPrint(
              'HomeScreen LayoutBuilder: maxWidth = ${constraints.maxWidth}',
            );
            if (constraints.maxWidth >= 950) {
              debugPrint('HomeScreen: rendering WebHomeScreen');
              return const WebHomeScreen();
            }
            debugPrint('HomeScreen: rendering MobileHomeScreen');
            return _buildMobileHomeScreen(context);
          },
        ),
        // Cookie consent banner on Web — self-managing visibility
        if (kIsWeb)
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: CookieConsentBanner(),
          ),
      ],
    );
  }

  Widget _buildMobileHomeScreen(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final themeService = Provider.of<ThemeService>(context);
    final taskProvider = Provider.of<TaskProvider>(context);
    final subscriptionService = Provider.of<SubscriptionService>(context);
    final useGlass = themeService.glassActive(subscriptionService.isPremium);

    if (taskProvider.taskToEdit != null) {
      final task = taskProvider.taskToEdit!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        taskProvider.clearTaskToEdit();
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => AddTaskScreen(task: task)),
        );
      });
    }

    // Show security prompt when private task/category is created without security
    if (taskProvider.showSecurityPrompt) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        taskProvider.clearSecurityPrompt();
        _showSecurityPromptDialog(context, l10n);
      });
    }

    final isSelectionMode = taskProvider.isSelectionMode && _currentIndex == 0;

    return Scaffold(
      extendBody: true,
      appBar: isSelectionMode
          ? AppBar(
              backgroundColor: theme.colorScheme.primaryContainer,
              leading: IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                icon: const Icon(Icons.close),
                onPressed: taskProvider.clearSelection,
              ),
              title: Text(
                '${taskProvider.selectedCount} ${l10n.tasks}',
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.push_pin_outlined),
                  tooltip: l10n.pinTask,
                  onPressed: taskProvider.toggleSelectedTasksPin,
                ),
                IconButton(
                  icon: const Icon(Icons.dashboard_customize_outlined),
                  tooltip: l10n.category,
                  onPressed: () {
                    _showBulkCategoryPicker(context, taskProvider);
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: l10n.delete,
                  onPressed: () =>
                      _showBulkDeleteConfirmation(context, taskProvider, l10n),
                ),
                const SizedBox(width: 8),
              ],
            )
          : AppBar(
              title: _isSearching && _currentIndex == 0
                  ? TextField(
                      controller: _searchController,
                      autofocus: true,
                      style: GoogleFonts.outfit(fontSize: 16),
                      decoration: InputDecoration(
                        hintText: l10n.searchTasksHint,
                        border: InputBorder.none,
                        hintStyle: GoogleFonts.outfit(
                          color: theme.disabledColor.withValues(alpha: 0.5),
                        ),
                      ),
                      onChanged: (value) {
                        Provider.of<TaskProvider>(
                          context,
                          listen: false,
                        ).setSearchQuery(value);
                      },
                    )
                  // Scale down instead of truncating when the actions leave
                  // little room (e.g. "המשימות שלי").
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _currentIndex == 0
                                  ? (_isBoardView
                                        ? l10n.boardView
                                        : l10n.myTasks)
                                  : _currentIndex == 1
                                  ? l10n.calendar
                                  : l10n.settings,
                              style: GoogleFonts.outfit(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SyncErrorDot(),
                      ],
                    ),
              // Thin line while syncing; offline has its own banner below.
              bottom: const SyncProgressLine(),
              leadingWidth: _currentIndex == 0 ? 96 : null,
              leading: _currentIndex == 0
                  ? Row(
                      children: [
                        IconButton(
                          icon: Icon(
                            _isBoardView
                                ? Icons.view_list_rounded
                                : Icons.view_kanban_outlined,
                          ),
                          tooltip: _isBoardView
                              ? l10n.listView
                              : l10n.boardView,
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            setState(() {
                              _isBoardView = !_isBoardView;
                            });
                          },
                        ),
                        IconButton(
                          tooltip: _isSearching
                              ? MaterialLocalizations.of(
                                  context,
                                ).closeButtonTooltip
                              : MaterialLocalizations.of(
                                  context,
                                ).searchFieldLabel,
                          icon: Icon(_isSearching ? Icons.close : Icons.search),
                          onPressed: _toggleSearch,
                        ),
                      ],
                    )
                  : null,
              actions: [
                if (_currentIndex == 0) ...[
                  IconButton(
                    // A dot says some setting is off its default, so tasks
                    // or assignments may be hidden.
                    icon: Badge(
                      smallSize: 8,
                      isLabelVisible: hasActiveTaskFilters(taskProvider),
                      child: const Icon(Icons.filter_alt_outlined),
                    ),
                    tooltip: l10n.sortAndFilter,
                    onPressed: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (context) => const TaskSortFilterSheet(),
                      );
                    },
                  ),
                  if (taskProvider.showMyTasksGuideShortcut)
                    IconButton(
                      icon: const Icon(Icons.help_outline_rounded),
                      tooltip: l10n.appGuide,
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const AppGuideScreen(),
                          ),
                        );
                      },
                    ),
                ],
                const SizedBox(width: 8),
              ],
            ),
      body: Column(
        children: [
          Consumer<ConnectivityService>(
            builder: (context, connectivity, child) {
              if (connectivity.isOnline) return const SizedBox.shrink();
              return Material(
                color: Theme.of(context).colorScheme.errorContainer,
                child: InkWell(
                  onTap: () => connectivity.refresh(),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 16,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.cloud_off_rounded,
                          size: 16,
                          color: Theme.of(context).colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          l10n.offlineMode,
                          style: TextStyle(
                            color: Theme.of(
                              context,
                            ).colorScheme.onErrorContainer,
                            fontWeight: FontWeight.w500,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          Icons.refresh_rounded,
                          size: 14,
                          color: Theme.of(
                            context,
                          ).colorScheme.onErrorContainer.withValues(alpha: 0.7),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          Expanded(
            child: PageView(
              controller: _pageController,
              onPageChanged: _onPageChanged,
              physics: const BouncingScrollPhysics(),
              children: [
                _isBoardView ? const KanbanBoardView() : const TaskListView(),
                const CalendarScreen(),
                const SettingsScreen(),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: _currentIndex == 0 || _currentIndex == 1
          ? EasterEggSpinner(
              child: GlassContainer(
                key: _fabKey,
                borderRadius: BorderRadius.circular(16),
                elevation: 4.0,
                color: useGlass
                    ? theme.colorScheme.primary.withValues(alpha: 0.15)
                    : theme.colorScheme.primary,
                opacity: 0.15,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      // My Tasks: speed dial (new task, scan QR, categories).
                      if (_currentIndex == 0) {
                        _openFabMenu(useGlass, l10n);
                        return;
                      }
                      HapticFeedback.lightImpact();
                      _showQuickAddTask();
                    },
                    onLongPress: () {
                      HapticFeedback.mediumImpact();
                      _navigateToAddTask();
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.add_rounded,
                            color: useGlass
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onPrimary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l10n.newTask,
                            style: GoogleFonts.outfit(
                              fontWeight: FontWeight.bold,
                              color: useGlass
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.onPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            )
          : null,
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(left: 16, right: 16, bottom: 12),
          child: GlassContainer(
            borderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildNavItem(
                    0,
                    Icons.task_alt_outlined,
                    Icons.task_alt,
                    l10n.tasks,
                    theme,
                  ),
                  _buildNavItem(
                    1,
                    Icons.calendar_month_outlined,
                    Icons.calendar_month,
                    l10n.calendar,
                    theme,
                  ),
                  _buildNavItem(
                    2,
                    Icons.settings_outlined,
                    Icons.settings,
                    l10n.settings,
                    theme,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    int index,
    IconData icon,
    IconData selectedIcon,
    String label,
    ThemeData theme,
  ) {
    final isSelected = _currentIndex == index;

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _onItemTapped(index),
          borderRadius: BorderRadius.circular(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? theme.colorScheme.primary.withValues(alpha: 0.15)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      isSelected ? selectedIcon : icon,
                      color: isSelected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      size: 24,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.w500,
                      color: isSelected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showSecurityPromptDialog(BuildContext context, AppLocalizations l10n) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.lock_outline, size: 48),
        title: Text(l10n.enableSecurity),
        content: Text(l10n.enableSecurityDescription),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.notNow),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const SecuritySettingsScreen(),
                ),
              );
            },
            child: Text(l10n.setUp),
          ),
        ],
      ),
    );
  }

  void _showBulkDeleteConfirmation(
    BuildContext context,
    TaskProvider provider,
    AppLocalizations l10n,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteTaskTitle),
        content: Text(
          '${l10n.deleteTaskConfirmation} (${provider.selectedCount} ${l10n.tasks})',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () {
              provider.deleteSelectedTasks();
              Navigator.pop(context);
            },
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
  }

  void _showBulkCategoryPicker(BuildContext context, TaskProvider provider) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              AppLocalizations.of(context)!.filterByCategory,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: provider.categories.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return ListTile(
                      leading: const Icon(Icons.no_accounts_outlined),
                      title: Text(AppLocalizations.of(context)!.noCategory),
                      onTap: () {
                        provider.moveSelectedTasksToCategory(null);
                        Navigator.pop(context);
                      },
                    );
                  }
                  final category = provider.categories[index - 1];
                  return ListTile(
                    leading: Icon(
                      IconUtils.getIconData(category.iconCode),
                      color: Color(category.colorValue),
                    ),
                    title: Text(category.name),
                    onTap: () {
                      provider.moveSelectedTasksToCategory(category.id);
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _FabAction { newTask, scanQr, categories }
