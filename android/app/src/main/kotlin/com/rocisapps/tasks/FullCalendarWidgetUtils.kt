package com.rocisapps.tasks

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.net.Uri
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar
import java.util.Locale
import java.util.TimeZone

/**
 * Shared utility functions, constants, theme resolvers, and calendar date math
 * for Full Calendar Android home widgets.
 */
object FullCalendarWidgetUtils {
    private const val TAG = "FullCalendarWidgetUtils"

    // Filter toggle and navigation actions
    const val ACTION_FILTER_TASKS = "com.rocisapps.tasks.ACTION_FILTER_TASKS"
    const val ACTION_FILTER_GOOGLE = "com.rocisapps.tasks.ACTION_FILTER_GOOGLE"
    const val ACTION_FILTER_ROCIS = "com.rocisapps.tasks.ACTION_FILTER_ROCIS"
    const val ACTION_PREV_MONTH = "com.rocisapps.tasks.ACTION_PREV_MONTH"
    const val ACTION_NEXT_MONTH = "com.rocisapps.tasks.ACTION_NEXT_MONTH"
    const val ACTION_TODAY = "com.rocisapps.tasks.ACTION_TODAY"
    const val ACTION_OPEN_WEEK = "com.rocisapps.tasks.ACTION_FULL_OPEN_WEEK"
    const val ACTION_BACK_TO_MONTH = "com.rocisapps.tasks.ACTION_FULL_BACK_TO_MONTH"
    const val EXTRA_WEEK_DATE = "week_date"
    const val EXTRA_WEEK_TODAY = "week_today"

    // SharedPreferences keys
    const val PREF_SHOW_TASKS = "full_calendar_show_tasks"
    const val PREF_SHOW_GOOGLE = "full_calendar_show_google"
    const val PREF_SHOW_SCHEDULE = "full_calendar_show_schedule"
    const val PREF_OFFSET = "full_calendar_offset"
    // + widget id: start date (ISO yyyy-MM-dd) of the week that widget shows; absent = month view.
    const val PREF_WEEK_MODE_ANCHOR_PREFIX = "full_calendar_week_mode_anchor_"
    // + widget id: legacy integer week offset, migrated once to PREF_WEEK_MODE_ANCHOR_PREFIX + id.
    const val PREF_WEEK_MODE_PREFIX = "full_calendar_week_mode_"
    // + widget id: the month that widget shows as "yyyy-MM"; absent = the current month.
    // (PREF_OFFSET is the last month any widget paged to, which the app uses to centre the data it saves.)
    const val PREF_MONTH_PREFIX = "full_calendar_month_"
    // + widget id: legacy integer month offset, migrated once to PREF_MONTH_PREFIX + id.
    const val PREF_OFFSET_PREFIX = "full_calendar_offset_"
    const val PREF_THEME = "full_calendar_theme"
    const val PREF_SHOW_WEEK_NUMBERS = "full_calendar_show_week_numbers"
    const val PREF_WEEKEND_HIGHLIGHT = "full_calendar_weekend_highlight"
    const val PREF_HIGHLIGHT_COLOR = "full_calendar_highlight_color"
    const val PREF_HIGHLIGHT_CUSTOM = "full_calendar_highlight_custom"
    const val PREF_START_OF_WEEK = "full_calendar_start_of_week"
    const val PREF_SELECTED_DATE = "full_calendar_selected_date"
    const val PREF_GRID_DATA = "full_calendar_grid_data"
    const val PREF_EVENTS_BY_DATE = "full_calendar_events_by_date"
    const val PREF_IS_PREMIUM = "is_premium"
    // App theme primary colors, synced from Flutter so the widget matches the app.
    const val PREF_APP_PRIMARY_LIGHT = "app_primary_color_light"
    const val PREF_APP_PRIMARY_DARK = "app_primary_color_dark"
    const val PREF_APP_SURFACE_LIGHT = "app_surface_color_light"
    const val PREF_APP_SURFACE_DARK = "app_surface_color_dark"
    const val PREF_APP_ON_SURFACE_LIGHT = "app_on_surface_color_light"
    const val PREF_APP_ON_SURFACE_DARK = "app_on_surface_color_dark"

