import Foundation

// The week ahead, as the app published it, and the clock arithmetic the widgets
// do on top of it.
//
// This is the Swift half of a contract written once in Dart — see
// `lib/services/widget/widget_data.dart` — and implemented twice, here and in
// `UnifyWidgetData.kt`. Keep the three in step: the payload carries the lessons
// from midnight this morning to a week out, each with absolute instants, plus
// every word either widget can draw, and each native side decides which lesson
// is on, how much of it is left, and what follows.
//
// Nothing here holds English. `%d` becomes a count of minutes and `%s` a time
// or a subject the app has already given us; that substitution is the whole of
// the wording done on this side.

// MARK: - What the app published

struct UnifyLesson: Identifiable, Equatable {
    let startsAt: Date
    let endsAt: Date
    /// `08:00`, formatted by the app. Drawn as-is, never re-formatted: the app
    /// and its widgets must never disagree about what time a lesson is at.
    let startText: String
    let endText: String
    let subject: String
    let code: String?
    /// Already worded: `Room 204`.
    let room: String?
    let teacher: String?
    /// `Lab`, `Exam`. Nil for an ordinary lecture.
    let kind: String?
    /// `Mon`, for the days past tomorrow.
    let dayLabel: String
    /// Packed ARGB — the colour the app gives this subject.
    let accent: Int

    var id: Date { startsAt }

    func isRunning(at now: Date) -> Bool {
        now >= startsAt && now < endsAt
    }

    func hasEnded(by now: Date) -> Bool {
        endsAt <= now
    }

    func progress(at now: Date) -> Double {
        let length = max(endsAt.timeIntervalSince(startsAt), 1)
        return min(max(now.timeIntervalSince(startsAt) / length, 0), 1)
    }

    /// The span the ring fills over, guaranteed non-empty so that
    /// `ProgressView(timerInterval:)` cannot be handed a backwards range.
    var span: ClosedRange<Date> {
        startsAt...max(endsAt, startsAt.addingTimeInterval(1))
    }

    /// `Room 204 · Lab`, dropping whatever the portal did not send.
    var detail: String {
        UnifySchedule.join(room, kind)
    }

    /// `08:00–09:20`, for a row in the day's list.
    var timeRange: String { "\(startText)\u{2013}\(endText)" }
}

/// Every string either widget can draw, from `app_en.arb` by way of Dart.
struct UnifyWords: Equatable {
    var now = ""
    var next = ""
    var then = ""
    var today = ""
    var tomorrow = ""
    var minutesLeftOne = ""
    var minutesLeftMany = ""
    var minutesShort = ""
    var endingNow = ""
    var untilTime = ""
    var firstLessonOne = ""
    var firstLessonMany = ""
    var firstLessonAt = ""
    var breakOne = ""
    var breakMany = ""
    var nextUp = ""
    var doneForToday = ""
    var noLessonsToday = ""
    var nothingComing = ""

    func minutesLeft(_ minutes: Int) -> String {
        Self.plural(minutes, minutesLeftOne, minutesLeftMany)
    }

    func firstLessonIn(_ minutes: Int) -> String {
        Self.plural(minutes, firstLessonOne, firstLessonMany)
    }

    func breakOf(_ minutes: Int) -> String {
        Self.plural(minutes, breakOne, breakMany)
    }

    func firstLesson(at time: String) -> String {
        firstLessonAt.replacingOccurrences(of: "%s", with: time)
    }

    func until(_ time: String) -> String {
        untilTime.replacingOccurrences(of: "%s", with: time)
    }

    func nextUpLine(_ subject: String) -> String {
        nextUp.replacingOccurrences(of: "%s", with: subject)
    }

    private static func plural(_ count: Int, _ one: String, _ many: String) -> String {
        count == 1 ? one : many.replacingOccurrences(of: "%d", with: String(count))
    }
}

// MARK: - What the widgets draw, at one minute

/// Which of the five states the *Current Lesson* widget is in.
///
/// The house style lists them in the order a Tuesday meets them, and
/// `UnifyPhase` in `UnifyWidgetData.kt` is the same list for the same reason:
/// the two sides are meant to reach the same answer from the same payload.
enum UnifyPhase: Equatable {
    /// Nothing has started yet today, and something will.
    case before
    /// A lesson is on. The only state with an arc.
    case during
    /// Between two of today's lessons.
    case breakTime
    /// Today had lessons and they are all over.
    case done
    /// Today had none at all: a weekend, or a holiday.
    case free
}

