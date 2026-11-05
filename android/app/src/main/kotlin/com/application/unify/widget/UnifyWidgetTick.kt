package com.application.unify.widget

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build

/**
 * What keeps the ring true.
 *
 * A widget is a picture the launcher holds on to. Nothing redraws it on its
 * own, and the shortest period Android will poll one on
 * (`updatePeriodMillis`) is half an hour, which is most of a lesson.
 *
 * The *countdown* does not need this: it is a `Chronometer`, and it ticks
 * inside the launcher with nothing woken up. What needs it is everything the
 * countdown is drawn on top of — the arc around it, which is a bitmap and is
 * only true for the minute it was drawn in, and the state the whole widget is
 * in, which has to change on the exact minute a lesson starts or ends.
 *
 * So the widgets schedule their own next redraw, and only ever one: the next
 * minute while anything is counting, a lesson boundary when one comes sooner,
 * midnight when nothing else is pending, and nothing at all once the week in
 * the payload has run out. Each redraw arms the one after it, which means the
 * chain costs nothing on a phone with no classes left and stops entirely when
 * the last widget is removed.
 *
 * It is asked for by whichever widgets are actually on the home screen: a
 * phone with only *Today's Lessons* wakes at lesson boundaries and at midnight
 * rather than once a minute, because a list of time ranges counts nothing down.
 *
 * Deliberately `setExact` rather than `setExactAndAllowWhileIdle`: Doze then
 * defers these while the phone is idle, which is exactly right. Nobody is
 * reading a home screen in a pocket, and the first redraw after a wake sets the
 * widget straight.
 */
object UnifyWidgetTick {

    /** Shared by every instance: the widgets show the same minute on all of them. */
    private const val REQUEST_CODE = 0x1F17E

    /**
     * Never sleep longer than this, however far off the next lesson is.
     *
     * The chain is self-healing rather than self-sustaining: a single alarm
     * eight hours out is one dropped alarm away from a widget that is stuck
     * until something else wakes it. Re-arming twice an hour in the quiet
     * stretches costs nothing measurable and means the longest a stale ring can
     * survive is the same half hour Android's own polling guarantees.
     */
    private const val MAX_SLEEP_MS = 30 * 60 * 1000L

    /** And never sooner than this, so a redraw cannot chase its own tail. */
    private const val MIN_SLEEP_MS = 5_000L

    /** Schedules the next redraw, or cancels everything if none is wanted. */
    fun arm(context: Context) {
        val now = System.currentTimeMillis()
        val data by lazy { UnifyWidgetData.read(context) }

        // What the widgets actually on the home screen between them need. No
        // widget, no alarms — the common case, and the one that must cost
        // nothing.
        val wanted: Long? = listOfNotNull(
            if (hasAny(context, UnifyWidgetReceiver::class.java)) {
                data.nextNowRedraw(now)
            } else {
                null
            },
            if (hasAny(context, UnifyTodayReceiver::class.java)) {
                data.nextTodayRedraw(now)
            } else {
                null
            },
        ).minOrNull()

        if (wanted == null) {
            cancel(context)
            return
        }

        val alarms = context.getSystemService(AlarmManager::class.java) ?: return
        val at = wanted.coerceIn(now + MIN_SLEEP_MS, now + MAX_SLEEP_MS)
        val intent = pendingIntent(context) ?: return

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !alarms.canScheduleExactAlarms()) {
                // A ring a minute late is worth far more than no ring, and this
                // is a redraw, not an alarm clock.
                alarms.set(AlarmManager.RTC, at, intent)
            } else {
                alarms.setExact(AlarmManager.RTC, at, intent)
            }
        } catch (error: SecurityException) {
            // Some devices refuse exact alarms whatever `canScheduleExactAlarms`
            // answered. Inexact still redraws.
            try {
                alarms.set(AlarmManager.RTC, at, intent)
            } catch (ignored: SecurityException) {
                // Then the widgets update on Android's own half-hourly poll.
            }
        }
    }

    /** Drops the pending redraw. Called when the last widget is removed. */
    fun cancel(context: Context) {
        val alarms = context.getSystemService(AlarmManager::class.java) ?: return
        val intent = pendingIntent(context, mustExist = true) ?: return
        alarms.cancel(intent)
        intent.cancel()
    }

    private fun hasAny(context: Context, provider: Class<*>): Boolean =
        widgetIds(context, provider).isNotEmpty()

    private fun widgetIds(context: Context, provider: Class<*>): IntArray =
        AppWidgetManager.getInstance(context)?.getAppWidgetIds(
            ComponentName(context, provider),
        ) ?: IntArray(0)

    /**
     * The one broadcast every tick goes through.
     *
     * It is addressed to [UnifyTickReceiver] rather than to a provider,
     * because a `PendingIntent` is identified by its intent and there has to be
     * exactly one to arm and one to cancel however many widgets are on the home
     * screen. That receiver then fans the tick out as the ordinary
     * `ACTION_APPWIDGET_UPDATE` each provider already answers — and `onUpdate`
     * is where the next tick is armed, which is what makes the chain continue.
     */
    private fun pendingIntent(context: Context, mustExist: Boolean = false): PendingIntent? {
        val intent = Intent(context, UnifyTickReceiver::class.java).apply {
            action = UnifyTickReceiver.ACTION
        }
        var flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        if (mustExist) {
            // Asks for the existing one rather than creating a second to
            // cancel. Returns null when there is nothing scheduled.
            flags = flags or PendingIntent.FLAG_NO_CREATE
        }
        return PendingIntent.getBroadcast(context, REQUEST_CODE, intent, flags)
    }
}
