import CoreText
import SwiftUI
import UIKit
import WidgetKit

/// Unify's widgets, drawn.
///
/// The same colours and the same shapes as the app, from `lib/design/tokens.dart`
/// and `lib/design/typography.dart`: black card, a 3pt subject bar in the
/// subject's own colour, amber for *now*, the eyebrow as the only uppercase
/// text, and Inter — the app's own typeface, bundled into this target and
/// declared in `UIAppFonts`, so the home screen is set in what the app is set
/// in rather than in whatever the system would have given us.
///
/// Always dark, in both system appearances. Unify has no light theme at all —
/// `ThemeMode.dark`, `UIUserInterfaceStyle`, and `tokens.dart` says so in as
/// many words — so a widget that went white in the morning would be the one
/// surface of the app that did not match the app.
enum UnifyColor {
    static let background = Color(argb: 0xFF00_0000)
    static let hairline = Color(white: 1, opacity: 0.08)
    static let track = Color(white: 1, opacity: 0.10)
    static let now = Color(argb: 0xFFFF_B547)
    static let textPrimary = Color(argb: 0xFFF5_F5F7)
    static let textSecondary = Color(white: 0.92, opacity: 0.60)
    static let textTertiary = Color(white: 0.92, opacity: 0.30)
}

extension Color {
    /// A colour from the packed ARGB int the payload carries, so a subject is
    /// the same colour here as on its row in the app.
    init(argb: Int) {
        self.init(
            .sRGB,
            red: Double((argb >> 16) & 0xFF) / 255,
            green: Double((argb >> 8) & 0xFF) / 255,
            blue: Double(argb & 0xFF) / 255,
            opacity: Double((argb >> 24) & 0xFF) / 255
        )
    }
}

/// Inter, as the widget has it.
///
/// The files are the app's own, added to this target and listed in
/// `UIAppFonts` — which is not optional, because an extension does not
/// inherit the host app's fonts and the failure is silent: `Font.custom` falls
/// back to the system face and the widget merely looks slightly wrong.
///
/// [numeric] is the one that matters. Inter's figures are *proportional* by
/// default — its `1` is two thirds the width of its `0` — so a countdown set in
/// plain Inter shuffles every digit beside it once a second. SwiftUI's
/// `monospacedDigit()` only speaks to system fonts, so the `tnum` feature is
/// asked for through a font descriptor instead, which is the same feature
/// `android:fontFeatureSettings="tnum"` turns on over there.
enum UnifyFont {
    /// PostScript names, which is what `Font.custom` and `UIFont(name:)` match
    /// on — not the family names, which for these two files are "Inter Medium"
    /// and "Inter SemiBold". Spelled `…Name` so that neither can be mistaken
    /// for the function of the same meaning below it.
    private static let regularName = "Inter-Medium"
    private static let strongName = "Inter-SemiBold"

    /// Running text.
    static func text(_ size: CGFloat) -> Font {
        .custom(regularName, size: size)
    }

    /// Eyebrows, messages, subjects — anything that carries weight.
    static func strong(_ size: CGFloat) -> Font {
        .custom(strongName, size: size)
    }

    /// Times and countdowns: tabular figures, so nothing moves as they change.
    static func numeric(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        let name = weight == .regular ? regularName : strongName
        guard let base = UIFont(name: name, size: size) else {
            // No Inter in the bundle: the system's own tabular digits are a
            // better answer than Inter's proportional ones.
            return .system(size: size, weight: weight).monospacedDigit()
        }
        let tabularFigures: [[UIFontDescriptor.FeatureKey: Int]] = [
            [
                .type: kNumberSpacingType,
                .selector: kMonospacedNumbersSelector,
            ]
        ]
        let descriptor = base.fontDescriptor.addingAttributes([
            .featureSettings: tabularFigures
        ])
        return Font(UIFont(descriptor: descriptor, size: size))
    }
}

// MARK: - Pieces

/// The 3pt bar that identifies a subject, as on every lesson row in the app.
private struct SubjectBar: View {
    let accent: Int
    let height: CGFloat

    var body: some View {
        Capsule()
            .fill(Color(argb: accent))
            .frame(width: 3, height: height)
    }
}

