package com.rocisapps.tasks

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.os.Bundle
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import java.util.Calendar

/**
 * Week View widget: ROCIs Schedule's weekly timetable on the home screen, with the
 * week's classes, calendar events and tasks (drawn by [WeekViewPanel]). Reads
 * `today_agenda_data`, which spans 60 days back to 120 ahead, so paging weeks is
 * computed and persisted here without waking Dart.
 */
class WeekViewWidgetProvider : HomeWidgetProvider() {

    companion object {
        const val ACTION_PREV_WEEK = "com.rocisapps.tasks.ACTION_WEEK_PREV"
        const val ACTION_NEXT_WEEK = "com.rocisapps.tasks.ACTION_WEEK_NEXT"
        const val ACTION_THIS_WEEK = "com.rocisapps.tasks.ACTION_WEEK_THIS"

        // + widget id: start date (ISO yyyy-MM-dd) of the week that widget shows;
        // absent = live current week (tracks today as days pass).
        const val PREF_WEEK_ANCHOR_PREFIX = "week_view_anchor_"
        // Legacy offset keys, migrated once into PREF_WEEK_ANCHOR_PREFIX + id and removed.
        const val PREF_WEEK_OFFSET = "week_view_offset"
        const val PREF_WEEK_OFFSET_PREFIX = "week_view_offset_"

        /**
         * Start of the week widget [appWidgetId] shows, respecting [startOfWeek].
         * A widget with no stored anchor tracks the current week (falling back to a
         * shared key would put a newly added widget on another widget's paged week).
         * Migrates any legacy integer offset key once into an ISO yyyy-MM-dd anchor
         * and removes the old key.
         */
        fun weekStart(
            widgetData: SharedPreferences,
            appWidgetId: Int,
            startOfWeek: Int,
            today: Calendar = Calendar.getInstance()
        ): Calendar {
            val anchorKey = PREF_WEEK_ANCHOR_PREFIX + appWidgetId
            val legacyKey = PREF_WEEK_OFFSET_PREFIX + appWidgetId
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
            } else if (widgetData.contains(legacyKey)) {
                val legacyOffset = widgetData.getInt(legacyKey, 0)
                    .coerceIn(WeekViewPanel.MIN_OFFSET, WeekViewPanel.MAX_OFFSET)
                val editor = widgetData.edit().remove(legacyKey)
                if (legacyOffset != 0) {
                    val migrated = WeekViewRenderer.weekStart(legacyOffset, startOfWeek, today)
                    editor.putString(anchorKey, WeekViewRenderer.dayKey(migrated))
                    editor.apply()
                    return migrated
                } else {
                    editor.apply()
                    return WeekViewRenderer.weekStartFor(today, startOfWeek)
                }
            }
            return WeekViewRenderer.weekStartFor(today, startOfWeek)
        }

        /**
         * Applies a prev / next / this-week action to widget [appWidgetId].
         * Prev/next moves the displayed week anchor by +/- 7 days (clamped to the
         * agenda window); returning to the current week or tapping "this week"
         * clears the anchor so the widget tracks the current week again.
         */
        fun applyNavigation(
            widgetData: SharedPreferences,
            appWidgetId: Int,
            action: String,
            startOfWeek: Int,
            today: Calendar = Calendar.getInstance()
        ): Calendar {
            val anchorKey = PREF_WEEK_ANCHOR_PREFIX + appWidgetId
            val legacyKey = PREF_WEEK_OFFSET_PREFIX + appWidgetId
            val currentWeek = WeekViewRenderer.weekStartFor(today, startOfWeek)
            if (action == ACTION_THIS_WEEK) {
                widgetData.edit()
                    .remove(anchorKey)
                    .remove(legacyKey)
                    .apply()
                return currentWeek
            }
            val current = weekStart(widgetData, appWidgetId, startOfWeek, today)
            val deltaDays = if (action == ACTION_NEXT_WEEK) 7 else -7
            val shifted = (current.clone() as Calendar).apply { add(Calendar.DAY_OF_YEAR, deltaDays) }
            val target = WeekViewRenderer.clampWeekStart(shifted, startOfWeek, today = today)
            val targetKey = WeekViewRenderer.dayKey(target)
            val currentWeekKey = WeekViewRenderer.dayKey(currentWeek)
            val editor = widgetData.edit().remove(legacyKey)
            if (targetKey == currentWeekKey) {
                editor.remove(anchorKey)
            } else {
                editor.putString(anchorKey, targetKey)
            }
            editor.apply()
            return target
        }

