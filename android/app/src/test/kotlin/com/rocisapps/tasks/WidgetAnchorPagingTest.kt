package com.rocisapps.tasks

import android.content.SharedPreferences
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.Calendar
import java.util.TimeZone

class WidgetAnchorPagingTest {

    private fun cal(year: Int, month: Int, day: Int, zone: String = "UTC"): Calendar =
        Calendar.getInstance(TimeZone.getTimeZone(zone)).apply {
            clear()
            set(year, month - 1, day)
        }

    // ---- Week View Widget ----

    @Test
    fun weekViewNeverPagedTracksCurrentWeekAcrossDays() {
        val prefs = InMemorySharedPreferences()
        val dec21 = cal(2026, 12, 21) // Monday
        val dec28 = cal(2026, 12, 28) // Next Monday

        assertEquals("2026-12-20", WeekViewRenderer.dayKey(WeekViewWidgetProvider.weekStart(prefs, 1, 7, dec21)))
        assertEquals("2026-12-27", WeekViewRenderer.dayKey(WeekViewWidgetProvider.weekStart(prefs, 1, 7, dec28)))
        assertEquals("2026-12-21", WeekViewRenderer.dayKey(WeekViewWidgetProvider.weekStart(prefs, 1, 1, dec21)))
        assertEquals("2026-12-28", WeekViewRenderer.dayKey(WeekViewWidgetProvider.weekStart(prefs, 1, 1, dec28)))
        assertEquals("2026-12-19", WeekViewRenderer.dayKey(WeekViewWidgetProvider.weekStart(prefs, 1, 6, dec21)))
    }

    @Test
    fun weekViewPagedDoesNotDriftAsDaysPass() {
        val prefs = InMemorySharedPreferences()
        val dec21 = cal(2026, 12, 21) // Mon; Sun-start week is 2026-12-20

        // Page forward once -> anchored to 2026-12-27
        WeekViewWidgetProvider.applyNavigation(prefs, 10, WeekViewWidgetProvider.ACTION_NEXT_WEEK, 7, dec21)
        assertEquals("2026-12-27", prefs.getString(WeekViewWidgetProvider.PREF_WEEK_ANCHOR_PREFIX + 10, null))
        assertEquals("2026-12-27", WeekViewRenderer.dayKey(WeekViewWidgetProvider.weekStart(prefs, 10, 7, dec21)))

        // A week later (Dec 28) and two weeks later (Jan 4): must stay on 2026-12-27, never drift!
        val dec28 = cal(2026, 12, 28)
        val jan04 = cal(2027, 1, 4)
        assertEquals("2026-12-27", WeekViewRenderer.dayKey(WeekViewWidgetProvider.weekStart(prefs, 10, 7, dec28)))
        assertEquals("2026-12-27", WeekViewRenderer.dayKey(WeekViewWidgetProvider.weekStart(prefs, 10, 7, jan04)))

        // Page prev moves by -7 days to 2026-12-20
        WeekViewWidgetProvider.applyNavigation(prefs, 10, WeekViewWidgetProvider.ACTION_PREV_WEEK, 7, jan04)
        assertEquals("2026-12-20", prefs.getString(WeekViewWidgetProvider.PREF_WEEK_ANCHOR_PREFIX + 10, null))
        assertEquals("2026-12-20", WeekViewRenderer.dayKey(WeekViewWidgetProvider.weekStart(prefs, 10, 7, jan04)))

        // "This week" resets to current week (2027-01-03) and clears anchor so it tracks future weeks
        WeekViewWidgetProvider.applyNavigation(prefs, 10, WeekViewWidgetProvider.ACTION_THIS_WEEK, 7, jan04)
        assertFalse(prefs.contains(WeekViewWidgetProvider.PREF_WEEK_ANCHOR_PREFIX + 10))
        assertEquals("2027-01-03", WeekViewRenderer.dayKey(WeekViewWidgetProvider.weekStart(prefs, 10, 7, jan04)))
        assertEquals("2027-01-10", WeekViewRenderer.dayKey(WeekViewWidgetProvider.weekStart(prefs, 10, 7, cal(2027, 1, 11))))
    }

