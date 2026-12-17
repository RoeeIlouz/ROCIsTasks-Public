import 'dart:convert';
import 'package:flutter/foundation.dart' hide Category;
import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import 'package:rocis_tasks/core/models/schedule_assignment.dart';
import 'package:rocis_tasks/core/services/widget_category_colors.dart';
import 'package:rocis_tasks/features/tasks/domain/models/task.dart';
import 'package:rocis_tasks/features/categories/domain/models/category.dart';
import 'package:rocis_tasks/shared/ui/ui_kit.dart';

/// Service responsible for preparing and updating Task Widget data
class TaskWidgetService {
  static String? _cachedChartPath;
  static String? _cachedChartKey;

  /// Invalidate cached chart image path
  static void invalidateChartCache() {
    _cachedChartPath = null;
    _cachedChartKey = null;
  }

  /// The inner ring: one slice per course, sized by its open assignments and
  /// drawn in the course's color. Largest course first.
  @visibleForTesting
  static List<ChartSlice> assignmentChartSlices(
    List<ScheduleAssignment> assignments,
  ) {
    final counts = <String, int>{};
    final colors = <String, Color>{};
    for (final a in assignments) {
      if (a.isCompleted) continue;
      counts[a.courseId] = (counts[a.courseId] ?? 0) + 1;
      colors.putIfAbsent(a.courseId, () => a.color);
    }
    final slices = [
      for (final e in counts.entries) ChartSlice(e.value, colors[e.key]!),
    ];
    slices.sort((a, b) => b.value.compareTo(a.value));
    return slices;
  }

  /// Standardized task data structure for widget consumption
  static Map<String, dynamic> _serializeTaskForWidget(
    Task task,
    Category? category,
    List<String> categoryColors,
  ) {
    try {
      return {
        'id': task.id,
        'title': task.title.isNotEmpty ? task.title : 'Untitled Task',
        'priority': task.priority.name,
        'category_name': category?.name ?? '',
        'category_color': category != null
            ? _formatColorForWidget(category.colorValue)
            : '',
        'category_colors': categoryColors,
        'dueDate': task.dueDate != null
            ? formatDateForDisplay(task.dueDate!)
            : '',
        'dueDateIso': task.dueDate?.toIso8601String() ?? '',
        'isCompleted': task.isCompleted,
        'isPinned': task.isPinned ?? false,
        'categoryId': task.categoryId ?? '',
      };
    } catch (e) {
      // Silent error handling - return fallback data
      return {
        'id': task.id,
        'title': 'Error loading task',
        'priority': 'medium',
        'category_name': '',
        'category_color': '',
        'dueDate': '',
        'dueDateIso': '',
        'isCompleted': false,
      };
    }
  }

  /// A ROCIs Schedule assignment as a task-list row. The "sa:" id tells the
  /// app to finish it in ROCIs Schedule when its checkbox is tapped.
  static Map<String, dynamic> _serializeAssignmentForWidget(
    ScheduleAssignment a,
  ) {
    final color = _formatColorForWidget(a.color.toARGB32());
    return {
      'id': 'sa:${a.id}',
      'title': a.title.isNotEmpty ? a.title : 'Untitled Task',
      'priority': a.priority >= 2
          ? 'high'
          : (a.priority <= 0 ? 'low' : 'medium'),
      'category_name': a.courseName.isNotEmpty ? a.courseName : a.courseCode,
      'category_color': color,
      'category_colors': [color],
      'dueDate': formatDateForDisplay(a.dueDate),
      'dueDateIso': a.dueDate.toIso8601String(),
      'isCompleted': false,
      'isPinned': false,
      'categoryId': '',
    };
  }

  /// Filter tasks to get only pending (incomplete and not deleted) tasks
  static List<Task> filterPendingTasks(List<Task> allTasks) {
    try {
      return allTasks.where((task) {
        return !task.isCompleted && !(task.isDeleted ?? false);
      }).toList();
    } catch (e) {
      return [];
    }
  }

  /// Sort tasks by due date (tasks with due dates first, then by date)
  static void sortTasksByDueDate(List<Task> tasks) {
    try {
      tasks.sort((a, b) {
        if (a.dueDate == null && b.dueDate == null) return 0;
        if (a.dueDate == null) return 1;
        if (b.dueDate == null) return -1;
        return a.dueDate!.compareTo(b.dueDate!);
      });
    } catch (e) {
      // Silent error handling
    }
  }

