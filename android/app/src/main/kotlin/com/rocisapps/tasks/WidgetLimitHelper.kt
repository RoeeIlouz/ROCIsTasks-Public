package com.rocisapps.tasks

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import es.antonborri.home_widget.HomeWidgetPlugin

object WidgetLimitHelper {

    val ALL_PROVIDERS = listOf(
        TaskWidgetProvider::class.java,
        FullCalendarWidgetProvider::class.java,
        WeekViewWidgetProvider::class.java,
        MonthAgendaWidgetProvider::class.java,
        TimelineAgendaWidgetProvider::class.java,
        QuickActionWidgetProvider::class.java,
        UpNextWidgetProvider::class.java,
        KanbanWidgetProvider::class.java
    )

    /**
     * Determines whether the given widget ID is allowed to render.
     * Pro users can have unlimited widgets.
     * Free users are permitted 1 active home screen widget.
     */
    /**
     * Call from every provider's onDeleted. On the free tier, removing the active widget
     * hands the slot to another one, which still shows the lock until it is redrawn, so
     * redraw all remaining widgets now.
     */
    fun onWidgetsRemoved(context: Context, removedIds: IntArray) {
        try {
            val widgetData = HomeWidgetPlugin.getData(context)
            if (removedIds.contains(widgetData.getInt("primary_active_widget_id", -1))) {
                widgetData.edit().remove("primary_active_widget_id").apply()
            }
            if (widgetData.getBoolean("is_premium", false)) return
            val appWidgetManager = AppWidgetManager.getInstance(context)
            for (providerClass in ALL_PROVIDERS) {
                val component = ComponentName(context, providerClass)
                val ids = appWidgetManager.getAppWidgetIds(component).filterNot { removedIds.contains(it) }
                if (ids.isEmpty()) continue
                context.sendBroadcast(Intent(AppWidgetManager.ACTION_APPWIDGET_UPDATE).apply {
                    this.component = component
                    putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids.toIntArray())
                })
            }
        } catch (e: Exception) {
            android.util.Log.e("WidgetLimitHelper", "Failed to refresh widgets after removal", e)
        }
    }

    fun isWidgetAllowed(context: Context, appWidgetId: Int, isPremium: Boolean): Boolean {
        if (isPremium) return true

        try {
            val appWidgetManager = AppWidgetManager.getInstance(context)
            val allActiveIds = mutableListOf<Int>()
            for (providerClass in ALL_PROVIDERS) {
                try {
                    val ids = appWidgetManager.getAppWidgetIds(ComponentName(context, providerClass))
                    allActiveIds.addAll(ids.toList())
                } catch (_: Exception) {}
            }

            if (allActiveIds.size <= 1) return true

            val widgetData = HomeWidgetPlugin.getData(context)
            var primaryId = widgetData.getInt("primary_active_widget_id", -1)

            if (primaryId == -1 || !allActiveIds.contains(primaryId)) {
                primaryId = allActiveIds.first()
                widgetData.edit().putInt("primary_active_widget_id", primaryId).apply()
            }

            return appWidgetId == primaryId
        } catch (e: Exception) {
            return true
        }
    }
}
