package com.rocisapps.tasks

import android.content.Context
import android.content.SharedPreferences
import android.content.res.ColorStateList
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Shader
import android.net.Uri
import android.os.Build
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import org.json.JSONObject
import java.util.Locale

/**
 * Shared design system for every home screen widget: the app's card (GlassContainer
 * colors synced from MyApp), Outfit type, tinted icons, RTL and the localized free-tier
 * overlay. Widgets color themselves from one [FullCalendarWidgetUtils.Palette].
 */
object WidgetStyle {

    // Task priority colors, same as the app's task tiles / kanban cards.
    val PRIORITY_HIGH = Color.parseColor("#EF4444")
    val PRIORITY_MEDIUM = Color.parseColor("#F59E0B")
    val PRIORITY_LOW = Color.parseColor("#10B981")

    fun theme(widgetData: SharedPreferences): String =
        widgetData.getString(FullCalendarWidgetUtils.PREF_THEME, FullCalendarWidgetUtils.DEFAULT_THEME)
            ?: FullCalendarWidgetUtils.DEFAULT_THEME

    fun palette(context: Context, widgetData: SharedPreferences): FullCalendarWidgetUtils.Palette =
        FullCalendarWidgetUtils.resolvePalette(widgetData, theme(widgetData), context)

    /** [color] with its alpha replaced by [alpha] (0..255). */
    fun withAlpha(color: Int, alpha: Int): Int = (color and 0x00FFFFFF) or (alpha shl 24)

    /** Parses "#RRGGBB"/"#AARRGGBB", or returns [fallback]. */
    fun parseColor(hex: String?, fallback: Int): Int {
        if (hex.isNullOrEmpty() || !hex.startsWith("#")) return fallback
        return try { Color.parseColor(hex) } catch (_: Exception) { fallback }
    }

    /** Every category color of [item] (`category_colors`), in order; empty when absent or invalid. */
    fun parseColors(item: JSONObject): List<Int> {
        val arr = item.optJSONArray("category_colors") ?: return emptyList()
        val out = ArrayList<Int>(arr.length())
        for (i in 0 until arr.length()) {
            val c = parseColor(arr.optString(i, ""), 0)
            if (c != 0) out.add(c)
        }
        return out
    }

    /**
     * Colors a vertical accent bar ImageView from the item's categories: a solid color
     * filter for one category, a top-to-bottom gradient bitmap for two or more.
     * The layout ImageViews must not declare an `android:tint`, which would flatten the bitmap.
     */
    fun applyAccent(views: RemoteViews, viewId: Int, item: JSONObject, fallback: Int) {
        val colors = parseColors(item)
        if (colors.size < 2) {
            views.setInt(viewId, "setColorFilter", parseColor(item.optString("category_color", ""), fallback))
            return
        }
        applyAccentGradient(views, viewId, colors)
    }

    /**
     * Same as [applyAccent], using [palette]'s day/night primary when the item has no
     * explicit category color so uncategorized rows follow System Default on API 31+.
     */
    fun applyAccent(views: RemoteViews, viewId: Int, item: JSONObject, palette: FullCalendarWidgetUtils.Palette) {
        val colors = parseColors(item)
        if (colors.size < 2) {
            val explicit = parseColor(item.optString("category_color", ""), 0)
            if (explicit != 0) {
                views.setInt(viewId, "setColorFilter", explicit)
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                palette.followsSystem && palette.light.primary != palette.dark.primary
            ) {
                views.setColorInt(viewId, "setColorFilter", palette.light.primary, palette.dark.primary)
            } else {
                views.setInt(viewId, "setColorFilter", palette.primary)
            }
            return
        }
        applyAccentGradient(views, viewId, colors)
    }

    private fun applyAccentGradient(views: RemoteViews, viewId: Int, colors: List<Int>) {
        val w = 12
        val h = 96
        val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        paint.shader = LinearGradient(
            0f, 0f, 0f, h.toFloat(),
            IntArray(colors.size) { withAlpha(colors[it], 0xFF) }, null, Shader.TileMode.CLAMP
        )
        Canvas(bmp).drawRoundRect(RectF(0f, 0f, w.toFloat(), h.toFloat()), w / 2f, w / 2f, paint)
        views.setImageViewBitmap(viewId, bmp)
        views.setInt(viewId, "setColorFilter", 0)
    }

