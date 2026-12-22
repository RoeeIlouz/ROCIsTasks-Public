package com.rocisapps.tasks

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.os.Bundle
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import es.antonborri.home_widget.HomeWidgetLaunchIntent

class FullCalendarWidgetProvider : HomeWidgetProvider() {

    companion object {
        // Filter toggle actions
        const val ACTION_FILTER_TASKS = FullCalendarWidgetUtils.ACTION_FILTER_TASKS
        const val ACTION_FILTER_GOOGLE = FullCalendarWidgetUtils.ACTION_FILTER_GOOGLE
        const val ACTION_FILTER_ROCIS = FullCalendarWidgetUtils.ACTION_FILTER_ROCIS
        const val ACTION_PREV_MONTH = FullCalendarWidgetUtils.ACTION_PREV_MONTH
        const val ACTION_NEXT_MONTH = FullCalendarWidgetUtils.ACTION_NEXT_MONTH
        const val ACTION_TODAY = FullCalendarWidgetUtils.ACTION_TODAY
        
        // Preference keys
        const val PREF_SHOW_TASKS = FullCalendarWidgetUtils.PREF_SHOW_TASKS
        const val PREF_SHOW_GOOGLE = FullCalendarWidgetUtils.PREF_SHOW_GOOGLE
        const val PREF_SHOW_SCHEDULE = FullCalendarWidgetUtils.PREF_SHOW_SCHEDULE
        const val PREF_OFFSET = FullCalendarWidgetUtils.PREF_OFFSET
        
        // Unique request codes
        private const val REQUEST_CODE_FILTER_TASKS = FullCalendarWidgetUtils.REQUEST_CODE_FILTER_TASKS
        private const val REQUEST_CODE_FILTER_GOOGLE = FullCalendarWidgetUtils.REQUEST_CODE_FILTER_GOOGLE
        private const val REQUEST_CODE_FILTER_ROCIS = FullCalendarWidgetUtils.REQUEST_CODE_FILTER_ROCIS
        private const val REQUEST_CODE_PREV_MONTH = FullCalendarWidgetUtils.REQUEST_CODE_PREV_MONTH
        private const val REQUEST_CODE_NEXT_MONTH = FullCalendarWidgetUtils.REQUEST_CODE_NEXT_MONTH
        private const val REQUEST_CODE_TODAY = FullCalendarWidgetUtils.REQUEST_CODE_TODAY

        private var pendingNavRunnable: Runnable? = null
        private val navHandler by lazy { android.os.Handler(android.os.Looper.getMainLooper()) }

        private fun scheduleBackgroundNav(context: Context, uriString: String, immediate: Boolean) {
            val pending = pendingNavRunnable
            if (pending != null) {
                navHandler.removeCallbacks(pending)
            }
            if (immediate) {
                try {
                    val backgroundIntent = es.antonborri.home_widget.HomeWidgetBackgroundIntent.getBroadcast(
                        context.applicationContext, Uri.parse(uriString)
                    )
                    backgroundIntent.send()
                } catch (e: Exception) {}
            } else {
                val runnable = Runnable {
                    try {
                        val backgroundIntent = es.antonborri.home_widget.HomeWidgetBackgroundIntent.getBroadcast(
                            context.applicationContext, Uri.parse(uriString)
                        )
                        backgroundIntent.send()
                    } catch (e: Exception) {}
                }
                pendingNavRunnable = runnable
                navHandler.postDelayed(runnable, 1200)
            }
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val startOfWeek = widgetData.getInt(
            FullCalendarWidgetUtils.PREF_START_OF_WEEK,
            FullCalendarWidgetUtils.DEFAULT_START_OF_WEEK
        )
        appWidgetIds.forEach { appWidgetId ->
            try {
                val weekStart = FullCalendarWidgetUtils.weekModeStart(widgetData, appWidgetId, startOfWeek)
                // A locked (free tier) widget always shows the month with its lock.
                val showWeek = weekStart != null && WidgetLimitHelper.isWidgetAllowed(
                    context, appWidgetId, widgetData.getBoolean(FullCalendarWidgetUtils.PREF_IS_PREMIUM, false)
                )
                val views = if (weekStart != null && showWeek) {
                    buildWeekViews(context, appWidgetManager, appWidgetId, widgetData, weekStart)
                } else {
                    buildViews(context, appWidgetManager, appWidgetId, widgetData)
                }
                appWidgetManager.updateAppWidget(appWidgetId, views)
            } catch (e: Exception) {
                android.util.Log.e("FullCalendarWidget", "Failed to update widget $appWidgetId", e)
            }
        }
    }

    /**
     * Both modes are drawn to the widget's size (the week timetable, and the
     * number of event pills per day in the month), so redraw on resize.
     */
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle?
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        val widgetData = es.antonborri.home_widget.HomeWidgetPlugin.getData(context)
        onUpdate(context, appWidgetManager, intArrayOf(appWidgetId), widgetData)
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        super.onDeleted(context, appWidgetIds)
        val editor = es.antonborri.home_widget.HomeWidgetPlugin.getData(context).edit()
        appWidgetIds.forEach {
            editor
                .remove(FullCalendarWidgetUtils.PREF_WEEK_MODE_ANCHOR_PREFIX + it)
                .remove(FullCalendarWidgetUtils.PREF_WEEK_MODE_PREFIX + it)
                .remove(FullCalendarWidgetUtils.PREF_MONTH_PREFIX + it)
                .remove(FullCalendarWidgetUtils.PREF_OFFSET_PREFIX + it)
        }
        editor.apply()
        WidgetLimitHelper.onWidgetsRemoved(context, appWidgetIds)
    }

