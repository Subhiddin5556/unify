package com.application.unify.widget

import android.content.Context
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.GlanceTheme
import androidx.glance.LocalSize
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.cornerRadius
import androidx.glance.appwidget.provideContent
import androidx.glance.background
import androidx.glance.layout.Alignment
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.layout.width
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import es.antonborri.home_widget.actionStartActivity

/**
 * Unify's home screen widget.
 *
 * `docs/portal-api.md`. Two sizes, from the same data: the small one shows the single
 * thing that matters, the medium one shows up to three.
 *
 * It draws only what Dart hands it. Deciding *what* to show — which lesson is
 * now, which is next, whether today is over — happens in `buildWidgetData`, on
 * top of the same `resolveDay` the app itself renders from, so the widget can
 * never disagree with the screen behind it.
 */
class UnifyWidget : GlanceAppWidget() {

    // One layout that adapts, rather than two that can drift apart.
    override val sizeMode = SizeMode.Exact

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val data = UnifyWidgetData.read(context)
        provideContent {
            GlanceTheme {
                WidgetBody(context, data)
            }
        }
    }
}

// The app's own colours. Widgets cannot use bundled fonts, but they can use
// bundled colours, and these are the ones `docs/design-system.md` defines.
private val Background = Color(0xFF000000)
private val Surface = Color(0xFF1C1C1E)
private val Now = Color(0xFFFFB547)
private val Next = Color(0xFF5CB8FF)
private val TextPrimary = Color(0xFFF5F5F7)
private val TextSecondary = Color(0xB3EBEBF5)
private val TextTertiary = Color(0x4DEBEBF5)

@Composable
private fun WidgetBody(context: Context, data: UnifyWidgetData) {
    // Below this the widget is one row tall, which is the 2x1 case.
    val isSmall = LocalSize.current.height < 110.dp

    Column(
        modifier = GlanceModifier
            .fillMaxSize()
            .background(Background)
            .cornerRadius(22.dp)
            .padding(14.dp)
            // `docs/portal-api.md`: tapping it opens Today.
            .clickable(actionStartActivity<com.application.unify.MainActivity>(context)),
        verticalAlignment = Alignment.Top,
    ) {
        if (data.entries.isEmpty()) {
            Text(
                text = data.emptyMessage,
                style = TextStyle(color = androidx.glance.unit.ColorProvider(TextSecondary), fontSize = 13.sp()),
            )
            return@Column
        }

        val shown = if (isSmall) data.entries.take(1) else data.entries
        shown.forEachIndexed { index, entry ->
            if (index > 0) {
                Spacer(modifier = GlanceModifier.height(10.dp))
            }
            Entry(entry = entry, compact = isSmall)
        }
    }
}

@Composable
private fun Entry(entry: UnifyWidgetEntry, compact: Boolean) {
    Column(modifier = GlanceModifier.fillMaxWidth()) {
        // The eyebrow: the only uppercase text here, as in the app.
        if (entry.label.isNotEmpty()) {
            Text(
                text = entry.label.uppercase(),
                style = TextStyle(
                    color = androidx.glance.unit.ColorProvider(
                        if (entry.isNow) Now else Next,
                    ),
                    fontSize = 11.sp(),
                    fontWeight = FontWeight.Medium,
                ),
            )
            Spacer(modifier = GlanceModifier.height(2.dp))
        }

        Row(verticalAlignment = Alignment.CenterVertically) {
            // The 3px subject bar, as on every lesson row in the app.
            Spacer(
                modifier = GlanceModifier
                    .width(3.dp)
                    .height(if (compact) 30.dp else 26.dp)
                    .background(Surface)
                    .cornerRadius(2.dp),
            )
            Spacer(modifier = GlanceModifier.width(8.dp))

            Column {
                Text(
                    text = entry.subject,
                    maxLines = 1,
                    style = TextStyle(
                        color = androidx.glance.unit.ColorProvider(TextPrimary),
                        fontSize = if (compact) 16.sp() else 15.sp(),
                        fontWeight = FontWeight.Medium,
                    ),
                )
                Text(
                    text = entry.detail,
                    maxLines = 1,
                    style = TextStyle(
                        color = androidx.glance.unit.ColorProvider(
                            if (entry.isNow) TextSecondary else TextTertiary,
                        ),
                        fontSize = 13.sp(),
                    ),
                )
            }
        }
    }
}

/** Glance takes text sizes in sp, and `Int.sp` needs the Compose unit import. */
private fun Int.sp() = androidx.compose.ui.unit.TextUnit(
    this.toFloat(),
    androidx.compose.ui.unit.TextUnitType.Sp,
)
