part of 'web_home_screen.dart';

extension _WebHomeInspector on _WebHomeScreenState {
  // --- Right Task Inspector Builder ---
  Widget _buildInspector(
    BuildContext context,
    TaskProvider provider,
    AppLocalizations l10n,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (_selectedTask == null && !_isCreatingTask) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.assignment_outlined,
                size: 56,
                color: theme.disabledColor.withValues(alpha: 0.3),
              ),
              const SizedBox(height: 16),
              Text(
                AppLocalizations.of(context)!.selectATask,
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: theme.disabledColor,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppLocalizations.of(context)!.selectATaskBody,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: theme.disabledColor),
              ),
            ],
          ),
        ),
      );
    }

    final isEditing = _selectedTask != null;

    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Form(
        key: _inspectorFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Inspector Header (Linear style)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(
                      isEditing
                          ? AppLocalizations.of(context)!.taskDetails
                          : AppLocalizations.of(context)!.newTask,
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (isEditing) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: _saveStatus == 'saving'
                              ? Colors.amber.withValues(alpha: 0.15)
                              : Colors.green.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_saveStatus == 'saving')
                              const SizedBox(
                                width: 8,
                                height: 8,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.5,
                                  color: Colors.amber,
                                ),
                              )
                            else
                              const Icon(
                                Icons.check_rounded,
                                size: 11,
                                color: Colors.green,
                              ),
                            const SizedBox(width: 4),
                            Text(
                              _saveStatus == 'saving'
                                  ? AppLocalizations.of(context)!.savingStatus
                                  : AppLocalizations.of(context)!.savedStatus,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: _saveStatus == 'saving'
                                    ? Colors.amber
                                    : Colors.green,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                Row(
                  children: [
                    if (isEditing)
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                        ),
                        color: Colors.redAccent,
                        tooltip: AppLocalizations.of(context)!.deleteTaskTitle,
                        onPressed: () {
                          provider.deleteTask(_selectedTask!.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                AppLocalizations.of(context)!.taskDeleted,
                              ),
                            ),
                          );
                          _selectTask(null);
                        },
                      ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      tooltip: AppLocalizations.of(context)!.closeEsc,
                      onPressed: () => _selectTask(null),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 16),

            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Title Input (Borderless, prominent Outfit font)
                    TextFormField(
                      controller: _titleController,
                      focusNode: _titleFocusNode,
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                        letterSpacing: -0.3,
                      ),
                      decoration: InputDecoration(
                        hintText: AppLocalizations.of(context)!.taskTitleHint,
                        hintStyle: TextStyle(
                          color: theme.disabledColor.withValues(alpha: 0.5),
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                        isDense: true,
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? AppLocalizations.of(context)!.titleRequired
                          : null,
                      onChanged: (_) => _triggerAutoSave(),
                    ),
                    const SizedBox(height: 12),

                    // Description Input (Clean notes area)
                    TextFormField(
                      controller: _descController,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.85,
                        ),
                      ),
                      decoration: InputDecoration(
                        hintText: AppLocalizations.of(context)!.taskNotesHint,
                        hintStyle: TextStyle(
                          color: theme.disabledColor.withValues(alpha: 0.6),
                          fontSize: 13,
                        ),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                      ),
                      maxLines: 4,
                      onChanged: (_) => _triggerAutoSave(),
                    ),
                    const SizedBox(height: 18),

                    // Property Rows Container (Linear Style)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.03)
                            : Colors.black.withValues(alpha: 0.02),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark ? Colors.white10 : Colors.black12,
                        ),
                      ),
                      child: Column(
                        children: [
                          // Status Row (if editing)
                          if (isEditing) ...[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.check_circle_outline_rounded,
                                      size: 16,
                                      color: theme.disabledColor,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      AppLocalizations.of(context)!.statusLabel,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: theme.disabledColor,
                                      ),
                                    ),
                                  ],
                                ),
                                InkWell(
                                  onTap: () {
                                    provider.toggleTaskCompletion(
                                      _selectedTask!,
                                    );
                                    _rebuild(() {});
                                  },
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          (_selectedTask?.isCompleted ?? false)
                                          ? const Color(
                                              0xFF10B981,
                                            ).withValues(alpha: 0.15)
                                          : theme.disabledColor.withValues(
                                              alpha: 0.12,
                                            ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          (_selectedTask?.isCompleted ?? false)
                                              ? Icons.check_circle_rounded
                                              : Icons
                                                    .radio_button_unchecked_rounded,
                                          size: 13,
                                          color:
                                              (_selectedTask?.isCompleted ??
                                                  false)
                                              ? const Color(0xFF10B981)
                                              : theme.disabledColor,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          (_selectedTask?.isCompleted ?? false)
                                              ? AppLocalizations.of(
                                                  context,
                                                )!.completed
                                              : AppLocalizations.of(
                                                  context,
                                                )!.inProgress,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color:
                                                (_selectedTask?.isCompleted ??
                                                    false)
                                                ? const Color(0xFF10B981)
                                                : theme.colorScheme.onSurface,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 16),
                          ],

                          // Due Date Property Row
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.calendar_today_rounded,
                                    size: 16,
                                    color: theme.disabledColor,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    AppLocalizations.of(context)!.dueDateLabel,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: theme.disabledColor,
                                    ),
                                  ),
                                ],
                              ),
                              InkWell(
                                onTap: () async {
                                  await _selectDueDate(context);
                                  _triggerAutoSave();
                                },
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _dueDate != null
                                        ? theme.colorScheme.primary.withValues(
                                            alpha: 0.12,
                                          )
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        _dueDate == null
                                            ? AppLocalizations.of(
                                                context,
                                              )!.setDate
                                            : DateFormat.yMMMd()
                                                  .add_jm()
                                                  .format(_dueDate!),
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: _dueDate != null
                                              ? theme.colorScheme.primary
                                              : theme.disabledColor,
                                        ),
                                      ),
                                      if (_dueDate != null) ...[
                                        const SizedBox(width: 4),
                                        Semantics(
                                          button: true,
                                          label: AppLocalizations.of(
                                            context,
                                          )!.a11yClearDate,
                                          child: GestureDetector(
                                            onTap: () {
                                              _rebuild(() {
                                                _dueDate = null;
                                              });
                                              _triggerAutoSave();
                                            },
                                            child: Icon(
                                              Icons.close_rounded,
                                              size: 13,
                                              color: theme.disabledColor,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 16),

                          // Priority Property Row
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.flag_rounded,
                                    size: 16,
                                    color: theme.disabledColor,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    AppLocalizations.of(context)!.priority,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: theme.disabledColor,
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                children: TaskPriority.values.map((p) {
                                  final isSelected = _priority == p;
                                  final pColor = p == TaskPriority.high
                                      ? Colors.redAccent
                                      : (p == TaskPriority.medium
                                            ? Colors.orangeAccent
                                            : Colors.green);
                                  return Padding(
                                    padding: const EdgeInsets.only(left: 4.0),
                                    child: InkWell(
                                      onTap: () {
                                        _rebuild(() {
                                          _priority = p;
                                        });
                                        _triggerAutoSave();
                                      },
                                      borderRadius: BorderRadius.circular(6),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? pColor.withValues(alpha: 0.15)
                                              : Colors.transparent,
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                          border: Border.all(
                                            color: isSelected
                                                ? pColor.withValues(alpha: 0.4)
                                                : Colors.transparent,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              width: 6,
                                              height: 6,
                                              decoration: BoxDecoration(
                                                color: pColor,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              p.name[0].toUpperCase() +
                                                  p.name.substring(1),
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: isSelected
                                                    ? FontWeight.bold
                                                    : FontWeight.normal,
                                                color: isSelected
                                                    ? pColor
                                                    : theme.disabledColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                          const Divider(height: 16),

                          // Google Tasks Sync Switch
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            visualDensity: VisualDensity.compact,
                            dense: true,
                            title: Text(
                              l10n.syncWithGoogleTasks,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            value: _syncWithGoogleTasks,
                            onChanged: (value) {
                              _rebuild(() {
                                _syncWithGoogleTasks = value;
                              });
                              _triggerAutoSave();
                            },
                          ),

                          // Skip Reminders Switch
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            visualDensity: VisualDensity.compact,
                            dense: true,
                            title: Text(
                              l10n.doNotRemind,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            value: _skipReminders,
                            onChanged: (value) {
                              _rebuild(() {
                                _skipReminders = value;
                              });
                              _triggerAutoSave();
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Category Selector Section
                    Text(
                      l10n.category,
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: theme.disabledColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: provider.categories.map((cat) {
                        final isSelected = _categoryIds.contains(cat.id);
                        return FilterChip(
                          visualDensity: VisualDensity.compact,
                          labelStyle: const TextStyle(fontSize: 11),
                          selected: isSelected,
                          avatar: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: Color(cat.colorValue),
                              shape: BoxShape.circle,
                            ),
                          ),
                          label: Text(cat.name),
                          onSelected: (selected) {
                            _rebuild(() {
                              if (selected) {
                                _categoryIds = [cat.id];
                              } else {
                                _categoryIds.remove(cat.id);
                              }
                            });
                            _triggerAutoSave();
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),

                    // Subtasks Section (Interactive checklist)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          AppLocalizations.of(context)!.subtasksProgress(
                            '${_subTasks.where((s) => s.isCompleted).length}',
                            '${_subTasks.length}',
                          ),
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: theme.disabledColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    ...List.generate(_subTasks.length, (index) {
                      final st = _subTasks[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6.0),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 22,
                              height: 22,
                              child: Checkbox(
                                value: st.isCompleted,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                onChanged: (val) {
                                  _rebuild(() {
                                    _subTasks[index] = st.copyWith(
                                      isCompleted: val ?? false,
                                    );
                                  });
                                  _triggerAutoSave();
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                st.title,
                                style: TextStyle(
                                  fontSize: 12,
                                  decoration: st.isCompleted
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                                  color: st.isCompleted
                                      ? theme.disabledColor
                                      : theme.colorScheme.onSurface,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: AppLocalizations.of(
                                context,
                              )!.removeSubtask,
                              icon: const Icon(Icons.close_rounded, size: 14),
                              color: theme.disabledColor,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 20,
                                minHeight: 20,
                              ),
                              onPressed: () {
                                _rebuild(() {
                                  _subTasks.removeAt(index);
                                });
                                _triggerAutoSave();
                              },
                            ),
                          ],
                        ),
                      );
                    }),

                    // Inline Add Subtask Input
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.03)
                            : Colors.black.withValues(alpha: 0.02),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.add_rounded,
                            size: 16,
                            color: theme.disabledColor,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: TextField(
                              controller: _newSubtaskController,
                              style: const TextStyle(fontSize: 12),
                              decoration: InputDecoration(
                                hintText: AppLocalizations.of(
                                  context,
                                )!.addSubtaskHint,
                                hintStyle: TextStyle(
                                  fontSize: 12,
                                  color: theme.disabledColor,
                                ),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                              ),
                              onSubmitted: (text) {
                                if (text.trim().isNotEmpty) {
                                  _rebuild(() {
                                    _subTasks.add(
                                      SubTask(
                                        id: DateTime.now()
                                            .millisecondsSinceEpoch
                                            .toString(),
                                        title: text.trim(),
                                        isCompleted: false,
                                      ),
                                    );
                                    _newSubtaskController.clear();
                                  });
                                  _triggerAutoSave();
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Custom Fields Section
                    TaskCustomFieldsSection(
                      customFields: _customFields,
                      onAddField: _addCustomField,
                      onRemoveField: _removeCustomFieldAt,
                      onUpdateField: _updateCustomFieldAt,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Bottom Actions
            if (_isCreatingTask)
              FilledButton(
                onPressed: () => _saveInspectorTask(provider),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  l10n.newTask,
                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
                ),
              )
            else
              OutlinedButton(
                onPressed: () => _selectTask(null),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(l10n.save),
              ),
          ],
        ),
      ),
    );
  }
}
