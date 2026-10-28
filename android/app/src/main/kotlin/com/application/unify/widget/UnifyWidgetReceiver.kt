package com.application.unify.widget

import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetReceiver

/**
 * What Android talks to.
 *
 * `docs/portal-api.md`: the widget refreshes after every sync and at lesson start and end
 * times. Both are driven from Dart — the app asks home_widget to update after it
 * syncs, and the reminder planner already knows every boundary — so there is no
 * timer here to drift out of step with the timetable.
 */
class UnifyWidgetReceiver : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = UnifyWidget()
}