    // Defaults
    const val DEFAULT_HIGHLIGHT_COLOR = "#6366F1" // App primary (indigo)
    const val DEFAULT_SHOW_WEEK_NUMBERS = false // The in-app calendar shows none

    // In-app calendar weekend colors (Flutter Colors.redAccent / Colors.blueAccent)
    const val SUNDAY_COLOR = 0xFFFF5252.toInt()
    const val SATURDAY_COLOR = 0xFF448AFF.toInt()
    const val DEFAULT_THEME = "system"
    const val DEFAULT_START_OF_WEEK = 7 // Sunday

    // Unique PendingIntent request codes
    const val REQUEST_CODE_FILTER_TASKS = 301
    const val REQUEST_CODE_FILTER_GOOGLE = 302
    const val REQUEST_CODE_FILTER_ROCIS = 303
    const val REQUEST_CODE_PREV_MONTH = 304
    const val REQUEST_CODE_NEXT_MONTH = 305
    const val REQUEST_CODE_TODAY = 306

    /** Calendar year and 1-based month (1 = January .. 12 = December). */
    data class YearMonth(val year: Int, val month: Int) {
        fun format(): String = String.format(Locale.US, "%04d-%02d", year, month)

        fun plusMonths(delta: Int): YearMonth {
            val total = year * 12 + (month - 1) + delta
            val newYear = Math.floorDiv(total, 12)
            val newMonth = Math.floorMod(total, 12) + 1
            return YearMonth(newYear, newMonth)
        }

        fun monthsUntil(other: YearMonth): Int =
            (other.year - year) * 12 + (other.month - month)

        fun toFirstDayCalendar(timeZone: TimeZone = TimeZone.getDefault()): Calendar =
            Calendar.getInstance(timeZone).apply {
                clear()
                set(year, month - 1, 1)
            }

        companion object {
            fun current(today: Calendar = Calendar.getInstance()): YearMonth =
                YearMonth(today.get(Calendar.YEAR), today.get(Calendar.MONTH) + 1)

            fun parse(raw: String?): YearMonth? {
                if (raw == null) return null
                val parts = raw.split("-")
                if (parts.size != 2 || parts[0].length != 4 || parts[1].length != 2) return null
                val y = parts[0].toIntOrNull() ?: return null
                val m = parts[1].toIntOrNull() ?: return null
                if (y !in 1900..2999 || m !in 1..12) return null
                return YearMonth(y, m)
            }
        }
    }

    /**
     * The month widget [appWidgetId] shows, stored as a "yyyy-MM" anchor so a paged
     * widget never drifts as months pass. Migrates any legacy integer offset key
     * (`full_calendar_offset_<id>`) once and removes the old key. A widget that was
     * never paged shows (and tracks) the current month rather than falling back to
     * PREF_OFFSET.
     */
    fun displayedMonth(
        widgetData: SharedPreferences,
        appWidgetId: Int,
        today: Calendar = Calendar.getInstance()
    ): YearMonth {
        val current = YearMonth.current(today)
        val monthKey = PREF_MONTH_PREFIX + appWidgetId
        val legacyKey = PREF_OFFSET_PREFIX + appWidgetId
        val stored = widgetData.getString(monthKey, null)
        if (stored != null) {
            if (widgetData.contains(legacyKey)) {
                widgetData.edit().remove(legacyKey).apply()
            }
            val parsed = YearMonth.parse(stored)
            if (parsed != null) return parsed
            widgetData.edit().remove(monthKey).apply()
        } else if (widgetData.contains(legacyKey)) {
            val legacyOffset = widgetData.getInt(legacyKey, 0)
            val editor = widgetData.edit().remove(legacyKey)
            if (legacyOffset != 0) {
                val migrated = current.plusMonths(legacyOffset)
                editor.putString(monthKey, migrated.format())
                editor.apply()
                return migrated
            } else {
                editor.apply()
                return current
            }
        }
        return current
    }

