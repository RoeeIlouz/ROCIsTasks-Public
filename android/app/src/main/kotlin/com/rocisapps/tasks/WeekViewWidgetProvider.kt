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

        // Last week any Week View widget paged to; each widget keeps its own under
        // PREF_WEEK_OFFSET_PREFIX + id and starts from this one.
        const val PREF_WEEK_OFFSET = "week_view_offset"
        const val PREF_WEEK_OFFSET_PREFIX = "week_view_offset_"

        fun weekOffset(widgetData: SharedPreferences, appWidgetId: Int): Int =
            widgetData.getInt(PREF_WEEK_OFFSET_PREFIX + appWidgetId, widgetData.getInt(PREF_WEEK_OFFSET, 0))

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
        appWidgetIds.forEach { appWidgetId ->
            try {
                val isAllowed = WidgetLimitHelper.isWidgetAllowed(context, appWidgetId, isPremium)
                val views = WeekViewPanel.build(
                    context, appWidgetManager, appWidgetId, widgetData,
                    weekOffset = weekOffset(widgetData, appWidgetId),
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
        appWidgetIds.forEach { editor.remove(PREF_WEEK_OFFSET_PREFIX + it) }
        editor.apply()
        WidgetLimitHelper.onWidgetsRemoved(context, appWidgetIds)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        val action = intent.action
        if (action != ACTION_PREV_WEEK && action != ACTION_NEXT_WEEK && action != ACTION_THIS_WEEK) return

        val widgetData = HomeWidgetPlugin.getData(context)
        // Intents drawn before this version carry no widget id: page them all, as before.
        val widgetId = intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
        val hasWidget = widgetId != AppWidgetManager.INVALID_APPWIDGET_ID
        val current = if (hasWidget) weekOffset(widgetData, widgetId) else widgetData.getInt(PREF_WEEK_OFFSET, 0)
        val next = when (action) {
            ACTION_PREV_WEEK -> current - 1
            ACTION_NEXT_WEEK -> current + 1
            else -> 0
        }.coerceIn(WeekViewPanel.MIN_OFFSET, WeekViewPanel.MAX_OFFSET)
        val editor = widgetData.edit().putInt(PREF_WEEK_OFFSET, next)
        if (hasWidget) editor.putInt(PREF_WEEK_OFFSET_PREFIX + widgetId, next)
        editor.apply()

        val appWidgetManager = AppWidgetManager.getInstance(context)
        val ids = if (hasWidget) intArrayOf(widgetId)
            else appWidgetManager.getAppWidgetIds(ComponentName(context, WeekViewWidgetProvider::class.java))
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
