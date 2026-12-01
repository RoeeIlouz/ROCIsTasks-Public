import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:rocis_tasks/core/services/auth_service.dart';
import 'package:rocis_tasks/features/categories/domain/models/category.dart';
import 'package:rocis_tasks/features/tasks/presentation/providers/task_provider.dart';
import 'package:rocis_tasks/features/tasks/services/task_share_service.dart';
import 'package:rocis_tasks/l10n/app_localizations.dart';

/// Shares a copy of a list (a category and its open tasks) as a link that
/// anyone can open to add the same list, with a store link for people who
/// don't have the app yet.
class ShareListAction {
  ShareListAction._();

  /// Play listing with an install referrer, so list shares can be measured.
  static const String playUrl =
      'https://play.google.com/store/apps/details?id=com.rocisapps.tasks'
      '&referrer=utm_source%3Dlist_share%26utm_medium%3Dshare';

  /// Whether [category] can be shared by the signed-in user: private lists
  /// stay private, and uploading needs an account.
  static bool canShare(BuildContext context, Category category) =>
      !category.isPrivate &&
      context.read<AuthService?>()?.currentUser != null;

  static Future<void> share(BuildContext context, Category category) async {
    HapticFeedback.lightImpact();
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final uid = context.read<AuthService>().currentUser?.uid;
    if (uid == null) return;
    final tasks = context
        .read<TaskProvider>()
        .tasks
        .where(
          (t) =>
              t.categoryId == category.id ||
              t.categoryIds.contains(category.id),
        );
    if (TaskShareService.shareableTasks(tasks).isEmpty) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.shareListEmpty),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    try {
      final link = await TaskShareService().uploadCloudList(
        category,
        tasks,
        authorId: uid,
      );
      await SharePlus.instance.share(
        ShareParams(
          text: [category.name, link, '', l10n.shareFooter(playUrl)].join('\n'),
          subject: category.name,
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    }
  }
}