    /**
     * Applies a prev / next / today action to widget [appWidgetId] and returns the
     * resulting [YearMonth]. Returning to the current month clears the stored anchor
     * so the widget tracks the current month automatically.
     */
    fun applyMonthNavigation(
        widgetData: SharedPreferences,
        appWidgetId: Int,
        action: String,
        today: Calendar = Calendar.getInstance()
    ): YearMonth {
        val currentMonth = YearMonth.current(today)
        val monthKey = PREF_MONTH_PREFIX + appWidgetId
        val legacyKey = PREF_OFFSET_PREFIX + appWidgetId
        val target = when (action) {
            ACTION_PREV_MONTH -> displayedMonth(widgetData, appWidgetId, today).plusMonths(-1)
            ACTION_NEXT_MONTH -> displayedMonth(widgetData, appWidgetId, today).plusMonths(1)
            else -> currentMonth
        }
        val editor = widgetData.edit().remove(legacyKey)
        if (target == currentMonth) {
            editor.remove(monthKey)
        } else {
            editor.putString(monthKey, target.format())
        }
        editor.apply()
        return target
    }

    /**
     * The month widget [appWidgetId] shows, expressed as an offset from [today]'s month.
     */
    fun monthOffset(
        widgetData: SharedPreferences,
        appWidgetId: Int,
        today: Calendar = Calendar.getInstance()
    ): Int = YearMonth.current(today).monthsUntil(displayedMonth(widgetData, appWidgetId, today))

    /**
     * Start of the week widget [appWidgetId] shows in week mode (respecting [startOfWeek]),
     * or null when the widget is in month view. Migrates any legacy integer offset key
     * (`full_calendar_week_mode_<id>`) once into an ISO yyyy-MM-dd anchor and removes the old key.
     */
    fun weekModeStart(
        widgetData: SharedPreferences,
        appWidgetId: Int,
        startOfWeek: Int,
        today: Calendar = Calendar.getInstance()
    ): Calendar? {
        val anchorKey = PREF_WEEK_MODE_ANCHOR_PREFIX + appWidgetId
        val legacyKey = PREF_WEEK_MODE_PREFIX + appWidgetId
        val stored = widgetData.getString(anchorKey, null)
        if (stored != null) {
            if (widgetData.contains(legacyKey)) {
                widgetData.edit().remove(legacyKey).apply()
            }
            val parsed = WeekViewRenderer.parseDayKey(stored, today.timeZone)
            if (parsed != null) {
                return WeekViewRenderer.clampWeekStart(parsed, startOfWeek, today = today)
            }
            widgetData.edit().remove(anchorKey).apply()
            return null
        }
        if (widgetData.contains(legacyKey)) {
            val legacyOffset = widgetData.getInt(legacyKey, 0)
                .coerceIn(WeekViewPanel.MIN_OFFSET, WeekViewPanel.MAX_OFFSET)
            val migrated = WeekViewRenderer.weekStart(legacyOffset, startOfWeek, today)
            widgetData.edit()
                .putString(anchorKey, WeekViewRenderer.dayKey(migrated))
                .remove(legacyKey)
                .apply()
            return migrated
        }
        return null
    }

