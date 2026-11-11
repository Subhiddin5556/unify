package com.application.unify.widget

import android.content.Context
import es.antonborri.home_widget.HomeWidgetPlugin
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import kotlin.math.ceil
import org.json.JSONArray
import org.json.JSONObject

/** One lesson, exactly as Dart published it. */
data class UnifyLesson(
    /** Epoch milliseconds. For arithmetic only. */
    val startsAt: Long,
    val endsAt: Long,
    /** `08:00`, formatted by the app. Drawn as-is. */
    val startText: String,
    val endText: String,
    val subject: String,
    val code: String?,
    /** Already worded: `Room 204`. */
    val room: String?,
    val teacher: String?,
    /** `Lab`, `Exam`. Null for an ordinary lecture. */
    val kind: String?,
    /** `Mon`, for the days past tomorrow. */
    val dayLabel: String,
    /** Packed ARGB, the same colour the app gives this subject. */
    val accent: Int,
) {
    fun isRunningAt(now: Long): Boolean = now >= startsAt && now < endsAt

    fun hasEndedBy(now: Long): Boolean = endsAt <= now

    /** At least 1, so a zero-length lesson cannot divide by zero. */
    private val lengthMs: Long
        get() = (endsAt - startsAt).coerceAtLeast(1L)

    fun progressAt(now: Long): Float =
        ((now - startsAt).toFloat() / lengthMs.toFloat()).coerceIn(0f, 1f)

    /** `Room 204 · Lab`, dropping whatever the portal did not send. */
    fun detail(): String = UnifyWidgetData.join(room.orEmpty(), kind.orEmpty())

    /** `08:00–09:20`, for a row in the day's list. */
    fun timeRange(): String = "$startText–$endText"
}

/**
 * Every word either widget can draw, from `app_en.arb` by way of Dart.
 *
 * There is no English in this file. `%d` is a count of minutes and `%s` a time
 * or a subject the app has already given us; substituting them is the whole of
 * what this does.
 */
data class UnifyWords(
    val now: String,
    val next: String,
    val then: String,
    val today: String,
    val tomorrow: String,
    val minutesLeftOne: String,
    val minutesLeftMany: String,
    val minutesShort: String,
    val endingNow: String,
    val untilTime: String,
    val firstLessonOne: String,
    val firstLessonMany: String,
    val firstLessonAt: String,
    val breakOne: String,
    val breakMany: String,
    val nextUp: String,
    val doneForToday: String,
    val noLessonsToday: String,
    val nothingComing: String,
) {
    fun minutesLeft(minutes: Int): String = plural(minutes, minutesLeftOne, minutesLeftMany)

    fun firstLessonIn(minutes: Int): String = plural(minutes, firstLessonOne, firstLessonMany)

    fun breakOf(minutes: Int): String = plural(minutes, breakOne, breakMany)

    fun firstLessonAt(time: String): String = firstLessonAt.replace("%s", time)

    fun until(time: String): String = untilTime.replace("%s", time)

    fun nextUpLine(subject: String): String = nextUp.replace("%s", subject)

    private fun plural(count: Int, one: String, many: String): String =
        if (count == 1) one else many.replace("%d", count.toString())

    companion object {
        /** What an empty or unreadable payload gets. Blank, never English. */
        val blank = UnifyWords(
            now = "", next = "", then = "", today = "", tomorrow = "",
            minutesLeftOne = "", minutesLeftMany = "", minutesShort = "",
            endingNow = "", untilTime = "",
            firstLessonOne = "", firstLessonMany = "", firstLessonAt = "",
            breakOne = "", breakMany = "",
            nextUp = "",
            doneForToday = "", noLessonsToday = "", nothingComing = "",
        )
    }
}

/**
 * Which of the five states the *Current Lesson* widget is in.
 *
 * The house style lists them in the order a Tuesday meets them. The
 * widget decides this for itself, from the day's lessons and the device's own
 * clock, with the app long since killed — so the names matter more than usual:
 * they are the specification `UnifySchedule.swift` is written against too.
 */