    /** Week mode: the Week View timetable with this widget's filters and a way back to the month. */
    private fun buildWeekViews(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        widgetData: SharedPreferences,
        weekStart: java.util.Calendar
    ): RemoteViews {
        val startOfWeek = widgetData.getInt(FullCalendarWidgetUtils.PREF_START_OF_WEEK, FullCalendarWidgetUtils.DEFAULT_START_OF_WEEK)
        val clampedStart = WeekViewRenderer.clampWeekStart(weekStart, startOfWeek)
        fun openShiftedWeek(deltaDays: Int): android.app.PendingIntent {
            val shifted = (clampedStart.clone() as java.util.Calendar).apply {
                add(java.util.Calendar.DAY_OF_YEAR, deltaDays)
            }
            val target = WeekViewRenderer.clampWeekStart(shifted, startOfWeek)
            return FullCalendarWidgetUtils.openWeekIntent(context, appWidgetId, WeekViewRenderer.dayKey(target))
        }
        val showTasks = widgetData.getBoolean(PREF_SHOW_TASKS, true)
        val showGoogle = widgetData.getBoolean(PREF_SHOW_GOOGLE, true)
        val showSchedule = widgetData.getBoolean(PREF_SHOW_SCHEDULE, true)
        val backIntent = Intent(context, FullCalendarWidgetProvider::class.java).apply {
            action = FullCalendarWidgetUtils.ACTION_BACK_TO_MONTH
            data = Uri.parse("rocistasks://full_calendar_month/$appWidgetId")
            putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
        }
        return WeekViewPanel.build(
            context, appWidgetManager, appWidgetId, widgetData,
            weekStart = clampedStart,
            prev = openShiftedWeek(-7),
            next = openShiftedWeek(7),
            thisWeek = FullCalendarWidgetUtils.openThisWeekIntent(context, appWidgetId),
            back = android.app.PendingIntent.getBroadcast(
                context, 0, backIntent,
                android.app.PendingIntent.FLAG_UPDATE_CURRENT or android.app.PendingIntent.FLAG_IMMUTABLE
            ),
            // The agenda data calls device calendar items "event"; the month's data, "google".
            includeType = { type ->
                FullCalendarWidgetUtils.shouldIncludeSummary(
                    if (type == "event") "google" else type, showTasks, showGoogle, showSchedule
                )
            }
        )
    }

