package com.application.unify.widget

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import android.text.TextPaint
import android.text.TextUtils
import android.util.SizeF
import es.antonborri.home_widget.HomeWidgetFonts
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * Both widgets, drawn.
 *
 * Every pixel of them — the card, the ring, and every word — onto one bitmap
 * per widget, which the layout then shows in a single `ImageView`.
 *
 * **That is because of the font, and there is no way around it.** A widget is
 * inflated inside the launcher's process, and `TextView` only loads an
 * `android:fontFamily` *resource* when `context.canLoadUnsafeResources()` —
 * which compares the resource package against the calling package, and so
 * answers false for every app widget ever written. `res/font` and a
 * `values-v26` override both link perfectly and are both ignored at runtime:
 * the platform is refusing on purpose. A `Typeface` can be loaded in *our*
 * process, where the provider runs, so the text is drawn here with it and the
 * launcher is handed a picture.
 *
 * What that costs is the `Chronometer`: a picture cannot tick. So the figure in
 * the ring is minutes rather than minutes and seconds, redrawn once a minute by
 * `UnifyWidgetTick` — which is what the app's own Today ring shows anyway, so
 * it is the parity worth having. iOS keeps both, because a WidgetKit
 * extension can load its own fonts.
 *
 * What it buys, besides Inter: the ring is the app's ring, by the same
 * arithmetic as `UProgressRing` — a stroke 6/64 of the diameter, a round cap,
 * from twelve o'clock — text is measured before it is placed, so a row is drawn
 * only when there is room for all of it, and a subject is ellipsised against
 * the width it really has rather than against a guess.
 */
object UnifyCanvas {

    /**
     * The ring on the left, and what is happening on the right.
     *
     * [size] is the space the launcher says this widget has, in density
     * independent pixels. Everything is placed from it: the ring takes a third
     * of the width or the whole height, whichever is less, and the words take
     * what is left.
     */
    fun now(context: Context, state: UnifyNowState, size: SizeF): Bitmap {
        val pen = Pen(context, size)
        val pad = pen.dp(if (pen.h > pen.dp(120f)) 18f else 12f)

        // Generous, and then held back twice: by the height, which is what
        // makes it a circle rather than an oval, and by what the subject needs.
        //
        // The second is the one that matters, and it used to be a flat 132dp —
        // two density independent pixels under what "Data Structures" needs at
        // nineteen point, which is how a launcher reporting 250dp came to clip
        // it. The column is a share of the width now and the floor is lower, so
        // on a narrow widget the ring gives way rather than the subject: a
        // smaller ring beside a whole subject is a better widget than a big one
        // beside "Linear Alg…".
        val gap = pen.dp(16f)
        val column = max(pen.w * 0.42f, pen.dp(120f))
        val ring = min(
            min(pen.h - pad * 2f, pen.w * 0.34f),
            pen.w - pad * 2f - gap - column,
        ).coerceIn(pen.dp(44f), pen.dp(132f))
        val cx = pad + ring / 2f
        val cy = pen.h / 2f

        pen.ring(cx, cy, ring, state)
        pen.dial(cx, cy, ring, state)

        val left = pad + ring + gap
        val width = (pen.w - pad - left).coerceAtLeast(pen.dp(40f))
        pen.nowWords(state, left, width, pad, cy)
        return pen.bitmap
    }

    /**
     * The day, as a list, in as many rows as there is honestly room for.
     *
     * The count is not estimated: a row is measured, and one is drawn only
     * while a whole one still fits above the bottom padding. Which rows are
     * dropped when they do not all fit is `UnifyTodayState.visibleRows`'
     * business — the oldest finished ones first, so the lesson that is on and
     * the one after it survive down to the smallest size.
     */
    fun today(context: Context, state: UnifyTodayState, size: SizeF): Bitmap {
        val pen = Pen(context, size)
        pen.day(state)
        return pen.bitmap
    }

    /**
     * One bitmap, one coordinate system, one scale.
     *
     * Every length goes through [dp], and [dp] folds in the downscale a very
     * large widget needs — so the type, the padding and the ring shrink
     * together and the picture is the same picture, drawn smaller. Getting that
     * wrong is how a 4×4 on a tablet ends up with twenty-point text in a
     * ten-point box.
     */
    private class Pen(private val context: Context, size: SizeF) {

