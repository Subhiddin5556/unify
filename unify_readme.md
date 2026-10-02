# Unify v1.1

*Know what's now. Know what's next.*

> **Claude Code, read this first.** This README is the full product and design spec for Unify v1.1. Read the whole file before writing any code. Build in the order of the phases in section 13, keep the app runnable after every phase, and commit after each one. When something isn't specified, make the choice a top Apple design and engineering team would make, and record it in `CLAUDE.md`. If you need something only the owner can provide (Supabase or Firebase keys), keep building in demo mode and write the exact setup steps into `START.md` instead of stopping. Never delete or overwrite this README. If `flutter create` wants to write a README, keep this one.

---

## 1. What Unify is

Unify is an Android app that gives every student at the university a beautiful timetable that is always up to date. The admin publishes the timetable. Students join their group by typing a short course code, with no accounts and no passwords. From then on Unify shows what's happening now, what's next, and what tomorrow looks like. It reminds students in the evening and before each class, and alerts them immediately when something changes.

It is one app for everyone. A course code opens the student experience. The admin's private code, typed into the same field, opens the admin panel, where the timetable is imported, edited and published.

## 2. Scope

**In v1.1**
- Join with a course code; pick a subgroup if the group has subgroups.
- Today screen (Now/Next hero card and a day timeline), Week screen (Mon–Sat), lesson details.
- Odd/even weeks, subgroups, semester dates, holidays, bell schedule.
- One-day changes (cancelled, room, time, teacher, extra class), shown clearly everywhere.
- Updates feed (announcements and changes).
- Notifications: an evening summary of tomorrow, before-class reminders, and instant push messages for changes and announcements.
- Offline mode.
- Android home screen widget.
- Admin panel:
  - courses and codes;
  - timetable editor ("only this date" / "every week");
  - import from Excel, CSV or Google Sheets with checking and preview;
  - one-day changes and announcements;
  - version history with restore;
  - semester, holidays and bell schedule;
  - change admin code.
- Demo mode that runs with zero setup.
- Logo, app icon, splash screen, and `START.md`.

**Later.** Don't build these now, but don't make them hard to add: exams and deadlines, teacher contacts, campus map, Google Calendar export, teacher view, several admins with roles, "report a mistake", joining by QR code, reading a timetable photo or PDF with AI, iPhone version, more languages.

## 3. Decisions and assumptions

- **Platform:** Android first, built with Flutter so an iPhone version is possible later.
- **Backend:** Supabase (Postgres, Auth, Row Level Security, Edge Functions). **Push:** Firebase Cloud Messaging.
- **One course code = one student group** (e.g. "Computer Science · Year 2 · Group A"). A group may have subgroups 1 and 2 (labs, languages).
- **Time:** 24-hour clock. All times are local wall-clock times in the device time zone. Weeks start on Monday. Saturday is supported. Sunday appears only if it has lessons.
- **Language:** English UI, but every string goes through Flutter localization (ARB files) from day one.
- **Always dark.** There is no light theme at all.
- **Identity:** app name "Unify", version `1.1.0+1`, application ID `com.unify.app`. The ID is a placeholder; the owner may change it before publishing.

---

## 4. Design system

This is the most important section. Unify must look and feel like Apple's own team designed it: calm, precise and quietly confident. It must never look like a generated template. When in doubt, choose less: fewer colors, fewer borders, fewer effects, more space.

### 4.1 Principles

Content is the hero, so the subject and the time are always the biggest things on screen. Hierarchy comes from size, weight and opacity, not from adding colors. Color always means something: amber is *now*, blue is *next*. Text is left-aligned, spacing is generous, and everything sits on the grid. Small details carry the quality: numbers that don't jump, continuous corners, spring motion, and haptics that confirm actions.

### 4.2 Color

Two brand colors, each with exactly one job:

| Token | Hex | Use |
|---|---|---|
| `now` (Amber) | `#FFB547` | What's happening now or today: current class, progress ring, "now" line, today's date, primary buttons in student mode |
| `next` (Blue) | `#5CB8FF` | What's coming: next class, tomorrow, links, info badges. Also every primary action in admin mode |

Neutrals (Apple-style dark):

| Token | Value | Use |
|---|---|---|
| `bg` | `#000000` | True black background (perfect on OLED) |
| `surface` | `#1C1C1E` | Cards, lesson rows, list groups |
| `surfaceRaised` | `#2C2C2E` | Sheets, inputs, selected states |
| `surfaceHighest` | `#3A3A3C` | Pressed states, inactive toggles |
| `hairline` | `#FFFFFF` at 8% | 1px separators and outlines |
| `textPrimary` | `#F5F5F7` | Main text |
| `textSecondary` | `#EBEBF5` at 60% | Details and meta text |
| `textTertiary` | `#EBEBF5` at 30% | Hints, past lessons |
| `danger` | `#FF453A` | Only for "Cancelled" and destructive actions |

