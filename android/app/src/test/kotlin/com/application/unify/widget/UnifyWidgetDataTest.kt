package com.application.unify.widget

import java.time.LocalDateTime
import java.time.ZoneId
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * The widgets' clock.
 *
 * Everything the widgets decide for themselves is in `nowStateAt`,
 * `todayStateAt` and the two `next*Redraw` — which of the five states the day
 * is in, how many minutes are left, what to call the lesson after this one,
 * when to come back — and none of it can be tested from Dart, because none of
 * it happens in Dart. It is also the half that is written twice:
 * `ios/UnifyWidget/UnifySchedule.swift` does the same arithmetic for WidgetKit,
 * so these cases are the specification both sides are meant to meet.
 */
class UnifyWidgetDataTest {

    private val zone: ZoneId = ZoneId.of("Asia/Dushanbe")

    private val words = UnifyWords(
        now = "Now",
        next = "Next",
        then = "Then",
        today = "Today",
        tomorrow = "Tomorrow",
        minutesLeftOne = "1 min left",
        minutesLeftMany = "%d min left",
        minutesShort = "min",
        endingNow = "Ending now",
        untilTime = "until %s",
        firstLessonOne = "First lesson in 1 min",
        firstLessonMany = "First lesson in %d min",
        firstLessonAt = "First lesson at %s",
        breakOne = "Break · 1 min",
        breakMany = "Break · %d min",
        nextUp = "Next: %s",
        doneForToday = "Done for today",
        noLessonsToday = "No lessons today",
        nothingComing = "Nothing coming up",
    )

    /** Monday 5 October 2026, the day most cases here are set on. */
    private fun at(hour: Int, minute: Int = 0, day: Int = 5): Long =
        LocalDateTime.of(2026, 10, day, hour, minute)
            .atZone(zone)
            .toInstant()
            .toEpochMilli()

    private fun lesson(
        subject: String,
        fromHour: Int,
        toHour: Int,
        toMinute: Int = 20,
        day: Int = 5,
        room: String? = "Room 204",
        kind: String? = null,
        dayLabel: String = "Mon",
    ) = UnifyLesson(
        startsAt = at(fromHour, 0, day),
        endsAt = at(toHour, toMinute, day),
        startText = "%02d:00".format(fromHour),
        endText = "%02d:%02d".format(toHour, toMinute),
        subject = subject,
        code = null,
        room = room,
        teacher = null,
        kind = kind,
        dayLabel = dayLabel,
        accent = 0xFFFFB547.toInt(),
    )

    private fun data(vararg lessons: UnifyLesson) =
        UnifyWidgetData(lessons.toList(), words)

    // --- 2. during a lesson -------------------------------------------------

    @Test
    fun `a running lesson counts the minutes down, and hands the ring its arc`() {
        val state = data(lesson("Linear Algebra", 8, 9)).nowStateAt(at(8, 57), zone)

        assertEquals(UnifyPhase.During, state.phase)
        assertEquals("Now", state.eyebrow)
        assertEquals("23 min left", state.message)
        assertEquals("Linear Algebra", state.subject)
        assertEquals("until 09:20 · Room 204", state.support)
        assertEquals(0.7125f, state.progress!!, 0.001f)
        // The Chronometer counts to the end of the lesson, so the number in
        // the middle of the ring is right between redraws as well as at them.
        assertEquals(at(9, 20), state.countdownTo)
        // The ring's own figure, rounded up the way the app's ring rounds it,
        // with the app's own unit under it.
        assertEquals("23", state.dialValue)
        assertEquals("min", state.dialUnit)
        assertFalse(state.isDone)
    }

    @Test
    fun `the last minute says so rather than counting zero`() {
        val state = data(lesson("Linear Algebra", 8, 9))
            .nowStateAt(at(9, 19) + 30_000L, zone)

        assertEquals("Ending now", state.message)
        // Said in words as "Ending now", but the ring still reads 1: thirty
        // seconds of a lesson is a minute of it, not none.
        assertEquals("1", state.dialValue)
    }

    @Test
    fun `one minute left is the singular`() {
        val state = data(lesson("Linear Algebra", 8, 9)).nowStateAt(at(9, 19), zone)

        assertEquals("1 min left", state.message)
    }