enum class UnifyPhase {
    /** Nothing has started yet today, and something will. */
    Before,

    /** A lesson is on. The only state with an arc. */
    During,

    /** Between two of today's lessons. */
    Break,

    /** Today had lessons and they are all over. */
    Done,

    /** Today had none at all: a weekend, or a holiday — and so is an empty
     *  payload, which only differs in what it says. */
    Free,
}

/**
 * What the *Current Lesson* widget draws, at one instant.
 *
 * Every state fills the same slots, so the layouts do not branch: an eyebrow,
 * a message, a subject, one supporting line and — on the tall layout — a
 * footnote. What changes between states is which of them are empty, and what
 * is in the middle of the ring.
 */
data class UnifyNowState(
    val phase: UnifyPhase,
    /** NOW, NEXT, TOMORROW or a weekday. Drawn uppercase. */
    val eyebrow: String,
    /** `First lesson in 25 min`, `Break · 8 min`, `Done for today`. Empty while a lesson runs: the ring is saying it. */
    val message: String,
    /** The lesson being named. Empty when there is none to name. */
    val subject: String,
    /** `until 11:20 · Room 204 · Lab`, or `08:00 · Room 301`. */
    val support: String,
    /** `Next: Data Structures · 11:50`. Tall layout only. */
    val footnote: String,
    /** The named subject's own colour, for the 3px bar. */
    val accent: Int,
    /** 0–1 through the running lesson. Null means the track and no arc. */
    val progress: Float?,
    /**
     * The instant the countdown is counting to, or null.
     *
     * Android draws the figure itself, once a minute — a widget cannot be set
     * in the app's own typeface and tick by the second at the same time, and
     * The house style says which way that went and why. The instant is
     * published all the same, because iOS *can* have both: WidgetKit's
     * `Text(timerInterval:)` is drawn by the system, in Inter, every second.
     */
    val countdownTo: Long?,
    /**
     * The figure in the middle of the ring: `23`, or `08:00`, or empty.
     *
     * Minutes are rounded **up**, which is what the app's own Today ring does:
     * thirty seconds left is "1 min", because it is, and because a ring that
     * reads zero while a lesson is still running is a ring nobody trusts.
     */
    val dialValue: String,
    /** `min` under it, when [dialValue] is a count rather than a clock time. */
    val dialUnit: String,
    /** A full ring and a tick, rather than a number. */
    val isDone: Boolean,
)

/** One lesson in the day's list. */
data class UnifyRow(
    val lesson: UnifyLesson,
    /** Over. Drawn dimmed. */
    val isPast: Boolean,
    /** On now. Drawn in amber. */
    val isNow: Boolean,
)

/** What the *Today's Lessons* widget draws, at one instant. */
data class UnifyTodayState(
    /** TODAY, TOMORROW or a weekday — whose day this is. */
    val header: String,
    /** In the order they happen, including the ones already over. */
    val rows: List<UnifyRow>,
    /** Drawn instead of the rows, when there are none anywhere. */
    val message: String,
) {
    /**
     * At most [capacity] rows, dropping the oldest finished ones first.
     *
     * A small widget asks for two and gets the lesson that is on and the one
     * after it, which is the whole of what somebody glancing at a 4×1 wants.
     * The morning is only worth the space on a widget that has space.
     */
    fun visibleRows(capacity: Int): List<UnifyRow> {
        if (capacity <= 0 || rows.isEmpty()) {
            return emptyList()
        }
        if (rows.size <= capacity) {
            return rows
        }
        val firstLive = rows.indexOfFirst { !it.isPast }
        val from = when {
            firstLive < 0 -> rows.size - capacity
            else -> minOf(firstLive, rows.size - capacity)
        }
        return rows.subList(from, from + capacity)
    }
}

