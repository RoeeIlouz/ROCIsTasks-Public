package com.rocisapps.tasks

import org.junit.Assert.assertEquals
import org.junit.Test

class PillCapacityTest {
    private fun cap(heightDp: Int, rows: Int, fontScale: Float = 1f) =
        FullCalendarGridRenderer.pillCapacity(heightDp, rows, fontScale)

    @Test
    fun defaultSizeKeepsTwoPills() {
        // 425dp is the widget's default height (full_calendar_widget_info.xml).
        assertEquals(2, cap(425, 6))
        assertEquals(2, cap(425, 5))
    }

    @Test
    fun tallerWidgetShowsMorePills() {
        assertEquals(3, cap(500, 5))
        assertEquals(4, cap(650, 5))
    }

    @Test
    fun moreWeeksMeanFewerPills() {
        assert(cap(560, 6) < cap(560, 4))
    }

    @Test
    fun neverAboveFourOrBelowTwo() {
        assertEquals(4, cap(2000, 4))
        assertEquals(2, cap(250, 6))
        assertEquals(2, cap(0, 5))
        assertEquals(2, cap(500, 0))
    }

    @Test
    fun largerFontFitsFewerPills() {
        assert(cap(560, 5, 1.3f) < cap(560, 5, 1f))
    }
}
