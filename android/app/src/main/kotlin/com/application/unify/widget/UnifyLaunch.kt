package com.application.unify.widget

import android.app.PendingIntent
import android.content.Context
import android.net.Uri
import com.application.unify.MainActivity
import es.antonborri.home_widget.HomeWidgetLaunchIntent

/**
 * Where a tap on a widget goes.
 *
 * Both widgets open Today, and both say so out loud: the URI below is on the
 * launch intent, `home_widget` hands it to Dart, and `WidgetLaunch` in
 * `lib/app/widget_launch.dart` turns it into the `/schedule/today` route. The
 * strings are written twice, here and in `WidgetLaunchUri` in Dart, and there
 * is no third place.
 *
 * **It has to be a URI somebody wrote.** This used to be
 * `actionStartActivity<MainActivity>(context)` with no URI at all, under
 * Jetpack Glance — and Glance, finding an activity intent with no data, put
 * its own on: `glance-action:CALLBACK?appWidgetId=13&viewId=…`, to keep two
 * widgets' `PendingIntent`s from comparing equal, since `filterEquals` reads
 * the data and ignores the extras. Flutter's deep linking, which defaults to
 * on, then handed that string to go_router as a location, and tapping the
 * widget opened "Page not found". The data is load-bearing twice over, so it
 * is set deliberately: once to tell the app where to go, and once to tell
 * Android that these two widgets are two different taps.
 */
object UnifyLaunch {

    /** The *Current Lesson* widget. */
    const val FROM_NOW = "unify://widget/schedule/today?homeWidget=now"

    /** The *Today's Lessons* widget. */
    const val FROM_TODAY = "unify://widget/schedule/today?homeWidget=today"

    /**
     * The tap target for [uri].
     *
     * Through `HomeWidgetLaunchIntent` rather than by hand, because it is what
     * puts `home_widget`'s own action on the intent — which is the only thing
     * `initiallyLaunchedFromHomeWidget` and the `widgetClicked` stream match
     * on — and because it carries the `ActivityOptions` that let a widget
     * start an activity from the background on Android 14 and later.
     */
    fun pendingIntent(context: Context, uri: String): PendingIntent =
        HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse(uri),
        )
}