        private const val REQ_PREV = 701
        private const val REQ_NEXT = 702
        private const val REQ_THIS = 703
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val isPremium = widgetData.getBoolean("is_premium", false)
        val startOfWeek = widgetData.getInt(
            FullCalendarWidgetUtils.PREF_START_OF_WEEK,
            FullCalendarWidgetUtils.DEFAULT_START_OF_WEEK
        )
        appWidgetIds.forEach { appWidgetId ->
            try {
                val isAllowed = WidgetLimitHelper.isWidgetAllowed(context, appWidgetId, isPremium)
                val views = WeekViewPanel.build(
                    context, appWidgetManager, appWidgetId, widgetData,
                    weekStart = weekStart(widgetData, appWidgetId, startOfWeek),
                    prev = navIntent(context, ACTION_PREV_WEEK, REQ_PREV, appWidgetId),
                    next = navIntent(context, ACTION_NEXT_WEEK, REQ_NEXT, appWidgetId),
                    thisWeek = navIntent(context, ACTION_THIS_WEEK, REQ_THIS, appWidgetId)
                )
                WidgetStyle.setupProOverlay(context, views, isAllowed, WidgetStyle.palette(context, widgetData), WidgetLocaleHelper.getWidgetLocale(widgetData))
                appWidgetManager.updateAppWidget(appWidgetId, views)
            } catch (e: Exception) {
                android.util.Log.e("WeekViewWidget", "Error updating widget $appWidgetId", e)
            }
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle?
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        onUpdate(context, appWidgetManager, intArrayOf(appWidgetId), HomeWidgetPlugin.getData(context))
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        super.onDeleted(context, appWidgetIds)
        val editor = HomeWidgetPlugin.getData(context).edit()
        appWidgetIds.forEach {
            editor.remove(PREF_WEEK_ANCHOR_PREFIX + it)
            editor.remove(PREF_WEEK_OFFSET_PREFIX + it)
        }
        editor.apply()
        WidgetLimitHelper.onWidgetsRemoved(context, appWidgetIds)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        val action = intent.action
        if (action != ACTION_PREV_WEEK && action != ACTION_NEXT_WEEK && action != ACTION_THIS_WEEK) return

        val widgetData = HomeWidgetPlugin.getData(context)
        val startOfWeek = widgetData.getInt(
            FullCalendarWidgetUtils.PREF_START_OF_WEEK,
            FullCalendarWidgetUtils.DEFAULT_START_OF_WEEK
        )
        val appWidgetManager = AppWidgetManager.getInstance(context)
        // Intents drawn before per-widget ids carry no widget id: page them all, as before.
        val widgetId = intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
        val hasWidget = widgetId != AppWidgetManager.INVALID_APPWIDGET_ID
        val ids = if (hasWidget) intArrayOf(widgetId)
            else appWidgetManager.getAppWidgetIds(ComponentName(context, WeekViewWidgetProvider::class.java))

        if (hasWidget) {
            applyNavigation(widgetData, widgetId, action, startOfWeek)
        } else {
            val legacyGlobal = if (widgetData.contains(PREF_WEEK_OFFSET)) {
                widgetData.getInt(PREF_WEEK_OFFSET, 0)
            } else null
            ids.forEach { id ->
                if (legacyGlobal != null &&
                    !widgetData.contains(PREF_WEEK_ANCHOR_PREFIX + id) &&
                    !widgetData.contains(PREF_WEEK_OFFSET_PREFIX + id)
                ) {
                    widgetData.edit().putInt(PREF_WEEK_OFFSET_PREFIX + id, legacyGlobal).apply()
                }
                applyNavigation(widgetData, id, action, startOfWeek)
            }
            widgetData.edit().remove(PREF_WEEK_OFFSET).apply()
        }

        onUpdate(context, appWidgetManager, ids, widgetData)
    }

    private fun navIntent(context: Context, action: String, requestCode: Int, appWidgetId: Int): PendingIntent {
        val intent = Intent(context, WeekViewWidgetProvider::class.java).apply {
            this.action = action
            putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
            // Keeps each widget's PendingIntent separate (extras don't).
            data = Uri.parse("rocistasks://week_view/$appWidgetId/$action")
        }
        return PendingIntent.getBroadcast(
            context, requestCode, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }
}