Rules:
- Text on amber or blue filled buttons is black. Use at most one filled button per screen.
- Tinted chips use the brand color at 14% opacity as the background and the full brand color for text.
- Amber and blue never appear in the same gradient anywhere except the logo.
- **Subject colors:**
  - Every subject gets a stable color (from a hash of its name) from this muted set: `#FFB547 #5CB8FF #7DDBA3 #FF8A80 #FFD86B #6ED3CF #F59EC4 #B8C4D6`.
  - Use it only as a 3px bar on lesson rows and a 6px dot. Never use it for backgrounds or text.
- **Ambient light:**
  - Only on Today, add a very soft radial glow behind the header, at most 18% opacity.
  - It is amber from 06:00 to 17:59 and blue from 18:00 to 05:59.
  - Admin mode is always blue.

### 4.3 Typography

Apple's SF Pro is licensed only for Apple platforms and cannot be shipped in an Android app.
- Use **Inter** for text and **Inter Display** for 20px and larger. Inter is the closest open-source match; use it the way Apple uses SF.
- Bundle the font files from the official Inter release (SIL Open Font License) in `assets/fonts/`.
- Never download fonts at runtime.

| Style | Size / line height | Weight | Family |
|---|---|---|---|
| largeTitle | 34 / 41 | 700 | Inter Display |
| title1 | 28 / 34 | 700 | Inter Display |
| title2 | 22 / 28 | 700 | Inter Display |
| title3 | 20 / 25 | 600 | Inter Display |
| headline | 17 / 22 | 600 | Inter |
| body | 17 / 22 | 400 | Inter |
| callout | 16 / 21 | 400 | Inter |
| subheadline | 15 / 20 | 400 | Inter |
| footnote | 13 / 18 | 400 | Inter |
| caption1 | 12 / 16 | 500 | Inter |
| caption2 | 11 / 13 | 500 | Inter |
| countdown | 44 / 48 | 600 | Inter Display, tabular figures |

- **Tracking** tightens as size grows. Use Inter's dynamic metrics: `letterSpacing = size × (−0.0223 + 0.185 × e^(−0.1745 × size))`. That gives about −0.74 at 34px, −0.22 at 17px and 0 at 12px. Inter Display is already tighter, so check titles visually and use about half that value if they look cramped.
- Every time, date, countdown and room number uses tabular figures (`FontFeature.tabularFigures()`) so digits never jump around.
- **Eyebrow labels:**
  - Which ones: NOW, NEXT, TOMORROW and ADMIN in their brand color, and the date on Today in secondary text.
  - Style: caption1, weight 600, uppercase, +0.6 letter spacing.
  - Eyebrows are the only uppercase text in the app.
- System text scaling up to 1.3× must never clip or overlap.

### 4.4 Layout, shape and depth

- 4pt grid. Spacing tokens: 4, 8, 12, 16, 20, 24, 32, 40, 56. Screen side margins: 20.
- **Corners:**
  - Use continuous "squircle" corners everywhere.
  - Use Flutter's `RoundedSuperellipseBorder` if the installed Flutter version has it. Otherwise use the `figma_squircle` package with smoothing 0.6.
  - Radii: 10 chips, 14 inputs and code boxes, 18 buttons, 22 cards, 28 sheet tops.
- Primary buttons are 56 tall and full width, with the label in headline weight.
- **Depth:**
  - No drop shadows. Separate things with surface steps and 1px hairlines.
  - Background blur (sigma about 24 over `surface` at 72%) is allowed only on the tab bar, sheets and the collapsed top bar.
- **iOS-style patterns:**
  - large titles that collapse into a small centered title on scroll;
  - a translucent bottom tab bar;
  - bottom sheets with a grabber;
  - grouped inset lists for settings.
- Touch targets are at least 48dp.

### 4.5 Motion and haptics

- **Movement:** use spring physics, never linear and never cartoon-bouncy. Typical feel is about 350ms; sheets about 450ms.
- **Press feedback:** scale to 0.97 with a slight dim, then release with a spring. No Material ripples anywhere.
- **Page transitions:** iOS-style (`CupertinoPageTransitionsBuilder`). The Android system back gesture must still work.
- **List entry:** a subtle staggered fade with an 8px rise (30ms stagger), on first load only, never on every rebuild.
- **Ring and countdown:** the progress ring and countdown animate smoothly between updates. Digits change with a soft roll or crossfade.
- **Haptics:**
  - selection tick on day changes and segmented controls;
  - light impact on primary buttons;
  - medium impact on success (code accepted, timetable published);
  - heavy impact on errors.
