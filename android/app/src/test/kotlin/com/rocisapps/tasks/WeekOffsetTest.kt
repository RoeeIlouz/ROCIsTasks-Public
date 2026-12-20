package com.rocisapps.tasks

import java.util.Calendar
import java.util.TimeZone
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class WeekOffsetTest {
    private val original = TimeZone.getDefault()

    @After
    fun restore() = TimeZone.setDefault(original)

    /** A year each way covers both DST changes and the year end. */
    @Test
    fun everyDayMapsBackToItsWeek() {
        for (zone in listOf("Asia/Jerusalem", "America/New_York", "UTC")) {
            TimeZone.setDefault(TimeZone.getTimeZone(zone))
            for (startOfWeek in 1..7) for (offset in -53..53) for (day in 0..6) {
                val date = WeekViewRenderer.weekStart(offset, startOfWeek).apply { add(Calendar.DAY_OF_YEAR, day) }
                val key = String.format(
                    java.util.Locale.US, "%04d-%02d-%02d",
                    date.get(Calendar.YEAR), date.get(Calendar.MONTH) + 1, date.get(Calendar.DAY_OF_MONTH)
                )
                assertEquals("$zone $key start=$startOfWeek", offset, WeekViewRenderer.weekOffset(key, startOfWeek))
            }
        }
    }

    @Test
    fun invalidDateHasNoWeek() {
        assertNull(WeekViewRenderer.weekOffset("", 7))
        assertNull(WeekViewRenderer.weekOffset("not-a-date", 7))
    }
}
