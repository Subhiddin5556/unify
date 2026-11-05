package com.application.unify.widget

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.os.Bundle
import android.widget.RemoteViews
import com.application.unify.R

/**
 * **Today's Lessons** — the day as a list.
 *
 * `docs/architecture.md`. The width of the screen, so a row is a time, a
 * subject and a room on one line. The lesson that is on is picked out in amber
 * and set in the heavier face, the ones behind you are dimmed to 40% — the same
 * fade `UColor.pastOpacity` gives the app's own rows — and the ones ahead are
 * ordinary. When the last one ends the whole thing becomes tomorrow, with the
 * header to say so; and "tomorrow" means the next day that has anything on it,
 * so a Friday evening shows Monday under MON rather than under a lie.
 *
 * How many rows appear is measured rather than guessed: `UnifyCanvas` draws one
 * only while a whole one still fits above the bottom padding, and
 * `UnifyTodayState.visibleRows` decides which to drop when they do not all fit —
 * the oldest finished ones first, so the lesson that is on and the one after it
 * survive down to a single row.
 *
 * It counts nothing down, so it is redrawn far less often than the ring is:
 * when a lesson starts or ends, and once at midnight.
 */
class UnifyTodayReceiver : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        val state = UnifyWidgetData.read(context).todayStateAt(System.currentTimeMillis())

        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(id, views(context, appWidgetManager, id, state))
        }
        UnifyWidgetTick.arm(context)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        val state = UnifyWidgetData.read(context).todayStateAt(System.currentTimeMillis())
        appWidgetManager.updateAppWidget(
            appWidgetId,
            views(context, appWidgetManager, appWidgetId, state),
        )
    }

    override fun onDisabled(context: Context) {
        super.onDisabled(context)
        UnifyWidgetTick.arm(context)
    }

    private fun views(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        state: UnifyTodayState,
    ): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.unify_widget)
        views.setImageViewBitmap(
            R.id.unify_canvas,
            UnifyCanvas.today(context, state, UnifyWidgetSizes.measure(manager, id)),
        )
        views.setContentDescription(R.id.unify_canvas, describe(state))
        views.setOnClickPendingIntent(
            R.id.unify_canvas,
            UnifyLaunch.pendingIntent(context, UnifyLaunch.FROM_TODAY),
        )
        return views
    }

    /** The day, read out: the header, then each row as it is drawn. */
    private fun describe(state: UnifyTodayState): String {
        if (state.rows.isEmpty()) {
            return state.message
        }
        return UnifyWidgetData.join(
            state.header,
            *state.rows.map { "${it.lesson.timeRange()} ${it.lesson.subject}" }.toTypedArray(),
        )
    }
}