/// What the *Current Lesson* widget draws.
///
/// Every state fills the same slots, so the views do not branch: an eyebrow, a
/// message, a subject, one supporting line and — where there is room — a
/// footnote. What changes between states is which of them are empty, and what
/// is in the middle of the ring.
struct UnifyNowState: Equatable {
    let phase: UnifyPhase
    /// NOW, NEXT, TOMORROW or a weekday. Drawn uppercase.
    let eyebrow: String
    /// `First lesson in 25 min`, `Break · 8 min`, `Done for today`. Empty while
    /// a lesson runs: the ring is saying it.
    let message: String
    /// The lesson being named. Empty when there is none to name.
    let subject: String
    /// `until 11:20 · Room 204 · Lab`, or `08:00 · Room 301`.
    let support: String
    /// `Next: Data Structures · 11:50`. The larger families only.
    let footnote: String
    /// The named subject's own colour, for the 3pt bar.
    let accent: Int
    /// 0–1 through the running lesson. Nil means the track and no arc.
    let progress: Double?
    /// The lesson's own start and end, for `ProgressView(timerInterval:)` —
    /// which fills the ring itself, with this extension asleep.
    let span: ClosedRange<Date>?
    /// What a `Text(timerInterval:countsDown:)` counts to, or nil.
    ///
    /// iOS gets to have both the app's typeface and a countdown that ticks by
    /// the second, because a WidgetKit extension can load its own fonts and
    /// `Text(timerInterval:)` is drawn by the system. Android cannot — see
    /// `UnifyCanvas` — and draws [dialValue] once a minute instead.
    let countdownTo: Date?
    /// The figure in the middle of the ring: `23`, or `08:00`, or empty.
    ///
    /// What iOS 15 shows, where the live timer does not exist, and what every
    /// state that is not counting shows on every version.
    let dialValue: String
    /// `min` under it, when [dialValue] is a count rather than a clock time.
    let dialUnit: String
    /// A full ring and a tick, rather than a number.
    let isDone: Bool
}

/// One lesson in the day's list.
struct UnifyRow: Identifiable, Equatable {
    let lesson: UnifyLesson
    /// Over. Drawn dimmed.
    let isPast: Bool
    /// On now. Drawn in amber.
    let isNow: Bool

    var id: Date { lesson.startsAt }
}

/// What the *Today's Lessons* widget draws.
struct UnifyTodayState: Equatable {
    /// TODAY, TOMORROW or a weekday — whose day this is.
    let header: String
    /// In the order they happen, including the ones already over.
    let rows: [UnifyRow]
    /// Drawn instead of the rows, when there are none anywhere.
    let message: String

    /// At most [capacity] rows, dropping the oldest finished ones first.
    ///
    /// A small widget asks for two and gets the lesson that is on and the one
    /// after it, which is the whole of what a glance at a 2×2 is for. The
    /// morning is only worth the space on a widget that has space.
    func visibleRows(_ capacity: Int) -> [UnifyRow] {
        guard capacity > 0, !rows.isEmpty else {
            return []
        }
        if rows.count <= capacity {
            return rows
        }
        let firstLive = rows.firstIndex { !$0.isPast }
        let from = min(firstLive ?? (rows.count - capacity), rows.count - capacity)
        return Array(rows[from..<(from + capacity)])
    }
}

// MARK: - The schedule

struct UnifySchedule: Equatable {
    /// In the order they happen, cancelled ones already removed by Dart, from
    /// midnight this morning to a week out.
    let lessons: [UnifyLesson]
    let words: UnifyWords

    static let empty = UnifySchedule(lessons: [], words: UnifyWords())

    /// The App Group both the app and this extension are members of.
    ///
    /// The only shared ground between two processes with separate containers,
    /// and it has to match `WidgetBridge.appGroupId` in Dart and the
    /// entitlement on both targets. When it does not, this returns
    /// [`empty`](UnifySchedule/empty) and the widgets say so rather than
    /// failing — which is also what an iPhone signed by a team with no App
    /// Group gets, and why the README says so out loud.
    static let appGroupId = "group.com.application.unify"