- If the system "remove animations" setting is on, use simple fades only.

### 4.6 Icons, illustrations and words

- One icon family: **Phosphor**, Regular weight, with Fill for the selected tab, at 22–24dp. Never mix icon sets. No emoji anywhere in the UI.
- **Illustrations:**
  - Empty and holiday states use small custom illustrations drawn in code, using only white and the two brand colors.
  - Examples: a crescent moon with two stars for "no classes tomorrow", a low sun arc for a free day.
- **Copy** is short, warm and human, in sentence case:
  - Examples: "No classes tomorrow. Sleep in." · "Physics starts in 12 min · Room 204" · "Room changed: 204 → 311".
  - Never "Oops!", never exclamation marks, never raw error messages.

### 4.7 Never do — this is what makes apps look AI-generated

- Purple, indigo or violet anything. Rainbow or multi-color gradients. Gradient text.
- Glows, neon shadows, drop shadows, glassmorphism on everything.
- **The stock Material look:**
  - Don't use: default AppBar, FAB, elevated cards, ripples, Material switches, Material date/time pickers, SnackBars.
  - Instead: build custom components, or use Cupertino ones themed to this system (for example `CupertinoSwitch` in amber or blue, and dark Cupertino pickers).
- Emoji as icons, clip-art, stock illustrations.
- Centered paragraphs, borders around everything, mixed corner radii, tiny low-contrast text.
- Dashboards full of charts and stat tiles that mean nothing.
- Placeholder content like "Lesson 1 / Teacher 1" or lorem ipsum. Demo data must look real.

### 4.8 Quality bar

- Each screen must hold up next to Apple's Calendar, Reminders, Weather and Fitness apps. If a screen looks like a template, redesign it before moving on.
- The app must be smooth on a mid-range Android phone, with no jank while scrolling, swiping between days or opening sheets. Keep per-second clock updates inside the small widgets that need them, never whole screens.
- Build a **Design Gallery** screen (demo mode only) that shows every component in every state, for review.

---

## 5. Logo and app icon

**Concept: "Two lights, one U."** A bold U drawn as one thick stroke with round ends. The left arm is amber (now) and the right arm is blue (next). Where they meet at the bottom, the two colors blend into white light: two parts becoming one, which is exactly what "Unify" means.

Exact master artwork (1024 × 1024):

```svg
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <defs>
    <radialGradient id="bg" cx="512" cy="0" r="760" gradientUnits="userSpaceOnUse">
      <stop offset="0" stop-color="#17171B"/>
      <stop offset="1" stop-color="#000000"/>
    </radialGradient>
    <linearGradient id="light" x1="252" y1="0" x2="772" y2="0" gradientUnits="userSpaceOnUse">
      <stop offset="0" stop-color="#FFB547"/>
      <stop offset="0.3" stop-color="#FFB547"/>
      <stop offset="0.5" stop-color="#FFFFFF"/>
      <stop offset="0.7" stop-color="#5CB8FF"/>
      <stop offset="1" stop-color="#5CB8FF"/>
    </linearGradient>
  </defs>
  <rect width="1024" height="1024" fill="url(#bg)"/>
  <path d="M327 320 V505 A185 185 0 0 0 697 505 V320"
        fill="none" stroke="url(#light)" stroke-width="150" stroke-linecap="round"/>
</svg>
```

Deliverables:
- **Source files:** `brand/logo-mark.svg` (the mark only, transparent background) and `brand/app-icon.svg` (the master above).
- **Android adaptive icon:**
  - background layer: black;
  - foreground layer: the mark as a VectorDrawable, scaled to about 88% so it sits inside the 66dp safe zone;
  - monochrome layer: the mark in solid white, for Android 13+ themed icons;
  - plus legacy PNG mipmaps.
- **Play Store icon:** `brand/play-store-icon-512.png` as a full square. Google Play applies the rounding.
- **Splash screen:** use `flutter_native_splash`. Black background, the mark centered inside the Android 12+ splash safe area, no text.
- **Wordmark:** lowercase "unify" in Inter Display Bold, about −3% tracking, `#F5F5F7`. It appears under the mark on the welcome screen.
- **In-app animated mark:**
  - Also implement the mark as a `CustomPainter` with the same geometry and gradient shader, so the welcome screen can draw it.
  - The draw starts at the top of the left arm and ends at the top of the right arm, about 900ms, ease-out.
  - Then the wordmark fades up.
