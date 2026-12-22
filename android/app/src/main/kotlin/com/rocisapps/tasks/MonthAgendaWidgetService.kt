package com.rocisapps.tasks

import android.content.Context
import android.content.Intent
import android.graphics.Typeface
import android.net.Uri
import android.text.SpannableStringBuilder
import android.text.Spanned
import android.text.style.ForegroundColorSpan
import android.text.style.StyleSpan
import android.view.View
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONArray
import org.json.JSONObject
import java.util.Locale

/**
 * Serves a day's tasks and events to the Month Agenda list on Android 11 and older;
 * Android 12+ gets the rows inline from [MonthAgendaRows] (see the provider).
 */
class MonthAgendaWidgetService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory {
        return MonthAgendaListFactory(this.applicationContext, MonthAgendaRows.dateOf(intent))
    }
}

/** The Month Agenda list rows, shared by the inline (API 31+) and service-backed lists. */
object MonthAgendaRows {
    /** The day a list intent was made for (last path segment of its data URI). */
    fun dateOf(intent: Intent): String? =
        intent.data?.lastPathSegment?.takeIf { it.length == 10 }

    /** [date]'s items: all-day first, then by start time (sortMinutes; timeDisplay for older data). */
    fun itemsFor(widgetData: android.content.SharedPreferences, date: String): List<JSONObject> {
        val jsonArray = JSONArray(widgetData.getString("today_agenda_data", "[]") ?: "[]")
        val dayItems = mutableListOf<JSONObject>()
        for (i in 0 until jsonArray.length()) {
            val item = jsonArray.optJSONObject(i) ?: continue
            if (MonthAgendaWidgetProvider.dayOf(item) == date) dayItems.add(item)
        }
        dayItems.sortWith(compareBy<JSONObject>(
            { if (it.has("sortMinutes")) it.optInt("sortMinutes") else if (it.optBoolean("isAllDay")) -1 else 0 },
            { it.optString("timeDisplay") }
        ))
        return dayItems
    }

    /** A stable id for [item], so a row keeps its id when the list around it changes. */
    fun itemId(item: JSONObject): Long =
        (item.optString("type") + "|" + item.optString("id") + "|" + MonthAgendaWidgetProvider.dayOf(item) +
            "|" + item.optString("date")).hashCode().toLong()