    /// The key Dart writes under.
    static let dataKey = "unify_widget"

    static func load() -> UnifySchedule {
        guard
            let defaults = UserDefaults(suiteName: appGroupId),
            let raw = defaults.string(forKey: dataKey),
            let data = raw.data(using: .utf8)
        else {
            return .empty
        }
        do {
            return try JSONDecoder().decode(Payload.self, from: data).schedule
        } catch {
            // A half-written payload shows an empty widget. There is nobody to
            // report to from inside a widget extension.
            return .empty
        }
    }

    // MARK: Clock

    private static let minute: TimeInterval = 60
    private static let hour: TimeInterval = 3600

    /// What the ring says at [now].
    func nowState(at now: Date, calendar: Calendar = .current) -> UnifyNowState {
        let todays = lessons.filter { calendar.isDate($0.startsAt, inSameDayAs: now) }
        let upcoming = lessons.filter { $0.startsAt > now }

        if let running = lessons.first(where: { $0.isRunning(at: now) }) {
            return during(running, after: upcoming.first, now: now, calendar: calendar)
        }

        let nextToday = todays.first { $0.startsAt > now }
        let somethingRanToday = todays.contains { $0.hasEnded(by: now) }

        if let nextToday = nextToday {
            // Between two lessons is a break; before the first one is the
            // morning. They look the same and read differently, which is the
            // whole reason the widget knows the difference.
            return waiting(
                nextToday,
                now: now,
                phase: somethingRanToday ? .breakTime : .before
            )
        }

        // Nothing more today. What the widget says now depends on whether there
        // was ever anything: a finished Tuesday and an empty Sunday are not the
        // same news.
        let done = !todays.isEmpty

        // **A finished day says one thing and stops.** The tick in a full ring
        // and "You're done for today", with nothing beside it — no TOMORROW
        // eyebrow, no next subject, no start time.
        //
        // It used to name tomorrow's first lesson here, which made the one
        // moment in the day that is genuinely finished read as another
        // countdown: the day is over and the widget was already pulling the
        // student into the next one. Tomorrow is a tap away in the app, on a
        // screen built for it, and the *Today's Lessons* widget rolls over to
        // the next day by itself with its own header saying which day that is.
        // `UnifyWidgetData.nowState` on Android ends the day identically.
        if done {
            return UnifyNowState(
                phase: .done,
                eyebrow: "",
                message: words.doneForToday,
                subject: "",
                support: "",
                footnote: "",
                accent: 0,
                progress: nil,
                span: nil,
                countdownTo: nil,
                dialValue: "",
                dialUnit: "",
                isDone: true
            )
        }

        // A free day is not a finished one, so it still points at the next
        // thing: nothing has happened today and nothing will, which on its own
        // tells a student nothing they can use.
        guard let ahead = upcoming.first else {
            return UnifyNowState(
                phase: .free,
                eyebrow: "",
                message: lessons.isEmpty ? words.nothingComing : words.noLessonsToday,
                subject: "",
                support: "",
                footnote: "",
                accent: 0,
                progress: nil,
                span: nil,
                countdownTo: nil,
                dialValue: "",
                dialUnit: "",
                isDone: false
            )
        }

        return UnifyNowState(
            phase: .free,
            eyebrow: dayEyebrow(for: ahead, now: now, calendar: calendar),
            message: words.noLessonsToday,
            subject: ahead.subject,
            // The clock time is in the middle of the ring, and a line that
            // repeated it would be the widget saying 08:00 twice.
            support: ahead.detail,
            footnote: "",
            accent: ahead.accent,
            progress: nil,
            span: nil,
            countdownTo: nil,
            dialValue: ahead.startText,
            dialUnit: "",
            isDone: false
        )
    }