    @Test
    fun `the lesson after the running one is the footnote`() {
        val state = data(
            lesson("Linear Algebra", 8, 9),
            lesson("Data Structures", 11, 12, toMinute = 20),
        ).nowStateAt(at(8, 30), zone)

        assertEquals("Next: Data Structures · 11:00", state.footnote)
    }

    @Test
    fun `a footnote that crosses midnight says which day it means`() {
        val state = data(
            lesson("Linear Algebra", 8, 9),
            lesson("Physics", 9, 10, day = 6, dayLabel = "Tue"),
        ).nowStateAt(at(8, 30), zone)

        assertEquals("Next: Physics · Tomorrow 09:00", state.footnote)
    }

    @Test
    fun `nothing after it leaves the footnote empty rather than guessing`() {
        val state = data(lesson("Linear Algebra", 8, 9)).nowStateAt(at(8, 30), zone)

        assertEquals("", state.footnote)
    }

    // --- 1. before the first lesson -----------------------------------------

    @Test
    fun `before the first lesson it counts up to the start`() {
        val state = data(lesson("Linear Algebra", 8, 9)).nowStateAt(at(7, 35), zone)

        assertEquals(UnifyPhase.Before, state.phase)
        assertEquals("Next", state.eyebrow)
        assertEquals("First lesson in 25 min", state.message)
        assertEquals("Linear Algebra", state.subject)
        assertEquals("08:00 · Room 204", state.support)
        assertEquals(at(8, 0), state.countdownTo)
        // No arc: nothing has started, and a ring at zero is an honest circle.
        assertNull(state.progress)
    }

    @Test
    fun `half a minute before the start is one minute, not none`() {
        val state = data(lesson("Linear Algebra", 8, 9))
            .nowStateAt(at(7, 59) + 30_000L, zone)

        assertEquals("First lesson in 1 min", state.message)
    }

    @Test
    fun `more than an hour out, the clock time replaces the countdown`() {
        val state = data(lesson("Linear Algebra", 8, 9)).nowStateAt(at(6, 0), zone)

        assertEquals(UnifyPhase.Before, state.phase)
        assertEquals("First lesson at 08:00", state.message)
        // Nothing ticks, so the middle of the ring holds the time instead, and
        // the supporting line stops repeating it.
        assertNull(state.countdownTo)
        // A clock time, so no unit: 08:00 min is not a thing.
        assertEquals("08:00", state.dialValue)
        assertEquals("", state.dialUnit)
        assertEquals("Room 204", state.support)
    }

    // --- 3. a break ---------------------------------------------------------

    @Test
    fun `between two lessons it is a break, not a morning`() {
        val state = data(
            lesson("Linear Algebra", 8, 9),
            lesson("Data Structures", 10, 11),
        ).nowStateAt(at(9, 45), zone)

        assertEquals(UnifyPhase.Break, state.phase)
        assertEquals("Break · 15 min", state.message)
        assertEquals("Data Structures", state.subject)
        assertEquals(at(10, 0), state.countdownTo)
        assertNull(state.progress)
    }

    @Test
    fun `a gap of hours is not called a break`() {
        val state = data(
            lesson("Linear Algebra", 8, 9),
            lesson("Data Structures", 15, 16),
        ).nowStateAt(at(9, 45), zone)

        assertEquals(UnifyPhase.Break, state.phase)
        // "Break · 315 min" is not a sentence. The eyebrow has said NEXT and
        // the ring holds the time.
        assertEquals("", state.message)
        assertEquals("Next", state.eyebrow)
        assertEquals("15:00", state.dialValue)
        assertEquals("", state.dialUnit)
        assertNull(state.countdownTo)
    }

    // --- 4. the day is over -------------------------------------------------