- **Preview sheet:** `brand/preview.png` showing the icon at 192, 96, 48 and 24px, and inside circle, squircle and rounded-square masks, to confirm it reads well when small.
- **Optional alternatives** in `brand/alternatives/` for the owner to compare. Ship concept A unless the owner chooses otherwise.
  - **B, "Open ring":** a thick ring with a gap at the top forming a U. The arc is amber and ends in a blue dot, like a progress knob.
  - **C, "Two pillars":** two rounded capsules (amber and blue) joined by a white rounded base.
- Rasterize SVGs with whatever tool is available (resvg, rsvg-convert, cairosvg or sharp).

---

## 6. Screens and flows

### 6.1 Welcome and code entry (everyone)

- **Opening:** true black background. The logo draws itself and the wordmark fades in. Then:
  - "Enter your course code" (title2);
  - "Your admin shares this with your group." (subheadline, secondary).
- **Code boxes:**
  - Six boxes in `surfaceRaised`. The active box is outlined 1.5px in amber. Characters are Inter Display 26 semibold with tabular figures.
  - Input is uppercased automatically, pasting works, and spaces and dashes are ignored.
- **Hidden admin path:** if more than 6 characters are typed, the six boxes smoothly merge into one wide field that holds up to 32 characters. Students never notice it exists.
- **Continue button:** enabled at 6 or more characters. There is no auto-submit, because admin codes are longer.
- **Wrong code:**
  - The boxes shake with a spring, an error haptic plays, and the message reads "That code doesn't match any course."
  - When rate-limited: "Too many tries. Try again in 15 minutes."
- **Course code accepted:**
  - The boxes fill amber one by one, 40ms apart, and a checkmark draws itself.
  - Then: subgroup picker (only if the course has subgroups) → notifications intro screen with a mini preview of the evening summary → Android permission prompt → Today.
- **Admin code accepted:**
  - A blue wash spreads from the field across the screen, an ADMIN pill appears, and the admin dashboard opens.
  - Admin mode stays on until "Exit admin mode".

### 6.2 Student app

Tabs: **Today · Week · Updates · Settings**

**Today**
- **Header:** the date as an eyebrow ("FRIDAY, 2 OCTOBER"), the large title "Today", and a small "Week 6 · Even" pill. The pill is shown only if the course has odd/even lessons.
- **Hero card** (three states):
  - *During a class:*
    - eyebrow NOW and the subject in title1;
    - details like "10:30–11:50 · Room 204 · Lecture";
    - a 64px progress ring (6px amber stroke on a 10% white track) with the minutes left in its center.
  - *Between classes:* eyebrow NEXT, the subject, details, and a large countdown like "in 25 min".
  - *After the last class:* "You're done for today" plus tomorrow's first class.
- **Day timeline:**
  - Each row has a time column (start above end, tabular), a 3px subject-color bar, the subject (headline) and details (subheadline, secondary).
  - Breaks appear as a quiet line, for example "20 min break".
  - Past lessons fade to 40%.
  - A thin amber "now" line with a dot moves down the list.
- **Changes:**
  - Cancelled lessons are struck through, with a "Cancelled" label and the admin's note.
  - A changed room, time or teacher shows an amber chip with old → new.
- **Tomorrow card:** eyebrow TOMORROW, then "4 classes · first at 08:00 · Linear Algebra". Tapping it opens Week on tomorrow.
- **Special states,** each with its illustration: holiday (with its name), weekend, no classes, semester not started, semester ended.
- **Refresh:** pull down to refresh, with a small custom indicator (no Material spinner).

**Week**
- **Day strip:**
  - Mon–Sat, plus Sun only if needed, with dates.
  - Today's date number is amber, and days with changes get a small dot.
  - The selected day sits in a `surfaceRaised` pill.
- **Swiping:** swipe left or right between days, with a selection haptic.
- **Rows:** the same lesson rows as Today.

**Lesson sheet.** Tap any lesson to see:
- the subject (title2) and a type chip;
- the time, room and building, teacher, and notes;
- any change for that date, with the admin's note.

**Updates.** Announcements and timetable changes in one feed, newest first, with a blue dot for unread items. Tapping a change opens that day.

**Settings** (grouped inset list):
- course name and "Leave course";
- subgroup;
- Daily summary: on/off and time, default 20:00;
- Before class: on/off, with 5, 10, 15 or 30 minutes, default 10;
- "Send a test notification";
- "Notifications not arriving?" (battery help);
- About: version and the tagline.

### 6.3 Admin panel

Same app and components, but `next` blue is the primary color and the header shows an ADMIN pill. Tabs: **Dashboard · Timetable · Courses · More**

- **Dashboard:**
  - Shows the last published time, the number of courses, and students active in the last 30 days.
  - Quick actions: Import timetable, One-day change, New announcement, Preview as student.
  - A recent-activity list. No charts.