        /**
         * The widest either widget is drawn at.
         *
         * A `RemoteViews` carries its bitmaps to the launcher, and the platform
         * caps what one widget may hold at six bytes a screen pixel. A
         * full-width widget on a three-times-density phone is about a thousand
         * pixels across, comfortably inside that; this is the ceiling for the
         * screens where it would not be, and a few percent of downscale is not
         * something anybody can see in a ring.
         */
        private val maxPx = 1280

        /**
         * Pixels per density independent pixel, after any downscale.
         *
         * `density` rather than `scaledDensity`: a bitmap cannot grow with the
         * system font setting, and type that overflowed its own box would be
         * less readable than type that did not grow. The widget answers text
         * scaling by having a size the student chooses instead.
         */
        private val scale: Float

        val w: Float
        val h: Float
        val bitmap: Bitmap
        private val canvas: Canvas

        init {
            val density = context.resources.displayMetrics.density
            val longest = max(size.width, size.height) * density
            scale = if (longest > maxPx) density * maxPx / longest else density

            val wPx = (size.width * scale).roundToInt().coerceAtLeast(1)
            val hPx = (size.height * scale).roundToInt().coerceAtLeast(1)
            w = wPx.toFloat()
            h = hPx.toFloat()
            bitmap = Bitmap.createBitmap(wPx, hPx, Bitmap.Config.ARGB_8888)
            canvas = Canvas(bitmap)

            // Drawn rather than left to a background drawable, so the corner is
            // the app's own `URadius.card` on every Android — the launcher
            // rounds widgets itself from 12 onwards, and did not before.
            canvas.drawRoundRect(
                RectF(0f, 0f, w, h),
                dp(22f),
                dp(22f),
                Paint(Paint.ANTI_ALIAS_FLAG).apply { color = BG },
            )
        }

        fun dp(value: Float): Float = value * scale

        // --- Inter ---------------------------------------------------------

        /**
         * The app's own faces, read straight out of `flutter_assets`.
         *
         * No second copy in `res/font`: that was only ever there for an
         * `android:fontFamily` the platform will not read, and
         * `HomeWidgetFonts` loads a Flutter asset as a `Typeface` and caches
         * it, which is what a once-a-minute redraw wants.
         *
         * A null answer — a renamed asset, a missing font — falls back to the
         * platform's closest, so the widget is set in the wrong face rather
         * than not drawn at all.
         */
        private fun inter(semibold: Boolean): Typeface =
            HomeWidgetFonts.assetTypeface(
                context,
                if (semibold) "assets/fonts/Inter-SemiBold.ttf" else "assets/fonts/Inter-Medium.ttf",
            ) ?: Typeface.create("sans-serif-medium", Typeface.NORMAL)

        private fun pen(
            sizeDp: Float,
            colour: Int,
            semibold: Boolean = false,
            tabular: Boolean = false,
            tracking: Float = 0f,
        ): TextPaint = TextPaint(Paint.ANTI_ALIAS_FLAG or Paint.SUBPIXEL_TEXT_FLAG).apply {
            typeface = inter(semibold)
            textSize = dp(sizeDp)
            color = colour
            letterSpacing = tracking
            if (tabular) {
                // Inter's figures are proportional by default — its `1` is two
                // thirds the width of its `0` — so a countdown set in plain
                // Inter shuffles every digit beside it once a minute. The same
                // feature the app asks for with `FontFeature.tabularFigures()`.
                fontFeatureSettings = "tnum"
            }
        }

        private fun TextPaint.lineHeight(): Float = -ascent() + descent()

        /** [text], shortened with an ellipsis if it will not fit in [width]. */
        private fun fit(text: String, paint: TextPaint, width: Float): String =
            TextUtils.ellipsize(text, paint, width, TextUtils.TruncateAt.END).toString()

        // --- the ring ------------------------------------------------------

        fun ring(cx: Float, cy: Float, diameter: Float, state: UnifyNowState) {
            // 6 of 64, which is what `UProgressRing` draws, so the ring is the
            // same weight on the home screen as it is on Today.
            val stroke = max(diameter * 6f / 64f, 2f)
            val r = (diameter - stroke) / 2f
            val box = RectF(cx - r, cy - r, cx + r, cy + r)

            val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                style = Paint.Style.STROKE
                strokeWidth = stroke
            }
            paint.color = TRACK
            canvas.drawOval(box, paint)