/// The ring, and whatever is in the middle of it.
///
/// Three things can be in there and only ever one at a time: a countdown that
/// ticks itself, a fixed time, or the tick that means the day is over.
///
/// On iOS 16 and later both the ring and the countdown are *system*-drawn —
/// `ProgressView(timerInterval:)` and `Text(timerInterval:countsDown:)` — which
/// is the whole reason they stay true between timeline entries: the fill and
/// the seconds are iOS's work, with this extension asleep and the app not
/// running. On iOS 15 neither view exists, so the arc is drawn by hand from the
/// entry's own progress, exactly as `UProgressRing` draws it in the app, and it
/// advances once a minute with the timeline. A ring four and a half degrees
/// behind is not a thing anybody can see.
private struct Dial: View {
    let state: UnifyNowState
    let date: Date
    let size: CGFloat
    let fontSize: CGFloat

    private var stroke: CGFloat { max(size * 6 / 64, 3) }

    var body: some View {
        ZStack {
            if state.isDone {
                Circle()
                    .stroke(UnifyColor.now, lineWidth: stroke)
                Image(systemName: "checkmark")
                    .font(.system(size: fontSize, weight: .semibold))
                    .foregroundColor(UnifyColor.now)
            } else {
                arc
                centre
            }
        }
        .frame(width: size, height: size)
    }

    /// The track, and the amber over it.
    ///
    /// Either the system's ring or ours, never both: the system's
    /// `ProgressView` draws a track of its own, and a second one underneath it
    /// would show through as a double outline.
    @ViewBuilder
    private var arc: some View {
        if #available(iOSApplicationExtension 16.0, *), let span = state.span {
            ProgressView(timerInterval: span, countsDown: false) {
                EmptyView()
            } currentValueLabel: {
                EmptyView()
            }
            .progressViewStyle(.circular)
            .tint(UnifyColor.now)
            .frame(width: size, height: size)
        } else {
            ZStack {
                Circle()
                    .stroke(UnifyColor.track, lineWidth: stroke)
                if let progress = state.progress {
                    Circle()
                        // A sliver even at the very start, so the ring never
                        // reads as broken in the first seconds of a lesson.
                        .trim(from: 0, to: max(progress, 0.012))
                        .stroke(
                            UnifyColor.now,
                            style: StrokeStyle(lineWidth: stroke, lineCap: .round)
                        )
                        // Twelve o'clock. A trim starts at three.
                        .rotationEffect(.degrees(-90))
                }
            }
        }
    }

    @ViewBuilder
    private var centre: some View {
        if #available(iOSApplicationExtension 16.0, *), let target = state.countdownTo,
           target > date {
            // Drawn by the system, in Inter, every second — which is the half
            // of this Android cannot have. `showsHours: false` because a lesson
            // is minutes long and `1:19:42` is four glyphs too many.
            Text(timerInterval: date...target, countsDown: true, showsHours: false)
                .font(UnifyFont.numeric(fontSize))
                .foregroundColor(UnifyColor.textPrimary)
                .multilineTextAlignment(.center)
        } else if !state.dialValue.isEmpty {
            // The figure with its unit under it, the way the app stacks its
            // own: `23` over a quieter, smaller `min`. Every state that is not
            // counting shows this — and on iOS 15, where the live timer does
            // not exist, the counting ones do too, moving with the timeline.
            let clock = state.dialValue.count > 3
            VStack(spacing: -fontSize * 0.08) {
                Text(verbatim: state.dialValue)
                    .font(UnifyFont.numeric(clock ? fontSize * 0.74 : fontSize))
                    .foregroundColor(UnifyColor.textPrimary)
                if !state.dialUnit.isEmpty {
                    Text(verbatim: state.dialUnit)
                        .font(UnifyFont.text(fontSize * 0.38))
                        .foregroundColor(UnifyColor.textTertiary)
                }
            }
            .multilineTextAlignment(.center)
        }
    }
}

/// The words beside the ring: what is happening, and where.
private struct NowWords: View {
    let state: UnifyNowState
    /// Centred under the ring rather than beside it. Nothing on the home screen
    /// asks for this any more — both families are wide enough for a column —
    /// but it is what a square family would need, and it is three lines.
    let stacked: Bool
    let large: Bool

    /// While the ring is counting, it is the counter — and the eyebrow is said
    /// by the arc as well as by the word: a filled one is NOW, an empty one is
    /// waiting. So neither is drawn, because "NOW" over "23 min left" beside a
    /// ring reading 23:41 is the widget saying one thing three times. They come
    /// back for the states the ring cannot speak for: the day being over, a
    /// free day, a lesson hours away. `UnifyCanvas` does the same on Android.
    private var ringIsCounting: Bool { !state.dialUnit.isEmpty }