    /**
     * Sets text color on [viewId]. On API 31+ with System Default theme, passes both
     * day and night colors via [RemoteViews.setColorInt] so the launcher switches
     * instantly without waking the app process.
     */
    fun setTextColor(
        views: RemoteViews,
        viewId: Int,
        palette: FullCalendarWidgetUtils.Palette,
        pick: (FullCalendarWidgetUtils.Palette.ModeColors) -> Int
    ) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && palette.followsSystem) {
            val light = pick(palette.light)
            val dark = pick(palette.dark)
            if (light != dark) {
                views.setColorInt(viewId, "setTextColor", light, dark)
                return
            }
        }
        val current = pick(if (palette.isDark) palette.dark else palette.light)
        views.setTextColor(viewId, current)
    }

    /**
     * Sets background color on [viewId] with API 31+ day/night support for System Default.
     */
    fun setBackgroundColor(
        views: RemoteViews,
        viewId: Int,
        palette: FullCalendarWidgetUtils.Palette,
        pick: (FullCalendarWidgetUtils.Palette.ModeColors) -> Int
    ) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && palette.followsSystem) {
            val light = pick(palette.light)
            val dark = pick(palette.dark)
            if (light != dark) {
                views.setColorInt(viewId, "setBackgroundColor", light, dark)
                return
            }
        }
        val current = pick(if (palette.isDark) palette.dark else palette.light)
        views.setInt(viewId, "setBackgroundColor", current)
    }

    /**
     * Tints an ImageView with an explicit [alpha] (0..255). On API 31+, uses
     * `setImageTintList` (SRC_IN) so both RGB and alpha live in a [ColorStateList]
     * and can switch day/night together; pre-31 keeps `setColorFilter` + `setImageAlpha`.
     */
    fun tintAlpha(views: RemoteViews, viewId: Int, color: Int, alpha: Int) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val argb = if (alpha == 0) Color.TRANSPARENT else withAlpha(color, alpha)
            views.setColorStateList(viewId, "setImageTintList", ColorStateList.valueOf(argb))
        } else {
            views.setInt(viewId, "setColorFilter", color)
            views.setInt(viewId, "setImageAlpha", alpha)
        }
    }

    /** Dynamic day/night [tintAlpha] with a fixed [alpha]. */
    fun tintAlpha(
        views: RemoteViews,
        viewId: Int,
        palette: FullCalendarWidgetUtils.Palette,
        pickColor: (FullCalendarWidgetUtils.Palette.ModeColors) -> Int,
        alpha: Int
    ) {
        tintAlpha(views, viewId, palette, pickColor) { alpha }
    }

    /** Dynamic day/night [tintAlpha] where both color and alpha may differ between modes. */
    fun tintAlpha(
        views: RemoteViews,
        viewId: Int,
        palette: FullCalendarWidgetUtils.Palette,
        pickColor: (FullCalendarWidgetUtils.Palette.ModeColors) -> Int,
        pickAlpha: (FullCalendarWidgetUtils.Palette.ModeColors) -> Int
    ) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            if (palette.followsSystem) {
                val la = pickAlpha(palette.light)
                val da = pickAlpha(palette.dark)
                val light = if (la == 0) Color.TRANSPARENT else withAlpha(pickColor(palette.light), la)
                val dark = if (da == 0) Color.TRANSPARENT else withAlpha(pickColor(palette.dark), da)
                if (light != dark) {
                    views.setColorStateList(
                        viewId, "setImageTintList",
                        ColorStateList.valueOf(light),
                        ColorStateList.valueOf(dark)
                    )
                    return
                }
                views.setColorStateList(viewId, "setImageTintList", ColorStateList.valueOf(light))
                return
            }
            val mode = if (palette.isDark) palette.dark else palette.light
            val a = pickAlpha(mode)
            val argb = if (a == 0) Color.TRANSPARENT else withAlpha(pickColor(mode), a)
            views.setColorStateList(viewId, "setImageTintList", ColorStateList.valueOf(argb))
            return
        }
        val mode = if (palette.isDark) palette.dark else palette.light
        views.setInt(viewId, "setColorFilter", pickColor(mode))
        views.setInt(viewId, "setImageAlpha", pickAlpha(mode))
    }

    /**
     * Colors a card made of a `widget_card_fill` + `widget_card_stroke` ImageView pair:
     * surfaceContainerLow fill (80% when glassmorphic) and a 12% primary border.
     */
    fun applyCard(views: RemoteViews, palette: FullCalendarWidgetUtils.Palette, fillId: Int, strokeId: Int) {
        tintAlpha(views, fillId, palette, { it.surface }, if (palette.translucent) 0xCC else 0xFF)
        tintAlpha(views, strokeId, palette, { it.primary }, 0x1F)
    }

    /** Colors a faint onSurface row/button tile (5% light, 8% dark), adapting day/night on API 31+. */
    fun applyRowTile(views: RemoteViews, fillId: Int, palette: FullCalendarWidgetUtils.Palette) {
        tintAlpha(views, fillId, palette, { it.onSurface }, { it.tileAlpha })
    }

    /** Colors a filter/tab chip's fill and stroke ImageViews. */
    fun applyChip(
        views: RemoteViews,
        palette: FullCalendarWidgetUtils.Palette,
        fillId: Int,
        strokeId: Int,
        active: Boolean
    ) {
        tintAlpha(views, fillId, palette, { it.primary }, if (active) 0x26 else 0x00)
        tintAlpha(
            views, strokeId, palette,
            { if (active) it.primary else it.onSurface },
            if (active) 0x59 else 0x33
        )
    }

    /** Colors a tile made of a fill + optional stroke ImageView (fixed colors such as priority badges). */
    fun applyTile(views: RemoteViews, fillId: Int, fill: Int, fillAlpha: Int, strokeId: Int? = null, stroke: Int = fill, strokeAlpha: Int = 0) {
        tintAlpha(views, fillId, fill, fillAlpha)
        if (strokeId != null) {
            tintAlpha(views, strokeId, stroke, strokeAlpha)
        }
    }

    /** Tints ImageViews with a fixed [color] (preserves its alpha on API 31+). */
    fun tint(views: RemoteViews, color: Int, vararg imageIds: Int) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val csl = ColorStateList.valueOf(color)
            imageIds.forEach { views.setColorStateList(it, "setImageTintList", csl) }
        } else {
            imageIds.forEach { views.setInt(it, "setColorFilter", color) }
        }
    }

    /** Tints ImageViews from [palette] (day/night on API 31+ when System Default is active). */
    fun tint(
        views: RemoteViews,
        palette: FullCalendarWidgetUtils.Palette,
        pick: (FullCalendarWidgetUtils.Palette.ModeColors) -> Int,
        vararg imageIds: Int
    ) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            if (palette.followsSystem) {
                val light = pick(palette.light)
                val dark = pick(palette.dark)
                if (light != dark) {
                    val lightCsl = ColorStateList.valueOf(light)
                    val darkCsl = ColorStateList.valueOf(dark)
                    imageIds.forEach { views.setColorStateList(it, "setImageTintList", lightCsl, darkCsl) }
                    return
                }
                val csl = ColorStateList.valueOf(light)
                imageIds.forEach { views.setColorStateList(it, "setImageTintList", csl) }
                return
            }
            val current = pick(if (palette.isDark) palette.dark else palette.light)
            val csl = ColorStateList.valueOf(current)
            imageIds.forEach { views.setColorStateList(it, "setImageTintList", csl) }
            return
        }
        val current = pick(if (palette.isDark) palette.dark else palette.light)
        imageIds.forEach { views.setInt(it, "setColorFilter", current) }
    }

    fun applyDirection(views: RemoteViews, rootId: Int, locale: Locale) {
        views.setInt(
            rootId, "setLayoutDirection",
            if (WidgetLocaleHelper.isRtl(locale)) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR
        )
    }

    /** Color for a task priority string ("high"/"medium"/"low"), or null for none. */
    fun priorityColor(priority: String?): Int? = when (priority?.lowercase()) {
        "high" -> PRIORITY_HIGH
        "medium" -> PRIORITY_MEDIUM
        "low" -> PRIORITY_LOW
        else -> null
    }

    fun priorityLabel(priority: String?, locale: Locale): String? {
        val lang = WidgetLocaleHelper.getNormalizedLanguage(locale)
        return when (priority?.lowercase()) {
            "high" -> when (lang) {
                "he" -> "גבוהה"; "es" -> "Alta"; "de" -> "Hoch"; "fr" -> "Haute"
                "ar" -> "عالية"; "sv" -> "Hög"; "hi" -> "उच्च"; else -> "High"
            }
            "medium" -> when (lang) {
                "he" -> "בינונית"; "es" -> "Media"; "de" -> "Mittel"; "fr" -> "Moyenne"
                "ar" -> "متوسطة"; "sv" -> "Medel"; "hi" -> "मध्यम"; else -> "Medium"
            }
            "low" -> when (lang) {
                "he" -> "נמוכה"; "es" -> "Baja"; "de" -> "Niedrig"; "fr" -> "Basse"
                "ar" -> "منخفضة"; "sv" -> "Låg"; "hi" -> "निम्न"; else -> "Low"
            }
            else -> null
        }
    }

    fun overdueText(locale: Locale): String = when (WidgetLocaleHelper.getNormalizedLanguage(locale)) {
        "he" -> "באיחור"; "es" -> "Vencida"; "de" -> "Überfällig"; "fr" -> "En retard"
        "ar" -> "متأخرة"; "sv" -> "Försenad"; "hi" -> "अतिदेय"; else -> "Overdue"
    }

    private fun proTitle(lang: String) = when (lang) {
        "he" -> "מגבלת וידג׳ט אחד"; "es" -> "Límite de 1 widget"; "de" -> "Limit: 1 Widget"
        "fr" -> "Limite de 1 widget"; "ar" -> "حد الأداة الواحدة"; "sv" -> "Gräns: 1 widget"
        "hi" -> "1 विजेट की सीमा"; else -> "Free 1-Widget Limit"
    }

    private fun proDesc(lang: String) = when (lang) {
        "he" -> "בגרסה החינמית וידג׳ט פעיל אחד. שדרגו ל-Pro לווידג׳טים ללא הגבלה."
        "es" -> "El plan gratuito incluye 1 widget activo. Pasa a Pro para widgets ilimitados."
        "de" -> "Kostenlos ist 1 aktives Widget enthalten. Mit Pro unbegrenzt viele Widgets."
        "fr" -> "L'offre gratuite inclut 1 widget actif. Passez à Pro pour des widgets illimités."
        "ar" -> "الخطة المجانية تتضمن أداة واحدة نشطة. رقِّ إلى Pro لأدوات غير محدودة."
        "sv" -> "Gratis ingår 1 aktiv widget. Uppgradera till Pro för obegränsat antal."
        "hi" -> "मुफ़्त प्लान में 1 सक्रिय विजेट है। असीमित विजेट के लिए Pro लें।"
        else -> "Free includes 1 active widget. Upgrade to Pro for unlimited widgets."
    }

    private fun proButton(lang: String) = when (lang) {
        "he" -> "שדרוג ל-Pro"; "es" -> "Obtener Pro"; "de" -> "Pro holen"; "fr" -> "Passer à Pro"
        "ar" -> "الترقية إلى Pro"; "sv" -> "Skaffa Pro"; "hi" -> "Pro लें"; else -> "Get Pro"
    }

    /**
     * Shows or hides the shared `widget_pro_overlay` include: card-colored scrim, localized
     * text, accent button, opens the paywall.
     */
    fun setupProOverlay(
        context: Context,
        views: RemoteViews,
        isAllowed: Boolean,
        palette: FullCalendarWidgetUtils.Palette,
        locale: Locale
    ) {
        if (isAllowed) {
            views.setViewVisibility(R.id.widget_pro_overlay, View.GONE)
            return
        }
        val lang = WidgetLocaleHelper.getNormalizedLanguage(locale)
        views.setViewVisibility(R.id.widget_pro_overlay, View.VISIBLE)
        tintAlpha(views, R.id.widget_pro_overlay_scrim, palette, { it.surface }, 0xFF)
        tint(views, palette, { it.primary }, R.id.widget_pro_overlay_icon, R.id.widget_pro_overlay_btn_fill)
        views.setTextViewText(R.id.widget_pro_overlay_title, proTitle(lang))
        setTextColor(views, R.id.widget_pro_overlay_title, palette) { it.onSurface }
        views.setTextViewText(R.id.widget_pro_overlay_desc, proDesc(lang))
        setTextColor(views, R.id.widget_pro_overlay_desc, palette) { it.onSurfaceMuted }
        views.setTextViewText(R.id.widget_pro_overlay_btn_text, proButton(lang))
        setTextColor(views, R.id.widget_pro_overlay_btn_text, palette) { it.onPrimary }
        val paywall = HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, Uri.parse("rocistasks://paywall"))
        views.setOnClickPendingIntent(R.id.widget_pro_overlay_btn, paywall)
        views.setOnClickPendingIntent(R.id.widget_pro_overlay, paywall)
    }

    /**
     * Clock time in the app's 12h/24h setting (`use_24h_format`, synced by the app);
     * 12h follows the language's own preference, like the app (Hebrew reads 16:30).
     */
    fun formatTime(widgetData: SharedPreferences, time: java.util.Date, locale: Locale): String {
        val skeleton = if (widgetData.getBoolean("use_24h_format", false)) "Hm" else "jm"
        val pattern = android.text.format.DateFormat.getBestDateTimePattern(locale, skeleton)
        return java.text.SimpleDateFormat(pattern, locale).format(time)
    }

    /** Black or white, whichever reads better on [background]. */
    fun onColor(background: Int): Int {
        val luminance = (0.299 * Color.red(background) + 0.587 * Color.green(background) + 0.114 * Color.blue(background)) / 255
        return if (luminance > 0.6) Color.BLACK else Color.WHITE
    }
}
