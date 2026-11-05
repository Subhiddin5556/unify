package com.application.unify.widget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.res.Configuration
import android.os.Build
import android.os.Bundle
import android.util.SizeF

/**
 * How big one widget is, in density independent pixels.
 *
 * Both widgets are drawn rather than laid out — one bitmap, by `UnifyCanvas`,
 * from whatever this reports — so this number is not a hint. Get it wrong and
 * the drawing is wrong: too small and a subject is ellipsised against a column
 * narrower than the one it will be shown in, too large and the picture is
 * squeezed into its frame.
 *
 * Which is exactly what went wrong on at least one launcher.
 * `OPTION_APPWIDGET_MIN_WIDTH` is documented as *the lower bound on the current
 * width*, and a launcher that does not offer horizontal resizing has no reason
 * to compute anything better than the `minResizeWidth` the provider declared —
 * 250dp here, against a cell that is really nearer 340. Everything fitted on
 * the phones whose launchers measure properly and the subject was clipped on
 * the ones that do not.
 *
 * So Android 12 and later are asked the question that has an exact answer:
 * `OPTION_APPWIDGET_SIZES`, the list of sizes the widget will actually be shown
 * at. Older versions still get the bounds, and `UnifyCanvas` is built to
 * survive a bad answer — the ring gives way to the subject's column and the
 * type steps down to fit it, rather than the subject being cut.
 */
object UnifyWidgetSizes {

    /** Four cells by three, which is where both widgets land when placed. */
    private val DEFAULT = SizeF(250f, 180f)

    /** Below this a reported size is not a size, it is a launcher warming up. */
    private const val PLAUSIBLE_DP = 40f

    fun measure(context: Context, manager: AppWidgetManager, id: Int): SizeF {
        val options: Bundle = runCatching { manager.getAppWidgetOptions(id) }.getOrNull()
            ?: return DEFAULT
        return exactSize(context, options) ?: boundedSize(options) ?: DEFAULT
    }

    /**
     * What the launcher says it will really draw, on Android 12 and later.
     *
     * The list holds one entry per shape the widget may be shown in — in
     * practice the portrait one and the landscape one — so which to take is a
     * question about the launcher's current orientation, not the app's. Unify
     * is portrait-only; its launcher is not.
     */
    private fun exactSize(context: Context, options: Bundle): SizeF? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            return null
        }
        val sizes = runCatching { reportedSizes(options) }.getOrNull()
            ?.filter { it.width >= PLAUSIBLE_DP && it.height >= PLAUSIBLE_DP }
            ?: return null
        if (sizes.isEmpty()) {
            return null
        }
        val landscape =
            context.resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE
        // Landscape is the wide one; portrait is the other.
        return if (landscape) sizes.maxBy { it.width } else sizes.minBy { it.width }
    }

    @Suppress("DEPRECATION")
    private fun reportedSizes(options: Bundle): List<SizeF> =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            options.getParcelableArrayList(
                AppWidgetManager.OPTION_APPWIDGET_SIZES,
                SizeF::class.java,
            )
        } else {
            options.getParcelableArrayList(AppWidgetManager.OPTION_APPWIDGET_SIZES)
        } ?: emptyList()

    /**
     * The bounds, which is all there was before Android 12.
     *
     * The *minimum* width and the *maximum* height: those are the two the
     * launcher fills in for the orientation the phone is actually in — portrait
     * is narrow and tall.
     */
    private fun boundedSize(options: Bundle): SizeF? {
        val width = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
        val height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
        if (width < PLAUSIBLE_DP || height < PLAUSIBLE_DP) {
            return null
        }
        return SizeF(width.toFloat(), height.toFloat())
    }
}