    /// The message is the only thing being said, so it is said at full size.
    ///
    /// Three states name no lesson: the day is over, the day had none, and the
    /// payload is empty. In all three the message *is* the headline — there is
    /// no subject underneath it for the eye to land on — and drawn in the
    /// secondary slot it came out as one quiet twelve-point line beside a
    /// ninety-six-point ring, which reads as a widget that failed to load
    /// rather than one with good news.
    ///
    /// It matters more since the finished day stopped naming tomorrow's first
    /// lesson: that subject used to fill this space.
    private var messageIsHeadline: Bool { state.subject.isEmpty }

    var body: some View {
        VStack(alignment: stacked ? .center : .leading, spacing: 0) {
            if !state.eyebrow.isEmpty, !ringIsCounting {
                Text(verbatim: state.eyebrow.uppercased())
                    .font(UnifyFont.strong(10))
                    .kerning(0.8)
                    .foregroundColor(UnifyColor.now)
            }

            if !state.message.isEmpty, !ringIsCounting {
                Text(verbatim: state.message)
                    .font(
                        messageIsHeadline
                            ? UnifyFont.strong(large ? 21 : 18)
                            : UnifyFont.numeric(large ? 13 : 12)
                    )
                    .foregroundColor(
                        messageIsHeadline ? UnifyColor.textPrimary : UnifyColor.now
                    )
                    .lineLimit(messageIsHeadline ? 2 : 1)
                    .minimumScaleFactor(messageIsHeadline ? 0.85 : 1)
                    .multilineTextAlignment(stacked ? .center : .leading)
                    .padding(.top, 2)
            }

            if !state.subject.isEmpty {
                HStack(spacing: 7) {
                    if !stacked {
                        SubjectBar(accent: state.accent, height: large ? 20 : 18)
                    }
                    Text(verbatim: state.subject)
                        .font(UnifyFont.strong(large ? 21 : 18))
                        .foregroundColor(UnifyColor.textPrimary)
                        .lineLimit(2)
                        .minimumScaleFactor(0.85)
                        .multilineTextAlignment(stacked ? .center : .leading)
                }
                .padding(.top, 3)
            }

            if !state.support.isEmpty, !stacked {
                Text(verbatim: state.support)
                    .font(UnifyFont.numeric(11, weight: .regular))
                    .foregroundColor(UnifyColor.textSecondary)
                    .lineLimit(1)
                    .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity, alignment: stacked ? .center : .leading)
    }
}

/// One lesson in the day's list: when it is, what it is, where it is.
///
/// Three states and no new drawing: the colours do all of it, out of the same
/// tokens the app's own rows use. Amber for the lesson that is on, tertiary for
/// the ones that are over — the app's own way of saying *behind you* — and the
/// ordinary pair for the rest.
private struct LessonRow: View {
    let row: UnifyRow

    private var timeColour: Color {
        if row.isNow { return UnifyColor.now }
        return row.isPast ? UnifyColor.textTertiary : UnifyColor.textSecondary
    }

    private var subjectColour: Color {
        row.isPast ? UnifyColor.textTertiary : UnifyColor.textPrimary
    }

    var body: some View {
        HStack(spacing: 7) {
            Text(verbatim: row.lesson.timeRange)
                .font(UnifyFont.numeric(11))
                .foregroundColor(timeColour)
            SubjectBar(accent: row.lesson.accent, height: 14)
                .opacity(row.isPast ? 0.4 : 1)
            Text(verbatim: row.lesson.subject)
                .font(UnifyFont.text(13))
                .foregroundColor(subjectColour)
                .lineLimit(1)
            Spacer(minLength: 4)
            if let room = row.lesson.room, !room.isEmpty {
                Text(verbatim: room)
                    .font(UnifyFont.numeric(11, weight: .regular))
                    .foregroundColor(UnifyColor.textTertiary)
                    .lineLimit(1)
            }
        }
    }
}

private struct NothingView: View {
    let message: String

