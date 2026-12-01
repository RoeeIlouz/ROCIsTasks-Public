import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:rocis_tasks/core/services/schedule_bridge_service.dart';
import 'package:rocis_tasks/core/utils/haptic_utils.dart';
import 'package:rocis_tasks/core/utils/icon_utils.dart';
import 'package:rocis_tasks/features/tasks/presentation/providers/task_provider.dart';
import 'package:rocis_tasks/features/tasks/services/task_share_service.dart';
import 'package:rocis_tasks/l10n/app_localizations.dart';
import 'package:rocis_tasks/shared/ui/widgets/glass_container.dart';

/// Preview of a list someone shared: its name and tasks, and a button that
/// adds copies to a list of the same name (made if needed and allowed).
class ImportListPreviewSheet extends StatefulWidget {
  const ImportListPreviewSheet({super.key, required this.list});

  final SharedListData list;

  static Future<void> show(BuildContext context, SharedListData list) =>
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => ImportListPreviewSheet(list: list),
      );

  /// Adds [list]'s tasks to the category named like it, creating that
  /// category when there is none and the plan allows one more. Returns how
  /// many tasks were added.
  static Future<int> importInto(
    TaskProvider provider,
    SharedListData list,
  ) async {
    var categoryId = ScheduleBridgeService.categoryIdForCourse(
      provider.categories,
      list.name,
    );
    if (categoryId == null &&
        list.name.trim().isNotEmpty &&
        provider.canAddCategory) {
      await provider.addCategory(list.name, list.colorValue, list.iconCode);
      categoryId = ScheduleBridgeService.categoryIdForCourse(
        provider.categories,
        list.name,
      );
    }
    for (final t in list.tasks) {
      await provider.addTask(
        t.title,
        t.description,
        t.dueDate,
        t.priority,
        categoryId,
        categoryIds: categoryId != null ? [categoryId] : null,
        subTasks: t.subTasks,
        recurrenceRule: t.recurrenceRule,
        customFields: t.customFields,
        isGroceryList: t.isGroceryList,
      );
    }
    return list.tasks.length;
  }

  @override
  State<ImportListPreviewSheet> createState() => _ImportListPreviewSheetState();
}

class _ImportListPreviewSheetState extends State<ImportListPreviewSheet> {
  static const _shown = 8;
  bool _saving = false;

  Future<void> _import() async {
    setState(() => _saving = true);
    HapticUtils.throttledLightImpact();
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final added = await ImportListPreviewSheet.importInto(
        context.read<TaskProvider>(),
        widget.list,
      );
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.listImported(added)),
          behavior: SnackBarBehavior.floating,
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final list = widget.list;
    final color = Color(list.colorValue);
    return GlassContainer(
      tintColor: color,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.importListTitle,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: color.withValues(alpha: 0.15),
                    child: Icon(
                      IconUtils.getIconData(list.iconCode),
                      color: color,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          list.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          l10n.importListSummary(list.tasks.length),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              for (final t in list.tasks.take(_shown))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Icon(
                        Icons.radio_button_unchecked_rounded,
                        size: 16,
                        color: color,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          t.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              if (list.tasks.length > _shown)
                Text(
                  '+${list.tasks.length - _shown}',
                  style: theme.textTheme.bodySmall,
                ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  onPressed: _saving || list.tasks.isEmpty ? null : _import,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.playlist_add_rounded),
                  label: Text(l10n.importListAction),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