            paint.color = ACCENT
            if (state.isDone) {
                canvas.drawOval(box, paint)
                return
            }
            val swept = (state.progress ?: 0f).coerceIn(0f, 1f)
            if (swept <= 0f) {
                return
            }
            // Round, so the leading end is a cap rather than a cut — and so the
            // first minute of a lesson reads as a dot rather than as nothing.
            paint.strokeCap = Paint.Cap.ROUND
            // Twelve o'clock. `drawArc` measures from three.
            canvas.drawArc(box, -90f, 360f * swept, false, paint)
        }

        /** The figure in the middle of it, the unit under that, or the tick. */
        fun dial(cx: Float, cy: Float, diameter: Float, state: UnifyNowState) {
            if (state.isDone) {
                tick(cx, cy, diameter * 0.30f)
                return
            }
            if (state.dialValue.isEmpty()) {
                return
            }

            // A clock time is five glyphs where a count of minutes is two, so
            // it is set smaller to sit inside the same ring.
            val isClock = state.dialValue.length > 3
            val figure = pen(
                diameter / scale * if (isClock) 0.21f else 0.31f,
                TEXT_PRIMARY,
                semibold = true,
                tabular = true,
            ).apply { textAlign = Paint.Align.CENTER }

            if (state.dialUnit.isEmpty()) {
                canvas.drawText(
                    state.dialValue,
                    cx,
                    cy - (figure.ascent() + figure.descent()) / 2f,
                    figure,
                )
                return
            }

            // The pair centred as a block, the way the app stacks its own
            // number and unit: the figure, and the unit's line under it.
            val unit = pen(diameter / scale * 0.115f, TEXT_TERTIARY)
                .apply { textAlign = Paint.Align.CENTER }
            val top = cy - (figure.lineHeight() + unit.lineHeight()) / 2f
            canvas.drawText(state.dialValue, cx, top - figure.ascent(), figure)
            canvas.drawText(
                state.dialUnit,
                cx,
                top + figure.lineHeight() - unit.ascent(),
                unit,
            )
        }

