package com.application.unify.widget

import android.appwidget.AppWidgetManager
import android.os.Bundle
import android.util.SizeF

/**
 * How big one widget is, in density independent pixels.
 *
 * There used to be a bucket of shapes here and a `RemoteViews(Map<SizeF, …>)`
 * handing every one of them to the launcher at once. Both widgets are drawn now
 * — one bitmap, by `UnifyCanvas`, from whatever size this reports — and a map of
 * five pre-drawn bitmaps would be five times the picture for one that gets
 * looked at. So there is a single answer and a single code path, on every
 * Android: measure, draw, and redraw on `onAppWidgetOptionsChanged` when the
 * widget is dragged to a new size.
 */
object UnifyWidgetSizes {

    /** Four cells by three, which is where both widgets land when placed. */
    private val DEFAULT = SizeF(250f, 180f)

    /**
     * The *minimum* width and the *maximum* height: those are the two the
     * launcher fills in for the orientation the phone is actually in — portrait
     * is narrow and tall — and this app is portrait only.
     *
     * A widget whose options have never been written answers zero, which is
     * what the fallback is for: it is the size the provider asked to be placed
     * at, so the first draw is right even before the launcher has said anything.
     */
    fun measure(manager: AppWidgetManager, id: Int): SizeF {
        val options: Bundle? = runCatching { manager.getAppWidgetOptions(id) }.getOrNull()
        val width = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0) ?: 0
        val height = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0) ?: 0
        return SizeF(
            if (width > 0) width.toFloat() else DEFAULT.width,
            if (height > 0) height.toFloat() else DEFAULT.height,
        )
    }
}
