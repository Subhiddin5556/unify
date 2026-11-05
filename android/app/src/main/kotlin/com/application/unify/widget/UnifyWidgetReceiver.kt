package com.application.unify.widget

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.os.Bundle
import android.widget.RemoteViews
import com.application.unify.R

/**
 * **Current Lesson** — the ring, and how long is left of what you are in.
 *
 * `docs/architecture.md`. The width of the screen: the ring on the left, at up
 * to 132dp, and on the right what is on, where it is, and what follows. Drag it
 * taller and the subject gets a second line and a footnote appears under a
 * rule; drag it shorter and the supporting lines go before the subject does.
 *
 * It is drawn rather than laid out — one bitmap from `UnifyCanvas`, shown in one
 * `ImageView` — because that is the only way a widget can be set in the app's
 * own typeface. The whole of why is in `UnifyCanvas`; the short version is that
 * the platform will not load a font resource inside the launcher's process, so
 * the text is drawn in ours and the launcher is handed a picture.
 *
 * The class name is the one it has always had, through two rewrites, so that a
 * widget already sitting on somebody's home screen survives the update.
 * `WidgetBridge.androidNowReceiver` in Dart is the other half of that promise.
 */
class UnifyWidgetReceiver : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        // One clock for every instance, so two widgets on the same home screen
        // cannot disagree about the minute.
        val now = System.currentTimeMillis()
        val state = UnifyWidgetData.read(context).nowStateAt(now)

        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(id, views(context, appWidgetManager, id, state))
        }
        UnifyWidgetTick.arm(context)
    }

    /**
     * Dragged to a new size.
     *
     * The one thing that has to happen here, on every Android version: the
     * bitmap was drawn for the old frame, and until a new one arrives the
     * launcher is stretching it. Redrawing immediately is what makes a resize
     * look like a resize rather than like a widget that stopped working.
     */
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        val state = UnifyWidgetData.read(context).nowStateAt(System.currentTimeMillis())
        appWidgetManager.updateAppWidget(
            appWidgetId,
            views(context, appWidgetManager, appWidgetId, state),
        )
    }

    /** The last one has been dragged off the home screen. */
    override fun onDisabled(context: Context) {
        super.onDisabled(context)
        UnifyWidgetTick.arm(context)
    }

    private fun views(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        state: UnifyNowState,
    ): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.unify_widget)
        views.setImageViewBitmap(
            R.id.unify_canvas,
            UnifyCanvas.now(context, state, UnifyWidgetSizes.measure(manager, id)),
        )
        // A picture says nothing to a screen reader, so the state says it
        // instead — the same words, in the order they are drawn in.
        views.setContentDescription(R.id.unify_canvas, describe(state))
        views.setOnClickPendingIntent(
            R.id.unify_canvas,
            UnifyLaunch.pendingIntent(context, UnifyLaunch.FROM_NOW),
        )
        return views
    }

    private fun describe(state: UnifyNowState): String = UnifyWidgetData.join(
        state.eyebrow,
        state.message,
        state.subject,
        state.support,
        state.footnote,
    )
}