        /** Two strokes, round caps, amber. The day is over. */
        private fun tick(cx: Float, cy: Float, size: Float) {
            val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                style = Paint.Style.STROKE
                strokeWidth = max(size * 0.17f, 2f)
                strokeCap = Paint.Cap.ROUND
                strokeJoin = Paint.Join.ROUND
                color = ACCENT
            }
            val a = size / 2f
            canvas.drawLine(cx - a, cy + a * 0.10f, cx - a * 0.22f, cy + a * 0.72f, paint)
            canvas.drawLine(cx - a * 0.22f, cy + a * 0.72f, cx + a, cy - a * 0.62f, paint)
        }

        // --- Current Lesson, the words -------------------------------------

        /**
         * The eyebrow, the message, the subject and the line under it, as one
         * block centred against the ring beside it.
         *
         * Measured before it is placed, and in this order of importance: the
         * subject is never given up, the supporting line goes when there is no
         * room for it, and the footnote appears only on a widget tall enough to
         * have a rule across it.
         */
        fun nowWords(
            state: UnifyNowState,
            left: Float,
            width: Float,
            pad: Float,
            centreY: Float,
        ) {
            val tall = h >= dp(150f)
            val footnote = pen(11f, TEXT_TERTIARY, tabular = true)

            // While the ring is counting, it is the counter — and the eyebrow
            // is said by the arc as well as by the word: a filled one is NOW, an
            // empty one is waiting. So neither is drawn, because "NOW" over
            // "23 min left" beside a ring reading 23 is the widget saying one
            // thing three times. They come back for the states the ring cannot
            // speak for: the day being over, a free day, a lesson hours away.
            val ringIsCounting = state.dialUnit.isNotEmpty()

            // Every line that could be said, each with how readily it can be
            // given up. Nothing is dropped on a widget with room; a one-row
            // widget has room for one line, and this is which one it keeps.
            val candidates = mutableListOf<Line>()
            if (state.subject.isNotEmpty()) {
                // The size is chosen rather than fixed: the largest from the
                // ideal down to a floor at which the whole name still fits. A
                // subject two points smaller reads perfectly; a subject with
                // its tail cut off is the one thing on this widget that cannot
                // be read at all.
                val (subject, wrapped) = fitted(
                    state.subject,
                    width,
                    maxLines = if (tall) 2 else 1,
                    ideal = if (tall) 19f else 16f,
                    floor = if (tall) 14f else 13f,
                )
                wrapped.forEachIndexed { index, line ->
                    // The first line of the subject is the one thing this
                    // widget is for, so it is never given up. The second is
                    // the rest of a long name, which an ellipsis can stand in
                    // for.
                    candidates += Line(line, subject, order = 20 + index, rank = if (index == 0) KEEP else 3)
                }
            }
            if (state.message.isNotEmpty() && !ringIsCounting) {
                // **The message is the only thing being said, so it is said at
                // full size.** Three states name no lesson: the day is over,
                // the day had none, and the payload is empty. In all three the
                // message *is* the headline — there is no subject under it for
                // the eye to land on — and drawn in the secondary slot it came
                // out as one quiet twelve-point line beside a ring most of the
                // widget tall, which reads as a widget that failed to load
                // rather than one with good news.
                //
                // It matters more since the finished day stopped naming
                // tomorrow's first lesson: that subject used to fill this
                // space. `NowWords.messageIsHeadline` in
                // `UnifyWidgetViews.swift` is the same rule on iOS.
                if (state.subject.isEmpty()) {
                    val (headline, wrapped) = fitted(
                        state.message,
                        width,
                        maxLines = if (tall) 2 else 1,
                        ideal = if (tall) 19f else 16f,
                        floor = if (tall) 14f else 13f,
                    )
                    wrapped.forEachIndexed { index, line ->
                        candidates += Line(
                            line,
                            headline,
                            order = 10 + index,
                            rank = if (index == 0) KEEP else 3,
                        )
                    }
                } else {
                    candidates += Line(
                        state.message,
                        pen(if (tall) 13f else 12f, ACCENT, semibold = true, tabular = true),
                        order = 10,
                        rank = 1,
                    )
                }
            }
            if (state.support.isNotEmpty()) {
                val support = pen(if (tall) 12f else 11f, TEXT_SECONDARY, tabular = true)
                candidates += Line(fit(state.support, support, width), support, order = 30, rank = 2)
            }
            if (state.eyebrow.isNotEmpty() && !ringIsCounting) {
                candidates += Line(
                    state.eyebrow.uppercase(),
                    pen(10f, ACCENT, semibold = true, tracking = 0.08f),
                    order = 0,
                    // First to go when room runs short, as well: TOMORROW is
                    // worth less than the subject it is above.
                    rank = 4,
                )
            }
            if (candidates.isEmpty()) {
                return
            }

            // The footnote sits below a rule at the foot of the card, so what
            // is left for the block above it is the height minus both.
            val hasFootnote = tall && state.footnote.isNotEmpty()
            val footHeight = if (hasFootnote) footnote.lineHeight() + dp(18f) else 0f
            val room = h - pad * 2f - footHeight

            val gapY = dp(3f)
            fun height(of: List<Line>) =
                of.fold(0f) { total, line -> total + line.paint.lineHeight() } +
                    gapY * (of.size - 1).coerceAtLeast(0)

            val lines = candidates.sortedBy { it.order }.toMutableList()
            // Drop the most expendable until it fits, keeping the subject —
            // and if even that one line does not fit, draw it anyway: a line
            // slightly tight in its box still says what is on.
            while (lines.size > 1 && height(lines) > room) {
                val worst = lines.filter { it.rank != KEEP }.maxByOrNull { it.rank } ?: break
                lines.remove(worst)
            }

            var y = centreY - footHeight / 2f - height(lines) / 2f
            for (line in lines) {
                y -= line.paint.ascent()
                canvas.drawText(line.text, left, y, line.paint)
                y += line.paint.descent() + gapY
            }

            if (!hasFootnote) {
                return
            }
            val ruleY = h - pad - footnote.lineHeight() - dp(9f)
            canvas.drawRect(
                left,
                ruleY,
                left + width,
                ruleY + max(dp(1f), 1f),
                Paint().apply { color = HAIRLINE },
            )
            canvas.drawText(
                fit(state.footnote, footnote, width),
                left,
                h - pad - footnote.descent(),
                footnote,
            )
        }

        // --- Today's Lessons -----------------------------------------------

        fun day(state: UnifyTodayState) {
            val pad = dp(if (h > dp(120f)) 16f else 11f)

            if (state.rows.isEmpty()) {
                val message = pen(13f, TEXT_SECONDARY).apply { textAlign = Paint.Align.CENTER }
                canvas.drawText(
                    fit(state.message, message, w - pad * 2f),
                    w / 2f,
                    h / 2f - (message.ascent() + message.descent()) / 2f,
                    message,
                )
                return
            }

            val header = pen(10f, ACCENT, semibold = true, tracking = 0.08f)
            val time = pen(11f, TEXT_SECONDARY, semibold = true, tabular = true)
            val subject = pen(13f, TEXT_PRIMARY)
            val room = pen(11f, TEXT_TERTIARY, tabular = true)

            // The header earns its line only where losing it would not cost a
            // lesson: on a one-row widget the lesson is the point.
            val headerHeight = header.lineHeight() + dp(7f)
            val hasHeader =
                state.header.isNotEmpty() && h - pad * 2f - headerHeight >= dp(52f)
            var y = pad
            if (hasHeader) {
                canvas.drawText(state.header.uppercase(), pad, y - header.ascent(), header)
                y += headerHeight
            }

            val rowHeight = max(subject.lineHeight(), time.lineHeight()) + dp(11f)
            val capacity = ((h - pad - y) / rowHeight).toInt().coerceIn(0, 12)

            val bar = dp(3f)
            val gap = dp(9f)
            val rows = state.visibleRows(capacity)

            // What the widest subject on screen needs, so the columns beside it
            // can be given up in the right order rather than all at once.
            val wanted = rows.maxOfOrNull { subject.measureText(it.lesson.subject) } ?: 0f
            val roomWanted = rows.maxOfOrNull {
                val text = it.lesson.room.orEmpty()
                if (text.isEmpty()) 0f else room.measureText(text) + gap
            } ?: 0f

            // Every time is the same width in tabular figures, so one
            // measurement sets the column for all of them. Two measurements,
            // rather: the range, and the start on its own.
            //
            // A four-cell widget is usually about 340dp and has room for all
            // three columns. Below roughly 325 it does not, and a subject is
            // worth more than a room and more than an end time — so those go,
            // in that order, rather than the name being clipped. This is the
            // same clipping the ring widget had and from the same cause: a
            // launcher that reports the nominal 250dp for a cell nearer 340.
            val rangeWidth = time.measureText("00:00–00:00")
            val startWidth = time.measureText("00:00")
            fun columnFor(timeWidth: Float, withRoom: Float): Float =
                w - pad - withRoom - (pad + bar + gap + timeWidth + gap)

            var showRoom = roomWanted > 0f
            var timeWidth = rangeWidth
            if (columnFor(timeWidth, if (showRoom) roomWanted else 0f) < wanted) {
                showRoom = false
                if (columnFor(timeWidth, 0f) < wanted) {
                    timeWidth = startWidth
                }
            }
            val startOnly = timeWidth == startWidth
            val subjectLeft = pad + bar + gap + timeWidth + gap

            for (row in rows) {
                val lesson = row.lesson
                val mid = y + rowHeight / 2f

                // The 3dp bar, in the subject's own colour, as on every lesson
                // row in the app — faded with the row when the lesson is over.
                val barHeight = dp(15f)
                canvas.drawRoundRect(
                    RectF(pad, mid - barHeight / 2f, pad + bar, mid + barHeight / 2f),
                    dp(2f),
                    dp(2f),
                    Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        color = lesson.accent
                        if (row.isPast) alpha = PAST_ALPHA
                    },
                )

                time.color = when {
                    row.isNow -> ACCENT
                    row.isPast -> TEXT_TERTIARY
                    else -> TEXT_SECONDARY
                }
                subject.color = if (row.isPast) TEXT_TERTIARY else TEXT_PRIMARY
                // The lesson that is on is the one the eye should land on first.
                subject.typeface = inter(semibold = row.isNow)

                canvas.drawText(
                    if (startOnly) lesson.startText else lesson.timeRange(),
                    pad + bar + gap,
                    mid - (time.ascent() + time.descent()) / 2f,
                    time,
                )

                val roomText = if (showRoom) lesson.room.orEmpty() else ""
                val subjectWidth =
                    (w - pad - (if (showRoom) roomWanted else 0f) - subjectLeft)
                        .coerceAtLeast(dp(24f))
                canvas.drawText(
                    fit(lesson.subject, subject, subjectWidth),
                    subjectLeft,
                    mid - (subject.ascent() + subject.descent()) / 2f,
                    subject,
                )

                if (roomText.isNotEmpty()) {
                    // Right-aligned, and left tertiary whatever the row is
                    // doing: the colour already carries the row's state twice.
                    room.textAlign = Paint.Align.RIGHT
                    canvas.drawText(
                        roomText,
                        w - pad,
                        mid - (room.ascent() + room.descent()) / 2f,
                        room,
                    )
                    room.textAlign = Paint.Align.LEFT
                }
                y += rowHeight
            }
        }

        /**
         * [text] at the largest size from [ideal] down to [floor] that holds
         * all of it in [width] over at most [maxLines], and the lines it breaks
         * into.
         *
         * Stepping a point at a time rather than scaling continuously, so a
         * subject and the subject beside it on another widget are set in one of
         * a handful of sizes rather than in whatever each happened to need.
         * When even [floor] is not enough — a very long name on a very narrow
         * widget — the last line is ellipsised, which is the honest answer and
         * the only one left.
         */
        fun fitted(
            text: String,
            width: Float,
            maxLines: Int,
            ideal: Float,
            floor: Float,
        ): Pair<TextPaint, List<String>> {
            var size = ideal
            while (size >= floor) {
                val paint = pen(size, TEXT_PRIMARY, semibold = true)
                val lines = wrap(text, paint, width, maxLines)
                if (lines.none { it.contains(ELLIPSIS) }) {
                    return paint to lines
                }
                size -= 1f
            }
            val paint = pen(floor, TEXT_PRIMARY, semibold = true)
            return paint to wrap(text, paint, width, maxLines)
        }

        /**
         * [text] broken over at most [maxLines], on word boundaries, the last
         * one ellipsised if there is more of it than will fit.
         *
         * `StaticLayout` would do this and more, and is the right tool for a
         * paragraph; this is one or two lines of a subject, and doing it here
         * keeps every baseline in the same arithmetic as the rest of the block.
         */
        private fun wrap(
            text: String,
            paint: TextPaint,
            width: Float,
            maxLines: Int,
        ): List<String> {
            if (maxLines <= 1 || paint.measureText(text) <= width) {
                return listOf(fit(text, paint, width))
            }
            val lines = mutableListOf<String>()
            var rest = text.trim()
            while (rest.isNotEmpty() && lines.size < maxLines) {
                if (lines.size == maxLines - 1) {
                    lines += fit(rest, paint, width)
                    break
                }
                val fits = paint.breakText(rest, true, width, null)
                if (fits <= 0 || fits >= rest.length) {
                    lines += fit(rest, paint, width)
                    break
                }
                // Back up to the last space, so a word is not cut in half.
                val space = rest.lastIndexOf(' ', fits)
                val cut = if (space > 0) space else fits
                lines += rest.substring(0, cut).trimEnd()
                rest = rest.substring(cut).trimStart()
            }
            return lines
        }

        /** One line of the block beside the ring, and how readily it goes. */
        private class Line(
            val text: String,
            val paint: TextPaint,
            /** Where it is drawn, top to bottom. */
            val order: Int,
            /** Higher goes sooner. [KEEP] never goes. */
            val rank: Int,
        )

        private companion object {
            /** A line that is drawn however little room there is. */
            const val KEEP = -1

            /**
             * What `TextUtils.ellipsize` leaves behind, and so how [fitted]
             * knows a size was too big: the one character in a drawn line that
             * was never in the subject.
             */
            const val ELLIPSIS = '\u2026'

            /**
             * The app's palette, from `lib/design/tokens.dart`.
             *
             * Written out here rather than read from `res/values`: a `Canvas`
             * has no resource table to ask, and these are drawn in our own
             * process. `widget_colors.xml` holds the same values for the two
             * picker previews, which are real layouts and do have one.
             */
            const val BG = 0xFF000000.toInt()

            /** `UColor.now`. */
            const val ACCENT = 0xFFFFB547.toInt()
            const val TRACK = 0x1AFFFFFF
            const val HAIRLINE = 0x14FFFFFF
            const val TEXT_PRIMARY = 0xFFF5F5F7.toInt()
            const val TEXT_SECONDARY = 0x99EBEBF5.toInt()
            const val TEXT_TERTIARY = 0x4DEBEBF5.toInt()

            /** `UColor.pastOpacity`: a lesson that is over fades to 40%. */
            const val PAST_ALPHA = 102
        }
    }
}