    /**
     * Switches widget [appWidgetId] to the week containing [date] (yyyy-MM-dd). The data URI
     * keeps each widget's and week's PendingIntent distinct; a date, unlike an offset, stays
     * right when the widget was last drawn on an earlier day.
     */
    fun openWeekIntent(context: Context, appWidgetId: Int, date: String): PendingIntent {
        val intent = Intent(context, FullCalendarWidgetProvider::class.java).apply {
            action = ACTION_OPEN_WEEK
            data = Uri.parse("rocistasks://full_calendar_week/$appWidgetId/$date")
            putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
            putExtra(EXTRA_WEEK_DATE, date)
        }
        return PendingIntent.getBroadcast(
            context, 0, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    /** Switches widget [appWidgetId] in week mode to whatever week is current at tap time. */
    fun openThisWeekIntent(context: Context, appWidgetId: Int): PendingIntent {
        val intent = Intent(context, FullCalendarWidgetProvider::class.java).apply {
            action = ACTION_OPEN_WEEK
            data = Uri.parse("rocistasks://full_calendar_week/$appWidgetId/today")
            putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
            putExtra(EXTRA_WEEK_TODAY, true)
        }
        return PendingIntent.getBroadcast(
            context, 0, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    /**
     * Parse highlight color safely from SharedPreferences with fallback to [DEFAULT_HIGHLIGHT_COLOR].
     */
    fun parseHighlightColor(widgetData: SharedPreferences, defaultHex: String = DEFAULT_HIGHLIGHT_COLOR): Int {
        val hex = widgetData.getString(PREF_HIGHLIGHT_COLOR, defaultHex) ?: defaultHex
        return try {
            Color.parseColor(hex)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to parse highlight color '$hex', falling back to default $defaultHex", e)
            Color.parseColor(defaultHex)
        }
    }

    /**
     * Colors of the in-app calendar card (GlassContainer): surfaceContainerLow fill,
     * onSurface text, primary accent and a 12% primary border.
     *
     * When [followsSystem] is true ("System Default" theme), [light] and [dark] hold both
     * resolved palettes so API 31+ widgets can hand both to the launcher for instant
     * dark-mode switches even while the app process is frozen.
     */
    data class Palette(
        val surface: Int,
        val onSurface: Int,
        val primary: Int,
        val isDark: Boolean,
        val translucent: Boolean,
        val followsSystem: Boolean = false,
        val light: ModeColors = ModeColors(surface, onSurface, primary, isDark),
        val dark: ModeColors = ModeColors(surface, onSurface, primary, isDark)
    ) {
        data class ModeColors(
            val surface: Int,
            val onSurface: Int,
            val primary: Int,
            val isDark: Boolean
        ) {
            val onSurfaceFaded: Int get() = (onSurface and 0x00FFFFFF) or (0x4D shl 24) // 30%
            val onSurfaceMuted: Int get() = (onSurface and 0x00FFFFFF) or (0xB3 shl 24) // 70%
            val tileAlpha: Int get() = if (isDark) 0x14 else 0x0D
            val ringTrackAlpha: Int get() = if (isDark) 0x26 else 0x1A
            val onPrimary: Int get() = WidgetStyle.onColor(primary)
        }

        val onSurfaceFaded: Int get() = (onSurface and 0x00FFFFFF) or (0x4D shl 24) // 30%
        val onSurfaceMuted: Int get() = (onSurface and 0x00FFFFFF) or (0xB3 shl 24) // 70%

        /** Fixed-mode copy of this palette for Canvas/Bitmap renderers. */
        fun forMode(mode: ModeColors): Palette = Palette(
            surface = mode.surface,
            onSurface = mode.onSurface,
            primary = mode.primary,
            isDark = mode.isDark,
            translucent = translucent,
            followsSystem = false,
            light = mode,
            dark = mode
        )
    }

    /** True when [theme] follows the device's light/dark setting ("system" or unrecognized). */
    fun isSystemTheme(theme: String): Boolean =
        theme != "light" && theme != "dark" && theme != "glassmorphic"

    /** Resolves surface / onSurface / primary colors for a fixed [dark] mode. */
    fun resolveModeColors(widgetData: SharedPreferences, dark: Boolean): Palette.ModeColors {
        fun synced(key: String, fallback: String): Int {
            val hex = widgetData.getString(key, null) ?: fallback
            return try { Color.parseColor(hex) } catch (_: Exception) { Color.parseColor(fallback) }
        }
        // Fallbacks: the app's default indigo Material 3 scheme.
        val surface = if (dark) synced(PREF_APP_SURFACE_DARK, "#FF1B1B21") else synced(PREF_APP_SURFACE_LIGHT, "#FFF5F2FA")
        val onSurface = if (dark) synced(PREF_APP_ON_SURFACE_DARK, "#FFE4E1E9") else synced(PREF_APP_ON_SURFACE_LIGHT, "#FF1B1B21")
        return Palette.ModeColors(
            surface = surface,
            onSurface = onSurface,
            primary = resolveHighlightColorForMode(widgetData, dark),
            isDark = dark
        )
    }

    fun resolvePalette(widgetData: SharedPreferences, theme: String, context: Context): Palette {
        val followsSystem = isSystemTheme(theme)
        val dark = isDarkTheme(theme, context)
        val lightMode = if (followsSystem || !dark) resolveModeColors(widgetData, dark = false) else null
        val darkMode = if (followsSystem || dark) resolveModeColors(widgetData, dark = true) else null
        val current = if (dark) darkMode!! else lightMode!!
        return Palette(
            surface = current.surface,
            onSurface = current.onSurface,
            primary = current.primary,
            isDark = current.isDark,
            translucent = theme == "glassmorphic",
            followsSystem = followsSystem,
            light = if (followsSystem) lightMode!! else current,
            dark = if (followsSystem) darkMode!! else current
        )
    }

    /** Whether the widget renders dark, following the system for the "system" theme. */
    fun isDarkTheme(theme: String, context: Context): Boolean = when (theme) {
        "dark", "glassmorphic" -> true
        "light" -> false
        else -> (context.resources.configuration.uiMode and
            android.content.res.Configuration.UI_MODE_NIGHT_MASK) ==
            android.content.res.Configuration.UI_MODE_NIGHT_YES
    }

    /**
     * Accent used for today / selected / active filters for a specific [dark] mode:
     * the user's chosen highlight if they set one, otherwise the app's own primary color
     * for that mode.
     */
    fun resolveHighlightColorForMode(widgetData: SharedPreferences, dark: Boolean): Int {
        // Only an explicit pick in widget settings overrides the app's accent; older
        // versions stored a highlight value without the user choosing one.
        if (widgetData.getBoolean(PREF_HIGHLIGHT_CUSTOM, false) && widgetData.contains(PREF_HIGHLIGHT_COLOR)) {
            return parseHighlightColor(widgetData)
        }
        val key = if (dark) PREF_APP_PRIMARY_DARK else PREF_APP_PRIMARY_LIGHT
        val hex = widgetData.getString(key, null) ?: return Color.parseColor(DEFAULT_HIGHLIGHT_COLOR)
        return try { Color.parseColor(hex) } catch (_: Exception) { Color.parseColor(DEFAULT_HIGHLIGHT_COLOR) }
    }

    /**
     * Accent used for today / selected / active filters: the user's chosen highlight if
     * they set one, otherwise the app's own primary color for this theme, so the widget
     * matches the in-app calendar.
     */
    fun resolveHighlightColor(widgetData: SharedPreferences, theme: String, context: Context): Int =
        resolveHighlightColorForMode(widgetData, isDarkTheme(theme, context))

    /**
     * Resolves the title / primary text color based on widget theme.
     */
    fun getTextColor(theme: String, context: Context): Int {
        return when (theme) {
            "light" -> Color.parseColor("#1C1C1E")
            "dark", "glassmorphic" -> Color.parseColor("#FFFFFF")
            else -> context.getColor(R.color.widget_title_text)
        }
    }

    /**
     * Resolves weekday header text color based on widget theme.
     */
    fun getWeekdayColor(theme: String, context: Context): Int {
        return when (theme) {
            "light" -> Color.parseColor("#2C2C2E")
            "dark", "glassmorphic" -> Color.parseColor("#E5E5EA")
            else -> context.getColor(R.color.widget_body_text)
        }
    }

    /**
     * Resolves secondary text color (e.g. week numbers, inactive filter buttons) based on widget theme.
     */
    fun getSecondaryTextColor(theme: String, context: Context): Int {
        return when (theme) {
            "light" -> Color.parseColor("#8E8E93")
            "dark", "glassmorphic" -> Color.parseColor("#AEAEB2")
            else -> context.getColor(R.color.widget_secondary_text)
        }
    }

    /**
     * Resolves text color for days outside the current month (30% opacity).
     */
    fun getFadedTextColor(theme: String): Int {
        return when (theme) {
            "light" -> Color.parseColor("#4D1C1C1E")
            "dark", "glassmorphic" -> Color.parseColor("#4DFFFFFF")
            else -> Color.parseColor("#4D8E8E93")
        }
    }

    /**
     * Resolves root background drawable resource based on widget theme.
     */
    fun getThemeBackgroundRes(theme: String): Int {
        return when (theme) {
            "light" -> R.drawable.widget_background_light
            "dark" -> R.drawable.widget_background_dark
            "glassmorphic" -> R.drawable.widget_background_glass
            else -> R.drawable.widget_background
        }
    }

    /**
     * Filter predicate determining whether an event summary should be displayed based on active filters.
     */
    fun shouldIncludeSummary(
        type: String,
        showTasks: Boolean,
        showGoogle: Boolean,
        showSchedule: Boolean
    ): Boolean {
        return when (type) {
            "task" -> showTasks
            "google" -> showGoogle
            "schedule", "rocis" -> showSchedule
            else -> true
        }
    }

    /**
     * Builds a 6-row by 7-column calendar grid (48 objects total: 6 week headers + 42 day cells)
     * for [month], respecting [startOfWeek] (1=Mon .. 7=Sun). If an error occurs, logs an error
     * message and falls back to a populated empty grid so the widget layout never collapses.
     */
    fun buildCalendarGrid(
        month: YearMonth,
        startOfWeek: Int,
        summariesByDate: Map<String, JSONArray> = emptyMap()
    ): ArrayList<JSONObject> {
        val normalizedStart = if (startOfWeek in 1..7) startOfWeek else DEFAULT_START_OF_WEEK
        val days = ArrayList<JSONObject>()
        try {
            val cal = month.toFirstDayCalendar()
            val targetMonth = cal.get(Calendar.MONTH)

            val javaDayOfWeek = cal.get(Calendar.DAY_OF_WEEK) // 1=Sun, 2=Mon...
            val dayOfWeekNormalized = if (javaDayOfWeek == Calendar.SUNDAY) 7 else javaDayOfWeek - 1 // 1=Mon, ..., 7=Sun
            val diff = (dayOfWeekNormalized - normalizedStart + 7) % 7
            cal.add(Calendar.DAY_OF_MONTH, -diff)

            for (row in 0 until 6) {
                val weekObj = JSONObject().apply {
                    put("isWeekNumber", true)
                    put("weekNumber", cal.get(Calendar.WEEK_OF_YEAR))
                }
                days.add(weekObj)

                for (col in 0 until 7) {
                    val dateStr = WeekViewRenderer.dayKey(cal)
                    val dayObj = JSONObject().apply {
                        put("isWeekNumber", false)
                        put("date", dateStr)
                        put("day", cal.get(Calendar.DAY_OF_MONTH))
                        put("isCurrentMonth", cal.get(Calendar.MONTH) == targetMonth)
                        put("summaries", summariesByDate[dateStr] ?: JSONArray())
                    }
                    days.add(dayObj)

                    cal.add(Calendar.DAY_OF_MONTH, 1)
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error building calendar grid (month=$month, startOfWeek=$normalizedStart). Generating fallback grid.", e)
            if (days.size < 48) {
                days.clear()
                buildEmptyFallbackGrid(days, month, normalizedStart)
            }
        }
        return days
    }

    /**
     * Builds a 6-row by 7-column calendar grid for the month [offset] months from today.
     */
    fun buildCalendarGrid(
        offset: Int,
        startOfWeek: Int,
        summariesByDate: Map<String, JSONArray> = emptyMap()
    ): ArrayList<JSONObject> = buildCalendarGrid(YearMonth.current().plusMonths(offset), startOfWeek, summariesByDate)

    private fun buildEmptyFallbackGrid(
        days: ArrayList<JSONObject>,
        month: YearMonth,
        startOfWeek: Int
    ) {
        try {
            val cal = month.toFirstDayCalendar()
            val targetMonth = cal.get(Calendar.MONTH)
            val javaDayOfWeek = cal.get(Calendar.DAY_OF_WEEK)
            val dayOfWeekNormalized = if (javaDayOfWeek == Calendar.SUNDAY) 7 else javaDayOfWeek - 1
            val diff = (dayOfWeekNormalized - startOfWeek + 7) % 7
            cal.add(Calendar.DAY_OF_MONTH, -diff)

            for (row in 0 until 6) {
                days.add(JSONObject().apply {
                    put("isWeekNumber", true)
                    put("weekNumber", cal.get(Calendar.WEEK_OF_YEAR))
                })
                for (col in 0 until 7) {
                    days.add(JSONObject().apply {
                        put("isWeekNumber", false)
                        put("date", WeekViewRenderer.dayKey(cal))
                        put("day", cal.get(Calendar.DAY_OF_MONTH))
                        put("isCurrentMonth", cal.get(Calendar.MONTH) == targetMonth)
                        put("summaries", JSONArray())
                    })
                    cal.add(Calendar.DAY_OF_MONTH, 1)
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "Critical failure generating emergency fallback calendar grid", e)
        }
    }
}