    @Test
    fun weekViewMigrationConvertsOffsetOnceAndRemovesOldKey() {
        val prefs = InMemorySharedPreferences()
        val dec21 = cal(2026, 12, 21) // Mon; Mon-start week is 2026-12-21
        prefs.edit().putInt(WeekViewWidgetProvider.PREF_WEEK_OFFSET_PREFIX + 42, 2).apply()

        val migrated = WeekViewWidgetProvider.weekStart(prefs, 42, 1, dec21)
        assertEquals("2027-01-04", WeekViewRenderer.dayKey(migrated))
        assertEquals("2027-01-04", prefs.getString(WeekViewWidgetProvider.PREF_WEEK_ANCHOR_PREFIX + 42, null))
        assertFalse(prefs.contains(WeekViewWidgetProvider.PREF_WEEK_OFFSET_PREFIX + 42))

        // Two weeks later, stays pinned at 2027-01-04 (migration ran only once)
        assertEquals("2027-01-04", WeekViewRenderer.dayKey(WeekViewWidgetProvider.weekStart(prefs, 42, 1, cal(2027, 1, 5))))
    }

    @Test
    fun weekViewMigrationZeroOffsetRemovesOldKeyWithoutPinning() {
        val prefs = InMemorySharedPreferences()
        prefs.edit().putInt(WeekViewWidgetProvider.PREF_WEEK_OFFSET_PREFIX + 7, 0).apply()

        assertEquals("2026-12-20", WeekViewRenderer.dayKey(WeekViewWidgetProvider.weekStart(prefs, 7, 7, cal(2026, 12, 21))))
        assertFalse(prefs.contains(WeekViewWidgetProvider.PREF_WEEK_OFFSET_PREFIX + 7))
        assertFalse(prefs.contains(WeekViewWidgetProvider.PREF_WEEK_ANCHOR_PREFIX + 7))
        assertEquals("2026-12-27", WeekViewRenderer.dayKey(WeekViewWidgetProvider.weekStart(prefs, 7, 7, cal(2026, 12, 28))))
    }

    @Test
    fun weekViewRespectsStartOfWeekChangeAndIndependence() {
        val prefs = InMemorySharedPreferences()
        val dec21 = cal(2026, 12, 21)
        WeekViewWidgetProvider.applyNavigation(prefs, 1, WeekViewWidgetProvider.ACTION_NEXT_WEEK, 7, dec21)
        assertEquals("2026-12-27", prefs.getString(WeekViewWidgetProvider.PREF_WEEK_ANCHOR_PREFIX + 1, null))

        // Widget 2 was never paged: must still show current week
        assertEquals("2026-12-20", WeekViewRenderer.dayKey(WeekViewWidgetProvider.weekStart(prefs, 2, 7, dec21)))

        // Changing week start from Sunday (7) to Monday (1): Sunday Dec 27 falls in Mon Dec 21..Sun Dec 27
        val alignedMonday = WeekViewWidgetProvider.weekStart(prefs, 1, 1, dec21)
        assertEquals(Calendar.MONDAY, alignedMonday.get(Calendar.DAY_OF_WEEK))
        assertEquals("2026-12-21", WeekViewRenderer.dayKey(alignedMonday))

        // Changing week start to Saturday (6): Sunday Dec 27 falls in Sat Dec 26..Fri Jan 1
        val alignedSaturday = WeekViewWidgetProvider.weekStart(prefs, 1, 6, dec21)
        assertEquals(Calendar.SATURDAY, alignedSaturday.get(Calendar.DAY_OF_WEEK))
        assertEquals("2026-12-26", WeekViewRenderer.dayKey(alignedSaturday))
    }

    @Test
    fun weekViewClampsToAgendaWindow() {
        val prefs = InMemorySharedPreferences()
        val dec21 = cal(2026, 12, 21)
        prefs.edit().putString(WeekViewWidgetProvider.PREF_WEEK_ANCHOR_PREFIX + 5, "2020-01-05").apply()

        val clamped = WeekViewWidgetProvider.weekStart(prefs, 5, 7, dec21)
        val minExpected = WeekViewRenderer.weekStart(WeekViewPanel.MIN_OFFSET, 7, dec21)
        assertEquals(WeekViewRenderer.dayKey(minExpected), WeekViewRenderer.dayKey(clamped))
    }

    // ---- Full Calendar Widget (Month View) ----