    var body: some View {
        VStack {
            Spacer()
            Text(verbatim: message)
                .font(UnifyFont.text(13))
                .foregroundColor(UnifyColor.textSecondary)
                .multilineTextAlignment(.center)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Current Lesson

struct UnifyNowView: View {
    let entry: UnifyNowEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        content
            .unifyContentPadding(skip: isAccessory)
            .unifyCardBackground(transparent: isAccessory)
            // Both widgets land on Today, and say so in a URI somebody wrote.
            // `WidgetLaunchUri` in Dart is the other half of this, and
            // `WidgetLaunch` is what reads it back and navigates.
            .widgetURL(URL(string: UnifyLaunch.fromNow))
    }

    private var isAccessory: Bool {
        if #available(iOSApplicationExtension 16.0, *) {
            return family == .accessoryRectangular
                || family == .accessoryCircular
                || family == .accessoryInline
        }
        return false
    }

    @ViewBuilder
    private var content: some View {
        if #available(iOSApplicationExtension 16.0, *), isAccessory {
            UnifyAccessoryView(entry: entry, family: family)
        } else {
            wide
        }
    }

    /// The ring on the left, the words beside it, and — where there is a line
    /// to spare — what follows underneath.
    ///
    /// Both home screen families are the width of the screen, so there is only
    /// one shape. The small square family is not offered: a ring and a subject
    /// side by side need the width, and a 2×2 would have had to stack them and
    /// set the subject at thirteen point.
    private var wide: some View {
        let large = family == .systemLarge
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: large ? 18 : 14) {
                Dial(
                    state: entry.state,
                    date: entry.date,
                    size: large ? 124 : 96,
                    fontSize: large ? 38 : 30
                )
                NowWords(state: entry.state, stacked: false, large: large)
            }
            .frame(maxHeight: .infinity)

