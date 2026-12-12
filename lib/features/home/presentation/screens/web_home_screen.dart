import 'dart:async';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:rocis_tasks/features/tasks/presentation/providers/task_provider.dart';
import 'package:rocis_tasks/features/calendar/presentation/providers/calendar_provider.dart';
import 'package:rocis_tasks/core/services/auth_service.dart';
import 'package:rocis_tasks/features/tasks/domain/models/task.dart';
import 'package:rocis_tasks/features/tasks/domain/models/sub_task.dart';
import 'package:rocis_tasks/features/categories/domain/models/category.dart';
import 'package:rocis_tasks/features/tasks/presentation/widgets/task_tile.dart';
import 'package:rocis_tasks/features/tasks/presentation/widgets/task_skeleton.dart';
import 'package:rocis_tasks/features/calendar/presentation/screens/calendar_screen.dart';
import 'package:rocis_tasks/features/home/presentation/screens/settings_screen.dart';
import 'package:rocis_tasks/features/categories/presentation/screens/categories_screen.dart';
import 'package:flutter/services.dart';
import 'package:rocis_tasks/features/tasks/domain/models/custom_field.dart';
import 'package:rocis_tasks/features/tasks/domain/services/custom_field_action_service.dart';
import 'package:rocis_tasks/features/tasks/presentation/widgets/task_custom_fields_section.dart';
import 'package:rocis_tasks/features/auth/presentation/screens/login_screen.dart';
import 'package:rocis_tasks/features/tasks/presentation/widgets/kanban/kanban_board_view.dart';
import 'package:rocis_tasks/l10n/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:rocis_tasks/shared/ui/widgets/sync_status_badge.dart';
import 'package:rocis_tasks/features/home/presentation/widgets/command_palette_dialog.dart';
import 'package:rocis_tasks/shared/ui/theme/theme_service.dart';
import 'package:rocis_tasks/shared/ui/widgets/max_width_body.dart';

part 'web_home_sidebar.dart';
part 'web_home_dashboard.dart';
part 'web_home_inspector.dart';

class WebHomeScreen extends StatefulWidget {
  const WebHomeScreen({super.key});

  @override
  State<WebHomeScreen> createState() => _WebHomeScreenState();
}

class _WebHomeScreenState extends State<WebHomeScreen> {
  /// setState for the builders in the part files (extensions may not call
  /// the protected setState directly).
  void _rebuild(VoidCallback fn) => setState(fn);

  String _activeTab = 'tasks'; // 'tasks', 'calendar', 'settings', 'categories'
  Task? _selectedTask;
  bool _isCreatingTask = false;

