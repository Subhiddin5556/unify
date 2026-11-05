package com.application.unify.widget

import android.appwidget.AppWidgetManager
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent

/**
 * The alarm lands here, and both widgets are redrawn.
 *
 * One receiver rather than two alarms, so there is one `PendingIntent` to arm
 * and one to cancel however many widgets are on the home screen. It turns the
 * tick into the ordinary `ACTION_APPWIDGET_UPDATE` broadcast each provider
 * already knows how to answer — which is also what re-arms the chain, since
 * arming happens in `onUpdate`.
 */
class UnifyTickReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION) {
            return
        }
        val manager = AppWidgetManager.getInstance(context) ?: return
        for (provider in listOf(UnifyWidgetReceiver::class.java, UnifyTodayReceiver::class.java)) {
            val ids = manager.getAppWidgetIds(ComponentName(context, provider))
            if (ids.isEmpty()) {
                continue
            }
            context.sendBroadcast(
                Intent(context, provider).apply {
                    action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                    putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
                },
            )
        }
    }

    companion object {
        /**
         * Our own action, so nothing else can make this fire and it cannot be
         * mistaken for a widget update.
         */
        const val ACTION = "com.application.unify.widget.TICK"
    }
}