    @Test
    fun fullCalendarMonthPagedDoesNotDriftAcrossMonthsAndYears() {
        val prefs = InMemorySharedPreferences()
        val dec21 = cal(2026, 12, 21)

        // Never paged tracks current month
        assertEquals(FullCalendarWidgetUtils.YearMonth(2026, 12), FullCalendarWidgetUtils.displayedMonth(prefs, 1, dec21))
        assertEquals(FullCalendarWidgetUtils.YearMonth(2027, 1), FullCalendarWidgetUtils.displayedMonth(prefs, 1, cal(2027, 1, 5)))

        // Page next into 2027-01
        val next = FullCalendarWidgetUtils.applyMonthNavigation(prefs, 1, FullCalendarWidgetUtils.ACTION_NEXT_MONTH, dec21)
        assertEquals(FullCalendarWidgetUtils.YearMonth(2027, 1), next)
        assertEquals("2027-01", prefs.getString(FullCalendarWidgetUtils.PREF_MONTH_PREFIX + 1, null))

        // When January and February arrive, stays anchored to 2027-01 (no drift!)
        assertEquals(FullCalendarWidgetUtils.YearMonth(2027, 1), FullCalendarWidgetUtils.displayedMonth(prefs, 1, cal(2027, 1, 10)))
        assertEquals(FullCalendarWidgetUtils.YearMonth(2027, 1), FullCalendarWidgetUtils.displayedMonth(prefs, 1, cal(2027, 2, 10)))

        // Page prev wraps year boundary back to 2026-12
        val prev = FullCalendarWidgetUtils.applyMonthNavigation(prefs, 1, FullCalendarWidgetUtils.ACTION_PREV_MONTH, cal(2027, 2, 10))
        assertEquals(FullCalendarWidgetUtils.YearMonth(2026, 12), prev)
        assertEquals("2026-12", prefs.getString(FullCalendarWidgetUtils.PREF_MONTH_PREFIX + 1, null))

        // Today resets to current month and clears anchor
        val todayMonth = FullCalendarWidgetUtils.applyMonthNavigation(prefs, 1, FullCalendarWidgetUtils.ACTION_TODAY, cal(2027, 2, 10))
        assertEquals(FullCalendarWidgetUtils.YearMonth(2027, 2), todayMonth)
        assertFalse(prefs.contains(FullCalendarWidgetUtils.PREF_MONTH_PREFIX + 1))
    }

    @Test
    fun fullCalendarMonthMigrationConvertsOffsetOnceAndRemovesOldKey() {
        val prefs = InMemorySharedPreferences()
        val dec21 = cal(2026, 12, 21)
        prefs.edit()
            .putInt(FullCalendarWidgetUtils.PREF_OFFSET, 5) // global key must NOT leak to other widgets
            .putInt(FullCalendarWidgetUtils.PREF_OFFSET_PREFIX + 11, 2)
            .putInt(FullCalendarWidgetUtils.PREF_OFFSET_PREFIX + 12, 0)
            .apply()

        // Widget 11 migrates +2 from Dec 2026 -> 2027-02 and removes legacy key
        assertEquals(FullCalendarWidgetUtils.YearMonth(2027, 2), FullCalendarWidgetUtils.displayedMonth(prefs, 11, dec21))
        assertEquals("2027-02", prefs.getString(FullCalendarWidgetUtils.PREF_MONTH_PREFIX + 11, null))
        assertFalse(prefs.contains(FullCalendarWidgetUtils.PREF_OFFSET_PREFIX + 11))
        // Stays 2027-02 in March 2027
        assertEquals(FullCalendarWidgetUtils.YearMonth(2027, 2), FullCalendarWidgetUtils.displayedMonth(prefs, 11, cal(2027, 3, 1)))

        // Widget 12 with offset 0 removes legacy key without pinning
        assertEquals(FullCalendarWidgetUtils.YearMonth(2026, 12), FullCalendarWidgetUtils.displayedMonth(prefs, 12, dec21))
        assertFalse(prefs.contains(FullCalendarWidgetUtils.PREF_OFFSET_PREFIX + 12))
        assertFalse(prefs.contains(FullCalendarWidgetUtils.PREF_MONTH_PREFIX + 12))
        assertEquals(FullCalendarWidgetUtils.YearMonth(2027, 3), FullCalendarWidgetUtils.displayedMonth(prefs, 12, cal(2027, 3, 1)))

        // Newly added widget 13 ignores global PREF_OFFSET
        assertEquals(FullCalendarWidgetUtils.YearMonth(2026, 12), FullCalendarWidgetUtils.displayedMonth(prefs, 13, dec21))
    }