  /// Update Task Widget with current pending tasks data
  static Future<String?> updateTaskWidget(
    List<Task> allTasks,
    Category? Function(String?) getCategoryById, {
    bool isDarkText = false,
    List<ScheduleAssignment> assignments = const [],
  }) async {
    if (kIsWeb) return null;
    String? chartPath;
    try {
      // Calculate priority stats for pending tasks
      int high = 0;
      int medium = 0;
      int low = 0;

      for (final task in allTasks) {
        if (!(task.isDeleted ?? false) && !task.isCompleted) {
          switch (task.priority) {
            case TaskPriority.high:
              high++;
              break;
            case TaskPriority.medium:
              medium++;
              break;
            case TaskPriority.low:
              low++;
              break;
          }
        }
      }

      // Assignments form the inner ring, one arc per course in its color.
      final assignmentSlices = assignmentChartSlices(assignments);
      final assignmentCount = assignmentSlices.fold<int>(
        0,
        (sum, s) => sum + s.value,
      );
      final pendingCount = high + medium + low + assignmentCount;
      final sliceKey = assignmentSlices
          .map((s) => '${s.value}:${s.color.toARGB32()}')
          .join(',');
      final chartKey = '${high}_${medium}_${low}_[$sliceKey]_$isDarkText';

      // Generate Progressive Circle Chart (cached to avoid redundant off-screen renders)
      if (_cachedChartPath != null && _cachedChartKey == chartKey) {
        chartPath = _cachedChartPath;
      } else {
        try {
          chartPath = await HomeWidget.renderFlutterWidget(
            Stack(
              alignment: Alignment.center,
              children: [
                CircularTaskChart(
                  high: high,
                  medium: medium,
                  low: low,
                  assignmentSlices: assignmentSlices,
                  size: 200,
                ),
                Text(
                  pendingCount > 99 ? '99+' : '$pendingCount',
                  style: TextStyle(
                    fontSize: 110,
                    fontWeight: FontWeight.bold,
                    color: isDarkText ? Colors.black : Colors.white,
                    decoration: TextDecoration.none,
                  ),
                ),
              ],
            ),
            key: 'chart_image_path',
            logicalSize: const Size(200, 200),
          );
          _cachedChartPath = chartPath;
          _cachedChartKey = chartKey;
        } catch (e) {
          // Error generating chart widget
        }
      }

      // Filter to get only pending tasks
      final pendingTasks = filterPendingTasks(allTasks);

      // Sort by due date
      sortTasksByDueDate(pendingTasks);

      // Serialize tasks for widget consumption
      final tasksJson = <Map<String, dynamic>>[
        for (final a in assignments)
          if (!a.isCompleted) _serializeAssignmentForWidget(a),
      ];
      for (final task in pendingTasks) {
        try {
          final category = getCategoryById(task.categoryId);
          final serializedTask = _serializeTaskForWidget(
            task,
            category,
            widgetCategoryColors(task, getCategoryById),
          );
          tasksJson.add(serializedTask);
        } catch (e) {
          // Error processing task
        }
      }

      // If allTasks is empty, verify whether previous tasks existed to prevent transient background wipes
      if (allTasks.isEmpty && tasksJson.isEmpty) {
        final existing = await HomeWidget.getWidgetData<String>(
          'pending_tasks_list',
        );
        if (existing != null && existing.isNotEmpty && existing != '[]') {
          return chartPath;
        }
      }

      // Save widget data with error handling
      try {
        final jsonString = jsonEncode(tasksJson);
        await HomeWidget.saveWidgetData<String>(
          'pending_tasks_list',
          jsonString,
        );
      } catch (e) {
        // Failed to save pending_tasks_list - preserve existing data instead of wiping
      }

      // Update the widget
      await HomeWidget.updateWidget(
        name: 'TaskWidgetProvider',
        iOSName: 'TaskWidget',
      );

      return chartPath;
    } catch (e) {
      // Failed to update TaskWidget - preserve existing data instead of wiping
      return null;
    }
  }

  /// Format color value as hex string with # prefix for consistent parsing
  static String _formatColorForWidget(int colorValue) {
    try {
      return '#${colorValue.toRadixString(16).padLeft(8, '0')}';
    } catch (e) {
      return '';
    }
  }

  /// Format date for consistent display across widgets (YYYY-MM-DD format)
  static String formatDateForDisplay(DateTime date) {
    try {
      return '${date.year.toString().padLeft(4, '0')}-'
          '${date.month.toString().padLeft(2, '0')}-'
          '${date.day.toString().padLeft(2, '0')}';
    } catch (e) {
      return '';
    }
  }
}
