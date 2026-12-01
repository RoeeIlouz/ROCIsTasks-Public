part of 'widget_customization_screen.dart';

extension _WidgetPreviewMocks on _WidgetCustomizationScreenState {
  String _previewTime(int hour, int minute) =>
      DateFormat.jm(_loc).format(DateTime(2026, 8, 21, hour, minute));

  Widget _buildLivePreview(ThemeData theme, bool isDark, bool isGlass) {
    // Style configuration based on selected theme
    final Color previewBg;
    final Color textColor;
    final Color secondaryTextColor;
    final BoxBorder? border;

    if (isGlass) {
      previewBg = isDark ? const Color(0xB31A1A1A) : const Color(0xB3FFFFFF);
      textColor = isDark ? Colors.white : const Color(0xFF1C1C1E);
      secondaryTextColor = isDark
          ? const Color(0xFFAEAEB2)
          : const Color(0xFF8E8E93);
      border = Border.all(color: Colors.white24, width: 1);
    } else if (isDark) {
      previewBg = const Color(0xFF121212);
      textColor = Colors.white;
      secondaryTextColor = const Color(0xFFAEAEB2);
      border = null;
    } else {
      previewBg = const Color(0xFFFFFFFF);
      textColor = const Color(0xFF1C1C1E);
      secondaryTextColor = const Color(0xFF8E8E93);
      border = Border.all(
        color: Colors.black.withValues(alpha: 0.08),
        width: 1,
      );
    }

    final accentColor = Color(
      int.parse(_highlightColor.replaceAll('#', '0xff')),
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: previewBg,
        borderRadius: BorderRadius.circular(18),
        border: border,
        boxShadow: isGlass
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: _buildSelectedWidgetMock(
        theme,
        textColor,
        secondaryTextColor,
        accentColor,
      ),
    );
  }

  Widget _buildSelectedWidgetMock(
    ThemeData theme,
    Color textColor,
    Color secondaryTextColor,
    Color accentColor,
  ) {
    switch (_selectedPreviewIndex) {
      case 0:
        return _buildFullCalendarMock(
          theme,
          textColor,
          secondaryTextColor,
          accentColor,
        );
      case 1:
        return _buildWeekViewMock(
          theme,
          textColor,
          secondaryTextColor,
          accentColor,
        );
      case 2:
        return _buildMonthAgendaMock(
          theme,
          textColor,
          secondaryTextColor,
          accentColor,
        );
      case 3:
        return _buildTimelineMock(
          theme,
          textColor,
          secondaryTextColor,
          accentColor,
        );
      case 4:
        return _buildQuickActionsMock(
          theme,
          textColor,
          secondaryTextColor,
          accentColor,
        );
      case 5:
        return _buildUpNextMock(
          theme,
          textColor,
          secondaryTextColor,
          accentColor,
        );
      default:
        return _buildFullCalendarMock(
          theme,
          textColor,
          secondaryTextColor,
          accentColor,
        );
    }
  }

