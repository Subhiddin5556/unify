import SwiftUI
import WidgetKit

// The two widgets, and the timelines behind them.
//
// WidgetKit does not call an extension when it feels like redrawing: it asks
// for a *timeline* — a list of entries, each with the instant it becomes
// current — and then draws them with this process asleep. On top of that, two
// views keep themselves honest between entries without being asked:
// `Text(timerInterval:countsDown:)` and `ProgressView(timerInterval:)`, both
// drawn by the system. That is what makes the ring fill and the countdown tick
// second by second on an iPhone whose Unify was last awake at eight in the
// morning. The entries are still needed for everything beside them — the
// wording changes on the minute, and the state changes on a lesson boundary —
// and on iOS 15, which has neither of those views, they are the only thing
// moving at all.

// MARK: - Current Lesson

struct UnifyNowEntry: TimelineEntry {
    let date: Date
    let state: UnifyNowState
    let words: UnifyWords
}

struct UnifyNowProvider: TimelineProvider {

    /// How far ahead to word the minutes.
    ///
    /// Four hours covers a lesson and the gap after it. Beyond that the entries
    /// would mostly be the same picture repeated, and the reload at the end of
    /// the timeline costs one wake-up — against a daily budget iOS keeps for
    /// us, and which `reloadTimelines` from the app does not draw on.
    private static let horizon: TimeInterval = 4 * 3600

    /// WidgetKit renders a timeline eagerly, so this is a real ceiling on
    /// memory rather than a guess. Two hours of minute-by-minute entries.
    private static let maxEntries = 120

    func placeholder(in context: Context) -> UnifyNowEntry {
        UnifySample.now
    }

    func getSnapshot(in context: Context, completion: @escaping (UnifyNowEntry) -> Void) {
        let schedule = UnifySchedule.load()
        let now = Date()
        // The gallery, before the app has ever published: a widget that
        // previews as an empty black box is a widget nobody adds.
        if context.isPreview && schedule.lessons.isEmpty {
            completion(UnifySample.now)
            return
        }
        completion(
            UnifyNowEntry(date: now, state: schedule.nowState(at: now), words: schedule.words)
        )
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<UnifyNowEntry>) -> Void) {
        let schedule = UnifySchedule.load()
        let now = Date()
        let horizon = now.addingTimeInterval(Self.horizon)

        // The same `nextNowChange` the Android side arms an alarm with: a
        // minute at a time while a countdown is on screen, one entry for a
        // quiet afternoon. Asking it where the picture changes next, over and
        // over, is exactly the list of entries WidgetKit wants.
        var dates: [Date] = [now]
        var cursor = now
        while dates.count < Self.maxEntries,
              let next = schedule.nextNowChange(after: cursor),
              next < horizon {
            dates.append(next)
            cursor = next
        }

        let entries = dates.map {
            UnifyNowEntry(date: $0, state: schedule.nowState(at: $0), words: schedule.words)
        }

        // Reload as the last entry comes up — or in an hour, when there was
        // nothing to count: the payload itself may have been republished by
        // then, and the app asks for a reload whenever it is.
        let policy: TimelineReloadPolicy = dates.count > 1
            ? .after(cursor)
            : .after(now.addingTimeInterval(3600))

        completion(Timeline(entries: entries, policy: policy))
    }
}

/// **Current Lesson** — the ring, and how long is left of what you are in.
struct UnifyWidget: Widget {

    /// Matches `WidgetBridge.iOSNowKind` in Dart, which is what
    /// `WidgetCenter.reloadTimelines(ofKind:)` is given after every sync. A
    /// mismatch is silent — iOS reloads a kind nothing answers to.
    ///
    /// It is the kind this extension has always declared, through a redesign,
    /// so a widget already on somebody's home screen survives the update.
    static let kind = "UnifyWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: UnifyNowProvider()) { entry in
            UnifyNowView(entry: entry)
        }
        // The gallery's own words. Flutter's localisations cannot reach a
        // widget extension, the same way they cannot reach Android's picker.
        .configurationDisplayName("Unify · Current lesson")
        .description("The ring counts the lesson down. What's on, where, and what's next.")
        .supportedFamilies(Self.families)
    }

    /// Medium and large on the home screen — both the width of the screen,
    /// which is the shape a ring and a sentence side by side want. On iOS 16
    /// and later, the lock screen and StandBy as well, which is where a
    /// countdown to the end of a lecture is most useful: it needs no unlock to
    /// read.
    static var families: [WidgetFamily] {
        var families: [WidgetFamily] = [.systemMedium, .systemLarge]
        if #available(iOSApplicationExtension 16.0, *) {
            families.append(contentsOf: [
                .accessoryRectangular,
                .accessoryCircular,
                .accessoryInline,
            ])
        }
        return families
    }
}

// MARK: - Today's Lessons

struct UnifyTodayEntry: TimelineEntry {
    let date: Date
    let state: UnifyTodayState
    let words: UnifyWords
}

struct UnifyTodayProvider: TimelineProvider {

    /// A day. The list changes at lesson boundaries and at midnight, so the
    /// entries are few and far apart and there is no reason to stop sooner.
    private static let horizon: TimeInterval = 24 * 3600

    private static let maxEntries = 40

    func placeholder(in context: Context) -> UnifyTodayEntry {
        UnifySample.today
    }