  // Inspector Form State
  final _inspectorFormKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descController;
  DateTime? _dueDate;
  TaskPriority _priority = TaskPriority.medium;
  List<String> _categoryIds = [];
  List<SubTask> _subTasks = [];
  List<TaskCustomField> _customFields = [];
  bool _syncWithGoogleTasks = false;
  bool _skipReminders = false;

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _rootFocusNode = FocusNode();
  final FocusNode _searchFocusNode = FocusNode();
  final FocusNode _titleFocusNode = FocusNode();
  final TextEditingController _quickAddController = TextEditingController();
  final FocusNode _quickAddFocusNode = FocusNode();
  final TextEditingController _newSubtaskController = TextEditingController();
  String _selectedPriorityFilter = 'All';
  String? _selectedCategoryFilter;
  bool _compactDensity = false;
  Timer? _autoSaveDebounce;
  String _saveStatus = 'saved'; // 'saved', 'saving', 'idle'
  bool _dismissedCalendarWarning = false;
  bool _dismissedTasksWarning = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _descController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndLoadUrlDraft();
    });
  }

  void _checkAndLoadUrlDraft() {
    try {
      final uri = Uri.base;
      final params = uri.queryParameters;
      final draftTitle = params['draftTitle'];
      if (draftTitle != null && draftTitle.trim().isNotEmpty) {
        final draftDue = params['draftDue'];
        final draftSubtasks = params['draftSubtasks'];

        DateTime? parsedDueDate;
        if (draftDue != null && draftDue.isNotEmpty) {
          parsedDueDate = DateTime.tryParse(draftDue);
        }

        List<SubTask> subtasks = [];
        if (draftSubtasks != null && draftSubtasks.isNotEmpty) {
          final titles = draftSubtasks
              .split(',')
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty);
          subtasks = titles
              .map(
                (title) => SubTask(
                  id: '${DateTime.now().millisecondsSinceEpoch}_${title.hashCode}',
                  title: title,
                  isCompleted: false,
                ),
              )
              .toList();
        }

        setState(() {
          _selectedTask = null;
          _isCreatingTask = true;
          _titleController.text = draftTitle.trim();
          _descController.text = 'Imported from ROCIs Planner demo';
          _dueDate = parsedDueDate;
          _priority = TaskPriority.high;
          _subTasks = subtasks;
        });
      }
    } catch (e) {
      debugPrint('Error parsing URL draft task: $e');
    }
  }

  @override
  void dispose() {
    _autoSaveDebounce?.cancel();
    _titleController.dispose();
    _descController.dispose();
    _searchController.dispose();
    _rootFocusNode.dispose();
    _searchFocusNode.dispose();
    _titleFocusNode.dispose();
    _quickAddController.dispose();
    _quickAddFocusNode.dispose();
    _newSubtaskController.dispose();
    super.dispose();
  }

  void _selectTask(Task? task) {
    setState(() {
      _selectedTask = task;
      _isCreatingTask = false;
      _saveStatus = 'saved';
      if (task != null) {
        _titleController.text = task.title;
        _descController.text = task.description;
        _dueDate = task.dueDate;
        _priority = task.priority;
        _categoryIds = List<String>.from(task.categoryIds);
        if (_categoryIds.isEmpty && task.categoryId != null) {
          _categoryIds.add(task.categoryId!);
        }
        _subTasks = task.subTasks?.map((st) => st.copyWith()).toList() ?? [];
        _customFields =
            task.customFields?.map((cf) => cf.copyWith()).toList() ?? [];
        _syncWithGoogleTasks = task.syncWithGoogleTasks;
        _skipReminders = task.skipReminders;
      }
    });
  }

  void _initCreateTask() {
    setState(() {
      _selectedTask = null;
      _isCreatingTask = true;
      _saveStatus = 'idle';
      _titleController.clear();
      _descController.clear();
      _dueDate = null;
      _priority = TaskPriority.medium;
      _categoryIds = [];
      _subTasks = [];
      _customFields = [];
      _syncWithGoogleTasks = false;
      _skipReminders = false;
    });
  }

  void _triggerAutoSave() {
    if (_selectedTask == null) return;
    setState(() {
      _saveStatus = 'saving';
    });
    _autoSaveDebounce?.cancel();
    _autoSaveDebounce = Timer(const Duration(milliseconds: 600), () {
      if (!mounted || _selectedTask == null) return;
      final title = _titleController.text.trim();
      if (title.isEmpty) return;
      final desc = _descController.text.trim();
      final catId = _categoryIds.isNotEmpty ? _categoryIds.first : null;
      final validCustomFields = _customFields
          .where(
            (cf) => cf.label.trim().isNotEmpty || cf.value.trim().isNotEmpty,
          )
          .toList();

      final provider = Provider.of<TaskProvider>(context, listen: false);
      provider.updateTask(
        _selectedTask!,
        title: title,
        description: desc,
        dueDate: _dueDate,
        clearDueDate: _dueDate == null,
        priority: _priority,
        categoryId: catId,
        categoryIds: _categoryIds,
        subTasks: _subTasks,
        syncWithGoogleTasks: _syncWithGoogleTasks,
        skipReminders: _skipReminders,
        customFields: validCustomFields,
      );

      if (mounted) {
        setState(() {
          _saveStatus = 'saved';
        });
      }
    });
  }

  void _submitQuickAdd(TaskProvider provider) {
    final title = _quickAddController.text.trim();
    if (title.isEmpty) return;
    provider.addTask(
      title,
      '',
      DateTime.now(),
      TaskPriority.medium,
      _selectedCategoryFilter,
      categoryIds: _selectedCategoryFilter != null
          ? [_selectedCategoryFilter!]
          : [],
    );
    _quickAddController.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.addedToToday(title)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openCommandPalette() {
    final taskProvider = Provider.of<TaskProvider>(context, listen: false);
    final themeService = Provider.of<ThemeService>(context, listen: false);

    CommandPaletteDialog.show(
      context: context,
      tasks: taskProvider.allTasks.where((t) => !t.isCompleted).toList(),
      categories: taskProvider.categories,
      onSelectTask: _selectTask,
      onCreateTask: _initCreateTask,
      onSwitchTab: (tab) {
        setState(() {
          _activeTab = tab;
          _selectTask(null);
        });
        if (tab == 'tasks') {
          taskProvider.syncGoogleTasksToLocal();
        }
      },
      onSyncTasks: taskProvider.syncGoogleTasksToLocal,
      onToggleTheme: themeService.toggleTheme,
      onSelectCategory: (catId) {
        setState(() {
          _selectedCategoryFilter = catId;
        });
      },
    );
  }

  void _addCustomField(CustomFieldType type) {
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _customFields.add(
        TaskCustomField(
          type: type,
          label: CustomFieldActionService.getDefaultLabel(type, l10n),
          value: '',
        ),
      );
    });
    HapticFeedback.lightImpact();
  }

  void _removeCustomFieldAt(int index) {
    setState(() {
      _customFields.removeAt(index);
    });
    HapticFeedback.lightImpact();
  }

  void _updateCustomFieldAt(int index, String label, String value) {
    if (index >= 0 && index < _customFields.length) {
      _customFields[index].label = label;
      _customFields[index].value = value;
    }
  }

  void _saveInspectorTask(TaskProvider provider) {
    if (_inspectorFormKey.currentState!.validate()) {
      final title = _titleController.text.trim();
      final desc = _descController.text.trim();
      final catId = _categoryIds.isNotEmpty ? _categoryIds.first : null;
      final validCustomFields = _customFields
          .where(
            (cf) => cf.label.trim().isNotEmpty || cf.value.trim().isNotEmpty,
          )
          .toList();

      if (_selectedTask != null) {
        // Edit Mode
        provider.updateTask(
          _selectedTask!,
          title: title,
          description: desc,
          dueDate: _dueDate,
          clearDueDate: _dueDate == null,
          priority: _priority,
          categoryId: catId,
          categoryIds: _categoryIds,
          subTasks: _subTasks,
          syncWithGoogleTasks: _syncWithGoogleTasks,
          skipReminders: _skipReminders,
          customFields: validCustomFields,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.taskUpdated)),
        );
        _selectTask(null);
      } else if (_isCreatingTask) {
        // Create Mode
        provider.addTask(
          title,
          desc,
          _dueDate,
          _priority,
          catId,
          categoryIds: _categoryIds,
          subTasks: _subTasks,
          syncWithGoogleTasks: _syncWithGoogleTasks,
          skipReminders: _skipReminders,
          customFields: validCustomFields,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.taskCreated)),
        );
        _selectTask(null);
      }
    }
  }

  Future<void> _selectDueDate(BuildContext context) async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2101),
    );
    if (pickedDate != null) {
      if (!mounted) return;
      final pickedTime = await showTimePicker(
        context: this.context,
        initialTime: _dueDate != null
            ? TimeOfDay.fromDateTime(_dueDate!)
            : TimeOfDay.now(),
      );
      if (pickedTime != null) {
        setState(() {
          _dueDate = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            pickedTime.hour,
            pickedTime.minute,
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('WebHomeScreen: build called');
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final authService = Provider.of<AuthService>(context);
    final taskProvider = Provider.of<TaskProvider>(context);
    final calendarProvider = Provider.of<CalendarProvider>(context);
    final l10n = AppLocalizations.of(context)!;
    final user = authService.currentUser;

    final shortcutBindings = <ShortcutActivator, VoidCallback>{
      const SingleActivator(LogicalKeyboardKey.keyK, control: true):
          _openCommandPalette,
      const SingleActivator(LogicalKeyboardKey.keyK, meta: true):
          _openCommandPalette,
      const SingleActivator(LogicalKeyboardKey.keyN, control: true):
          _initCreateTask,
      const SingleActivator(LogicalKeyboardKey.keyN, meta: true):
          _initCreateTask,
      const SingleActivator(LogicalKeyboardKey.keyC): () {
        final currentFocus = FocusManager.instance.primaryFocus;
        if (currentFocus == null ||
            currentFocus.context?.widget is! EditableText) {
          _initCreateTask();
        }
      },
      const SingleActivator(LogicalKeyboardKey.slash): () {
        final currentFocus = FocusManager.instance.primaryFocus;
        if (currentFocus == null ||
            currentFocus.context?.widget is! EditableText) {
          _openCommandPalette();
        }
      },
      const SingleActivator(LogicalKeyboardKey.escape): () {
        if (_searchFocusNode.hasFocus) {
          _searchFocusNode.unfocus();
          if (_searchController.text.isNotEmpty) {
            setState(() {
              _searchController.clear();
              taskProvider.setSearchQuery('');
            });
          }
        } else if (_quickAddFocusNode.hasFocus) {
          _quickAddFocusNode.unfocus();
        } else if (_selectedTask != null || _isCreatingTask) {
          _selectTask(null);
        }
      },
      const SingleActivator(LogicalKeyboardKey.digit1): () {
        final currentFocus = FocusManager.instance.primaryFocus;
        if (currentFocus == null ||
            currentFocus.context?.widget is! EditableText) {
          setState(() {
            _activeTab = 'tasks';
            _selectTask(null);
          });
          taskProvider.syncGoogleTasksToLocal();
        }
      },
      const SingleActivator(LogicalKeyboardKey.digit2): () {
        final currentFocus = FocusManager.instance.primaryFocus;
        if (currentFocus == null ||
            currentFocus.context?.widget is! EditableText) {
          setState(() {
            _activeTab = 'board';
            _selectTask(null);
          });
        }
      },
      const SingleActivator(LogicalKeyboardKey.digit3): () {
        final currentFocus = FocusManager.instance.primaryFocus;
        if (currentFocus == null ||
            currentFocus.context?.widget is! EditableText) {
          setState(() {
            _activeTab = 'calendar';
            _selectTask(null);
          });
        }
      },
      const SingleActivator(LogicalKeyboardKey.digit4): () {
        final currentFocus = FocusManager.instance.primaryFocus;
        if (currentFocus == null ||
            currentFocus.context?.widget is! EditableText) {
          setState(() {
            _activeTab = 'categories';
            _selectTask(null);
          });
        }
      },
      const SingleActivator(LogicalKeyboardKey.digit5): () {
        final currentFocus = FocusManager.instance.primaryFocus;
        if (currentFocus == null ||
            currentFocus.context?.widget is! EditableText) {
          setState(() {
            _activeTab = 'settings';
            _selectTask(null);
          });
        }
      },
    };

    return CallbackShortcuts(
      bindings: shortcutBindings,
      child: Focus(
        focusNode: _rootFocusNode,
        autofocus: true,
        child: Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          body: Stack(
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final isCompact = constraints.maxWidth < 800;
                  final isUltraCompact = constraints.maxWidth < 768;
                  final showInspector =
                      _selectedTask != null || _isCreatingTask;
                  final double inspectorWidth = constraints.maxWidth < 950
                      ? (constraints.maxWidth * 0.45).clamp(280.0, 380.0)
                      : 380.0;

                  if (isUltraCompact && showInspector) {
                    return Container(
                      color: isDark
                          ? theme.colorScheme.surface.withValues(alpha: 0.5)
                          : Colors.grey[50],
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.arrow_back_rounded),
                                  onPressed: () => _selectTask(null),
                                  tooltip: AppLocalizations.of(
                                    context,
                                  )!.backToTasks,
                                ),
                                Text(
                                  _isCreatingTask
                                      ? l10n.newTask
                                      : l10n.editTask,
                                  style: GoogleFonts.outfit(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Divider(height: 1),
                          Expanded(
                            child: _buildInspector(context, taskProvider, l10n),
                          ),
                        ],
                      ),
                    );
                  }

                  return Row(
                    children: [
                      // 1. Sidebar Panel (Left)
                      _buildSidebar(
                        context,
                        user,
                        calendarProvider,
                        authService,
                        taskProvider,
                        l10n,
                        isCompact: isCompact,
                      ),

                      // Divider
                      VerticalDivider(
                        width: 1,
                        color: isDark ? Colors.white12 : Colors.black12,
                      ),

                      // 2. Middle Content Workspace
                      Expanded(
                        child: _buildMainWorkspace(
                          context,
                          taskProvider,
                          calendarProvider,
                          l10n,
                        ),
                      ),

                      if (showInspector) ...[
                        // Divider
                        VerticalDivider(
                          width: 1,
                          color: isDark ? Colors.white12 : Colors.black12,
                        ),

                        // 3. Right Task Inspector
                        Container(
                          width: inspectorWidth,
                          color: isDark
                              ? theme.colorScheme.surface.withValues(alpha: 0.5)
                              : Colors.grey[50],
                          child: _buildInspector(context, taskProvider, l10n),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