    @Test
    fun `when the day is done it says so and says nothing else`() {
        val state = data(
            lesson("Linear Algebra", 8, 9),
            lesson("Physics", 8, 9, day = 6, dayLabel = "Tue", room = "Room 301"),
        ).nowStateAt(at(18, 0), zone)

        assertEquals(UnifyPhase.Done, state.phase)
        assertEquals("Done for today", state.message)
        // Tomorrow's Physics is in the payload and is deliberately not drawn:
        // the end of the day is the one moment that is finished, and naming
        // the next lesson turned it back into a countdown. The *Today's
        // Lessons* widget is what rolls over to tomorrow.
        assertEquals("", state.eyebrow)
        assertEquals("", state.subject)
        assertEquals("", state.support)
        // A full ring with a tick in it, and nothing in the middle.
        assertTrue(state.isDone)
        assertEquals("", state.dialValue)
        assertNull(state.progress)
    }

    @Test
    fun `a finished day with nothing after it still says the day is done`() {
        val state = data(lesson("Linear Algebra", 8, 9)).nowStateAt(at(18, 0), zone)

        assertEquals(UnifyPhase.Done, state.phase)
        assertEquals("Done for today", state.message)
        assertEquals("", state.subject)
        assertTrue(state.isDone)
    }

    // --- 5. a day with nothing on it ----------------------------------------

    @Test
    fun `a free day names the next school day rather than tomorrow`() {
        // Saturday, with nothing until Monday.
        val state = data(
            lesson("Linear Algebra", 8, 9, day = 12, dayLabel = "Mon"),
        ).nowStateAt(at(11, 0, day = 10), zone)

        assertEquals(UnifyPhase.Free, state.phase)
        assertEquals("No lessons today", state.message)
        assertEquals("Mon", state.eyebrow)
        assertEquals("Linear Algebra", state.subject)
        assertEquals("08:00", state.dialValue)
        assertFalse(state.isDone)
    }

    @Test
    fun `an empty payload is the one state with no lesson in it`() {
        val state = data().nowStateAt(at(11, 0), zone)

        assertEquals(UnifyPhase.Free, state.phase)
        assertEquals("Nothing coming up", state.message)
        assertEquals("", state.subject)
        assertNull(state.countdownTo)
    }

    // --- the day as a list --------------------------------------------------

    @Test
    fun `today's list dims what is over and picks out what is on`() {
        val state = data(
            lesson("Linear Algebra", 8, 9),
            lesson("Data Structures", 10, 11),
            lesson("Physics", 13, 14),
        ).todayStateAt(at(10, 30), zone)

        assertEquals("Today", state.header)
        assertEquals(listOf(true, false, false), state.rows.map { it.isPast })
        assertEquals(listOf(false, true, false), state.rows.map { it.isNow })
    }

    @Test
    fun `the whole day is published, including the lessons already behind you`() {
        val state = data(
            lesson("Linear Algebra", 8, 9),
            lesson("Data Structures", 10, 11),
        ).todayStateAt(at(10, 30), zone)

        assertEquals(
            listOf("Linear Algebra", "Data Structures"),
            state.rows.map { it.lesson.subject },
        )
    }

    @Test
    fun `a small widget keeps the lesson that is on and the one after it`() {
        val state = data(
            lesson("Linear Algebra", 8, 9),
            lesson("Culturology", 9, 10, toMinute = 50),
            lesson("Data Structures", 11, 12),
            lesson("Physics", 13, 14),
        ).todayStateAt(at(9, 30), zone)

        assertEquals(
            listOf("Culturology", "Data Structures"),
            state.visibleRows(2).map { it.lesson.subject },
        )
    }

    @Test
    fun `a day entirely behind you still fills a small widget`() {
        val state = data(
            lesson("Linear Algebra", 8, 9),
            lesson("Data Structures", 10, 11),
            lesson("Physics", 13, 14),
        ).todayStateAt(at(14, 30), zone)

        // 14:30 is past the last lesson, so this is tomorrow's list — which is
        // empty here, because there is no tomorrow in the payload.
        assertEquals("Done for today", state.message)
        assertTrue(state.rows.isEmpty())
    }

    @Test
    fun `when the last lesson ends the list becomes tomorrow's`() {
        val state = data(
            lesson("Linear Algebra", 8, 9),
            lesson("Physics", 9, 10, day = 6, dayLabel = "Tue"),
            lesson("Culturology", 11, 12, day = 6, dayLabel = "Tue"),
        ).todayStateAt(at(12, 0), zone)

        assertEquals("Tomorrow", state.header)
        assertEquals(listOf("Physics", "Culturology"), state.rows.map { it.lesson.subject })
        // Nothing in tomorrow is past or now, whatever the clock says today.
        assertTrue(state.rows.none { it.isPast || it.isNow })
    }

