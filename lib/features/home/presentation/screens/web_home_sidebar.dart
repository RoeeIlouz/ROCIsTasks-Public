part of 'web_home_screen.dart';

extension _WebHomeSidebar on _WebHomeScreenState {
  // --- Sidebar Panel Builder ---
  Widget _buildSidebar(
    BuildContext context,
    dynamic user,
    CalendarProvider calendarProvider,
    AuthService authService,
    TaskProvider taskProvider,
    AppLocalizations l10n, {
    bool isCompact = false,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: isCompact ? 72 : 260,
      color: isDark ? Colors.black.withValues(alpha: 0.3) : Colors.grey[100],
      padding: EdgeInsets.symmetric(
        vertical: 24,
        horizontal: isCompact ? 8 : 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // App Logo / Branding
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: isCompact
                ? Center(
                    child: Icon(
                      Icons.check_circle_rounded,
                      size: 28,
                      color: theme.colorScheme.primary,
                    ),
                  )
                : Row(
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        size: 28,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'ROCIs Tasks',
                        style: GoogleFonts.outfit(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 32),

          // Navigation Tabs List
          Builder(
            builder: (context) {
              final activeTasksCount = taskProvider.allTasks
                  .where((t) => !t.isCompleted)
                  .length;
              return Column(
                children: [
                  _buildSidebarTab(
                    icon: Icons.task_alt_rounded,
                    label: l10n.tasks,
                    shortcut: '1',
                    badgeCount: activeTasksCount,
                    isActive: _activeTab == 'tasks',
                    isCompact: isCompact,
                    onTap: () {
                      _rebuild(() {
                        _activeTab = 'tasks';
                        _selectTask(null);
                      });
                      Provider.of<TaskProvider>(
                        context,
                        listen: false,
                      ).syncGoogleTasksToLocal();
                    },
                  ),
                  _buildSidebarTab(
                    icon: Icons.view_kanban_outlined,
                    label: l10n.boardView,
                    shortcut: '2',
                    isActive: _activeTab == 'board',
                    isCompact: isCompact,
                    onTap: () => _rebuild(() {
                      _activeTab = 'board';
                      _selectTask(null);
                    }),
                  ),
                  _buildSidebarTab(
                    icon: Icons.calendar_month_rounded,
                    label: l10n.calendar,
                    shortcut: '3',
                    isActive: _activeTab == 'calendar',
                    isCompact: isCompact,
                    onTap: () => _rebuild(() {
                      _activeTab = 'calendar';
                      _selectTask(null);
                    }),
                  ),
                  _buildSidebarTab(
                    icon: Icons.dashboard_customize_outlined,
                    label: l10n.categories,
                    shortcut: '4',
                    isActive: _activeTab == 'categories',
                    isCompact: isCompact,
                    onTap: () => _rebuild(() {
                      _activeTab = 'categories';
                      _selectTask(null);
                    }),
                  ),
                  _buildSidebarTab(
                    icon: Icons.settings_rounded,
                    label: l10n.settings,
                    shortcut: '5',
                    isActive: _activeTab == 'settings',
                    isCompact: isCompact,
                    onTap: () => _rebuild(() {
                      _activeTab = 'settings';
                      _selectTask(null);
                    }),
                  ),
                ],
              );
            },
          ),

          const Spacer(),

          // Google Calendar Connection Status banner
          if (calendarProvider.isGoogleCalendarTokenExpired &&
              !_dismissedCalendarWarning)
            isCompact
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Tooltip(
                      message: AppLocalizations.of(
                        context,
                      )!.calendarDisconnectedReconnect,
                      child: IconButton(
                        tooltip: AppLocalizations.of(
                          context,
                        )!.calendarDisconnectedReconnect,
                        icon: Icon(
                          Icons.warning_amber_rounded,
                          color: theme.colorScheme.error,
                          size: 22,
                        ),
                        onPressed: () async {
                          calendarProvider.resetTokenExpiredState();
                          final success = await authService.linkGoogleTasks();
                          if (success) {
                            calendarProvider.loadEvents();
                            taskProvider.syncGoogleTasksToLocal();
                          }
                        },
                      ),
                    ),
                  )
                : Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.errorContainer.withValues(
                        alpha: 0.4,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: theme.colorScheme.error.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: theme.colorScheme.error,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                AppLocalizations.of(
                                  context,
                                )!.calendarDisconnected,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.onErrorContainer,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () {
                                _rebuild(() {
                                  _dismissedCalendarWarning = true;
                                });
                              },
                              child: Icon(
                                Icons.close,
                                size: 14,
                                color: theme.colorScheme.onErrorContainer
                                    .withValues(alpha: 0.7),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton(
                          onPressed: () async {
                            calendarProvider.resetTokenExpiredState();
                            final success = await authService.linkGoogleTasks();
                            if (success) {
                              calendarProvider.loadEvents();
                              taskProvider.syncGoogleTasksToLocal();
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            visualDensity: VisualDensity.compact,
                            backgroundColor: theme.colorScheme.error,
                            foregroundColor: theme.colorScheme.onError,
                            elevation: 0,
                          ),
                          child: Text(
                            AppLocalizations.of(context)!.reconnect,
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ),

          // Google Tasks Connection Status banner
          if (authService.isGoogleTasksTokenExpired && !_dismissedTasksWarning)
            isCompact
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Tooltip(
                      message:
                          '${l10n.googleTasksDisconnected} - ${l10n.reconnect}',
                      child: IconButton(
                        tooltip: AppLocalizations.of(
                          context,
                        )!.calendarDisconnectedReconnect,
                        icon: Icon(
                          Icons.warning_amber_rounded,
                          color: theme.colorScheme.error,
                          size: 22,
                        ),
                        onPressed: () async {
                          final success = await authService.linkGoogleTasks();
                          if (success) {
                            calendarProvider.resetTokenExpiredState();
                            calendarProvider.loadEvents();
                            taskProvider.syncGoogleTasksToLocal();
                          }
                        },
                      ),
                    ),
                  )
                : Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.errorContainer.withValues(
                        alpha: 0.4,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: theme.colorScheme.error.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: theme.colorScheme.error,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.googleTasksDisconnected,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.onErrorContainer,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () {
                                _rebuild(() {
                                  _dismissedTasksWarning = true;
                                });
                              },
                              child: Icon(
                                Icons.close,
                                size: 14,
                                color: theme.colorScheme.onErrorContainer
                                    .withValues(alpha: 0.7),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton(
                          onPressed: () async {
                            final success = await authService.linkGoogleTasks();
                            if (success) {
                              calendarProvider.resetTokenExpiredState();
                              calendarProvider.loadEvents();
                              taskProvider.syncGoogleTasksToLocal();
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            visualDensity: VisualDensity.compact,
                            backgroundColor: theme.colorScheme.error,
                            foregroundColor: theme.colorScheme.onError,
                            elevation: 0,
                          ),
                          child: Text(
                            l10n.reconnect,
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ),

          // Google Play Shortcut
          if (!isCompact)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () async {
                    final url = Uri.parse(
                      'https://play.google.com/store/apps/details?id=com.rocisapps.tasks&pcampaignid=web_share',
                    );
                    if (await canLaunchUrl(url)) {
                      await launchUrl(
                        url,
                        mode: LaunchMode.externalApplication,
                      );
                    }
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : Colors.white.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? Colors.white10 : Colors.black12,
                      ),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.asset(
                            'assets/images/logo.png',
                            width: 32,
                            height: 32,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Icon(
                              Icons.play_arrow_rounded,
                              color: theme.colorScheme.primary,
                              size: 24,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppLocalizations.of(context)!.getAndroidApp,
                                style: GoogleFonts.outfit(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              Text(
                                AppLocalizations.of(context)!.onGooglePlay,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: theme.disabledColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 10,
                          color: theme.disabledColor,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // Sync Status Indicator
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: SyncStatusBadge(compact: isCompact),
          ),

          // User Profile Card
          if (user != null)
            isCompact
                ? Tooltip(
                    message:
                        user.email ?? AppLocalizations.of(context)!.userProfile,
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: theme.colorScheme.primary.withValues(
                        alpha: 0.15,
                      ),
                      child: Text(
                        (user.displayName != null &&
                                user.displayName!.isNotEmpty)
                            ? user.displayName![0].toUpperCase()
                            : (user.email != null && user.email!.isNotEmpty
                                  ? user.email![0].toUpperCase()
                                  : 'U'),
                        style: TextStyle(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  )
                : Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? Colors.white10 : Colors.black12,
                      ),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: theme.colorScheme.primary.withValues(
                            alpha: 0.1,
                          ),
                          child: Text(
                            (user.displayName != null &&
                                    user.displayName!.isNotEmpty)
                                ? user.displayName![0].toUpperCase()
                                : (user.email != null && user.email!.isNotEmpty
                                      ? user.email![0].toUpperCase()
                                      : 'U'),
                            style: TextStyle(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (user.displayName != null &&
                                        user.displayName!.isNotEmpty)
                                    ? user.displayName!
                                    : AppLocalizations.of(
                                        context,
                                      )!.userFallbackName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                user.email ?? '',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: theme.disabledColor,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.logout,
                            size: 18,
                            color: Colors.redAccent,
                          ),
                          onPressed: () => authService.signOut(),
                          tooltip: l10n.signOut,
                        ),
                      ],
                    ),
                  )
          else
            isCompact
                ? Tooltip(
                    message: l10n.signIn,
                    child: IconButton(
                      tooltip: AppLocalizations.of(context)!.signIn,
                      icon: const Icon(
                        Icons.login_rounded,
                        color: Colors.orangeAccent,
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const LoginScreen(),
                          ),
                        );
                      },
                    ),
                  )
                : Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? Colors.white10 : Colors.black12,
                      ),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: Colors.orangeAccent.withValues(
                            alpha: 0.1,
                          ),
                          child: const Icon(
                            Icons.person_outline_rounded,
                            size: 20,
                            color: Colors.orangeAccent,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.guestAccount,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                l10n.guestMode,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: theme.disabledColor,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        FilledButton.tonal(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const LoginScreen(),
                              ),
                            );
                          },
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            textStyle: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          child: Text(l10n.signIn),
                        ),
                      ],
                    ),
                  ),
        ],
      ),
    );
  }

  Widget _buildSidebarTab({
    required IconData icon,
    required String label,
    String? shortcut,
    int? badgeCount,
    required bool isActive,
    required VoidCallback onTap,
    bool isCompact = false,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (isCompact) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: Tooltip(
          message: badgeCount != null && badgeCount > 0
              ? '$label ($badgeCount)'
              : label,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isActive
                    ? theme.colorScheme.primary.withValues(alpha: 0.15)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    icon,
                    color: isActive
                        ? theme.colorScheme.primary
                        : theme.disabledColor,
                    size: 22,
                  ),
                  if (badgeCount != null && badgeCount > 0)
                    Positioned(
                      top: -3,
                      right: -5,
                      child: Container(
                        padding: const EdgeInsets.all(3.5),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary,
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 8,
                          minHeight: 8,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          decoration: BoxDecoration(
            color: isActive
                ? theme.colorScheme.primary.withValues(alpha: 0.1)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: isActive
                    ? theme.colorScheme.primary
                    : theme.disabledColor,
                size: 20,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                    color: isActive
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface,
                    fontSize: 14,
                  ),
                ),
              ),
              if (badgeCount != null && badgeCount > 0)
                Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: isActive
                        ? theme.colorScheme.primary.withValues(alpha: 0.2)
                        : (isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : Colors.black.withValues(alpha: 0.06)),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$badgeCount',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isActive
                          ? theme.colorScheme.primary
                          : theme.disabledColor,
                    ),
                  ),
                ),
              if (shortcut != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white10
                        : Colors.black.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isDark ? Colors.white12 : Colors.black12,
                      width: 0.5,
                    ),
                  ),
                  child: Text(
                    shortcut,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: theme.disabledColor,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