    fun buildRow(
        context: Context,
        item: JSONObject,
        palette: FullCalendarWidgetUtils.Palette,
        locale: Locale
    ): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_month_agenda_day_item)
        try {
            val type = item.optString("type", "task")
            val id = item.optString("id", "")
            val subtitle = item.optString("subtitle", "")
            val timeDisplay = item.optString("timeDisplay", "")
            val explicitAccent = WidgetStyle.parseColor(item.optString("category_color", ""), 0)

            WidgetStyle.applyDirection(views, R.id.widget_month_item_root, locale)
            WidgetStyle.applyRowTile(views, R.id.widget_month_item_fill, palette)
            WidgetStyle.applyAccent(views, R.id.widget_month_item_bar, item, palette)

            views.setTextViewText(R.id.widget_month_item_title, item.optString("title", ""))
            WidgetStyle.setTextColor(views, R.id.widget_month_item_title, palette) { it.onSurface }
            views.setTextViewText(R.id.widget_month_item_time, timeDisplay)
            WidgetStyle.setTextColor(views, R.id.widget_month_item_time, palette) { it.primary }
            views.setViewVisibility(R.id.widget_month_item_time, if (timeDisplay.isEmpty()) View.GONE else View.VISIBLE)
            WidgetStyle.setTextColor(views, R.id.widget_month_item_meta, palette) { it.onSurfaceMuted }

            // Meta line: priority label (tasks), then category / location.
            val meta = SpannableStringBuilder()
            if (type == "task") {
                val priority = item.optString("priority", "")
                val priorityColor = WidgetStyle.priorityColor(priority)
                // Low priority is the default; only flag medium and high like the app.
                if (priorityColor != null && !priority.equals("low", ignoreCase = true)) {
                    val label = WidgetStyle.priorityLabel(priority, locale) ?: ""
                    meta.append(label)
                    meta.setSpan(ForegroundColorSpan(priorityColor), 0, label.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
                    meta.setSpan(StyleSpan(Typeface.BOLD), 0, label.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
                }
            }
            // For events the subtitle repeats the time when there is no location.
            if (subtitle.isNotEmpty() && subtitle != timeDisplay) {
                if (meta.isNotEmpty()) meta.append(" · ")
                meta.append(subtitle)
            }
            views.setTextViewText(R.id.widget_month_item_meta, meta)
            views.setViewVisibility(R.id.widget_month_item_meta, if (meta.isEmpty()) View.GONE else View.VISIBLE)

            if (type == "task") {
                views.setViewVisibility(R.id.widget_month_item_check, View.VISIBLE)
                views.setViewVisibility(R.id.widget_month_item_event_icon, View.GONE)
                val done = item.optBoolean("isCompleted", false)
                views.setImageViewResource(
                    R.id.widget_month_item_check,
                    if (done) R.drawable.ic_widget_check_on else R.drawable.ic_widget_check_off
                )
                WidgetStyle.tint(views, palette, { if (done) it.primary else it.onSurfaceMuted }, R.id.widget_month_item_check)
                if (id.isNotEmpty()) {
                    views.setOnClickFillInIntent(
                        R.id.widget_month_item_check,
                        Intent().apply { data = Uri.parse("rocistasks://complete?id=$id") }
                    )
                }
                views.setOnClickFillInIntent(
                    R.id.widget_month_item_root,
                    Intent().apply { data = Uri.parse("rocistasks://task_item?id=$id") }
                )
            } else {
                views.setViewVisibility(R.id.widget_month_item_check, View.GONE)
                views.setViewVisibility(R.id.widget_month_item_event_icon, View.VISIBLE)
                if (explicitAccent != 0) {
                    WidgetStyle.tint(views, explicitAccent, R.id.widget_month_item_event_icon)
                } else {
                    WidgetStyle.tint(views, palette, { it.primary }, R.id.widget_month_item_event_icon)
                }

                // Events open the in-app calendar on their day.
                views.setOnClickFillInIntent(
                    R.id.widget_month_item_root,
                    Intent().apply { data = Uri.parse("rocistasks://calendar?date=${MonthAgendaWidgetProvider.dayOf(item)}") }
                )
            }
        } catch (_: Exception) {}
        return views
    }
}

class MonthAgendaListFactory(
    private val context: Context,
    /** The day this list shows: fixed by the adapter intent, so its rows never mix days. */
    private val date: String?
) : RemoteViewsService.RemoteViewsFactory {
    private val items = ArrayList<JSONObject>()
    private var palette: FullCalendarWidgetUtils.Palette? = null
    private var locale: Locale = Locale.getDefault()

    override fun onCreate() {
        onDataSetChanged()
    }

    override fun onDataSetChanged() {
        try {
            val widgetData = HomeWidgetPlugin.getData(context)
            palette = WidgetStyle.palette(context, widgetData)
            locale = WidgetLocaleHelper.getWidgetLocale(widgetData)
            val dayItems = MonthAgendaRows.itemsFor(widgetData, date ?: MonthAgendaWidgetProvider.selectedDate(widgetData))
            items.clear()
            items.addAll(dayItems)
        } catch (_: Exception) {
            // Keep existing items on error
        }
    }

    override fun onDestroy() {
        items.clear()
    }

    override fun getCount(): Int = items.size

    override fun getViewAt(position: Int): RemoteViews {
        val palette = palette
        if (position < 0 || position >= items.size || palette == null) {
            return RemoteViews(context.packageName, R.layout.widget_month_agenda_day_item)
        }
        return MonthAgendaRows.buildRow(context, items[position], palette, locale)
    }

    // A blank row while loading, not the framework's "Loading..." text.
    override fun getLoadingView(): RemoteViews =
        RemoteViews(context.packageName, R.layout.widget_month_agenda_loading_item)
    override fun getViewTypeCount(): Int = 1
    override fun getItemId(position: Int): Long =
        items.getOrNull(position)?.let { MonthAgendaRows.itemId(it) } ?: position.toLong()
    override fun hasStableIds(): Boolean = true
}