- **Timetable editor:**
  - Choose a course and you get the same Week view students see, but editable.
  - Tap a lesson to edit it in a sheet.
  - "+" adds a lesson; a bell-period picker fills in the times, and custom times are allowed.
  - Long-press a lesson to duplicate it to other days or delete it.
  - **"Only this date" vs "Every week":**
    - When editing a lesson opened from a specific date, ask in an iOS-style action sheet: **"Only Tue, 13 Oct"** or **"Every week"**.
    - "Only" creates a one-day change. "Every week" edits the weekly timetable.
- **One-day change** (the fast path for urgent news):
  - Pick course → date → lesson.
  - Choose Cancel, Change room, Change time, Change teacher or Add extra class.
  - Add an optional note, then "Publish & notify". It goes live immediately.
- **Courses:**
  - A list showing each course's short name, join code and number of students.
  - **Creating a course:** enter a short name and title, and mark whether it has subgroups.
    - A 6-character join code is generated from `ABCDEFGHJKMNPQRSTUVWXYZ23456789`, which has no look-alike characters.
    - The admin may instead set a custom 6-character code.
  - Other actions: copy or share the code, regenerate it (the old code stops working, but joined students stay), archive the course.
- **Import:** see section 8.
- **Announcements:** a title, a message, and an audience (everyone or selected courses). Sending it pushes a notification and adds it to Updates.
- **More:**
  - Semester: name, start, end, and which parity week 1 is.
  - Holidays and bell schedule.
  - History: past versions, with restore.
  - Google Sheets link and "Get template".
  - Change admin code and Exit admin mode.
- **Preview as student:** opens any course's Today and Week exactly as a student sees them.

### 6.4 Home screen widget

- Native Android (Kotlin + Jetpack Glance), fed from Flutter through `home_widget`.
- **Sizes:**
  - Small (2×1): the NOW/NEXT eyebrow, the subject, and "Room 204 · 10:30".
  - Medium (4×2): the next three lessons, or tomorrow's first lesson once today is done.
- **Look:** black background, continuous corners, the same colors. Widgets generally can't use bundled fonts, so use the system sans-serif with matching sizes and weights.
- **Behavior:** refreshes after every sync and at lesson start and end times. Tapping it opens Today.

---

## 7. How timetable data works

The timetable has two layers. The **weekly timetable** holds lessons that repeat every week, optionally only on odd or even weeks and optionally only for one subgroup. **One-day changes** override a single date: a lesson is cancelled, a lesson is modified (room, time, teacher or subject), or an extra lesson is added. Around these sit the **semester** (start and end dates, week parity), the **holidays** and the **bell schedule**.

To show any date, the app runs one pure, fully tested function, `resolveDay(course, subgroup, date, data)`:

1. Outside the semester → "not started" or "ended" state. Inside a holiday → holiday state.
2. Take the weekly lessons for that weekday:
   - their parity is "all" or this week's parity, and
   - their subgroup is "all" or the student's subgroup.
3. Apply that date's changes:
   - cancelled lessons stay but are marked as cancelled;
   - modified lessons show the new values and remember the old ones;
   - extra lessons are added.
4. Sort by start time.

The same function feeds the screens, the widget and the reminder planner, so they can never disagree.

**Week parity.** Week 1 is the week (Monday–Sunday) that contains the semester start date. Odd weeks are 1, 3, 5 and so on. The admin can flip this if the university counts the other way.

---

## 8. Uploading and editing the timetable

There are three ways to get timetable data in. All of them end in the same safe flow: **check → preview → publish**.

1. **File import** (.xlsx or .csv) from the admin panel, using the Android file picker (Downloads, Google Drive, messenger apps).
2. **Google Sheets sync:**
   - The admin pastes the sheet's "Publish to web → CSV" link once. After that, updating is one tap on "Sync now".
   - Google can take a few minutes to refresh a published sheet after edits; say so in the UI.
3. **In-app editing** for single lessons and one-day changes (section 6.3).

**Template — one row is one weekly lesson.** Headers are case-insensitive, columns can be in any order, and blank rows are ignored.

| Column | Required | Example | Allowed values |
|---|---|---|---|
| course | yes | CS-2A | an existing course short name (case-insensitive) |
| day | yes | Monday | Monday–Sunday, Mon–Sun, or 1–7 |
| start | yes | 08:00 | 24h time; also accept 8:00 and 8.00 |
| end | yes | 09:20 | must be after start |
| subject | yes | Linear Algebra | text |
| type | no | Lecture | Lecture, Seminar, Lab, Practice, Other (default Lecture) |
| room | no | 204 | text |
| building | no | Main | text |
| teacher | no | Dr. Lee | text |
| week | no | all | all, odd, even (default all) |
| subgroup | no | all | all, 1, 2 (default all) |
| notes | no | Bring a laptop | text |