    /// A lesson is on: the arc, and a countdown to the end of it.
    private func during(
        _ running: UnifyLesson,
        after: UnifyLesson?,
        now: Date,
        calendar: Calendar
    ) -> UnifyNowState {
        // Whole minutes remaining, rounded *down*: at 40 seconds to go this is
        // 0, and "0 min left" is not a thing to say to somebody packing their
        // bag. The live timer in the middle of the ring counts the seconds;
        // this is for the families that have no room for a ring.
        let minutes = Int(running.endsAt.timeIntervalSince(now) / Self.minute)
        return UnifyNowState(
            phase: .during,
            eyebrow: words.now,
            message: minutes <= 0 ? words.endingNow : words.minutesLeft(minutes),
            subject: running.subject,
            support: Self.join(words.until(running.endText), running.detail),
            // Declaration order, not reading order: Swift's memberwise
            // initialiser takes its arguments in the order the properties are
            // declared, and `dialValue`/`dialUnit` sitting above `footnote`
            // here was a compile error — `argument 'footnote' must precede
            // argument 'dialValue'`. It failed the widget target, and with it
            // the whole archive, because the Kotlin this was ported from takes
            // named arguments in any order and nothing on Linux compiles Swift.
            footnote: after.map {
                Self.join(words.nextUpLine($0.subject), nextTime(for: $0, now: now, calendar: calendar))
            } ?? "",
            accent: running.accent,
            progress: running.progress(at: now),
            span: running.span,
            countdownTo: running.endsAt,
            dialValue: String(Self.minutesUp(running.endsAt.timeIntervalSince(now))),
            dialUnit: words.minutesShort,
            isDone: false
        )
    }

    /// Waiting for a lesson today: the empty ring, counting down to the start.
    private func waiting(_ lesson: UnifyLesson, now: Date, phase: UnifyPhase) -> UnifyNowState {
        let wait = lesson.startsAt.timeIntervalSince(now)
        // Minutes up, not down: 30 seconds before a lesson is "in 1 min", not
        // "in 0 min". The hour is where a countdown stops being the useful
        // answer and the clock time starts being it.
        let minutes = max(Self.minutesUp(wait), 1)
        let counting = wait <= Self.hour

        let message: String
        if !counting && phase == .before {
            message = words.firstLesson(at: lesson.startText)
        } else if !counting {
            // A three-hour gap is not a break, and "Break · 184 min" is not a
            // sentence. The clock time in the middle of the ring says it
            // better, and the eyebrow has already said NEXT.
            message = ""
        } else if phase == .before {
            message = words.firstLessonIn(minutes)
        } else {
            message = words.breakOf(minutes)
        }

        return UnifyNowState(
            phase: phase,
            eyebrow: words.next,
            message: message,
            subject: lesson.subject,
            // The start time moves out of the supporting line when the ring or
            // the message above has already said it.
            support: counting ? Self.join(lesson.startText, lesson.detail) : lesson.detail,
            footnote: "",
            accent: lesson.accent,
            progress: nil,
            span: nil,
            countdownTo: counting ? lesson.startsAt : nil,
            // Counting: the figure and its unit. Otherwise the clock time,
            // which is a time and takes no unit. Declared after `countdownTo`,
            // so passed after it — see `during` above.
            dialValue: counting ? String(minutes) : lesson.startText,
            dialUnit: counting ? words.minutesShort : "",
            isDone: false
        )
    }

    /// The day to put on the home screen at [now]: today while any of it is
    /// still to come, and tomorrow from the moment the last lesson ends.
    ///
    /// Not "tomorrow" literally — the next day that has anything on it. On a
    /// Friday evening that is Monday, and a widget that said "Tomorrow" over
    /// Monday's lessons would be wrong in the one way a timetable must never be.
    func todayState(at now: Date, calendar: Calendar = .current) -> UnifyTodayState {
        let todays = lessons.filter { calendar.isDate($0.startsAt, inSameDayAs: now) }

        if todays.contains(where: { !$0.hasEnded(by: now) }) {
            return UnifyTodayState(
                header: words.today,
                rows: todays.map {
                    UnifyRow(lesson: $0, isPast: $0.hasEnded(by: now), isNow: $0.isRunning(at: now))
                },
                message: ""
            )
        }

        guard let ahead = lessons.first(where: { $0.startsAt > now }) else {
            // Nothing was ever published — a sign-out, or a first run — and
            // then the day has nothing to do with it.
            let message: String
            if lessons.isEmpty {
                message = words.nothingComing
            } else if todays.isEmpty {
                message = words.noLessonsToday
            } else {
                message = words.doneForToday
            }
            return UnifyTodayState(header: "", rows: [], message: message)
        }

        return UnifyTodayState(
            header: dayEyebrow(for: ahead, now: now, calendar: calendar),
            rows: lessons
                .filter { calendar.isDate($0.startsAt, inSameDayAs: ahead.startsAt) }
                .map { UnifyRow(lesson: $0, isPast: false, isNow: false) },
            message: ""
        )
    }

