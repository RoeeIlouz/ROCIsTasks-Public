import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:rocis_tasks/core/services/auth_service.dart';
import 'package:rocis_tasks/core/models/schedule_assignment.dart';
import 'package:rocis_tasks/core/utils/drawer_state_store.dart';
import 'package:rocis_tasks/features/calendar/presentation/providers/schedule_assignments_provider.dart';
import 'package:rocis_tasks/features/tasks/utils/schedule_assignments_view.dart';
import 'package:rocis_tasks/features/tasks/presentation/providers/task_provider.dart';
import 'package:rocis_tasks/features/calendar/presentation/providers/calendar_provider.dart';
import 'package:rocis_tasks/features/tasks/presentation/widgets/task_tile.dart';
import 'package:rocis_tasks/features/calendar/presentation/widgets/today_schedule_strip.dart';
import 'package:rocis_tasks/features/calendar/presentation/widgets/schedule_assignments_section.dart';
import 'package:rocis_tasks/features/tasks/presentation/widgets/task_skeleton.dart';
import 'package:rocis_tasks/features/tasks/presentation/screens/add_task_screen.dart';
import 'package:rocis_tasks/features/tasks/presentation/screens/task_detail_screen.dart';
import 'package:rocis_tasks/l10n/app_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:rocis_tasks/features/categories/domain/models/category.dart';
import 'package:rocis_tasks/features/tasks/domain/models/task.dart';
import 'package:rocis_tasks/features/tasks/domain/models/sub_task.dart';
import 'package:intl/intl.dart';
import 'package:rocis_tasks/shared/ui/ui_kit.dart';

class TaskListView extends StatefulWidget {
  const TaskListView({super.key});

  @override
  State<TaskListView> createState() => _TaskListViewState();
}

class _TaskListViewState extends State<TaskListView> {
  bool _isCompletedExpanded = false;
  bool _isUpcomingExpanded = false;
  bool _drawersRestored = false;
  bool _hasInitiallyAnimated = false;
  bool _dismissedGoogleTasksWarning = false;