    @Test
    fun fullCalendarWeekModeMigratesAndStaysAnchored() {
        val prefs = InMemorySharedPreferences()
        val dec21 = cal(2026, 12, 21)

        // Absent = month view
        assertNull(FullCalendarWidgetUtils.weekModeStart(prefs, 20, 7, dec21))

        // Legacy week mode offset +1 migrates to 2026-12-27 and removes legacy key
        prefs.edit().putInt(FullCalendarWidgetUtils.PREF_WEEK_MODE_PREFIX + 20, 1).apply()
        val start = FullCalendarWidgetUtils.weekModeStart(prefs, 20, 7, dec21)
        assertEquals("2026-12-27", WeekViewRenderer.dayKey(start!!))
        assertEquals("2026-12-27", prefs.getString(FullCalendarWidgetUtils.PREF_WEEK_MODE_ANCHOR_PREFIX + 20, null))
        assertFalse(prefs.contains(FullCalendarWidgetUtils.PREF_WEEK_MODE_PREFIX + 20))

        // Does not drift a week later
        assertEquals("2026-12-27", WeekViewRenderer.dayKey(FullCalendarWidgetUtils.weekModeStart(prefs, 20, 7, cal(2026, 12, 29))!!))

        // Legacy week mode offset 0 still stays in week mode (does not drop back to month view)
        prefs.edit().putInt(FullCalendarWidgetUtils.PREF_WEEK_MODE_PREFIX + 21, 0).apply()
        val startZero = FullCalendarWidgetUtils.weekModeStart(prefs, 21, 1, dec21)
        assertEquals("2026-12-21", WeekViewRenderer.dayKey(startZero!!))
        assertTrue(prefs.contains(FullCalendarWidgetUtils.PREF_WEEK_MODE_ANCHOR_PREFIX + 21))
        assertFalse(prefs.contains(FullCalendarWidgetUtils.PREF_WEEK_MODE_PREFIX + 21))
    }

    private class InMemorySharedPreferences : SharedPreferences {
        private val map = LinkedHashMap<String, Any?>()

        override fun getAll(): MutableMap<String, *> = HashMap(map)
        override fun getString(key: String, defValue: String?): String? =
            if (map.containsKey(key)) map[key] as String? else defValue
        @Suppress("UNCHECKED_CAST")
        override fun getStringSet(key: String, defValues: MutableSet<String>?): MutableSet<String>? =
            if (map.containsKey(key)) map[key] as MutableSet<String>? else defValues
        override fun getInt(key: String, defValue: Int): Int =
            if (map.containsKey(key)) map[key] as Int else defValue
        override fun getLong(key: String, defValue: Long): Long =
            if (map.containsKey(key)) map[key] as Long else defValue
        override fun getFloat(key: String, defValue: Float): Float =
            if (map.containsKey(key)) map[key] as Float else defValue
        override fun getBoolean(key: String, defValue: Boolean): Boolean =
            if (map.containsKey(key)) map[key] as Boolean else defValue
        override fun contains(key: String): Boolean = map.containsKey(key)
        override fun registerOnSharedPreferenceChangeListener(listener: SharedPreferences.OnSharedPreferenceChangeListener?) {}
        override fun unregisterOnSharedPreferenceChangeListener(listener: SharedPreferences.OnSharedPreferenceChangeListener?) {}

        override fun edit(): SharedPreferences.Editor = object : SharedPreferences.Editor {
            private val pending = LinkedHashMap<String, Any?>()
            private val removals = HashSet<String>()
            private var clearAll = false

            override fun putString(key: String, value: String?): SharedPreferences.Editor = apply {
                removals.remove(key); pending[key] = value
            }
            override fun putStringSet(key: String, values: MutableSet<String>?): SharedPreferences.Editor = apply {
                removals.remove(key); pending[key] = values
            }
            override fun putInt(key: String, value: Int): SharedPreferences.Editor = apply {
                removals.remove(key); pending[key] = value
            }
            override fun putLong(key: String, value: Long): SharedPreferences.Editor = apply {
                removals.remove(key); pending[key] = value
            }
            override fun putFloat(key: String, value: Float): SharedPreferences.Editor = apply {
                removals.remove(key); pending[key] = value
            }
            override fun putBoolean(key: String, value: Boolean): SharedPreferences.Editor = apply {
                removals.remove(key); pending[key] = value
            }
            override fun remove(key: String): SharedPreferences.Editor = apply {
                pending.remove(key); removals.add(key)
            }
            override fun clear(): SharedPreferences.Editor = apply {
                pending.clear(); removals.clear(); clearAll = true
            }
            override fun commit(): Boolean {
                apply()
                return true
            }
            override fun apply() {
                if (clearAll) map.clear()
                removals.forEach { map.remove(it) }
                pending.forEach { (k, v) -> if (v == null) map.remove(k) else map[k] = v }
            }
        }
    }
}
