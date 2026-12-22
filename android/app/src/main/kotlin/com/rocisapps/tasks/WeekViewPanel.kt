package com.rocisapps.tasks

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.content.res.Configuration
import android.graphics.drawable.Icon
import android.net.Uri
import android.os.Build
import android.text.format.DateUtils
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import java.util.Calendar
import java.util.Formatter
import java.util.Locale

/**
 * One week's timetable with its header (widget_week_view_layout). Shown by the Week View
 * widget and by the FullCalendar widget's week mode; each passes its own button intents.
 */
object WeekViewPanel {

    // Weeks inside the agenda data window (-60 / +120 days).
    const val MIN_OFFSET = -8
    const val MAX_OFFSET = 16

    // Fixed layout chrome around the grid (widget_week_view_layout).
    private const val PAD_H_DP = 20
    private const val CHROME_V_DP = 8 + 10 + 40 + 4
    private const val MIN_WIDTH_ALL_BUTTONS_DP = 330

    private val columnIds = intArrayOf(
        R.id.widget_week_col_0, R.id.widget_week_col_1, R.id.widget_week_col_2, R.id.widget_week_col_3,
        R.id.widget_week_col_4, R.id.widget_week_col_5, R.id.widget_week_col_6
    )

    fun build(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        widgetData: SharedPreferences,
        weekStart: Calendar,
        prev: PendingIntent,
        next: PendingIntent,
        thisWeek: PendingIntent,
        back: PendingIntent? = null,
        includeType: (String) -> Boolean = { true }
    ): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_week_view_layout)

        // 1. The app's card, tinted icons, RTL.
        val palette = WidgetStyle.palette(context, widgetData)
        val locale = WidgetLocaleHelper.getWidgetLocale(widgetData)
        WidgetStyle.applyCard(views, palette, R.id.widget_week_card_fill, R.id.widget_week_card_stroke)
        WidgetStyle.applyDirection(views, R.id.widget_week_root, locale)
        WidgetStyle.tint(
            views, palette, { it.onSurface },
            R.id.widget_week_prev, R.id.widget_week_next, R.id.widget_week_jump_btn, R.id.widget_week_add_btn,
            R.id.widget_week_back_btn
        )

        // 2. Header: the week's date range, "This week" or its month.
        val startOfWeek = widgetData.getInt(FullCalendarWidgetUtils.PREF_START_OF_WEEK, FullCalendarWidgetUtils.DEFAULT_START_OF_WEEK)
        val clampedStart = WeekViewRenderer.clampWeekStart(weekStart, startOfWeek)
        val isCurrentWeek = WeekViewRenderer.dayKey(clampedStart) ==
            WeekViewRenderer.dayKey(WeekViewRenderer.weekStart(0, startOfWeek))
        val weekEnd = (clampedStart.clone() as Calendar).apply { add(Calendar.DAY_OF_YEAR, 6) }
        views.setTextViewText(R.id.widget_week_title, rangeTitle(context, clampedStart, weekEnd, locale))
        WidgetStyle.setTextColor(views, R.id.widget_week_title, palette) { it.onSurface }
        views.setTextViewText(
            R.id.widget_week_subtitle,
            if (isCurrentWeek) WidgetLocaleHelper.getThisWeekText(locale) else WidgetLocaleHelper.getMonthYearTitle(clampedStart, locale)
        )
        // "This week" reads in the accent, other weeks muted (like the app's day header).
        WidgetStyle.setTextColor(views, R.id.widget_week_subtitle, palette) {
            if (isCurrentWeek) it.primary else it.onSurfaceMuted
        }

        // 3. The timetable, sized to the widget so text isn't stretched.
        val dayKeys = (0..6).map { i ->
            WeekViewRenderer.dayKey((clampedStart.clone() as Calendar).apply { add(Calendar.DAY_OF_YEAR, i) })
        }
        val agendaJson = widgetData.getString("today_agenda_data", "[]") ?: "[]"
        val use24h = widgetData.getBoolean("use_24h_format", false)
        val (widthDp, heightDp) = widgetSizeDp(context, appWidgetManager, appWidgetId)
        val gridWidthDp = (widthDp - PAD_H_DP).toFloat()
        val gridHeightDp = (heightDp - CHROME_V_DP).toFloat()
        val density = context.resources.displayMetrics.density
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && palette.followsSystem) {
            val lightItems = WeekViewRenderer.loadItems(agendaJson, dayKeys, palette.light.primary)
                .filter { includeType(it.type) }
            val darkItems = WeekViewRenderer.loadItems(agendaJson, dayKeys, palette.dark.primary)
                .filter { includeType(it.type) }
            // Halve the per-bitmap pixel budget so the day/night pair stays within the single-bitmap cap.
            val halfBudget = WeekViewRenderer.MAX_PIXELS / 2f
            val lightBitmap = WeekViewRenderer.render(
                lightItems, clampedStart, isCurrentWeek, palette.forMode(palette.light), locale, startOfWeek,
                use24h, gridWidthDp, gridHeightDp, density, maxPixels = halfBudget
            )
            val darkBitmap = WeekViewRenderer.render(
                darkItems, clampedStart, isCurrentWeek, palette.forMode(palette.dark), locale, startOfWeek,
                use24h, gridWidthDp, gridHeightDp, density, maxPixels = halfBudget
            )
            if (lightBitmap != null && darkBitmap != null) {
                views.setIcon(
                    R.id.widget_week_grid, "setImageIcon",
                    Icon.createWithBitmap(lightBitmap), Icon.createWithBitmap(darkBitmap)
                )
            } else {
                val fallback = if (palette.isDark) darkBitmap else lightBitmap
                if (fallback != null) views.setImageViewBitmap(R.id.widget_week_grid, fallback)
            }
        } else {
            val items = WeekViewRenderer.loadItems(agendaJson, dayKeys, palette.primary)
                .filter { includeType(it.type) }
            val bitmap = WeekViewRenderer.render(
                items, clampedStart, isCurrentWeek, palette, locale, startOfWeek,
                use24h, gridWidthDp, gridHeightDp, density
            )
            if (bitmap != null) views.setImageViewBitmap(R.id.widget_week_grid, bitmap)
        }

        // 4. Taps: a day opens the in-app calendar on it, the title on the week's first day.
        for (col in 0..6) {
            views.setOnClickPendingIntent(columnIds[col], calendarIntent(context, dayKeys[col]))
        }
        views.setOnClickPendingIntent(R.id.widget_week_title_container, calendarIntent(context, dayKeys[0]))
        views.setOnClickPendingIntent(
            R.id.widget_week_add_btn,
            HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, Uri.parse("rocistasks://add_task"))
        )
        views.setOnClickPendingIntent(R.id.widget_week_prev, prev)
        views.setOnClickPendingIntent(R.id.widget_week_next, next)
        views.setOnClickPendingIntent(R.id.widget_week_jump_btn, thisWeek)

        // 5. Back to the month, only inside the FullCalendar widget. Narrow widgets
        // give up the add button so the date range stays readable.
        views.setViewVisibility(R.id.widget_week_back_btn, if (back != null) View.VISIBLE else View.GONE)
        views.setViewVisibility(
            R.id.widget_week_add_btn,
            if (back != null && widthDp < MIN_WIDTH_ALL_BUTTONS_DP) View.GONE else View.VISIBLE
        )
        if (back != null) {
            views.setOnClickPendingIntent(R.id.widget_week_back_btn, back)
            views.setContentDescription(R.id.widget_week_back_btn, WidgetLocaleHelper.getBackToMonthText(locale))
        }
        return views
    }

    private fun calendarIntent(context: Context, dateKey: String): PendingIntent =
        HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, Uri.parse("rocistasks://calendar?date=$dateKey"))

    /** The widget's current size: portrait uses min width / max height, landscape the reverse. */
    fun widgetSizeDp(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int): Pair<Int, Int> {
        val options = appWidgetManager.getAppWidgetOptions(appWidgetId)
        val landscape = context.resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE
        val width = options?.getInt(
            if (landscape) AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH else AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH
        ) ?: 0
        val height = options?.getInt(
            if (landscape) AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT else AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT
        ) ?: 0
        return Pair(if (width > 0) width else 250, if (height > 0) height else 250)
    }

    /** "Oct 4 – 10", "Sep 28 – Oct 4" in the widget's language. */
    private fun rangeTitle(context: Context, start: Calendar, end: Calendar, locale: Locale): String {
        return try {
            val flags = DateUtils.FORMAT_SHOW_DATE or DateUtils.FORMAT_ABBREV_MONTH or DateUtils.FORMAT_NO_YEAR
            // A range across New Year gets both years despite FORMAT_NO_YEAR, which the
            // header can't fit ("Dec 27, 2026 – Jan 2, 20…"): format each end on its own.
            if (start.get(Calendar.YEAR) != end.get(Calendar.YEAR)) {
                fun day(cal: Calendar) = DateUtils.formatDateRange(
                    context, Formatter(StringBuilder(), locale), cal.timeInMillis, cal.timeInMillis, flags, null
                ).toString()
                return "${day(start)} – ${day(end)}"
            }
            DateUtils.formatDateRange(
                context, Formatter(StringBuilder(), locale),
                start.timeInMillis, end.timeInMillis + 1, flags, null
            ).toString()
        } catch (_: Exception) {
            "${WidgetLocaleHelper.getDateTitle(start, locale)} – ${WidgetLocaleHelper.getDateTitle(end, locale)}"
        }
    }
}