**Checking**
- **Errors block publishing:**
  - a missing required value;
  - an unknown day or a bad time;
  - an end time that isn't after the start time;
  - an invalid week or subgroup value;
  - an unknown course, unless the admin taps "Create these courses".
- **Warnings don't block:** overlapping lessons in the same course, day, week and subgroup; lessons longer than 4 hours; duplicate rows; times that don't match the bell schedule.
- Every message names the row in plain English, for example: "Row 14: end time 09:20 is before start time 10:00."

**Preview** (per course)
- Shows what was added, what changed (before → after), what was removed, and how many lessons are unchanged.
- Lessons are matched by day + start time + week + subgroup. The same slot with different details counts as "changed".
- One-day changes that point to removed lessons are listed as "will be removed".

**Publish**
- Courses in the file are fully replaced by the file's lessons. Courses not in the file are untouched.
- Publishing happens in one database transaction (an RPC) and saves a version.
- "Notify students" is on by default. It sends one push per affected course: "Your timetable was updated", with a one-line summary.

**History.** Every publish and edit saves a version: the time, a summary, and a snapshot of the affected courses. "Restore" re-publishes a snapshot through the same check → preview → publish flow.

**Template files** (create these):
- `templates/unify-timetable-template.xlsx`: a header row, three example rows, and a second sheet named "How to fill" that explains every column.
- `templates/sample-timetable.csv`: realistic data for three courses, including subgroups and odd/even lessons, for testing.
- The admin panel's "Get template" button shares the .xlsx file.

---

## 9. Notifications

| Type | Delivered by | Default |
|---|---|---|
| Evening summary of tomorrow | Local scheduled notification | On, 20:00 |
| Before-class reminder | Local scheduled notification | On, 10 min before |
| Timetable changes | Push (FCM topic of the course) | On (can be muted in Android settings) |
| Announcements | Push (course topics or `all`) | On (can be muted in Android settings) |

- **Channels:** three Android channels: "Daily summary", "Class reminders", "Changes & announcements".
- **Example texts:** "Tomorrow: 4 classes, first at 08:00 · Linear Algebra, Room 204" · "Physics in 10 min · Room 204" · "Cancelled: Physics tomorrow at 10:30" · "Room changed: Physics → 311 on Tue, 13 Oct". Tapping a notification opens the right day or lesson.
- **Permissions:**
  - Show a custom explainer screen before the Android 13+ notification prompt.
  - Ask for exact-alarm permission with a clear reason, and fall back to inexact alarms if it's refused.
  - Add a "Notifications not arriving?" screen with step-by-step battery settings for Xiaomi, Samsung, Huawei, Oppo/Realme, Vivo and others, and a button that opens the right settings page.
- **Always correct:**
  - On every sync (app open or resume, push received, or a background task about every 6 hours), cancel and re-plan all local notifications for the next 7 days from the latest data.
  - The planner is a pure, unit-tested function built on `resolveDay`, so reminders never mention a cancelled lesson.
- **Push:**
  - After joining, the device subscribes to the FCM topics `course_<courseId>` and `all`. It unsubscribes when leaving the course.
  - Pushes are sent by a Supabase Edge Function called `notify`. It accepts calls only from admins and uses FCM HTTP v1 with a service account stored in Supabase secrets.
  - Every push carries data (type, courseId, date), so the app can refresh and open the right screen.
- **Works without Firebase:** the app must work fully without Firebase configured; push is simply off. This matters for demo mode and first tests.

---

## 10. Architecture

**Suggested stack.** Use current stable versions. If something is deprecated, use the best maintained alternative and note it in `CLAUDE.md`.
- Flutter (latest stable), Riverpod for state, go_router for navigation, strict lints.
- `supabase_flutter`; `firebase_core` + `firebase_messaging`.
- `flutter_local_notifications` + `timezone` + `flutter_timezone`; `workmanager`; `home_widget`.
- Offline cache: `drift` (SQLite) or `hive_ce`.
- Import: `file_picker`, `excel`, `csv`, `http`.
- UI: `phosphor_flutter`, `flutter_svg`, `flutter_native_splash`. Localization with gen-l10n + `intl`.

**Principles**
- **Repositories:** each repository interface has two implementations, Supabase and Demo.
  - Demo is in-memory, with realistic data generated relative to the current date so Now and Next states are always visible.
  - `--dart-define=UNIFY_DEMO=true` selects Demo.
- **Offline-first:**
  - Render from the local cache immediately, then sync in the background.
  - Show a quiet "Offline · updated 2 h ago" when there's no connection.
  - Admin editing requires a connection.