    @Test
    fun `a Friday evening shows Monday under Monday's own name`() {
        val state = data(
            lesson("Linear Algebra", 8, 9, day = 9, dayLabel = "Fri"),
            lesson("Physics", 8, 9, day = 12, dayLabel = "Mon"),
        ).todayStateAt(at(20, 0, day = 9), zone)

        assertEquals("Mon", state.header)
        assertEquals(listOf("Physics"), state.rows.map { it.lesson.subject })
    }

    @Test
    fun `a day that has not started yet is still today's`() {
        val state = data(lesson("Linear Algebra", 8, 9)).todayStateAt(at(6, 0), zone)

        assertEquals("Today", state.header)
        assertEquals(listOf(false), state.rows.map { it.isPast })
    }

    @Test
    fun `nothing anywhere says so instead of showing an empty list`() {
        val state = data().todayStateAt(at(11, 0), zone)

        // The same words the ring uses for the same emptiness. A payload with
        // no lessons in it is a sign-out or a first run, not a free Saturday.
        assertEquals("Nothing coming up", state.message)
        assertTrue(state.rows.isEmpty())
    }

    @Test
    fun `a free day does not repeat the time the ring is holding`() {
        val state = data(
            lesson("Linear Algebra", 8, 9, day = 12, dayLabel = "Mon"),
        ).nowStateAt(at(11, 0, day = 10), zone)

        assertEquals("08:00", state.dialValue)
        assertEquals("Room 204", state.support)
    }

    // --- when to come back --------------------------------------------------

    @Test
    fun `while a lesson runs the ring is redrawn on the minute`() {
        val data = data(lesson("Linear Algebra", 8, 9))

        assertEquals(at(8, 31), data.nextNowRedraw(at(8, 30) + 12_000L, zone))
    }

    @Test
    fun `the end of a lesson comes before the next minute if it is sooner`() {
        val data = data(lesson("Linear Algebra", 8, 9, toMinute = 20))

        assertEquals(at(9, 20), data.nextNowRedraw(at(9, 19) + 30_000L, zone))
    }

    @Test
    fun `an hour before a lesson is when the countdown starts`() {
        val data = data(lesson("Linear Algebra", 10, 11))

        assertEquals(at(9, 0), data.nextNowRedraw(at(7, 0), zone))
    }

    @Test
    fun `a lesson tomorrow is waited for until midnight and no longer`() {
        val data = data(lesson("Physics", 8, 9, day = 6, dayLabel = "Tue"))

        // Midnight is when it becomes today's lesson, the phase changes from
        // Free to Before, and the eyebrow stops saying TOMORROW.
        assertEquals(at(0, 0, day = 6), data.nextNowRedraw(at(20, 0), zone))
    }

    @Test
    fun `with nothing left there is nothing to come back for`() {
        assertNull(data(lesson("Linear Algebra", 8, 9)).nextNowRedraw(at(18, 0), zone))
        assertNull(data().nextNowRedraw(at(18, 0), zone))
    }

    @Test
    fun `the day's list waits for a boundary, not for a minute`() {
        val data = data(
            lesson("Linear Algebra", 8, 9),
            lesson("Data Structures", 10, 11),
        )

        // The running lesson's end, which is when its row dims.
        assertEquals(at(9, 20), data.nextTodayRedraw(at(8, 30), zone))
        // Then the next one's start, which is when its row lights up.
        assertEquals(at(10, 0), data.nextTodayRedraw(at(9, 30), zone))
    }

    @Test
    fun `the day's list changes word at midnight`() {
        val data = data(lesson("Physics", 8, 9, day = 6, dayLabel = "Tue"))

        assertEquals(at(0, 0, day = 6), data.nextTodayRedraw(at(20, 0), zone))
    }

    @Test
    fun `the day's list stops asking once the week has run out`() {
        assertNull(
            data(lesson("Linear Algebra", 8, 9)).nextTodayRedraw(at(18, 0), zone),
        )
    }
}