  @override
  void initState() {
    super.initState();
    _restoreDrawers();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _hasInitiallyAnimated = true;
        });
      }
    });
  }

  /// Opens the Upcoming and Completed drawers the way they were left.
  Future<void> _restoreDrawers() async {
    final upcoming = await DrawerStateStore.load(
      DrawerStateStore.upcomingRecurring,
    );
    final completed = await DrawerStateStore.load(DrawerStateStore.completed);
    if (!mounted) return;
    setState(() {
      _isUpcomingExpanded = upcoming ?? _isUpcomingExpanded;
      _isCompletedExpanded = completed ?? _isCompletedExpanded;
      _drawersRestored = true;
    });
  }

  Future<void> _createTemplateTask(
    BuildContext context,
    TaskProvider provider, {
    required String title,
    required String description,
    required TaskPriority priority,
    required List<String> subTaskTitles,
    bool isGroceryList = false,
    DateTime? dueDate,
  }) async {
    HapticFeedback.mediumImpact();
    final subTasks = subTaskTitles.map((t) => SubTask(title: t)).toList();
    await provider.addTask(
      title,
      description,
      dueDate,
      priority,
      null,
      subTasks: subTasks,
      isGroceryList: isGroceryList,
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.templateTaskCreated(title),
          ),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Widget _buildStarterTemplates(
    BuildContext context,
    TaskProvider provider,
    AppLocalizations l10n,
    ThemeData theme,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Row(
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                size: 16,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 6),
              Text(
                l10n.templateStarterTitle,
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildTemplateCard(
                context,
                title: l10n.templateGroceryTitle,
                desc: l10n.templateGroceryDesc,
                icon: Icons.shopping_basket_rounded,
                color: Colors.orangeAccent,
                onTap: () => _createTemplateTask(
                  context,
                  provider,
                  title: '🛒 ${l10n.templateGroceryTitle}',
                  description: l10n.templateGroceryDesc,
                  priority: TaskPriority.medium,
                  isGroceryList: true,
                  subTaskTitles: [
                    l10n.tplGroceryProduce,
                    l10n.tplGroceryDairy,
                    l10n.tplGroceryBakery,
                    l10n.tplGroceryPantry,
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _buildTemplateCard(
                context,
                title: l10n.templateWorkTitle,
                desc: l10n.templateWorkDesc,
                icon: Icons.rocket_launch_rounded,
                color: Colors.blueAccent,
                onTap: () => _createTemplateTask(
                  context,
                  provider,
                  title: '💻 ${l10n.templateWorkTitle}',
                  description: l10n.templateWorkDesc,
                  priority: TaskPriority.high,
                  dueDate: DateTime.now().add(const Duration(hours: 4)),
                  subTaskTitles: [
                    l10n.tplWorkSprint,
                    l10n.tplWorkTop3,
                    l10n.tplWorkStandup,
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _buildTemplateCard(
                context,
                title: l10n.templateRoutineTitle,
                desc: l10n.templateRoutineDesc,
                icon: Icons.wb_sunny_rounded,
                color: Colors.amber,
                onTap: () => _createTemplateTask(
                  context,
                  provider,
                  title: '🌅 ${l10n.templateRoutineTitle}',
                  description: l10n.templateRoutineDesc,
                  priority: TaskPriority.low,
                  subTaskTitles: [
                    l10n.tplRoutineWater,
                    l10n.tplRoutineStretch,
                    l10n.tplRoutinePlan,
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _buildTemplateCard(
                context,
                title: l10n.templateStudyTitle,
                desc: l10n.templateStudyDesc,
                icon: Icons.school_rounded,
                color: Colors.tealAccent.shade700,
                onTap: () => _createTemplateTask(
                  context,
                  provider,
                  title: '📚 ${l10n.templateStudyTitle}',
                  description: l10n.templateStudyDesc,
                  priority: TaskPriority.medium,
                  subTaskTitles: [
                    l10n.tplStudyRead,
                    l10n.tplStudyPractice,
                    l10n.tplStudyFlashcards,
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTemplateCard(
    BuildContext context, {
    required String title,
    required String desc,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: GlassContainer(
        borderRadius: BorderRadius.circular(16),
        padding: const EdgeInsets.all(14),
        child: SizedBox(
          width: 170,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                desc,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCelebrationBanner(
    BuildContext context,
    AppLocalizations l10n,
    ThemeData theme,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassContainer(
        borderRadius: BorderRadius.circular(16),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.celebration_rounded,
                color: Colors.green,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.allCaughtUpToday,
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.allCaughtUpSubtitle,
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskItem(
    BuildContext context,
    dynamic task,
    TaskProvider provider, {
    bool animated = false,
    int index = 0,
  }) {
    final categoryIds = task.categoryIds.isNotEmpty
        ? task.categoryIds
        : (task.categoryId != null ? [task.categoryId!] : []);
    final categories = categoryIds
        .map((id) => provider.getCategoryById(id))
        .where((c) => c != null)
        .cast<Category>()
        .toList();
    final isSelectionMode = provider.isSelectionMode;
    final isSelected = provider.selectedTaskIds.contains(task.id);

    final tile = Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TaskTile(
        task: task,
        categories: categories,
        isSelected: isSelected,
        isSelectionMode: isSelectionMode,
        onToggle: () => provider.toggleTaskCompletion(task),
        onDelete: () => provider.deleteTask(task.id),
        onLongPress: () {
          HapticFeedback.mediumImpact();
          provider.toggleTaskSelection(task.id);
        },
        onTap: () {
          if (isSelectionMode) {
            provider.toggleTaskSelection(task.id);
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => TaskDetailScreen(
                  task: task,
                  category: categories.isNotEmpty ? categories.first : null,
                ),
              ),
            );
          }
        },
      ),
    );

    if (!animated) return tile;

    return AnimationConfiguration.staggeredList(
      position: index,
      duration: const Duration(milliseconds: 250),
      child: SlideAnimation(
        verticalOffset: 30.0,
        child: FadeInAnimation(child: tile),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final authService = Provider.of<AuthService>(context);
    final isGoogleTasksExpired =
        authService.isGoogleTasksTokenExpired && !_dismissedGoogleTasksWarning;
    final theme = Theme.of(context);
    final showUpcomingSetting = context.select<TaskProvider, bool>(
      (p) => p.showUpcomingRecurring,
    );
    final assignmentPrefs = context
        .select<
          TaskProvider,
          ({
            bool visible,
            ScheduleAssignmentsPlacement placement,
            DateTimeFilterOption date,
            String search,
            TaskSortOption sort,
          })
        >(
          (p) => (
            visible: p.showScheduleAssignments,
            placement: p.scheduleAssignmentsPlacement,
            date: p.currentDateFilter,
            search: p.searchQuery,
            sort: p.currentSortOption,
          ),
        );
    // Only needed to mix assignments in among the tasks; the drawer watches
    // the provider itself.
    final mixedAssignments =
        assignmentPrefs.visible &&
            assignmentPrefs.placement == ScheduleAssignmentsPlacement.mixed
        ? visibleScheduleAssignments(
            context.watch<ScheduleAssignmentsProvider?>()?.pending ?? const [],
            dateFilter: assignmentPrefs.date,
            searchQuery: assignmentPrefs.search,
            now: DateTime.now(),
          )
        : const <ScheduleAssignment>[];

    return Selector<TaskProvider, ({List tasks, bool isLoading})>(
      selector: (_, provider) =>
          (tasks: provider.tasks, isLoading: provider.isLoading),
      builder: (context, data, _) {
        final tasks = data.tasks;
        final isLoading = data.isLoading;
        final taskProvider = Provider.of<TaskProvider>(context, listen: false);

        if (taskProvider.errorMessage != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && taskProvider.errorMessage != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(taskProvider.errorMessage!),
                  backgroundColor: Theme.of(context).colorScheme.error,
                  behavior: SnackBarBehavior.floating,
                ),
              );
              taskProvider.clearError();
            }
          });
        }

        Widget mainContent;
        // Assignments go below or among the active tasks only when there is
        // a task list to sit in; otherwise their drawer stays above.
        var drawerOnTop = true;
        var drawerInList = false;

        if (isLoading) {
          mainContent = const Expanded(child: TaskListSkeleton());
        } else if (tasks.isEmpty) {
          int todayCompletedCount = 0;
          try {
            todayCompletedCount = taskProvider.allTasks.where((t) {
              if (!t.isCompleted) return false;
              if (t.completedAt == null) return false;
              final now = DateTime.now();
              return t.completedAt!.year == now.year &&
                  t.completedAt!.month == now.month &&
                  t.completedAt!.day == now.day;
            }).length;
          } catch (_) {
            todayCompletedCount = 0;
          }

          final isInboxZero = todayCompletedCount > 0;

          mainContent = Expanded(
            child: Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GlassContainer(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 32,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: isInboxZero
                                  ? const Color(
                                      0xFF10B981,
                                    ).withValues(alpha: 0.14)
                                  : theme.colorScheme.primary.withValues(
                                      alpha: 0.12,
                                    ),
                              shape: BoxShape.circle,
                              boxShadow: isInboxZero
                                  ? [
                                      BoxShadow(
                                        color: const Color(
                                          0xFF10B981,
                                        ).withValues(alpha: 0.25),
                                        blurRadius: 20,
                                        spreadRadius: 2,
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Icon(
                              isInboxZero
                                  ? Icons.verified_rounded
                                  : Icons.checklist_rtl_rounded,
                              size: 56,
                              color: isInboxZero
                                  ? const Color(0xFF10B981)
                                  : theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            isInboxZero
                                ? l10n.allCaughtUpToday
                                : l10n.noTasksYet,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.outfit(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          if (isInboxZero) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFF10B981,
                                ).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(
                                    0xFF10B981,
                                  ).withValues(alpha: 0.3),
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                '✨ $todayCompletedCount ${l10n.tasks} completed today',
                                style: GoogleFonts.outfit(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF10B981),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Text(
                            isInboxZero
                                ? l10n.allCaughtUpSubtitle
                                : l10n.emptyStateSubtitle,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: 0.65,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          FilledButton.icon(
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const AddTaskScreen(),
                                  fullscreenDialog: true,
                                ),
                              );
                            },
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              backgroundColor: isInboxZero
                                  ? const Color(0xFF10B981)
                                  : null,
                            ),
                            icon: const Icon(Icons.add_rounded, size: 20),
                            label: Text(
                              l10n.createFirstTask,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    _buildStarterTemplates(context, taskProvider, l10n, theme),
                  ],
                ),
              ),
            ),
          );
        } else {
          final activeTasks = tasks
              .where((t) => !(t.isCompleted as bool))
              .toList();
          final completedTasks = tasks
              .where((t) => t.isCompleted as bool)
              .toList();
          final upcomingRecurringTasks = taskProvider.upcomingRecurringTasks;
          final placement = assignmentPrefs.placement;
          drawerOnTop = placement == ScheduleAssignmentsPlacement.top;
          drawerInList = placement == ScheduleAssignmentsPlacement.bottom;
          final activeItems = placement == ScheduleAssignmentsPlacement.mixed
              ? mixScheduleAssignments(
                  activeTasks.cast<Task>(),
                  mixedAssignments,
                  assignmentPrefs.sort,
                )
              : activeTasks.cast<Object>();
          final isAllCaughtUp =
              activeItems.isEmpty && completedTasks.isNotEmpty;

          final showUpcomingTile =
              showUpcomingSetting && upcomingRecurringTasks.isNotEmpty;
          final showCompletedTile = completedTasks.isNotEmpty;
          final headerCount = isAllCaughtUp ? 1 : 0;
          final activeCount = activeItems.length;
          final assignmentsCount = drawerInList ? 1 : 0;
          final upcomingCount = showUpcomingTile ? 1 : 0;
          final completedCount = showCompletedTile ? 1 : 0;
          final totalItems =
              headerCount +
              activeCount +
              assignmentsCount +
              upcomingCount +
              completedCount;

          mainContent = Expanded(
            child: ListView.builder(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 100),
              addRepaintBoundaries: true,
              itemCount: totalItems,
              itemBuilder: (context, index) {
                if (isAllCaughtUp && index == 0) {
                  return _buildCelebrationBanner(context, l10n, theme);
                }

                final taskIndex = index - headerCount;
                if (taskIndex < activeCount) {
                  final item = activeItems[taskIndex];
                  if (item is ScheduleAssignment) {
                    return ScheduleAssignmentTaskTile(
                      key: ValueKey('mixed-assignment-${item.id}'),
                      assignment: item,
                    );
                  }
                  final task = item as Task;
                  final shouldAnimate = !_hasInitiallyAnimated && !kIsWeb;
                  return _buildTaskItem(
                    context,
                    task,
                    taskProvider,
                    animated: shouldAnimate,
                    index: taskIndex,
                  );
                }

                var footerIndex = taskIndex - activeCount;
                if (drawerInList) {
                  if (footerIndex == 0) {
                    return const ScheduleAssignmentsSection(embedded: true);
                  }
                  footerIndex -= 1;
                }
                if (showUpcomingTile && footerIndex == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: GlassContainer(
                      borderRadius: BorderRadius.circular(16),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      child: Theme(
                        data: theme.copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          key: ValueKey('upcoming-drawer-$_drawersRestored'),
                          initiallyExpanded: _isUpcomingExpanded,
                          onExpansionChanged: (expanded) {
                            HapticFeedback.lightImpact();
                            setState(() {
                              _isUpcomingExpanded = expanded;
                            });
                            DrawerStateStore.save(
                              DrawerStateStore.upcomingRecurring,
                              expanded,
                            );
                          },
                          leading: Icon(
                            Icons.update_rounded,
                            color: theme.colorScheme.primary,
                            size: 20,
                          ),
                          title: Text(
                            l10n.upcomingRecurringTasksHeader(
                              upcomingRecurringTasks.length,
                            ),
                            style: GoogleFonts.outfit(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          children: upcomingRecurringTasks
                              .map(
                                (t) => _buildUpcomingRecurringItem(
                                  context,
                                  t,
                                  l10n,
                                  theme,
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ),
                  );
                }

                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: GlassContainer(
                    borderRadius: BorderRadius.circular(16),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    child: Theme(
                      data: theme.copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        key: ValueKey('completed-drawer-$_drawersRestored'),
                        initiallyExpanded: _isCompletedExpanded,
                        onExpansionChanged: (expanded) {
                          HapticFeedback.lightImpact();
                          setState(() {
                            _isCompletedExpanded = expanded;
                          });
                          DrawerStateStore.save(
                            DrawerStateStore.completed,
                            expanded,
                          );
                        },
                        leading: Icon(
                          Icons.check_circle_rounded,
                          color: theme.colorScheme.primary,
                          size: 20,
                        ),
                        title: Text(
                          l10n.completedTasksHeader(completedTasks.length),
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        children: completedTasks
                            .map(
                              (t) => _buildTaskItem(context, t, taskProvider),
                            )
                            .toList(),
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        }

        return Column(
          children: [
            if (isGoogleTasksExpired)
              _buildGoogleTasksWarning(context, l10n, authService),
            if (!isLoading) const TodayScheduleStrip(),
            if (!isLoading && drawerOnTop) const ScheduleAssignmentsSection(),
            mainContent,
          ],
        );
      },
    );
  }

  Widget _buildGoogleTasksWarning(
    BuildContext context,
    AppLocalizations l10n,
    AuthService authService,
  ) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: GlassContainer(
        padding: const EdgeInsets.all(12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.error.withValues(alpha: 0.3),
        ),
        child: Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: theme.colorScheme.error,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.googleTasksDisconnected,
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.googleTasksDisconnectedSubtitle,
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: () async {
                final success = await authService.linkGoogleTasks();
                if (success && context.mounted) {
                  final calendarProvider = Provider.of<CalendarProvider>(
                    context,
                    listen: false,
                  );
                  calendarProvider.resetTokenExpiredState();
                  calendarProvider.loadEvents();
                  final taskProvider = Provider.of<TaskProvider>(
                    context,
                    listen: false,
                  );
                  taskProvider.syncGoogleTasksToLocal();
                }
              },
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
              child: Text(
                l10n.reconnect,
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
            IconButton(
              icon: Icon(
                Icons.close,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              tooltip: AppLocalizations.of(context)!.dismissAction,
              onPressed: () {
                setState(() {
                  _dismissedGoogleTasksWarning = true;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUpcomingRecurringItem(
    BuildContext context,
    Task task,
    AppLocalizations l10n,
    ThemeData theme,
  ) {
    final dateFormat = DateFormat.yMMMd().add_jm();
    final dueDateStr = task.dueDate != null
        ? dateFormat.format(task.dueDate!)
        : '';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: GlassContainer(
        borderRadius: BorderRadius.circular(12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Icon(
              Icons.repeat_rounded,
              color: theme.colorScheme.primary,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    task.title,
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  if (dueDateStr.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      dueDateStr,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.65,
                        ),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                l10n.upcomingRecurringBadge,
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