- **Config:**
  - `env/dev.json` (gitignored) holds `SUPABASE_URL` and `SUPABASE_ANON_KEY` (the publishable key). Use it with `--dart-define-from-file=env/dev.json`.
  - Commit `env/dev.example.json`.
  - Never put the service-role key or the admin code in the app or the repository.
- **Clean code:** small widgets, no file over about 400 lines, domain logic separate from UI, no leftover TODOs.

**Suggested structure**
```
lib/
  app/        router, shell, theme
  design/     tokens, typography, components, illustrations, logo painter
  domain/     models, resolveDay, week parity, reminder planner, import parser/validator/diff
  data/       repositories (supabase + demo), cache, sync
  features/   onboarding, today, week, updates, settings,
              admin/{dashboard, editor, changes, courses, import, announcements, more}
  services/   notifications, push, background, widget bridge
android/      app + Glance widget (Kotlin)
supabase/     migrations/, functions/notify/, seed.sql, tests/
templates/    xlsx template, sample csv
brand/        logo, icons, previews
test/         unit and widget tests
env/          dev.example.json
```

---

## 11. Database and security (Supabase)

| Table | Key columns |
|---|---|
| `courses` | id, short_name (unique, e.g. CS-2A), title, join_code (unique, 6 characters), has_subgroups, archived, updated_at |
| `semesters` | id, name, start_date, end_date, week1_is_odd, is_current |
| `holidays` | id, semester_id, name, start_date, end_date |
| `bell_periods` | number, start_time, end_time |
| `lessons` | id, course_id, weekday (1–7), start_time, end_time, subject, type, room, building, teacher, week (all/odd/even), subgroup (0 = all, 1, 2), notes |
| `lesson_changes` | id, course_id, date, lesson_id (null for extra lessons), kind (cancelled/modified/extra), new_* fields (nullable), note, created_at |
| `announcements` | id, title, body, course_ids (null = everyone), created_at |
| `timetable_versions` | id, created_at, summary, course_ids, snapshot (jsonb) |
| `memberships` | user_id, course_id, subgroup, joined_at, last_seen_at |
| `admins` | user_id, created_at |
| `app_settings` | admin-only key/values (e.g. the Google Sheets link) |
| `private.admin_secret` | admin code hash (bcrypt via pgcrypto), in a schema not exposed to the API |
| `private.code_attempts` | user_id, ip, code_length, success, created_at |

**Security rules**
- Every device signs in with Supabase anonymous sign-in, which is invisible to the user.
- **Privacy:** no names, emails or phone numbers are ever collected.
- **`redeem_code(code)`** (a security definer RPC):
  1. Normalize the input to uppercase letters and digits only.
  2. If it matches an active course's join code, create or update the membership and return the course.
  3. Otherwise, if it is 12 or more characters and matches the admin hash, add the user to `admins` and return the admin role.
  4. Otherwise, record the failure and return one generic error.
- **Rate limits:**
  - 5 failed attempts per device per 15 minutes.
  - For codes of 12 or more characters, also limit per IP: 10 per hour.
  - Do not add strict per-IP limits for course codes, because a whole campus often shares one IP address.
- **Reading:** students can read only their own course's data, plus announcements meant for everyone or for their course. They can never list courses or see join codes.
- **Writing:**
  - Only admins (`is_admin()`) can write.
  - All timetable writes go through RPCs (`publish_timetable`, `upsert_lesson`, `delete_lesson`, `upsert_change`, `restore_version`, `create_course`, `regenerate_join_code`, `set_admin_code`, …).
  - These RPCs validate input and save versions in one transaction.
- **Admin code:**
  - It is at least 12 characters.
  - `set_admin_code` can be run by an admin in the app, or by the owner in the Supabase SQL editor for first setup.
  - Changing the code signs out all other admin devices.
- **Keys:** the service-role key is used only inside Edge Functions.
- **Seed data:**
  - `supabase/seed.sql` is for local development only. It holds demo courses and a documented development admin code.
  - The real admin code is set by the owner during setup and is never committed.

---

## 12. Demo mode

- Run with `--dart-define=UNIFY_DEMO=true`. No Supabase or Firebase is needed.
- **Codes:**
  - Student code `DEMO26`: a group with subgroups and odd/even lessons.
  - Admin code `UNIFYADMIN2026`.
- **Realistic data:** real-sounding subjects, rooms, buildings and teachers; a cancellation and a room change today or tomorrow; a holiday next month; three announcements.
- **Time travel** (demo only): long-press the Today title to set a fake "now" and preview morning, mid-class, evening, weekend and holiday states.
- Local notifications work in demo mode. Push is simulated in the Updates feed.