/** Everything Dart published. */
data class UnifyWidgetData(
    val lessons: List<UnifyLesson>,
    val words: UnifyWords,
) {

    // --- the Current Lesson widget ------------------------------------------

    /**
     * Works out what the ring says at [now].
     *
     * The timetable decisions were all made in Dart — these lessons are
     * already the uncancelled ones, in order, with the words attached, from
     * midnight this morning to a week out. What is left is the clock: which of
     * them is running, how much of it is left, and what follows.
     */
    fun nowStateAt(now: Long, zone: ZoneId = ZoneId.systemDefault()): UnifyNowState {
        val today = dayOf(now, zone)
        val todays = lessons.filter { dayOf(it.startsAt, zone) == today }
        val running = lessons.firstOrNull { it.isRunningAt(now) }
        val upcoming = lessons.filter { it.startsAt > now }

        if (running != null) {
            return during(running, upcoming, now, zone)
        }

        val nextToday = todays.firstOrNull { it.startsAt > now }
        val somethingRanToday = todays.any { it.hasEndedBy(now) }

        if (nextToday != null) {
            return waiting(
                lesson = nextToday,
                now = now,
                // Between two lessons is a break; before the first one is the
                // morning. They look the same and read differently, which is
                // the whole reason the widget knows the difference.
                phase = if (somethingRanToday) UnifyPhase.Break else UnifyPhase.Before,
            )
        }

        // Nothing more today. What the widget says now depends on whether
        // there was ever anything: a finished Tuesday and an empty Sunday are
        // not the same news.

        // **A finished day says one thing and stops.** The tick in a full ring
        // and "You're done for today", with nothing beside it — no TOMORROW
        // eyebrow, no next subject, no start time.
        //
        // It used to name tomorrow's first lesson here, which made the one
        // moment in the day that is genuinely finished read as another
        // countdown: the day is over and the widget was already pulling the
        // student into the next one. Tomorrow is a tap away in the app, on a
        // screen built for it, and the *Today's Lessons* widget rolls over to
        // the next day by itself with its own header saying which day that is.
        // `UnifySchedule.nowState` on iOS ends the day identically.
        if (todays.isNotEmpty()) {
            return empty(UnifyPhase.Done, words.doneForToday)
        }

        // A free day is not a finished one, so it still points at the next
        // thing: nothing has happened today and nothing will, which on its own
        // tells a student nothing they can use.
        val ahead = upcoming.firstOrNull()
            ?: return empty(UnifyPhase.Free, words.noLessonsToday)

        return UnifyNowState(
            phase = UnifyPhase.Free,
            eyebrow = dayEyebrow(ahead, now, zone),
            message = words.noLessonsToday,
            subject = ahead.subject,
            // The clock time is in the middle of the ring, and a line that
            // repeated it would be the widget saying 08:00 twice.
            support = ahead.detail(),
            footnote = "",
            accent = ahead.accent,
            progress = null,
            countdownTo = null,
            dialValue = ahead.startText,
            dialUnit = "",
            isDone = false,
        )
    }

    /** A lesson is on: the arc, and a countdown to the end of it. */
    private fun during(
        running: UnifyLesson,
        upcoming: List<UnifyLesson>,
        now: Long,
        zone: ZoneId,
    ): UnifyNowState {
        // Whole minutes remaining, rounded *down*: at 40 seconds to go this is
        // 0, and "0 min left" is not a thing to say to somebody packing their
        // bag. The Chronometer in the middle of the ring counts the seconds;
        // this is for the layouts that have no room for a ring.
        val minutes = ((running.endsAt - now) / MINUTE).toInt()
        val after = upcoming.firstOrNull()
        return UnifyNowState(
            phase = UnifyPhase.During,
            eyebrow = words.now,
            message = if (minutes <= 0) words.endingNow else words.minutesLeft(minutes),
            dialValue = minutesUp(running.endsAt - now).toString(),
            dialUnit = words.minutesShort,
            subject = running.subject,
            support = join(words.until(running.endText), running.detail()),
            footnote = if (after == null) {
                ""
            } else {
                join(words.nextUpLine(after.subject), nextTime(after, now, zone))
            },
            accent = running.accent,
            progress = running.progressAt(now),
            countdownTo = running.endsAt,
            isDone = false,
        )
    }

    /** Waiting for a lesson today: the empty ring, counting down to the start. */
    private fun waiting(lesson: UnifyLesson, now: Long, phase: UnifyPhase): UnifyNowState {
        val wait = lesson.startsAt - now
        // Minutes up, not down: 30 seconds before a lesson is "in 1 min", not
        // "in 0 min". The hour is where a countdown stops being the useful
        // answer and the clock time starts being it.
        val minutes = minutesUp(wait).coerceAtLeast(1)
        val counting = wait <= HOUR

        val message = when {
            !counting && phase == UnifyPhase.Before -> words.firstLessonAt(lesson.startText)
            // A three-hour gap is not a break, and "Break · 184 min" is not a
            // sentence. The clock time in the middle of the ring says it
            // better, and the eyebrow has already said NEXT.
            !counting -> ""
            phase == UnifyPhase.Before -> words.firstLessonIn(minutes)
            else -> words.breakOf(minutes)
        }

        return UnifyNowState(
            phase = phase,
            eyebrow = words.next,
            message = message,
            // Counting: the figure and its unit. Otherwise the clock time,
            // which is a time and takes no unit.
            dialValue = if (counting) minutes.toString() else lesson.startText,
            dialUnit = if (counting) words.minutesShort else "",
            subject = lesson.subject,
            // The start time moves out of the supporting line when the ring or
            // the message above has already said it.
            support = if (counting) {
                join(lesson.startText, lesson.detail())
            } else {
                lesson.detail()
            },
            footnote = "",
            accent = lesson.accent,
            progress = null,
            countdownTo = if (counting) lesson.startsAt else null,
            isDone = false,
        )
    }

    /** Nothing to name at all. */
    private fun empty(phase: UnifyPhase, message: String) = UnifyNowState(
        phase = phase,
        eyebrow = "",
        message = if (lessons.isEmpty()) words.nothingComing else message,
        subject = "",
        support = "",
        footnote = "",
        accent = 0,
        progress = null,
        countdownTo = null,
        dialValue = "",
        dialUnit = "",
        isDone = phase == UnifyPhase.Done,
    )

    // --- the Today's Lessons widget -----------------------------------------

    /**
     * The day to put on the home screen at [now]: today while any of it is
     * still to come, and tomorrow from the moment the last lesson ends.
     *
     * Not "tomorrow" literally — the next day that has anything on it. On a
     * Friday evening that is Monday, and a widget that said "Tomorrow" over
     * Monday's lessons would be wrong in the one way a timetable must never
     * be.
     */
    fun todayStateAt(now: Long, zone: ZoneId = ZoneId.systemDefault()): UnifyTodayState {
        val today = dayOf(now, zone)
        val todays = lessons.filter { dayOf(it.startsAt, zone) == today }

        if (todays.any { !it.hasEndedBy(now) }) {
            return UnifyTodayState(
                header = words.today,
                rows = todays.map {
                    UnifyRow(
                        lesson = it,
                        isPast = it.hasEndedBy(now),
                        isNow = it.isRunningAt(now),
                    )
                },
                message = "",
            )
        }

        val ahead = lessons.firstOrNull { it.startsAt > now }
            ?: return UnifyTodayState(
                header = "",
                rows = emptyList(),
                message = when {
                    // Nothing was ever published — a sign-out, or a first run.
                    lessons.isEmpty() -> words.nothingComing
                    todays.isEmpty() -> words.noLessonsToday
                    else -> words.doneForToday
                },
            )

        val day = dayOf(ahead.startsAt, zone)
        return UnifyTodayState(
            header = dayEyebrow(ahead, now, zone),
            rows = lessons
                .filter { dayOf(it.startsAt, zone) == day }
                .map { UnifyRow(lesson = it, isPast = false, isNow = false) },
            message = "",
        )
    }

    // --- when to come back --------------------------------------------------

    /**
     * When the *Current Lesson* widget should next be redrawn, or null when it
     * never needs to be again.
     *
     * The countdown itself is a `Chronometer` and keeps itself honest, but the
     * ring around it does not: the arc is a bitmap, and it is only true for
     * the minute it was drawn in. So while anything is counting this is the
     * next minute boundary. The rest of the time it is the next moment the
     * widget would say something different — the hour before a lesson, when
     * the countdown starts; the lesson's own start or end; and midnight, when
     * "Tomorrow" quietly becomes "Today". `UnifyWidgetTick` acts on it.
     */
    fun nextNowRedraw(now: Long, zone: ZoneId = ZoneId.systemDefault()): Long? {
        val nextMinute = now - (now % MINUTE) + MINUTE
        val running = lessons.firstOrNull { it.isRunningAt(now) }
        if (running != null) {
            // The end, if it comes first: the hero has to stop saying NOW the
            // minute it stops being true.
            return minOf(nextMinute, running.endsAt)
        }

        val next = lessons.firstOrNull { it.startsAt > now } ?: return null
        if (next.startsAt - now <= HOUR) {
            return minOf(nextMinute, next.startsAt)
        }
        // Never earlier than the next minute. An hour before a lesson can
        // already be in the past — half past eleven at night, with something at
        // a quarter past midnight — and an instant in the past is one
        // `UnifyWidgetTick` clamps to five seconds from now, which would then
        // compute the same answer again, which is a redraw every five seconds
        // until the lesson starts. The next minute is both honest and bounded.
        return maxOf(minOf(next.startsAt - HOUR, midnightAfter(now, zone)), nextMinute)
    }

    /**
     * When the *Today's Lessons* widget should next be redrawn.
     *
     * Far less often: a list of time ranges counts nothing down. It changes
     * when a lesson starts or ends — the highlight moves, a row dims — when
     * the day's last lesson ends and tomorrow takes over, and at midnight,
     * when the header changes word.
     */
    fun nextTodayRedraw(now: Long, zone: ZoneId = ZoneId.systemDefault()): Long? {
        val midnight = midnightAfter(now, zone)
        val boundary = lessons
            .asSequence()
            .flatMap { sequenceOf(it.startsAt, it.endsAt) }
            .filter { it > now }
            .minOrNull()
        if (boundary == null) {
            // Nothing left to react to, but the header still has to change
            // word at midnight — unless there is nothing to put a header on.
            return if (lessons.any { it.startsAt > now }) midnight else null
        }
        return minOf(boundary, midnight)
    }

    // --- wording ------------------------------------------------------------

    /** TOMORROW for tomorrow, the weekday for anything further out. */
    private fun dayEyebrow(lesson: UnifyLesson, now: Long, zone: ZoneId): String {
        val today = dayOf(now, zone)
        val day = dayOf(lesson.startsAt, zone)
        return when {
            day == today -> words.next
            day == today.plusDays(1) -> words.tomorrow
            else -> lesson.dayLabel
        }
    }

    /** `11:50`, or `Tomorrow 08:00` when the next lesson is not today's. */
    private fun nextTime(lesson: UnifyLesson, now: Long, zone: ZoneId): String {
        val today = dayOf(now, zone)
        val day = dayOf(lesson.startsAt, zone)
        if (day == today) {
            return lesson.startText
        }
        val label = if (day == today.plusDays(1)) words.tomorrow else lesson.dayLabel
        return "$label ${lesson.startText}"
    }

    companion object {
        /** The key Dart writes under. */
        const val KEY = "unify_widget"

        const val MINUTE = 60_000L
        const val HOUR = 60 * MINUTE

        val empty = UnifyWidgetData(emptyList(), UnifyWords.blank)

        private fun dayOf(epochMillis: Long, zone: ZoneId): LocalDate =
            Instant.ofEpochMilli(epochMillis).atZone(zone).toLocalDate()

        /** The next local midnight after [now], through the calendar. */
        private fun midnightAfter(now: Long, zone: ZoneId): Long =
            Instant.ofEpochMilli(now)
                .atZone(zone)
                .toLocalDate()
                .plusDays(1)
                .atStartOfDay(zone)
                .toInstant()
                .toEpochMilli()

        /**
         * Whole minutes in [ms], rounded **up**, never below zero.
         *
         * Up rather than down, because this is what goes in the middle of the
         * ring and the app's own ring rounds up: thirty seconds before a
         * lesson is "1 min", not "0 min", and thirty seconds before the end of
         * one is still a minute of it.
         */
        fun minutesUp(ms: Long): Int =
            ceil(ms.coerceAtLeast(0L).toDouble() / MINUTE).toInt()

        /** `until 11:20 · Room 204`, skipping whatever is empty. */
        fun join(vararg parts: String): String =
            parts.filter { it.isNotEmpty() }.joinToString(" · ")

        /**
         * Reads what Dart last published.
         *
         * No timetable is interpreted here: the lessons arrive already
         * resolved for the week ahead, from midnight this morning, with the
         * cancelled ones removed and every word chosen, so the widget cannot
         * show a class the app does not. What this side owns is the clock.
         */
        fun read(context: Context): UnifyWidgetData {
            val raw = HomeWidgetPlugin.getData(context).getString(KEY, null) ?: return empty

            return try {
                val json = JSONObject(raw)
                val array: JSONArray = json.optJSONArray("lessons") ?: JSONArray()
                val lessons = (0 until array.length()).mapNotNull { index ->
                    array.optJSONObject(index)?.let(::lessonFrom)
                }
                UnifyWidgetData(
                    lessons = lessons.sortedBy { it.startsAt },
                    words = wordsFrom(json.optJSONObject("words")),
                )
            } catch (error: Exception) {
                // A half-written payload shows an empty widget. Throwing here
                // would take the launcher's process with it.
                empty
            }
        }

        private fun lessonFrom(item: JSONObject): UnifyLesson? {
            val start = item.optLong("start", 0L)
            val end = item.optLong("end", 0L)
            if (start <= 0L || end <= start) {
                return null
            }
            return UnifyLesson(
                startsAt = start,
                endsAt = end,
                startText = item.optString("startText"),
                endText = item.optString("endText"),
                subject = item.optString("subject"),
                code = item.optStringOrNull("code"),
                room = item.optStringOrNull("room"),
                teacher = item.optStringOrNull("teacher"),
                kind = item.optStringOrNull("kind"),
                dayLabel = item.optString("day"),
                // Amber, if a payload ever arrives without one.
                accent = item.optLong("accent", 0xFFFFB547L).toInt(),
            )
        }

        private fun wordsFrom(json: JSONObject?): UnifyWords {
            if (json == null) {
                return UnifyWords.blank
            }
            return UnifyWords(
                now = json.optString("now"),
                next = json.optString("next"),
                then = json.optString("then"),
                today = json.optString("today"),
                tomorrow = json.optString("tomorrow"),
                minutesLeftOne = json.optString("minutesLeftOne"),
                minutesLeftMany = json.optString("minutesLeftMany"),
                minutesShort = json.optString("minutesShort"),
                endingNow = json.optString("endingNow"),
                untilTime = json.optString("untilTime"),
                firstLessonOne = json.optString("firstLessonOne"),
                firstLessonMany = json.optString("firstLessonMany"),
                firstLessonAt = json.optString("firstLessonAt"),
                breakOne = json.optString("breakOne"),
                breakMany = json.optString("breakMany"),
                nextUp = json.optString("nextUp"),
                doneForToday = json.optString("doneForToday"),
                noLessonsToday = json.optString("noLessonsToday"),
                nothingComing = json.optString("nothingComing"),
            )
        }

        /** `optString` answers "" for a missing key, which is not the same as absent. */
        private fun JSONObject.optStringOrNull(key: String): String? =
            if (isNull(key)) null else optString(key).takeIf { it.isNotEmpty() }
    }
}