  Widget _buildFullCalendarMock(
    ThemeData theme,
    Color textColor,
    Color secondaryTextColor,
    Color accentColor,
  ) {
    return Column(
      children: [
        // Header Mock
        Row(
          children: [
            Text(
              '❮',
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
            Expanded(
              child: Text(
                DateFormat.yMMMM(
                  _loc,
                ).format(_WidgetCustomizationScreenState._previewDate),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
            Text(
              '❯',
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
            const SizedBox(width: 10),
            Text('⦿', style: TextStyle(color: accentColor, fontSize: 15)),
            const SizedBox(width: 10),
            Text(
              '+',
              style: TextStyle(
                color: accentColor,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Filters Mock
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildMockFilter(
              AppLocalizations.of(context)!.tasks,
              _showTasks,
              textColor,
              theme,
            ),
            const SizedBox(width: 6),
            _buildMockFilter('Google', _showGoogle, textColor, theme),
          ],
        ),
        const SizedBox(height: 10),

        // Weekdays Header Mock
        Row(
          children: [
            if (_showWeekNumbers)
              Expanded(
                child: Center(
                  child: Text(
                    '#',
                    style: TextStyle(
                      color: secondaryTextColor,
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ),
            ...List.generate(7, (index) {
              final dayOfWeek = (_startOfWeek + index - 1) % 7 + 1;
              final dayLetter = DateFormat(
                'EEEEE',
                _loc,
              ).format(DateTime(2026, 8, 16 + dayOfWeek));
              final Color dayColor;
              if (_weekendHighlight) {
                if (dayOfWeek == 7) {
                  dayColor = Colors.redAccent;
                } else if (dayOfWeek == 6) {
                  dayColor = Colors.blueAccent;
                } else {
                  dayColor = textColor;
                }
              } else {
                dayColor = textColor;
              }

              return Expanded(
                child: Center(
                  child: Text(
                    dayLetter,
                    style: TextStyle(
                      color: dayColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
        const SizedBox(height: 6),

        // Mini Calendar Grid Mock (1 row)
        Row(
          children: [
            if (_showWeekNumbers)
              Expanded(
                child: Center(
                  child: Text(
                    '34',
                    style: TextStyle(
                      color: secondaryTextColor,
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ),
            ...List.generate(7, (index) {
              final dayOfWeek = (_startOfWeek + index - 1) % 7 + 1;
              final dayNum = 17 + index;
              final isToday = dayNum == 21;
              final isSelected = dayNum == 21;
              final isSun = dayOfWeek == 7;
              final isSat = dayOfWeek == 6;

              final Color dayTextColor;
              if (isToday || isSelected) {
                dayTextColor = accentColor;
              } else if (_weekendHighlight && isSun) {
                dayTextColor = Colors.redAccent;
              } else if (_weekendHighlight && isSat) {
                dayTextColor = Colors.blueAccent;
              } else {
                dayTextColor = textColor;
              }

              BoxDecoration? cellDec;
              if (isToday) {
                cellDec = BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  border: Border.all(color: accentColor, width: 1.5),
                  borderRadius: BorderRadius.circular(8),
                );
              }

              return Expanded(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    margin: const EdgeInsets.all(2),
                    decoration: cellDec,
                    child: Center(
                      child: Text(
                        '$dayNum',
                        style: TextStyle(
                          color: dayTextColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ],
    );
  }

  /// The Week View widget: ROCIs Schedule's weekly timetable with a few
  /// sample blocks (classes, events and a task).
  Widget _buildWeekViewMock(
    ThemeData theme,
    Color textColor,
    Color secondaryTextColor,
    Color accentColor,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final offset =
        (_WidgetCustomizationScreenState._previewDate.weekday -
            _startOfWeek +
            7) %
        7;
    final weekStart = DateTime(
      _WidgetCustomizationScreenState._previewDate.year,
      _WidgetCustomizationScreenState._previewDate.month,
      _WidgetCustomizationScreenState._previewDate.day - offset,
    );
    final days = List.generate(
      7,
      (i) => DateTime(weekStart.year, weekStart.month, weekStart.day + i),
    );
    const firstHour = 9;
    const hours = 5;
    const hourHeight = 22.0;
    const axisWidth = 24.0;
    final gridLine = textColor.withValues(alpha: 0.1);
    // (day column, start hour, length in hours, title, color)
    final blocks = [
      (1, 9.0, 1.5, l10n.previewSampleDesignReview, accentColor),
      (3, 10.0, 1.0, l10n.previewSampleDesignReview, const Color(0xFF0EA5E9)),
      (
        offset,
        11.0,
        1.0,
        l10n.previewSampleUpdateDeps,
        const Color(0xFF10B981),
      ),
      (5, 12.0, 1.5, l10n.previewSampleUpdateDeps, const Color(0xFFF59E0B)),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${DateFormat.MMMd(_loc).format(days.first)} – ${DateFormat.MMMd(_loc).format(days.last)}',
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    l10n.weekViewThisWeek,
                    style: TextStyle(
                      color: accentColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_left_rounded, size: 18, color: textColor),
            Icon(Icons.chevron_right_rounded, size: 18, color: textColor),
            const SizedBox(width: 6),
            Icon(Icons.add, size: 18, color: textColor),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: gridLine),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Container(
                color: textColor.withValues(alpha: 0.04),
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    const SizedBox(width: axisWidth),
                    ...List.generate(7, (i) {
                      final isToday = i == offset;
                      return Expanded(
                        child: Column(
                          children: [
                            Text(
                              DateFormat('EEEEE', _loc).format(days[i]),
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: isToday
                                    ? accentColor
                                    : textColor.withValues(alpha: 0.6),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: isToday
                                    ? accentColor
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${days[i].day}',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: isToday
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  color: isToday
                                      ? (accentColor.computeLuminance() > 0.6
                                            ? Colors.black
                                            : Colors.white)
                                      : textColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
              SizedBox(
                height: hours * hourHeight,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final colWidth = (constraints.maxWidth - axisWidth) / 7;
                    return Stack(
                      children: [
                        for (var h = 0; h < hours; h++) ...[
                          PositionedDirectional(
                            start: 0,
                            top: h * hourHeight + 2,
                            width: axisWidth,
                            child: Text(
                              (firstHour + h).toString().padLeft(2, '0'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.w600,
                                color: textColor.withValues(alpha: 0.45),
                              ),
                            ),
                          ),
                          if (h > 0)
                            PositionedDirectional(
                              start: axisWidth,
                              end: 0,
                              top: h * hourHeight,
                              child: Container(height: 0.7, color: gridLine),
                            ),
                        ],
                        for (var c = 0; c < 7; c++)
                          PositionedDirectional(
                            start: axisWidth + c * colWidth,
                            top: 0,
                            bottom: 0,
                            child: Container(width: 0.7, color: gridLine),
                          ),
                        for (final b in blocks)
                          PositionedDirectional(
                            start: axisWidth + b.$1 * colWidth + 1.5,
                            width: colWidth - 3,
                            top: (b.$2 - firstHour) * hourHeight + 1,
                            height: b.$3 * hourHeight - 2,
                            child: Container(
                              decoration: BoxDecoration(
                                color: b.$5.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(5),
                                border: BorderDirectional(
                                  start: BorderSide(color: b.$5, width: 3),
                                ),
                              ),
                              padding: const EdgeInsetsDirectional.only(
                                start: 2,
                                top: 1,
                              ),
                              child: Text(
                                b.$4,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 7.5,
                                  height: 1.15,
                                  fontWeight: FontWeight.bold,
                                  color: textColor,
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMonthAgendaMock(
    ThemeData theme,
    Color textColor,
    Color secondaryTextColor,
    Color accentColor,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left mini month
        Expanded(
          flex: 4,
          child: Column(
            children: [
              Text(
                DateFormat.yMMMM(
                  _loc,
                ).format(_WidgetCustomizationScreenState._previewDate),
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                    .map(
                      (d) => Text(
                        d,
                        style: TextStyle(
                          fontSize: 9,
                          color: secondaryTextColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [17, 18, 19, 20, 21, 22, 23].map((d) {
                  final isToday = d == 21;
                  return Container(
                    padding: const EdgeInsets.all(2),
                    decoration: isToday
                        ? BoxDecoration(
                            color: accentColor,
                            shape: BoxShape.circle,
                          )
                        : null,
                    child: Text(
                      '$d',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: isToday ? Colors.white : textColor,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Container(
          width: 1,
          height: 60,
          color: secondaryTextColor.withValues(alpha: 0.2),
        ),
        const SizedBox(width: 10),
        // Right side agenda
        Expanded(
          flex: 5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${AppLocalizations.of(context)!.previewAgenda} · ${DateFormat.MMMd(_loc).format(_WidgetCustomizationScreenState._previewDate)}',
                style: TextStyle(
                  color: accentColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 4),
              _buildAgendaRowMock(
                AppLocalizations.of(context)!.previewSampleSprintPlanning,
                _previewTime(9, 0),
                accentColor,
                textColor,
                secondaryTextColor,
                isDone: false,
                compact: true,
              ),
              const SizedBox(height: 4),
              _buildAgendaRowMock(
                AppLocalizations.of(context)!.previewSampleGroceryShopping,
                _previewTime(18, 0),
                const Color(0xFFF59E0B),
                textColor,
                secondaryTextColor,
                isDone: false,
                compact: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTimelineMock(
    ThemeData theme,
    Color textColor,
    Color secondaryTextColor,
    Color accentColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '${AppLocalizations.of(context)!.quickDateToday.toUpperCase()} · ${DateFormat.MMMEd(_loc).format(_WidgetCustomizationScreenState._previewDate)}',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: accentColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _buildTimelineRowMock(
          _previewTime(9, 0),
          AppLocalizations.of(context)!.previewSampleStandup,
          AppLocalizations.of(context)!.previewSampleMeet,
          accentColor,
          textColor,
          secondaryTextColor,
        ),
        const SizedBox(height: 6),
        _buildTimelineRowMock(
          _previewTime(11, 30),
          AppLocalizations.of(context)!.previewSampleRelease,
          AppLocalizations.of(context)!.previewSampleProductTasks,
          const Color(0xFF10B981),
          textColor,
          secondaryTextColor,
        ),
      ],
    );
  }

  Widget _buildQuickActionsMock(
    ThemeData theme,
    Color textColor,
    Color secondaryTextColor,
    Color accentColor,
  ) {
    final actions = [
      {
        'icon': Icons.add_task_rounded,
        'label': AppLocalizations.of(context)!.newTask,
        'color': accentColor,
      },
      {
        'icon': Icons.shopping_basket_rounded,
        'label': AppLocalizations.of(context)!.previewGrocery,
        'color': const Color(0xFF10B981),
      },
      {
        'icon': Icons.calendar_month_rounded,
        'label': AppLocalizations.of(context)!.calendar,
        'color': const Color(0xFFF59E0B),
      },
      {
        'icon': Icons.lock_outline_rounded,
        'label': AppLocalizations.of(context)!.privateLabel,
        'color': const Color(0xFFEF4444),
      },
    ];

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              AppLocalizations.of(context)!.widgetNameQuickActions,
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
            Text(
              _previewTime(9, 41),
              style: TextStyle(
                color: secondaryTextColor,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: actions.map((a) {
            final aColor = a['color'] as Color;
            return Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: aColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: aColor.withValues(alpha: 0.25)),
                ),
                child: Column(
                  children: [
                    Icon(a['icon'] as IconData, size: 18, color: aColor),
                    const SizedBox(height: 3),
                    Text(
                      a['label'] as String,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildUpNextMock(
    ThemeData theme,
    Color textColor,
    Color secondaryTextColor,
    Color accentColor,
  ) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 36,
          decoration: BoxDecoration(
            color: accentColor,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Icon(Icons.check_circle_outline_rounded, color: accentColor, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppLocalizations.of(context)!.previewNextEvent(
                  AppLocalizations.of(context)!.previewSampleLaunchReview,
                ),
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                AppLocalizations.of(
                  context,
                )!.previewStartsIn('25', _previewTime(11, 0)),
                style: TextStyle(color: secondaryTextColor, fontSize: 11),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            AppLocalizations.of(context)!.widgetNameUpNext,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: accentColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAgendaRowMock(
    String title,
    String time,
    Color tagColor,
    Color textColor,
    Color secondaryTextColor, {
    required bool isDone,
    bool compact = false,
  }) {
    return Row(
      children: [
        Icon(
          isDone
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          size: compact ? 14 : 18,
          color: isDone ? tagColor : secondaryTextColor,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: isDone ? secondaryTextColor : textColor,
              fontSize: compact ? 10 : 12,
              fontWeight: FontWeight.w600,
              decoration: isDone ? TextDecoration.lineThrough : null,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          time,
          style: TextStyle(
            color: secondaryTextColor,
            fontSize: compact ? 9 : 10,
          ),
        ),
      ],
    );
  }

  Widget _buildTimelineRowMock(
    String time,
    String title,
    String subtitle,
    Color tagColor,
    Color textColor,
    Color secondaryTextColor,
  ) {
    return Row(
      children: [
        SizedBox(
          width: 58,
          child: Text(
            time,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: secondaryTextColor,
            ),
          ),
        ),
        Container(
          width: 3,
          height: 28,
          decoration: BoxDecoration(
            color: tagColor,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
                maxLines: 1,
              ),
              Text(
                subtitle,
                style: TextStyle(color: secondaryTextColor, fontSize: 9),
                maxLines: 1,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMockFilter(
    String text,
    bool active,
    Color textColor,
    ThemeData theme,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: active
            ? theme.colorScheme.primary.withValues(alpha: 0.15)
            : Colors.transparent,
        border: Border.all(
          color: active
              ? theme.colorScheme.primary
              : textColor.withValues(alpha: 0.2),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: active
              ? theme.colorScheme.primary
              : textColor.withValues(alpha: 0.6),
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