---

## 13. Build plan

After every phase: `flutter analyze` is clean, tests pass, the app runs, `START.md` is updated, and you commit.

0. **Foundation:**
   - Create the Flutter project in this folder, and set the app ID, version and lints.
   - Set up the folders, the env example and git.
   - Write a short `CLAUDE.md` with the rules from sections 3, 4, 10 and 11 that every future session must follow.
1. **Brand and design system:**
   - Fonts, tokens and typography.
   - Every component:
     - buttons, cards, chips;
     - lesson row, hero card with ring, day strip;
     - segmented control, sheets, toast;
     - code input with the morph;
     - tab bar, large-title scaffold, grouped list, toggles;
     - illustrations.
   - All logo deliverables, the app icon, the splash screen, and the Design Gallery.
2. **Student app in demo mode:**
   - Welcome and code entry, Today, Week, lesson sheet, Updates and Settings.
   - `resolveDay` and week parity, with tests. Time travel.
   - *This is the first version the owner can try on a phone.*
3. **Supabase:** migrations, RLS, RPCs, seed, repositories, offline cache and sync.
4. **Admin panel:**
   - Unlock flow, dashboard, courses and codes.
   - Editor with "only this date / every week", and one-day changes.
   - Import (file and Google Sheets) with checking, preview and publish.
   - History and restore; semester, holidays and bell schedule; announcements; admin code change.
5. **Notifications:**
   - Channels and permission flows.
   - The planner and scheduling, the daily summary, the test notification, and battery help.
   - FCM topics, the `notify` Edge Function, background sync and deep links.
6. **Widget and polish:**
   - Glance widgets.
   - A full pass on motion, haptics and empty states.
   - Accessibility (text scaling, TalkBack labels, contrast) and a performance check.
7. **Finish:**
   - Complete the tests, finalize `START.md` and build a release APK.
   - Do a last review against sections 4.7 and 4.8.

---

## 14. Tests

- **Unit tests (required):**
  - week parity;
  - `resolveDay` (weekly lessons + changes + holidays + subgroups + semester edges);
  - now/next;
  - the reminder planner;
  - the import parser (xlsx and csv, day and time formats), validator messages and diff;
  - code normalization.
- **Widget tests:**
  - the code input: 6 characters versus the morph into the long field, paste, error state;
  - Today in each state: in class, between classes, done, holiday, no classes.
- **Database tests** (pgTAP via `supabase test db`, if feasible):
  - `redeem_code` success, failure and rate limit;
  - students can't read other courses;
  - non-admins can't write.

---

## 15. START.md — write this for the owner

Assume the reader has never run a Flutter app before. Use simple English, short steps, and copy-paste commands for both Windows and macOS. It must cover:

1. **What to install:** Flutter, Android Studio with an emulator (or a phone with USB debugging), Node.js, and Docker only for local Supabase. Show how to check everything with `flutter doctor`.
2. **Run the demo in a few minutes:** the command, the demo codes, and how to use time travel.
3. **Connect a real backend:**
   - Choose (A) a free Supabase cloud project or (B) a fully local Supabase with Docker.
   - Apply the migrations, enable anonymous sign-ins and set your private admin code.
   - Fill in `env/dev.json` and run the app.
4. **Push notifications:** create a Firebase project, add `google-services.json`, store the service account as a Supabase secret, and deploy `notify`.
5. **First real test:**
   - Create a course and import `templates/sample-timetable.csv`.
   - Join as a student on a second phone or emulator.
   - Make a one-day change and receive the push.
   - Add the widget.
6. **Manual test checklist:** every feature with its expected result.
7. **Sharing and publishing:** build an APK to share with friends for testing, and list what's needed later for Google Play.
8. **Troubleshooting:**
   - late or missing notifications, and battery settings on Xiaomi, Samsung and others;
   - "my code doesn't work";
   - Supabase connection errors;
   - Google Sheets not updated yet.
9. **Project map:** a short guide to where everything lives in the project.

---

## 16. Done means

- **Students:**
  - A student joins with a code, picks a subgroup, and sees the correct Today and Week for any date. That includes odd/even weeks, holidays and one-day changes, even offline.
  - Evening summaries and before-class reminders arrive on time and always match the latest timetable.
- **Admin:** the admin unlocks with the private code and can:
  - import from Excel, CSV or Google Sheets, with clear errors and a preview;
  - edit "only this date" or "every week", and publish;
  - restore older versions;
  - send announcements, which students receive as push notifications.
- **Widget:** shows the current or next class.
- **Design:** every screen follows section 4 and passes the "Never do" list.
- **START.md:** takes a beginner from zero to the demo in minutes, and to the full app with a real backend.