    func getSnapshot(in context: Context, completion: @escaping (UnifyTodayEntry) -> Void) {
        let schedule = UnifySchedule.load()
        let now = Date()
        if context.isPreview && schedule.lessons.isEmpty {
            completion(UnifySample.today)
            return
        }
        completion(
            UnifyTodayEntry(date: now, state: schedule.todayState(at: now), words: schedule.words)
        )
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<UnifyTodayEntry>) -> Void) {
        let schedule = UnifySchedule.load()
        let now = Date()
        let horizon = now.addingTimeInterval(Self.horizon)

        var dates: [Date] = [now]
        var cursor = now
        while dates.count < Self.maxEntries,
              let next = schedule.nextTodayChange(after: cursor),
              next < horizon {
            dates.append(next)
            cursor = next
        }

        let entries = dates.map {
            UnifyTodayEntry(date: $0, state: schedule.todayState(at: $0), words: schedule.words)
        }
        let policy: TimelineReloadPolicy = dates.count > 1
            ? .after(cursor)
            : .after(now.addingTimeInterval(3600))

        completion(Timeline(entries: entries, policy: policy))
    }
}

/// **Today's Lessons** — the day as a list.
struct UnifyTodayWidget: Widget {

    /// Matches `WidgetBridge.iOSTodayKind` in Dart.
    static let kind = "UnifyTodayWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: UnifyTodayProvider()) { entry in
            UnifyTodayView(entry: entry)
        }
        .configurationDisplayName("Unify · Today's lessons")
        .description("The whole day, with the lesson you're in picked out and the ones behind you dimmed.")
        .supportedFamilies(Self.families)
    }

    /// The width of the screen, like the other one: a row is a time, a subject
    /// and a room, and all three want to be on one line. No circular family —
    /// a list of lessons cannot be said in a ring.
    static var families: [WidgetFamily] {
        var families: [WidgetFamily] = [.systemMedium, .systemLarge]
        if #available(iOSApplicationExtension 16.0, *) {
            families.append(.accessoryRectangular)
        }
        return families
    }
}

// MARK: - The gallery

/// What the widget gallery previews, and the only English in this target.
///
/// It is drawn before any payload exists — there is no timetable to read and no
/// student to read it for — which is the same reason Android's picker has
/// `widget_preview_*` in `strings.xml`. Everything a placed widget draws comes
/// from `app_en.arb` by way of the payload.
enum UnifySample {

    static let words = UnifyWords(
        now: "Now",
        next: "Next",
        then: "Then",
        today: "Today",
        tomorrow: "Tomorrow",
        minutesLeftOne: "1 min left",
        minutesLeftMany: "%d min left",
        minutesShort: "min",
        endingNow: "Ending now",
        untilTime: "until %s",
        firstLessonOne: "First lesson in 1 min",
        firstLessonMany: "First lesson in %d min",
        firstLessonAt: "First lesson at %s",
        breakOne: "Break \u{00b7} 1 min",
        breakMany: "Break \u{00b7} %d min",
        nextUp: "Next: %s",
        doneForToday: "Done for today \u{1F389}",
        noLessonsToday: "No lessons today",
        nothingComing: "Nothing coming up"
    )

    private static let start = Date().addingTimeInterval(-23 * 60)

    private static let running = UnifyLesson(
        startsAt: start,
        endsAt: start.addingTimeInterval(80 * 60),
        startText: "10:00",
        endText: "11:20",
        subject: "Linear Algebra",
        code: "MATH 201",
        room: "Room 204",
        teacher: nil,
        kind: nil,
        dayLabel: "Mon",
        accent: 0xFFFF_B547
    )

    private static let after = UnifyLesson(
        startsAt: start.addingTimeInterval(110 * 60),
        endsAt: start.addingTimeInterval(190 * 60),
        startText: "11:50",
        endText: "13:10",
        subject: "Data Structures",
        code: "CS 202",
        room: "Room 301",
        teacher: nil,
        kind: nil,
        dayLabel: "Mon",
        accent: 0xFF5C_B8FF
    )

    private static let earlier = UnifyLesson(
        startsAt: start.addingTimeInterval(-110 * 60),
        endsAt: start.addingTimeInterval(-30 * 60),
        startText: "08:00",
        endText: "09:20",
        subject: "Culturology",
        code: "SS 201",
        room: "Room 112",
        teacher: nil,
        kind: nil,
        dayLabel: "Mon",
        accent: 0xFF7D_DBA3
    )

    static let now = UnifyNowEntry(
        date: Date(),
        state: UnifyNowState(
            phase: .during,
            eyebrow: words.now,
            message: words.minutesLeft(57),
            subject: running.subject,
            support: "until 11:20 \u{00b7} Room 204",
            footnote: "Next: Data Structures \u{00b7} 11:50",
            accent: running.accent,
            progress: 0.29,
            span: running.span,
            countdownTo: running.endsAt,
            dialValue: "57",
            dialUnit: "min",
            isDone: false
        ),
        words: words
    )

    static let today = UnifyTodayEntry(
        date: Date(),
        state: UnifyTodayState(
            header: words.today,
            rows: [
                UnifyRow(lesson: earlier, isPast: true, isNow: false),
                UnifyRow(lesson: running, isPast: false, isNow: true),
                UnifyRow(lesson: after, isPast: false, isNow: false),
            ],
            message: ""
        ),
        words: words
    )
}