    private fun buildViews(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        widgetData: SharedPreferences
    ): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_full_calendar_layout)
        val theme = widgetData.getString(FullCalendarWidgetUtils.PREF_THEME, FullCalendarWidgetUtils.DEFAULT_THEME)
            ?: FullCalendarWidgetUtils.DEFAULT_THEME
        val palette = FullCalendarWidgetUtils.resolvePalette(widgetData, theme, context)
        val widgetLocale = WidgetLocaleHelper.getWidgetLocale(widgetData)
        val isRtl = WidgetLocaleHelper.isRtl(widgetLocale)

        // 1. Card: the app's calendar card (surfaceContainerLow + 12% accent border).
        WidgetStyle.applyCard(views, palette, R.id.widget_fc_card_fill, R.id.widget_fc_card_stroke)
        views.setInt(
            R.id.widget_full_calendar_root, "setLayoutDirection",
            if (isRtl) android.view.View.LAYOUT_DIRECTION_RTL else android.view.View.LAYOUT_DIRECTION_LTR
        )

        // 2. Header: localized month title and actions tinted like the app's icons.
        val month = FullCalendarWidgetUtils.displayedMonth(widgetData, appWidgetId)
        val cal = month.toFirstDayCalendar()
        views.setTextViewText(R.id.widget_full_calendar_title, WidgetLocaleHelper.getMonthYearTitle(cal, widgetLocale))
        WidgetStyle.setTextColor(views, R.id.widget_full_calendar_title, palette) { it.onSurface }
        WidgetStyle.tint(
            views, palette, { it.onSurface },
            R.id.widget_full_calendar_prev, R.id.widget_full_calendar_next,
            R.id.widget_full_calendar_today, R.id.widget_add_task_btn
        )

        views.setOnClickPendingIntent(R.id.widget_full_calendar_prev, broadcast(context, ACTION_PREV_MONTH, REQUEST_CODE_PREV_MONTH, appWidgetId))
        views.setOnClickPendingIntent(R.id.widget_full_calendar_next, broadcast(context, ACTION_NEXT_MONTH, REQUEST_CODE_NEXT_MONTH, appWidgetId))
        views.setOnClickPendingIntent(R.id.widget_full_calendar_today, broadcast(context, ACTION_TODAY, REQUEST_CODE_TODAY, appWidgetId))
        views.setOnClickPendingIntent(
            R.id.widget_full_calendar_title,
            HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, Uri.parse("rocistasks://calendar"))
        )
        views.setOnClickPendingIntent(
            R.id.widget_add_task_btn,
            HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, Uri.parse("rocistasks://add_task"))
        )

        // 3. Source filter chips (widget-only): active = 15% accent fill + accent text.
        val chips = listOf(
            ChipSpec(R.id.widget_filter_tasks_fill, R.id.widget_filter_tasks_stroke, R.id.widget_filter_tasks_text,
                widgetData.getBoolean(PREF_SHOW_TASKS, true), WidgetLocaleHelper.getTasksFilterText(widgetLocale)),
            ChipSpec(R.id.widget_filter_google_fill, R.id.widget_filter_google_stroke, R.id.widget_filter_google_text,
                widgetData.getBoolean(PREF_SHOW_GOOGLE, true), WidgetLocaleHelper.getGoogleFilterText(widgetLocale)),
            ChipSpec(R.id.widget_filter_rocis_fill, R.id.widget_filter_rocis_stroke, R.id.widget_filter_rocis_text,
                widgetData.getBoolean(PREF_SHOW_SCHEDULE, true), WidgetLocaleHelper.getScheduleFilterText(widgetLocale))
        )
        for (chip in chips) {
            views.setTextViewText(chip.text, chip.label)
            WidgetStyle.setTextColor(views, chip.text, palette) { if (chip.active) it.primary else it.onSurfaceMuted }
            WidgetStyle.applyChip(views, palette, chip.fill, chip.stroke, chip.active)
        }
        setupFilterButtonIntents(context, views, appWidgetId)

        // 4. Weekday header: localized short names, weekend colors like the app.
        val startOfWeek = widgetData.getInt(FullCalendarWidgetUtils.PREF_START_OF_WEEK, FullCalendarWidgetUtils.DEFAULT_START_OF_WEEK)
        val weekendHighlight = widgetData.getBoolean(FullCalendarWidgetUtils.PREF_WEEKEND_HIGHLIGHT, true)
        val showWeekNumbers = widgetData.getBoolean(
            FullCalendarWidgetUtils.PREF_SHOW_WEEK_NUMBERS, FullCalendarWidgetUtils.DEFAULT_SHOW_WEEK_NUMBERS
        )
        val names = WidgetLocaleHelper.getWeekdayShortNames(startOfWeek, widgetLocale)
        val weekdayViewIds = listOf(
            R.id.widget_weekday_sun_header, R.id.widget_weekday_mon_header, R.id.widget_weekday_tue_header,
            R.id.widget_weekday_wed_header, R.id.widget_weekday_thu_header, R.id.widget_weekday_fri_header,
            R.id.widget_weekday_sat_header
        )
        for (col in 0..6) {
            val dayOfWeek = (startOfWeek + col - 1) % 7 + 1 // 1=Mon .. 7=Sun
            views.setTextViewText(weekdayViewIds[col], names[col])
            when {
                weekendHighlight && dayOfWeek == 7 -> views.setTextColor(weekdayViewIds[col], FullCalendarWidgetUtils.SUNDAY_COLOR)
                weekendHighlight && dayOfWeek == 6 -> views.setTextColor(weekdayViewIds[col], FullCalendarWidgetUtils.SATURDAY_COLOR)
                else -> WidgetStyle.setTextColor(views, weekdayViewIds[col], palette) { it.onSurface }
            }
        }
        views.setViewVisibility(R.id.widget_weekday_num_header, if (showWeekNumbers) android.view.View.VISIBLE else android.view.View.GONE)
        WidgetStyle.setTextColor(views, R.id.widget_weekday_num_header, palette) { it.onSurfaceFaded }

        // 5. Weeks of the month.
        views.removeAllViews(R.id.widget_full_calendar_grid)
        val (_, heightDp) = WeekViewPanel.widgetSizeDp(context, appWidgetManager, appWidgetId)
        FullCalendarGridRenderer.buildRows(context, widgetData, palette, isRtl, appWidgetId, heightDp).forEach {
            views.addView(R.id.widget_full_calendar_grid, it)
        }

        // 6. Premium gate.
        views.setTextViewText(R.id.widget_premium_overlay_text, WidgetLocaleHelper.getPremiumFeatureText(widgetLocale))
        val isPremium = widgetData.getBoolean(FullCalendarWidgetUtils.PREF_IS_PREMIUM, false)
        val isAllowed = WidgetLimitHelper.isWidgetAllowed(context, appWidgetId, isPremium)
        val contentVisibility = if (isAllowed) android.view.View.VISIBLE else android.view.View.GONE
        listOf(
            R.id.widget_full_calendar_grid, R.id.widget_full_calendar_header,
            R.id.widget_full_calendar_filters, R.id.widget_full_calendar_weekdays
        ).forEach { views.setViewVisibility(it, contentVisibility) }
        views.setViewVisibility(R.id.widget_premium_overlay, if (isAllowed) android.view.View.GONE else android.view.View.VISIBLE)
        if (!isAllowed) {
            views.setOnClickPendingIntent(
                R.id.widget_premium_overlay,
                HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, Uri.parse("rocistasks://paywall"))
            )
        }
        return views
    }

    private data class ChipSpec(val fill: Int, val stroke: Int, val text: Int, val active: Boolean, val label: String)

    private fun broadcast(context: Context, action: String, requestCode: Int, appWidgetId: Int): android.app.PendingIntent {
        val intent = Intent(context, FullCalendarWidgetProvider::class.java).apply {
            this.action = action
            putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
            // Extras don't tell PendingIntents apart: without this, two widgets share one.
            data = Uri.parse("rocistasks://full_calendar_action/$appWidgetId/$action")
        }
        return android.app.PendingIntent.getBroadcast(
            context, requestCode, intent,
            android.app.PendingIntent.FLAG_UPDATE_CURRENT or android.app.PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun setupFilterButtonIntents(context: Context, views: RemoteViews, appWidgetId: Int) {
        val filterTasksIntent = Intent(context, FullCalendarWidgetProvider::class.java).apply {
            action = ACTION_FILTER_TASKS
            putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
            data = Uri.parse("rocistasks://full_calendar_action/$appWidgetId/filter_tasks")
        }
        val filterTasksPendingIntent = android.app.PendingIntent.getBroadcast(
            context, REQUEST_CODE_FILTER_TASKS, filterTasksIntent,
            android.app.PendingIntent.FLAG_UPDATE_CURRENT or android.app.PendingIntent.FLAG_IMMUTABLE
        )
        views.setOnClickPendingIntent(R.id.widget_filter_tasks, filterTasksPendingIntent)

        val filterGoogleIntent = Intent(context, FullCalendarWidgetProvider::class.java).apply {
            action = ACTION_FILTER_GOOGLE
            putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
            data = Uri.parse("rocistasks://full_calendar_action/$appWidgetId/filter_google")
        }
        val filterGooglePendingIntent = android.app.PendingIntent.getBroadcast(
            context, REQUEST_CODE_FILTER_GOOGLE, filterGoogleIntent,
            android.app.PendingIntent.FLAG_UPDATE_CURRENT or android.app.PendingIntent.FLAG_IMMUTABLE
        )
        views.setOnClickPendingIntent(R.id.widget_filter_google, filterGooglePendingIntent)

        val filterRocisIntent = Intent(context, FullCalendarWidgetProvider::class.java).apply {
            action = ACTION_FILTER_ROCIS
            putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
            data = Uri.parse("rocistasks://full_calendar_action/$appWidgetId/filter_rocis")
        }
        val filterRocisPendingIntent = android.app.PendingIntent.getBroadcast(
            context, REQUEST_CODE_FILTER_ROCIS, filterRocisIntent,
            android.app.PendingIntent.FLAG_UPDATE_CURRENT or android.app.PendingIntent.FLAG_IMMUTABLE
        )
        views.setOnClickPendingIntent(R.id.widget_filter_rocis, filterRocisPendingIntent)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        val action = intent.action

        if (action == FullCalendarWidgetUtils.ACTION_OPEN_WEEK || action == FullCalendarWidgetUtils.ACTION_BACK_TO_MONTH) {
            val appWidgetId = intent.getIntExtra(
                AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID
            )
            if (appWidgetId == AppWidgetManager.INVALID_APPWIDGET_ID) return
            val widgetData = es.antonborri.home_widget.HomeWidgetPlugin.getData(context)
            val anchorKey = FullCalendarWidgetUtils.PREF_WEEK_MODE_ANCHOR_PREFIX + appWidgetId
            val legacyKey = FullCalendarWidgetUtils.PREF_WEEK_MODE_PREFIX + appWidgetId
            if (action == FullCalendarWidgetUtils.ACTION_OPEN_WEEK) {
                val startOfWeek = widgetData.getInt(FullCalendarWidgetUtils.PREF_START_OF_WEEK, FullCalendarWidgetUtils.DEFAULT_START_OF_WEEK)
                val targetWeekStart = if (intent.getBooleanExtra(FullCalendarWidgetUtils.EXTRA_WEEK_TODAY, false)) {
                    WeekViewRenderer.weekStart(0, startOfWeek)
                } else {
                    val parsed = WeekViewRenderer.parseDayKey(
                        intent.getStringExtra(FullCalendarWidgetUtils.EXTRA_WEEK_DATE)
                    ) ?: return
                    WeekViewRenderer.clampWeekStart(parsed, startOfWeek)
                }
                widgetData.edit()
                    .putString(anchorKey, WeekViewRenderer.dayKey(targetWeekStart))
                    .remove(legacyKey)
                    .apply()
            } else {
                widgetData.edit()
                    .remove(anchorKey)
                    .remove(legacyKey)
                    .apply()
            }
            onUpdate(context, AppWidgetManager.getInstance(context), intArrayOf(appWidgetId), widgetData)
            return
        }

        if (action == ACTION_FILTER_TASKS || action == ACTION_FILTER_GOOGLE || action == ACTION_FILTER_ROCIS ||
            action == ACTION_PREV_MONTH || action == ACTION_NEXT_MONTH || 
            action == ACTION_TODAY) {
            
            val widgetData = es.antonborri.home_widget.HomeWidgetPlugin.getData(context)
            val appWidgetManager = AppWidgetManager.getInstance(context)
            val thisAppWidget = android.content.ComponentName(context, FullCalendarWidgetProvider::class.java)
            val allIds = appWidgetManager.getAppWidgetIds(thisAppWidget)
            // Month paging is per widget; intents drawn before this version carry no id.
            val widgetId = intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
            val hasWidget = widgetId != AppWidgetManager.INVALID_APPWIDGET_ID

            when (action) {
                ACTION_FILTER_TASKS -> {
                    val current = widgetData.getBoolean(PREF_SHOW_TASKS, true)
                    widgetData.edit().putBoolean(PREF_SHOW_TASKS, !current).apply()
                    val backgroundIntent = es.antonborri.home_widget.HomeWidgetBackgroundIntent.getBroadcast(
                        context, Uri.parse("rocistasks://full_calendar_filter_tasks")
                    )
                    try {
                        backgroundIntent.send()
                    } catch (e: Exception) {}
                }
                ACTION_FILTER_GOOGLE -> {
                    val current = widgetData.getBoolean(PREF_SHOW_GOOGLE, true)
                    widgetData.edit().putBoolean(PREF_SHOW_GOOGLE, !current).apply()
                    val backgroundIntent = es.antonborri.home_widget.HomeWidgetBackgroundIntent.getBroadcast(
                        context, Uri.parse("rocistasks://full_calendar_filter_google")
                    )
                    try {
                        backgroundIntent.send()
                    } catch (e: Exception) {}
                }
                ACTION_FILTER_ROCIS -> {
                    val current = widgetData.getBoolean(PREF_SHOW_SCHEDULE, true)
                    widgetData.edit().putBoolean(PREF_SHOW_SCHEDULE, !current).apply()
                    val backgroundIntent = es.antonborri.home_widget.HomeWidgetBackgroundIntent.getBroadcast(
                        context, Uri.parse("rocistasks://full_calendar_filter_rocis")
                    )
                    try {
                        backgroundIntent.send()
                    } catch (e: Exception) {}
                }
                ACTION_PREV_MONTH, ACTION_NEXT_MONTH, ACTION_TODAY -> {
                    val today = java.util.Calendar.getInstance()
                    val currentMonth = FullCalendarWidgetUtils.YearMonth.current(today)
                    val targetMonth = if (hasWidget) {
                        FullCalendarWidgetUtils.applyMonthNavigation(widgetData, widgetId, action, today)
                    } else {
                        val legacyGlobal = if (widgetData.contains(PREF_OFFSET)) widgetData.getInt(PREF_OFFSET, 0) else 0
                        var lastTarget = currentMonth
                        allIds.forEach { id ->
                            if (!widgetData.contains(FullCalendarWidgetUtils.PREF_MONTH_PREFIX + id) &&
                                !widgetData.contains(FullCalendarWidgetUtils.PREF_OFFSET_PREFIX + id) &&
                                legacyGlobal != 0
                            ) {
                                widgetData.edit().putInt(FullCalendarWidgetUtils.PREF_OFFSET_PREFIX + id, legacyGlobal).apply()
                            }
                            lastTarget = FullCalendarWidgetUtils.applyMonthNavigation(widgetData, id, action, today)
                        }
                        if (allIds.isEmpty()) {
                            when (action) {
                                ACTION_PREV_MONTH -> currentMonth.plusMonths(legacyGlobal - 1)
                                ACTION_NEXT_MONTH -> currentMonth.plusMonths(legacyGlobal + 1)
                                else -> currentMonth
                            }
                        } else {
                            lastTarget
                        }
                    }
                    val newOffset = currentMonth.monthsUntil(targetMonth)
                    widgetData.edit()
                        .putInt(PREF_OFFSET, newOffset)
                        .putString(FullCalendarWidgetUtils.PREF_SELECTED_DATE, "")
                        .apply()

                    // Pre-buffered range is -3 to +6. If within -2..5, debounce Flutter background engine boot
                    // to prevent UI frame drops and launcher stutter during fast tapping.
                    val isWithinBuffer = newOffset >= -2 && newOffset <= 5
                    val uri = when (action) {
                        ACTION_PREV_MONTH -> "rocistasks://full_calendar_prev?offset=$newOffset"
                        ACTION_NEXT_MONTH -> "rocistasks://full_calendar_next?offset=$newOffset"
                        else -> "rocistasks://full_calendar_today?offset=0"
                    }
                    scheduleBackgroundNav(context, uri, immediate = action != ACTION_TODAY && !isWithinBuffer)
                }
            }
            
            // Filters apply to every calendar widget; month paging only to the tapped one.
            val isPaging = action == ACTION_PREV_MONTH || action == ACTION_NEXT_MONTH || action == ACTION_TODAY
            val appWidgetIds = if (isPaging && hasWidget) intArrayOf(widgetId) else allIds
            onUpdate(context, appWidgetManager, appWidgetIds, widgetData)
        }
    }
}