    // MARK: When the picture changes

    /// When the ring would next say something different, or nil when it never
    /// will again.
    ///
    /// Drives the *Current Lesson* timeline: WidgetKit is handed one entry per
    /// instant this returns. On iOS 16 and later the countdown and the arc keep
    /// themselves honest between entries — `Text(timerInterval:)` and
    /// `ProgressView(timerInterval:)` are drawn by the system, not by us — but
    /// the wording beside them still changes on the minute, and on iOS 15 the
    /// entries are the only thing moving at all. The same shape as
    /// `nextNowRedraw` on Android, where it arms an alarm instead.
    func nextNowChange(after now: Date, calendar: Calendar = .current) -> Date? {
        let nextMinute = Self.nextMinute(after: now)

        if let running = lessons.first(where: { $0.isRunning(at: now) }) {
            // The end, if it comes first: the hero has to stop saying NOW the
            // minute it stops being true.
            return min(nextMinute, running.endsAt)
        }

        guard let next = lessons.first(where: { $0.startsAt > now }) else {
            return nil
        }
        if next.startsAt.timeIntervalSince(now) <= Self.hour {
            return min(nextMinute, next.startsAt)
        }
        // Never earlier than the next minute: an hour before a lesson can
        // already be in the past — half past eleven at night, with something at
        // a quarter past midnight — and a timeline entry dated in the past is
        // an entry WidgetKit has already passed. Midnight is when such a lesson
        // becomes today's, the phase changes and the eyebrow stops saying
        // TOMORROW, and a minute is how precisely that needs catching.
        let anHourBefore = next.startsAt.addingTimeInterval(-Self.hour)
        return max(min(anHourBefore, Self.midnight(after: now, calendar: calendar)), nextMinute)
    }

    /// And when the day's list would.
    ///
    /// Far less often: a list of time ranges counts nothing down. It changes
    /// when a lesson starts or ends — the highlight moves, a row dims — when
    /// the day's last lesson ends and tomorrow takes over, and at midnight,
    /// when the header changes word.
    func nextTodayChange(after now: Date, calendar: Calendar = .current) -> Date? {
        let midnight = Self.midnight(after: now, calendar: calendar)
        let boundary = lessons
            .flatMap { [$0.startsAt, $0.endsAt] }
            .filter { $0 > now }
            .min()
        guard let boundary = boundary else {
            // Nothing left to react to, but the header still has to change word
            // at midnight — unless there is nothing to put a header on.
            return lessons.contains { $0.startsAt > now } ? midnight : nil
        }
        return min(boundary, midnight)
    }

    // MARK: Wording

    /// TOMORROW for tomorrow, the weekday for anything further out.
    private func dayEyebrow(for lesson: UnifyLesson, now: Date, calendar: Calendar) -> String {
        if calendar.isDate(lesson.startsAt, inSameDayAs: now) {
            return words.next
        }
        if isTomorrow(lesson.startsAt, after: now, calendar: calendar) {
            return words.tomorrow
        }
        return lesson.dayLabel
    }

    /// `11:50`, or `Tomorrow 08:00` when the next lesson is not today's.
    private func nextTime(for lesson: UnifyLesson, now: Date, calendar: Calendar) -> String {
        if calendar.isDate(lesson.startsAt, inSameDayAs: now) {
            return lesson.startText
        }
        let label = isTomorrow(lesson.startsAt, after: now, calendar: calendar)
            ? words.tomorrow
            : lesson.dayLabel
        return "\(label) \(lesson.startText)"
    }

