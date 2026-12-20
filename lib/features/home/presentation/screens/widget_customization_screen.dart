import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rocis_tasks/features/home/services/full_calendar_widget_service.dart';
import 'package:rocis_tasks/core/services/widget_data_service.dart';
import 'package:rocis_tasks/features/tasks/presentation/providers/task_provider.dart';
import 'package:rocis_tasks/core/services/auth_service.dart';
import 'package:rocis_tasks/shared/ui/ui_kit.dart';
import 'package:rocis_tasks/shared/ui/widgets/app_color_picker_sheet.dart';
import 'package:rocis_tasks/l10n/app_localizations.dart';

part 'widget_preview_mocks.dart';

class WidgetCustomizationScreen extends StatefulWidget {
  const WidgetCustomizationScreen({super.key});

  @override
  State<WidgetCustomizationScreen> createState() =>
      _WidgetCustomizationScreenState();
}

class _WidgetCustomizationScreenState extends State<WidgetCustomizationScreen> {
  bool _showWeekNumbers = false;
  bool _weekendHighlight = true;
  String _widgetTheme = 'system';
  bool _showTasks = true;
  bool _showGoogle = true;
  int _startOfWeek = 7;
  String _highlightColor = '#E5323F';
  String _selectedCategoryFilter = 'all';
  bool _isLoading = true;
  int _selectedPreviewIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _showWeekNumbers =
            prefs.getBool('full_calendar_show_week_numbers') ?? false;
        _weekendHighlight =
            prefs.getBool('full_calendar_weekend_highlight') ?? true;
        _widgetTheme = prefs.getString('full_calendar_theme') ?? 'system';
        _showTasks = prefs.getBool('full_calendar_show_tasks') ?? true;
        _showGoogle = prefs.getBool('full_calendar_show_google') ?? true;
        _startOfWeek = prefs.getInt('full_calendar_start_of_week') ?? 7;
        _highlightColor =
            prefs.getString('full_calendar_highlight_color') ?? '#E5323F';
        _selectedCategoryFilter =
            prefs.getString('widget_filter_category_id') ?? 'all';
        _isLoading = false;
      });
    } catch (_) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _saveSetting(String key, dynamic value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (value is bool) {
        await prefs.setBool(key, value);
        await HomeWidget.saveWidgetData<bool>(key, value);
      } else if (value is String) {
        await prefs.setString(key, value);
        await HomeWidget.saveWidgetData<String>(key, value);
      } else if (value is int) {
        await prefs.setInt(key, value);
        await HomeWidget.saveWidgetData<int>(key, value);
      }

      // Update widgets dynamically
      if (mounted) {
        final fullCalendarService = Provider.of<FullCalendarWidgetService>(
          context,
          listen: false,
        );
        final widgetDataService = Provider.of<WidgetDataService>(
          context,
          listen: false,
        );
        final taskProvider = Provider.of<TaskProvider>(context, listen: false);
        final authService = Provider.of<AuthService>(context, listen: false);

        await fullCalendarService.updateFullCalendarWidget(
          userId: authService.currentUser?.uid,
        );
        await widgetDataService.updateAllWidgets(
          taskProvider.tasks,
          taskProvider.getCategoryById,
          userId: authService.currentUser?.uid,
        );
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final themeService = Provider.of<ThemeService>(context);
    final l10n = AppLocalizations.of(context)!;

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.widgetSettings)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    // Determine current theme settings for the live preview
    final isDark =
        _widgetTheme == 'dark' ||
        (_widgetTheme == 'system' && theme.brightness == Brightness.dark);
    final isGlass = _widgetTheme == 'glassmorphic';

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.widgetSettings),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          // 1. Live Preview Section & Switcher
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppLocalizations.of(context)!.liveWidgetPreview,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _getWidgetTag(_selectedPreviewIndex),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _buildWidgetSwitcher(theme, l10n),
          const SizedBox(height: 12),
          _buildLivePreview(theme, isDark, isGlass),
          const SizedBox(height: 24),

          // 2. Theme Selection
          Text(
            l10n.widgetTheme,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          _buildThemeSelector(theme, themeService),
          const SizedBox(height: 24),

          // 3. Accent Color Selection
          Text(
            l10n.widgetAccentColor,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          _buildColorPicker(theme),
          const SizedBox(height: 24),

          // 4. Toggles & Behavior (Active for Calendar widgets)
          Text(
            AppLocalizations.of(context)!.calendarWidgetBehavior,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          _buildTogglesCard(theme, l10n),
          const SizedBox(height: 24),

          // 5. Available Home Widgets Gallery
          Text(
            l10n.widgetSuiteTitle,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.widgetSuiteSubtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 12),
          _buildWidgetSuiteSection(theme, l10n),
        ],
      ),
    );
  }

  String _getWidgetTag(int index) {
    switch (index) {
      case 0:
        return '4×4 · ${AppLocalizations.of(context)!.calendar}';
      case 1:
        return '4×4 · ${AppLocalizations.of(context)!.weekViewWidgetTitle}';
      case 2:
        return '4×4 · ${AppLocalizations.of(context)!.widgetNameMonthList}';
      case 3:
        return '4×3 · ${AppLocalizations.of(context)!.widgetNameTimeline}';
      case 4:
        return '2×2 · ${AppLocalizations.of(context)!.widgetNameQuickActions}';
      case 5:
        return '3×1 · ${AppLocalizations.of(context)!.widgetNameUpNext}';
      default:
        return AppLocalizations.of(context)!.widgetGeneric;
    }
  }

  Widget _buildWidgetSwitcher(ThemeData theme, AppLocalizations l10n) {
    final tabs = [
      {'icon': Icons.calendar_month_rounded, 'name': l10n.calendar},
      {'icon': Icons.view_week_rounded, 'name': l10n.weekViewWidgetTitle},
      {
        'icon': Icons.calendar_view_month_rounded,
        'name': l10n.widgetNameMonthList,
      },
      {'icon': Icons.timeline_rounded, 'name': l10n.widgetNameTimeline},
      {'icon': Icons.add_task_rounded, 'name': l10n.widgetNameQuickActions},
      {'icon': Icons.play_arrow_rounded, 'name': l10n.widgetNameUpNext},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: List.generate(tabs.length, (i) {
          final isSelected = _selectedPreviewIndex == i;
          final item = tabs[i];
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _selectedPreviewIndex = i;
                });
              },
              borderRadius: BorderRadius.circular(12),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? theme.colorScheme.primary
                        : theme.dividerColor.withValues(alpha: 0.15),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      item['icon'] as IconData,
                      size: 16,
                      color: isSelected
                          ? Colors.white
                          : theme.colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      item['name'] as String,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.w500,
                        color: isSelected
                            ? Colors.white
                            : theme.colorScheme.onSurface.withValues(
                                alpha: 0.8,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  /// Sample date in the widget previews (a Friday); formatted per locale.
  static final _previewDate = DateTime(2026, 8, 21);
  String get _loc => Localizations.localeOf(context).toString();

  Widget _buildThemeSelector(ThemeData theme, ThemeService themeService) {
    final l10n = AppLocalizations.of(context)!;
    final themes = [
      {
        'id': 'system',
        'label': l10n.widgetThemeSystem,
        'icon': Icons.brightness_auto,
      },
      {'id': 'light', 'label': l10n.widgetThemeLight, 'icon': Icons.light_mode},
      {'id': 'dark', 'label': l10n.widgetThemeDark, 'icon': Icons.dark_mode},
      {
        'id': 'glassmorphic',
        'label': l10n.widgetThemeGlassmorphic,
        'icon': Icons.blur_on,
      },
    ];

    return GlassContainer(
      padding: const EdgeInsets.all(8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double itemWidth = (constraints.maxWidth - 24) / 2;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: themes.map((t) {
              final isSel = _widgetTheme == t['id'];
              return Semantics(
                button: true,
                selected: isSel,
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _widgetTheme = t['id'] as String;
                    });
                    _saveSetting('full_calendar_theme', t['id']);
                  },
                  child: Container(
                    width: itemWidth,
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isSel
                          ? theme.colorScheme.primary.withValues(alpha: 0.15)
                          : Colors.transparent,
                      border: Border.all(
                        color: isSel
                            ? theme.colorScheme.primary
                            : theme.dividerColor.withValues(alpha: 0.1),
                        width: 1.5,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          t['icon'] as IconData,
                          color: isSel
                              ? theme.colorScheme.primary
                              : theme.iconTheme.color?.withValues(alpha: 0.7),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            t['label'] as String,
                            style: TextStyle(
                              color: isSel
                                  ? theme.colorScheme.primary
                                  : theme.textTheme.bodyMedium?.color,
                              fontWeight: isSel
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              fontSize: 12,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }

  Widget _buildColorPicker(ThemeData theme) {
    final colors = [
      {'hex': '#E5323F', 'name': 'ROCIs Red', 'color': const Color(0xFFE5323F)},
      {'hex': '#6366F1', 'name': 'Indigo', 'color': const Color(0xFF6366F1)},
      {'hex': '#10B981', 'name': 'Emerald', 'color': const Color(0xFF10B981)},
      {'hex': '#F59E0B', 'name': 'Orange', 'color': const Color(0xFFF59E0B)},
      {'hex': '#EF4444', 'name': 'Red', 'color': const Color(0xFFEF4444)},
      {'hex': '#06B6D4', 'name': 'Cyan', 'color': const Color(0xFF06B6D4)},
      {'hex': '#0284C7', 'name': 'Sky', 'color': const Color(0xFF0284C7)},
    ];

    final isCustomSelected = !colors.any(
      (c) =>
          (c['hex'] as String).toLowerCase() == _highlightColor.toLowerCase(),
    );

    Color currentColor;
    try {
      final hexClean = _highlightColor.replaceFirst('#', '');
      currentColor = Color(
        int.parse(hexClean.length == 6 ? 'FF$hexClean' : hexClean, radix: 16),
      );
    } catch (_) {
      currentColor = const Color(0xFF6366F1);
    }

    return GlassContainer(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          ...colors.map((c) {
            final isSelected =
                _highlightColor.toLowerCase() ==
                (c['hex'] as String).toLowerCase();
            final itemColor = c['color'] as Color;

            return Semantics(
              button: true,
              selected: isSelected,
              label: AppLocalizations.of(
                context,
              )!.a11yColorHex(c['hex'] as String),
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _highlightColor = c['hex'] as String;
                  });
                  _saveSetting('full_calendar_highlight_color', c['hex']);
                  // An explicit pick overrides the app's accent on the widget.
                  _saveSetting('full_calendar_highlight_custom', true);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: itemColor,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? Colors.white : Colors.transparent,
                      width: 3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: itemColor.withValues(
                          alpha: isSelected ? 0.6 : 0.2,
                        ),
                        blurRadius: isSelected ? 8 : 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: isSelected
                      ? const Icon(Icons.check, color: Colors.white, size: 18)
                      : null,
                ),
              ),
            );
          }),
          // Expandable custom color picker button
          Semantics(
            button: true,
            label: AppLocalizations.of(context)!.customColor,
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                AppColorPickerSheet.show(
                  context: context,
                  title: AppLocalizations.of(context)!.widgetAccentColor,
                  initialColor: currentColor,
                  presetColors: colors.map((c) => c['color'] as Color).toList(),
                  onColorChanged: (newColor) {
                    final hex =
                        '#${newColor.toARGB32().toRadixString(16).padLeft(8, '0')}';
                    setState(() {
                      _highlightColor = hex;
                    });
                    _saveSetting('full_calendar_highlight_color', hex);
                    _saveSetting('full_calendar_highlight_custom', true);
                  },
                );
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isCustomSelected
                      ? currentColor
                      : theme.colorScheme.surfaceContainerHighest.withValues(
                          alpha: 0.5,
                        ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isCustomSelected
                        ? Colors.white
                        : theme.colorScheme.outline.withValues(alpha: 0.4),
                    width: isCustomSelected ? 3 : 1.5,
                  ),
                  boxShadow: [
                    if (isCustomSelected)
                      BoxShadow(
                        color: currentColor.withValues(alpha: 0.6),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                  ],
                ),
                child: Icon(
                  isCustomSelected ? Icons.check : Icons.colorize_rounded,
                  color: isCustomSelected
                      ? (currentColor.computeLuminance() > 0.5
                            ? Colors.black
                            : Colors.white)
                      : theme.colorScheme.primary,
                  size: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTogglesCard(ThemeData theme, AppLocalizations l10n) {
    return GlassContainer(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          // Show Week Numbers
          SwitchListTile(
            secondary: Icon(
              Icons.format_list_numbered,
              color: theme.colorScheme.primary,
            ),
            title: Text(l10n.showWeekNumbers),
            subtitle: Text(l10n.showWeekNumbersHint),
            value: _showWeekNumbers,
            onChanged: (val) {
              HapticFeedback.selectionClick();
              setState(() {
                _showWeekNumbers = val;
              });
              _saveSetting('full_calendar_show_week_numbers', val);
            },
          ),
          const Divider(height: 1),

          // Highlight Weekends
          SwitchListTile(
            secondary: Icon(Icons.date_range, color: theme.colorScheme.primary),
            title: Text(l10n.weekendHighlights),
            value: _weekendHighlight,
            onChanged: (val) {
              HapticFeedback.selectionClick();
              setState(() {
                _weekendHighlight = val;
              });
              _saveSetting('full_calendar_weekend_highlight', val);
            },
          ),
          const Divider(height: 1),

          // Show Tasks
          SwitchListTile(
            secondary: Icon(
              Icons.check_box_outlined,
              color: theme.colorScheme.primary,
            ),
            title: Text(l10n.showCalendarTasks),
            value: _showTasks,
            onChanged: (val) {
              HapticFeedback.selectionClick();
              setState(() {
                _showTasks = val;
              });
              _saveSetting('full_calendar_show_tasks', val);
            },
          ),
          const Divider(height: 1),

          // Show Google Calendar
          SwitchListTile(
            secondary: Icon(
              Icons.calendar_month,
              color: theme.colorScheme.primary,
            ),
            title: Text(l10n.showGoogleCalendar),
            value: _showGoogle,
            onChanged: (val) {
              HapticFeedback.selectionClick();
              setState(() {
                _showGoogle = val;
              });
              _saveSetting('full_calendar_show_google', val);
            },
          ),
          const Divider(height: 1),

          // Start of Week Dropdown
          ListTile(
            leading: Icon(
              Icons.first_page_rounded,
              color: theme.colorScheme.primary,
            ),
            title: Text(l10n.startOfWeek),
            trailing: DropdownButton<int>(
              value: _startOfWeek,
              dropdownColor: theme.colorScheme.surfaceContainerLow,
              underline: const SizedBox(),
              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: theme.iconTheme.color?.withValues(alpha: 0.7),
              ),
              items: [
                DropdownMenuItem(value: 7, child: Text(l10n.sunday)),
                DropdownMenuItem(value: 1, child: Text(l10n.monday)),
                DropdownMenuItem(value: 6, child: Text(l10n.saturday)),
              ],
              onChanged: (val) {
                if (val != null) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _startOfWeek = val;
                  });
                  _saveSetting('full_calendar_start_of_week', val);
                }
              },
            ),
          ),
          const Divider(height: 1),

          // Task Category Filter Dropdown
          Builder(
            builder: (context) {
              final taskProvider = Provider.of<TaskProvider>(context);
              final categories = taskProvider.categories;

              return ListTile(
                leading: Icon(
                  Icons.label_outline_rounded,
                  color: theme.colorScheme.primary,
                ),
                title: Text(l10n.categories),
                subtitle: Text(
                  AppLocalizations.of(context)!.filterWidgetTasks,
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: DropdownButton<String>(
                  value: _selectedCategoryFilter,
                  dropdownColor: theme.colorScheme.surfaceContainerLow,
                  underline: const SizedBox(),
                  icon: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: theme.iconTheme.color?.withValues(alpha: 0.7),
                  ),
                  items: [
                    DropdownMenuItem(value: 'all', child: Text(l10n.all)),
                    ...categories.map((c) {
                      return DropdownMenuItem(
                        value: c.id,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              margin: const EdgeInsets.only(right: 6),
                              decoration: BoxDecoration(
                                color: Color(c.colorValue),
                                shape: BoxShape.circle,
                              ),
                            ),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 110),
                              child: Text(
                                c.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _selectedCategoryFilter = val;
                      });
                      _saveSetting('widget_filter_category_id', val);
                    }
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  static const _widgetChannel = MethodChannel('com.rocisapps.tasks/widget');

  /// Asks the launcher to add [provider] to the home screen.
  Future<void> _pinWidget(String provider, AppLocalizations l10n) async {
    bool requested = false;
    try {
      requested =
          await _widgetChannel.invokeMethod<bool>('pinWidget', {
            'provider': provider,
          }) ??
          false;
    } catch (_) {}
    if (!requested && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.widgetPinUnsupported),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _buildWidgetSuiteSection(ThemeData theme, AppLocalizations l10n) {
    final widgets = [
      {
        'title': l10n.fullCalendarWidgetTitle,
        'subtitle': l10n.fullCalendarWidgetSubtitle,
        'icon': Icons.calendar_month_rounded,
        'tag': '4x4',
        'color': const Color(0xFF8B5CF6),
        'previewIndex': 0,
        'provider': 'FullCalendarWidgetProvider',
      },
      {
        'title': l10n.weekViewWidgetTitle,
        'subtitle': l10n.weekViewWidgetSubtitle,
        'icon': Icons.view_week_rounded,
        'tag': '4x4 / 5x4',
        'color': const Color(0xFF6366F1),
        'previewIndex': 1,
        'provider': 'WeekViewWidgetProvider',
      },
      {
        'title': l10n.monthAgendaWidgetTitle,
        'subtitle': l10n.monthAgendaWidgetSubtitle,
        'icon': Icons.calendar_view_month_rounded,
        'tag': '4x4 / 4x3',
        'color': const Color(0xFF10B981),
        'previewIndex': 2,
        'provider': 'MonthAgendaWidgetProvider',
      },
      {
        'title': l10n.timelineAgendaWidgetTitle,
        'subtitle': l10n.timelineAgendaWidgetSubtitle,
        'icon': Icons.timeline_rounded,
        'tag': '4x3 / 4x4',
        'color': const Color(0xFFF59E0B),
        'previewIndex': 3,
        'provider': 'TimelineAgendaWidgetProvider',
      },
      {
        'title': l10n.quickActionWidgetTitle,
        'subtitle': l10n.quickActionWidgetSubtitle,
        'icon': Icons.add_task_rounded,
        'tag': '2x2',
        'color': const Color(0xFFEF4444),
        'previewIndex': 4,
        'provider': 'QuickActionWidgetProvider',
      },
      {
        'title': l10n.upNextWidgetTitle,
        'subtitle': l10n.upNextWidgetSubtitle,
        'icon': Icons.play_arrow_rounded,
        'tag': '3x1 / 4x1',
        'color': const Color(0xFF06B6D4),
        'previewIndex': 5,
        'provider': 'UpNextWidgetProvider',
      },
      {
        'title': l10n.tasksWidgetTitle,
        'subtitle': l10n.tasksWidgetSubtitle,
        'icon': Icons.checklist_rounded,
        'tag': '4x3',
        'color': const Color(0xFF0284C7),
        'previewIndex': null,
        'provider': 'TaskWidgetProvider',
      },
      {
        'title': l10n.kanbanWidget,
        'subtitle': l10n.kanbanWidgetDesc,
        'icon': Icons.view_kanban_rounded,
        'tag': '4x3',
        'color': const Color(0xFF14B8A6),
        'previewIndex': null,
        'provider': 'KanbanWidgetProvider',
      },
    ];

    return Column(
      children: widgets.map((w) {
        final iconColor = w['color'] as Color;
        final previewIndex = w['previewIndex'] as int?;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            onTap: previewIndex == null
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _selectedPreviewIndex = previewIndex;
                    });
                  },
            borderRadius: BorderRadius.circular(16),
            child: GlassContainer(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: iconColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      w['icon'] as IconData,
                      color: iconColor,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                w['title'] as String,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary.withValues(
                                  alpha: 0.1,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                w['tag'] as String,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          w['subtitle'] as String,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.textTheme.bodySmall?.color?.withValues(
                              alpha: 0.75,
                            ),
                          ),
                        ),
                        if (!kIsWeb) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton.icon(
                              onPressed: () =>
                                  _pinWidget(w['provider'] as String, l10n),
                              icon: const Icon(
                                Icons.add_to_home_screen_rounded,
                                size: 18,
                              ),
                              label: Text(l10n.addToHomeScreen),
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