            if large, !entry.state.footnote.isEmpty {
                Rectangle()
                    .fill(UnifyColor.hairline)
                    .frame(height: 1)
                    .padding(.vertical, 10)
                Text(verbatim: entry.state.footnote)
                    .font(UnifyFont.numeric(11, weight: .regular))
                    .foregroundColor(UnifyColor.textTertiary)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

// MARK: - Today's Lessons

struct UnifyTodayView: View {
    let entry: UnifyTodayEntry
    @Environment(\.widgetFamily) private var family

    /// How many lessons fit. The small family is the lesson that is on and the
    /// one after it, which is the whole of what a glance at a 2×2 is for;
    /// `UnifyTodayState.visibleRows` is what drops the morning to make room.
    private var capacity: Int {
        switch family {
        case .systemLarge: return 9
        case .systemMedium: return 4
        default: return 2
        }
    }

    var body: some View {
        content
            .unifyContentPadding(skip: isAccessory)
            .unifyCardBackground(transparent: isAccessory)
            .widgetURL(URL(string: UnifyLaunch.fromToday))
    }

    private var isAccessory: Bool {
        if #available(iOSApplicationExtension 16.0, *) {
            return family == .accessoryRectangular
        }
        return false
    }

    @ViewBuilder
    private var content: some View {
        let rows = entry.state.visibleRows(capacity)
        if rows.isEmpty {
            NothingView(message: entry.state.message)
        } else if isAccessory {
            VStack(alignment: .leading, spacing: 1) {
                ForEach(rows.prefix(2)) { row in
                    Text(verbatim: "\(row.lesson.startText)  \(row.lesson.subject)")
                        .font(.system(size: 13, weight: row.isNow ? .semibold : .regular))
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            VStack(alignment: .leading, spacing: 0) {
                if !entry.state.header.isEmpty {
                    Text(verbatim: entry.state.header.uppercased())
                        .font(UnifyFont.strong(10))
                        .kerning(0.8)
                        .foregroundColor(UnifyColor.now)
                        .padding(.bottom, 7)
                }
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(rows) { LessonRow(row: $0) }
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - The lock screen

/// iOS 16 and later, rendered in the system's own vibrant monochrome — so
/// there is no colour to use here and no card to draw: the countdown has to
/// carry it on its own.
@available(iOSApplicationExtension 16.0, *)
private struct UnifyAccessoryView: View {
    let entry: UnifyNowEntry
    let family: WidgetFamily

    var body: some View {
        switch family {
        case .accessoryInline:
            // One line, and the system's font. The countdown first: it is the
            // half of this that changes.
            Text(verbatim: UnifySchedule.join(
                entry.state.message.isEmpty ? entry.state.dialValue : entry.state.message,
                entry.state.subject
            ))

        case .accessoryCircular:
            // `AccessoryWidgetBackground` is the dimmed disc every circular
            // widget on the lock screen sits on — the one behind the battery
            // ring and the activity rings. It is the system's, so it tracks
            // whatever wallpaper is under it and whatever tint the student has
            // set, and without it a ring and two digits float on the wallpaper
            // with nothing holding them: legible on a dark photo, invisible on
            // a bright one. It is not drawn for us: `containerBackground` is
            // `Color.clear` on the accessory families, which is correct for
            // the other two and is why this one has to ask.
            ZStack {
                AccessoryWidgetBackground()

                if let span = entry.state.span, let target = entry.state.countdownTo {
                    ProgressView(timerInterval: span, countsDown: false) {
                        EmptyView()
                    } currentValueLabel: {
                        EmptyView()
                    }
                    .progressViewStyle(.circular)
                    Text(timerInterval: entry.date...target, countsDown: true, showsHours: false)
                        .font(.system(size: 12, weight: .semibold).monospacedDigit())
                } else if !entry.state.dialValue.isEmpty {
                    VStack(spacing: 0) {
                        Text(verbatim: entry.state.eyebrow.uppercased())
                            .font(.system(size: 9, weight: .semibold))
                        Text(verbatim: entry.state.dialValue)
                            .font(.system(size: 13, weight: .semibold).monospacedDigit())
                    }
                } else {
                    // The finished day, and the day with nothing on it. A tick
                    // is the whole of what a 58-point circle can say.
                    Image(systemName: entry.state.isDone ? "checkmark" : "calendar")
                }
            }

        default:
            if !entry.state.subject.isEmpty {
                VStack(alignment: .leading, spacing: 1) {
                    eyebrowLine
                    Text(verbatim: entry.state.subject)
                        .font(.system(size: 14, weight: .medium))
                        .lineLimit(1)
                    if !entry.state.support.isEmpty {
                        Text(verbatim: entry.state.support)
                            .font(.system(size: 11))
                            .opacity(0.7)
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Text(verbatim: entry.state.message)
                    .font(.system(size: 12))
            }
        }
    }

    /// The top line of the rectangular family: `NOW  56:38`.
    ///
    /// **The countdown is the system's, not ours.** `Text(timerInterval:)` is
    /// drawn by the system and redrawn every second with this extension
    /// asleep, so the lock screen ticks between timeline entries instead of
    /// standing still for up to a minute. That is the one thing a lock screen
    /// countdown is for, and the circular family has had it from the start.
    ///
    /// It takes the place of the worded message — `57 min left`, `Break · 8
    /// min` — because those are two renderings of the same number and only one
    /// of them moves. Nothing material goes with it: the eyebrow still says
    /// whether this is NOW or NEXT, and the supporting line underneath still
    /// says `until 11:20 · Room 204`.
    ///
    /// `countdownTo` is nil whenever there is nothing to count — a lesson more
    /// than an hour out, a finished day — and then this is exactly the line it
    /// always was. The `> entry.date` guard is for the range itself: a
    /// `ClosedRange` whose upper bound is below its lower bound traps, and a
    /// widget is the worst place to find that out.
    @ViewBuilder
    private var eyebrowLine: some View {
        if let target = entry.state.countdownTo, target > entry.date {
            HStack(spacing: 5) {
                if !entry.state.eyebrow.isEmpty {
                    Text(verbatim: entry.state.eyebrow.uppercased())
                        .font(.system(size: 11, weight: .semibold))
                }
                Text(timerInterval: entry.date...target, countsDown: true, showsHours: false)
                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
            }
        } else {
            Text(verbatim: UnifySchedule.join(
                entry.state.eyebrow.uppercased(),
                entry.state.message.isEmpty ? entry.state.dialValue : entry.state.message
            ))
            .font(.system(size: 11, weight: .semibold))
        }
    }
}

// MARK: - Container

private extension View {
    /// The black card — or, on iOS 17 and later, the background the system
    /// masks, resizes and recolours for StandBy and for the widget gallery.
    @ViewBuilder
    func unifyCardBackground(transparent: Bool) -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            self.containerBackground(for: .widget) {
                if transparent {
                    Color.clear
                } else {
                    UnifyColor.background
                }
            }
        } else if transparent {
            self
        } else {
            ZStack {
                UnifyColor.background
                self
            }
        }
    }

    /// iOS 17 insets widget content for us. Before that, nothing did.
    ///
    /// [skip] is the lock screen, which exists from iOS 16 and is small enough
    /// that 14 points of inset is most of a line: those families get the
    /// system's own tiny margins and none of ours.
    @ViewBuilder
    func unifyContentPadding(skip: Bool) -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            self
        } else if skip {
            self
        } else {
            self.padding(.horizontal, 14).padding(.vertical, 12)
        }
    }
}