    /// Through the calendar, not by adding 86,400 seconds: a day is 23 or 25
    /// hours wherever the clocks move, and "tomorrow" is a date rather than a
    /// duration. The Kotlin side asks `LocalDate.plusDays(1)` for the same
    /// reason.
    private func isTomorrow(_ date: Date, after now: Date, calendar: Calendar) -> Bool {
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: now) else {
            return false
        }
        return calendar.isDate(date, inSameDayAs: tomorrow)
    }

    /// `until 11:20 · Room 204`, skipping whatever is empty.
    static func join(_ parts: String?...) -> String {
        parts.compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " \u{00b7} ")
    }

    /// Whole minutes in [seconds], rounded **up**, never below zero.
    ///
    /// Up rather than down, because this is what goes in the middle of the ring
    /// and the app's own ring rounds up: thirty seconds before a lesson is
    /// "1 min", not "0 min", and thirty seconds before the end of one is still
    /// a minute of it. `UnifyWidgetData.minutesUp` is the same arithmetic.
    static func minutesUp(_ seconds: TimeInterval) -> Int {
        Int(ceil(max(seconds, 0) / minute))
    }

    private static func nextMinute(after now: Date) -> Date {
        Date(timeIntervalSince1970: (floor(now.timeIntervalSince1970 / minute) + 1) * minute)
    }

    /// The next local midnight after [now], through the calendar.
    private static func midnight(after now: Date, calendar: Calendar) -> Date {
        let start = calendar.startOfDay(for: now)
        return calendar.date(byAdding: .day, value: 1, to: start)
            ?? start.addingTimeInterval(24 * hour)
    }
}

// MARK: - Decoding

private extension UnifySchedule {
    /// The payload's own shape, kept private so the rest of the widget never
    /// sees epoch milliseconds.
    struct Payload: Decodable {
        let lessons: [LessonPayload]
        let words: WordsPayload?

        var schedule: UnifySchedule {
            UnifySchedule(
                lessons: lessons.compactMap(\.lesson).sorted { $0.startsAt < $1.startsAt },
                words: words?.words ?? UnifyWords()
            )
        }
    }

    struct LessonPayload: Decodable {
        let start: Double
        let end: Double
        let startText: String?
        let endText: String?
        let subject: String?
        let code: String?
        let room: String?
        let teacher: String?
        let kind: String?
        let day: String?
        let accent: Int?

        var lesson: UnifyLesson? {
            guard start > 0, end > start else {
                return nil
            }
            return UnifyLesson(
                startsAt: Date(timeIntervalSince1970: start / 1000),
                endsAt: Date(timeIntervalSince1970: end / 1000),
                startText: startText ?? "",
                endText: endText ?? "",
                subject: subject ?? "",
                code: code,
                room: room,
                teacher: teacher,
                kind: kind,
                dayLabel: day ?? "",
                // Amber, if a payload ever arrives without one.
                accent: accent ?? 0xFFFF_B547
            )
        }
    }

    struct WordsPayload: Decodable {
        let now: String?
        let next: String?
        let then: String?
        let today: String?
        let tomorrow: String?
        let minutesLeftOne: String?
        let minutesLeftMany: String?
        let minutesShort: String?
        let endingNow: String?
        let untilTime: String?
        let firstLessonOne: String?
        let firstLessonMany: String?
        let firstLessonAt: String?
        let breakOne: String?
        let breakMany: String?
        let nextUp: String?
        let doneForToday: String?
        let noLessonsToday: String?
        let nothingComing: String?

        var words: UnifyWords {
            UnifyWords(
                now: now ?? "",
                next: next ?? "",
                then: then ?? "",
                today: today ?? "",
                tomorrow: tomorrow ?? "",
                minutesLeftOne: minutesLeftOne ?? "",
                minutesLeftMany: minutesLeftMany ?? "",
                minutesShort: minutesShort ?? "",
                endingNow: endingNow ?? "",
                untilTime: untilTime ?? "",
                firstLessonOne: firstLessonOne ?? "",
                firstLessonMany: firstLessonMany ?? "",
                firstLessonAt: firstLessonAt ?? "",
                breakOne: breakOne ?? "",
                breakMany: breakMany ?? "",
                nextUp: nextUp ?? "",
                doneForToday: doneForToday ?? "",
                noLessonsToday: noLessonsToday ?? "",
                nothingComing: nothingComing ?? ""
            )
        }
    }
}
