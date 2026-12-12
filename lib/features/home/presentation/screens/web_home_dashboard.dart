part of 'web_home_screen.dart';

extension _WebHomeDashboard on _WebHomeScreenState {
  // --- Middle Panel Builder ---
  Widget _buildMainWorkspace(
    BuildContext context,
    TaskProvider taskProvider,
    CalendarProvider calendarProvider,
    AppLocalizations l10n,
  ) {
    final user = Provider.of<AuthService>(context, listen: false).currentUser;

    switch (_activeTab) {
      case 'board':
        return const KanbanBoardView();
      case 'calendar':
        return const CalendarScreen();
      case 'settings':
        return const MaxWidthBody(child: SettingsScreen());
      case 'categories':
        return const MaxWidthBody(child: CategoriesScreen());
      case 'tasks':
      default:
        return _buildTasksDashboard(context, taskProvider, user, l10n);
    }
  }

  /// The greeting ends in a waving-hand icon, not the emoji: an emoji makes
  /// the web renderer download the Noto Color Emoji font (about 800 KB).
  Widget _buildGreeting(BuildContext context, dynamic user, double fontSize) {
    final l10n = AppLocalizations.of(context)!;
    final String? name = user?.displayName;
    return Text.rich(
      TextSpan(
        text: (name?.isNotEmpty ?? false)
            ? l10n.helloUser(name!)
            : l10n.helloThere,
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 8),
              child: Icon(
                Icons.waving_hand_rounded,
                size: fontSize * 0.9,
                color: const Color(0xFFFFB74D),
              ),
            ),
          ),
        ],
      ),
      style: GoogleFonts.outfit(
        fontSize: fontSize,
        fontWeight: FontWeight.bold,
        letterSpacing: -0.5,
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildTasksDashboard(
    BuildContext context,
    TaskProvider provider,
    dynamic user,
    AppLocalizations l10n,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activeTasks = provider.allTasks.where((t) => !t.isCompleted).toList();

    // Sort logic to match filters
    final query = _searchController.text.toLowerCase();

    // Apply search filter
    var filteredTasks = activeTasks.where((t) {
      final matchesQuery =
          query.isEmpty ||
          t.title.toLowerCase().contains(query) ||
          t.description.toLowerCase().contains(query);
      final matchesPriority =
          _selectedPriorityFilter == 'All' ||
          (t.priority == TaskPriority.high &&
              _selectedPriorityFilter == 'High') ||
          (t.priority == TaskPriority.medium &&
              _selectedPriorityFilter == 'Medium') ||
          (t.priority == TaskPriority.low && _selectedPriorityFilter == 'Low');
      final matchesCategory =
          _selectedCategoryFilter == null ||
          t.categoryIds.contains(_selectedCategoryFilter) ||
          t.categoryId == _selectedCategoryFilter;

      return matchesQuery && matchesPriority && matchesCategory;
    }).toList();

    // Grouping
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);

    final todayAndOverdue = filteredTasks.where((t) {
      if (t.dueDate == null) return false;
      final due = DateTime(t.dueDate!.year, t.dueDate!.month, t.dueDate!.day);
      return due.isBefore(todayDate) || due.isAtSameMomentAs(todayDate);
    }).toList();

    final inboxAndUpcoming = filteredTasks.where((t) {
      if (t.dueDate == null) return true;
      final due = DateTime(t.dueDate!.year, t.dueDate!.month, t.dueDate!.day);
      return due.isAfter(todayDate);
    }).toList();

    return Padding(
      padding: const EdgeInsets.all(28.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Greeting & New Task Header
          LayoutBuilder(
            builder: (context, headerConstraints) {
              final isTight = headerConstraints.maxWidth < 540;
              if (isTight) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildGreeting(context, user, 24),

                        const SizedBox(height: 4),
                        Text(
                          AppLocalizations.of(context)!.webDashboardSubtitle,
                          style: TextStyle(
                            color: theme.disabledColor,
                            fontSize: 13,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const SyncStatusBadge(compact: false),
                        const Spacer(),
                        FilledButton.icon(
                          onPressed: _initCreateTask,
                          icon: const Icon(Icons.add, size: 18),
                          label: Text(
                            AppLocalizations.of(context)!.newTask,
                            style: GoogleFonts.outfit(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              }
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildGreeting(context, user, 26),

                        const SizedBox(height: 4),
                        Text(
                          AppLocalizations.of(context)!.webDashboardSubtitle,
                          style: TextStyle(
                            color: theme.disabledColor,
                            fontSize: 13,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  const SyncStatusBadge(compact: false),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: _initCreateTask,
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(
                      AppLocalizations.of(context)!.newTask,
                      style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
                    ),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 28),

          // Stats Row
          LayoutBuilder(
            builder: (context, statsConstraints) {
              final isNarrow = statsConstraints.maxWidth < 560;
              if (isNarrow) {
                return Column(
                  children: [
                    Row(
                      children: [
                        _buildStatCard(
                          context,
                          AppLocalizations.of(context)!.totalActive,
                          '${activeTasks.length}',
                          Icons.assignment_turned_in_rounded,
                        ),
                        _buildStatCard(
                          context,
                          AppLocalizations.of(context)!.todayAndOverdue,
                          '${todayAndOverdue.length}',
                          Icons.today_rounded,
                          color: Colors.orangeAccent,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _buildStatCard(
                          context,
                          AppLocalizations.of(context)!.upcomingSection,
                          '${inboxAndUpcoming.length}',
                          Icons.upcoming_rounded,
                          color: theme.colorScheme.primary,
                        ),
                      ],
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  _buildStatCard(
                    context,
                    AppLocalizations.of(context)!.totalActive,
                    '${activeTasks.length}',
                    Icons.assignment_turned_in_rounded,
                  ),
                  _buildStatCard(
                    context,
                    AppLocalizations.of(context)!.todayAndOverdue,
                    '${todayAndOverdue.length}',
                    Icons.today_rounded,
                    color: Colors.orangeAccent,
                  ),
                  _buildStatCard(
                    context,
                    AppLocalizations.of(context)!.upcomingSection,
                    '${inboxAndUpcoming.length}',
                    Icons.upcoming_rounded,
                    color: theme.colorScheme.primary,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 28),

          // Inline Search, Density & Filters
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  style: GoogleFonts.outfit(fontSize: 14),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    hintText: AppLocalizations.of(context)!.webSearchHint,
                    hintStyle: TextStyle(
                      fontSize: 13,
                      color: theme.disabledColor,
                    ),
                    suffixIcon: Padding(
                      padding: const EdgeInsets.only(right: 6.0),
                      child: InkWell(
                        onTap: _openCommandPalette,
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.08)
                                : Colors.black.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: isDark ? Colors.white12 : Colors.black12,
                              width: 0.5,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.terminal_rounded,
                                size: 12,
                                color: theme.disabledColor,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                defaultTargetPlatform == TargetPlatform.macOS
                                    ? '⌘K'
                                    : 'Ctrl K',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: theme.disabledColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                  ),
                  onChanged: (value) => _rebuild(() {}),
                ),
              ),
              const SizedBox(width: 16),
              DropdownButton<String>(
                value: _selectedPriorityFilter,
                underline: const SizedBox(),
                items: ['All', 'High', 'Medium', 'Low']
                    .map(
                      (p) => DropdownMenuItem(
                        value: p,
                        child: Text(switch (p) {
                          'High' => AppLocalizations.of(context)!.highPriority,
                          'Medium' => AppLocalizations.of(
                            context,
                          )!.mediumPriority,
                          'Low' => AppLocalizations.of(context)!.lowPriority,
                          _ => AppLocalizations.of(context)!.all,
                        }),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    _rebuild(() {
                      _selectedPriorityFilter = val;
                    });
                  }
                },
              ),
              const SizedBox(width: 16),
              DropdownButton<String?>(
                value: _selectedCategoryFilter,
                hint: Text(AppLocalizations.of(context)!.allCategories),
                underline: const SizedBox(),
                items: [
                  DropdownMenuItem(
                    value: null,
                    child: Text(AppLocalizations.of(context)!.allCategories),
                  ),
                  ...provider.categories.map(
                    (c) => DropdownMenuItem(value: c.id, child: Text(c.name)),
                  ),
                ],
                onChanged: (val) {
                  _rebuild(() {
                    _selectedCategoryFilter = val;
                  });
                },
              ),
              const SizedBox(width: 12),
              Tooltip(
                message: _compactDensity
                    ? AppLocalizations.of(context)!.switchToComfortableView
                    : AppLocalizations.of(context)!.switchToCompactView,
                child: InkWell(
                  onTap: () {
                    _rebuild(() {
                      _compactDensity = !_compactDensity;
                    });
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : Colors.black.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isDark ? Colors.white10 : Colors.black12,
                      ),
                    ),
                    child: Icon(
                      _compactDensity
                          ? Icons.density_small_rounded
                          : Icons.density_medium_rounded,
                      size: 18,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Inline Quick Add Bar (Linear / Things 3 style)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.04)
                  : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? Colors.white12 : Colors.black12,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.add_circle_outline_rounded,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _quickAddController,
                    focusNode: _quickAddFocusNode,
                    style: GoogleFonts.outfit(fontSize: 13),
                    decoration: InputDecoration(
                      hintText: AppLocalizations.of(context)!.quickAddTodayHint,
                      hintStyle: TextStyle(
                        fontSize: 13,
                        color: theme.disabledColor,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    onSubmitted: (text) => _submitQuickAdd(provider),
                  ),
                ),
                InkWell(
                  onTap: () => _submitQuickAdd(provider),
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white10
                          : Colors.black.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'Enter',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: theme.disabledColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Task Columns
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Column 1: Today & Overdue
                Expanded(
                  child: _buildTaskColumn(
                    title: AppLocalizations.of(context)!.todayAndOverdue,
                    tasks: todayAndOverdue,
                    provider: provider,
                    l10n: l10n,
                  ),
                ),
                const SizedBox(width: 20),
                // Column 2: Inbox & Upcoming
                Expanded(
                  child: _buildTaskColumn(
                    title: AppLocalizations.of(context)!.inboxAndUpcoming,
                    tasks: inboxAndUpcoming,
                    provider: provider,
                    l10n: l10n,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String label,
    String value,
    IconData icon, {
    Color? color,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Expanded(
      child: Card(
        elevation: 0,
        color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: isDark ? Colors.white10 : Colors.black12),
        ),
        margin: const EdgeInsets.only(right: 16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: (color ?? theme.colorScheme.primary).withValues(
                    alpha: 0.1,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: color ?? theme.colorScheme.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.disabledColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      style: GoogleFonts.outfit(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTaskColumn({
    required String title,
    required List<Task> tasks,
    required TaskProvider provider,
    required AppLocalizations l10n,
  }) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${tasks.length}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: provider.isLoading
              ? const TaskListSkeleton()
              : tasks.isEmpty
              ? Container(
                  decoration: BoxDecoration(
                    color: theme.brightness == Brightness.dark
                        ? Colors.white.withValues(alpha: 0.01)
                        : Colors.grey[100],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Text(
                      AppLocalizations.of(context)!.noTasksInSection,
                      style: TextStyle(
                        color: theme.disabledColor,
                        fontSize: 13,
                      ),
                    ),
                  ),
                )
              : ListView.builder(
                  itemCount: tasks.length,
                  itemBuilder: (context, index) {
                    final task = tasks[index];
                    final categoryIds = task.categoryIds.isNotEmpty
                        ? task.categoryIds
                        : (task.categoryId != null ? [task.categoryId!] : []);
                    final categories = categoryIds
                        .map((id) => provider.getCategoryById(id))
                        .where((c) => c != null)
                        .cast<Category>()
                        .toList();
                    final isSelected = _selectedTask?.id == task.id;

                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: _compactDensity ? 4.0 : 8.0,
                      ),
                      child: InkWell(
                        onTap: () => _selectTask(task),
                        child: Container(
                          decoration: BoxDecoration(
                            border: isSelected
                                ? Border.all(
                                    color: theme.colorScheme.primary,
                                    width: 1.5,
                                  )
                                : Border.all(color: Colors.transparent),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: TaskTile(
                            task: task,
                            categories: categories,
                            enableSwipeToDelete: false,
                            onToggle: () => provider.toggleTaskCompletion(task),
                            onDelete: () => provider.deleteTask(task.id),
                            onTap: () => _selectTask(task),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
