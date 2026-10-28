# Unify

*Know what's now. Know what's next.*

An Android app that gives a university student a timetable that is always up to
date. They sign in with the ID and password they already have for
`portal.dii.tj`, and the app shows their own semester: every lesson on its own
date, their attendance register, their exams.

There is no Unify account, no server of ours, no join codes and no demo mode.
The portal is the only source the app has, and a real student's own login is the
only way in.

| | |
|---|---|
| Version | `1.2.0+5` |
| Application ID | `com.application.unify` |
| Platform | Android, and an iOS project that is scaffolded but has never been compiled — see [§2 On an iPhone](#on-an-iphone) |
| Language | English UI, every string through gen-l10n ARB files |

**This file is the whole documentation.** The spec, the setup guide, the design
system, the API notes and the decision log used to be six separate files; they
are all here now. Read [§5 Design system](#5-design-system) and
[§4 How it is built](#4-how-it-is-built) before changing anything.

---

## Contents

1. [What Unify is](#1-what-unify-is)
2. [Getting it running](#2-getting-it-running)
3. [Everyday commands](#3-everyday-commands)
4. [How it is built](#4-how-it-is-built)
5. [Design system](#5-design-system)
6. [The portal API](#6-the-portal-api)
7. [What the portal still needs to add](#7-what-the-portal-still-needs-to-add)
8. [Testing](#8-testing)
9. [Releasing](#9-releasing)
10. [Why things are the way they are](#10-why-things-are-the-way-they-are)
11. [Troubleshooting](#11-troubleshooting)
12. [Project map](#12-project-map)

---

## 1. What Unify is

Four tabs: **Today · Week · Updates · Profile**, and the sign-in screen in front
of them. Nothing else.

**Today** leads with the Now/Next card — a progress ring and a countdown for the
class happening, or the one coming — then the day's timeline with its breaks and
a "now" line, then a Tomorrow card. A soft radial glow sits behind the header,
amber between 06:00 and 17:59 and blue the rest of the time.

**Week** is a Monday–Saturday strip with swiping between days; swipe the strip
itself to move a whole week. Sunday appears only when it has lessons. An exam or
midterm week names itself at the top of the day and says how many papers are in
it. The magnifier opens search: a subject, a subject code, a teacher or a room
number finds the next four weeks' classes, and tapping one opens that lesson in
full over the results — the day, the room, the teacher, the code and its
register entry — so the next search is still underneath it.

**Updates** is for announcements from the university, with any link in a post
opening in the phone's own browser. The portal has no endpoint for this yet, so
the tab says "Not available yet" rather than showing an empty list that reads as
silence from the dean's office.

**Profile** is read-only, in four cards matching the portal's own web profile:
identity (photo, real name, student code, an Active badge, speciality and
course, all from `GET profile/`), attendance (the portal's own absence hours
against its own limit where it sends them, counted from the register where it
does not, with a bar that runs green to amber at half the limit and to red at
three quarters), then marks and GPA — which have no endpoint and say so. Below
that sit the notification switches and the way out.

**"Which lessons"** on the attendance card opens the list behind the figure:
every lesson the register marks absent, gathered by subject, worst subject
first, each one giving the day, the hour and who took the class. One number is
only half an answer, and it is the half a student doubts.

Tapping any lesson opens a sheet with the time, the day, the room, the teacher,
the code and that lesson's register entry, including the teacher's note if
there is one. A page of facts with nothing to press — every way into it is
already somewhere the student chose to be.

Everything else happens quietly: the app renders from its cache first so a
relaunch on the bus is instant, syncs behind it when what it has has gone stale
and never more often than that, says "Offline · updated 2 h ago" when it cannot
reach the portal, works out what changed since the last sync and tells the
student, keeps a week of reminders planned ahead, and feeds a home screen
widget. A pull-to-refresh always reaches the portal; nothing else is allowed to
ask twice for the same answer — see
[§4](#what-the-app-is-allowed-to-ask-the-portal-for).

### Not built yet

Three things wait on the portal side. Each shows an honest state and **none of
them may be invented** — see [§7](#7-what-the-portal-still-needs-to-add).

- **Announcements**, so Updates has something to show.
- **Marks and GPA.** The cards and the parser are finished and tested; the
  endpoint does not exist.
- **The absence hours the dean's office counts.** The card switches to them the
  moment `GET profile/` or `GET schedule/` carries them; until then it counts
  lessons missed, which is true and is not the official figure.

A major, a year and a real name used to be on this list. `GET profile/` exists
after all, and the app reads all three from it — whatever it turns out to send
is what Profile shows, and what it does not send is simply not shown.

---

## 2. Getting it running

Written for someone who has never run a Flutter app. Commands are for Linux and
macOS; on Windows use the same commands in PowerShell.

### What to install

**Flutter** — it includes Dart.

- macOS / Windows: follow <https://docs.flutter.dev/get-started/install> and pick
  your operating system. Install it somewhere without spaces in the path.
- Linux:
  ```bash
  mkdir -p ~/development && cd ~/development
  git clone -b stable https://github.com/flutter/flutter.git
  ```
  Then add it to your `PATH` by putting this at the end of `~/.bashrc` or
  `~/.zshrc` and opening a new terminal:
  ```bash
  export PATH="$HOME/development/flutter/bin:$PATH"
  ```

> **Linux:** Flutter needs `unzip` and fails with `Missing "unzip" tool` without
> it. Ubuntu/Debian `sudo apt install unzip` · Fedora `sudo dnf install unzip` ·
> Arch `sudo pacman -S unzip`.
>
> **Also:** clone *without* `--depth 1`. A shallow clone makes Flutter download
> its whole history the first time it runs, which can take an hour.

**Android Studio**, from <https://developer.android.com/studio>. Open it once and
let it finish downloading the Android SDK. In **More Actions → SDK Manager**
make sure an SDK platform is installed, and in **Virtual Device Manager** create
a phone emulator — or use a real phone with **Developer options → USB debugging**
turned on.

Then:

```bash
flutter doctor
flutter doctor --android-licenses
```

**Flutter** and **Android toolchain** must be ✓. Chrome, Xcode and Visual Studio
do not matter; Unify is an Android app.

### The one thing to configure

```bash
cp env/portal.example.json env/portal.json
```

Put the portal's API key in it. `env/portal.json` is gitignored, so it stays on
this machine. The base URL already defaults to the real one, so the app builds
without the file — it just cannot reach the portal.

```json
{
  "PORTAL_BASE_URL": "https://portal.dii.tj/api/mobile/",
  "PORTAL_API_KEY": "<<< the mobile API key >>>"
}
```

A debug build asserts loudly if the key is empty, because a plain `flutter run`
sends an empty `X-API-Key`, every call comes back 403, and that looks exactly
like a broken login without being one. `./build.sh` passes the file for you.

### Run it

```bash
./build.sh run
```

That checks everything above is in place, fetches dependencies and starts the app
on a connected phone or emulator. It never needs sudo and never installs system
packages; anything it cannot fix itself, it explains.

### On an iPhone

The iOS project exists — `ios/`, bundle id `com.application.unify`, the icon and
launch screen generated from the same `tool/mark.py` geometry as Android's, and
an `Info.plist` that pins the app dark, portrait, and declares the background
task. **None of it has ever been compiled**, because Apple's toolchain runs on
macOS only: there is no cross-compiler and no way round it. Everything below
has to happen on a Mac with Xcode.

```bash
git clone https://github.com/obarotov/unify.git && cd unify
./build.sh iphone        # builds and runs on a connected iPhone
```

**`./build.sh` on its own builds the Android APK** — the iOS modes are
`iphone` and `ios`, and they are the only two that skip the Java and Android
SDK checks, so a Mac with Xcode and nothing else is a perfectly good machine
for this. What they do want is Flutter, Xcode and CocoaPods
(`brew install cocoapods`); the script names whichever is missing.

`./build.sh iphone` stops with instructions if it is not on macOS, or if Xcode
is missing. Before the first run, once:

1. Open `ios/Runner.xcworkspace` in Xcode — the workspace, not the project.
2. Runner → Signing & Capabilities → tick **Automatically manage signing** and
   pick a team. A free Apple ID works and installs for seven days at a time;
   the $99/year Developer Program is needed for TestFlight or the App Store.
3. On the iPhone: trust the Mac, and afterwards Settings → General → VPN &
   Device Management → trust the developer certificate.

`./build.sh ios` builds an archive for upload instead.

**If every login fails on the phone**, it is one of two things and the screen
now says which:

- *"This build has no portal key"* — the app was built without
  `env/portal.json`. A plain `flutter run`, or pressing Run in Xcode before
  any `flutter` command has written the defines, leaves it out and the portal
  answers 403 to everything. Build with `./build.sh iphone`.
- Anything else — check the Xcode console for the `[portal]` lines a debug
  build prints: the URL, the status and the first part of the reply.

The Keychain was the other one. iOS answers `-34018` to an app whose
entitlements it does not like, and a store that cannot keep a session meant
the portal accepted a login and the first sync ended it a moment later, with
no error anywhere. `ios/Runner/Runner.entitlements` fixes the cause;
`KeystorePortalCredentials` keeps this launch's session in memory so that a
store which still refuses costs a sign-in on the next launch and nothing else.

**What will not work on the first run, and is not a bug:**

- **The home screen widget.** It is Kotlin and Jetpack Glance. iOS needs a
  WidgetKit extension in Swift plus an App Group — a rewrite, not a port. The
  bridge already swallows its own failures (`ReminderSync._reschedule` catches
  everything), so the app runs without it.
- **Background sync** is `workmanager`. The identifier is declared in
  `Info.plist`, but iOS decides when a background task runs and frequently
  decides never. The seven-day reminder window is planned ahead precisely so
  that this costs freshness and nothing else.
- **Nothing can reach the portal** from outside Tajikistan, so a Mac abroad
  gets as far as the sign-in screen and no further.

### A test login

Keep a development login in `env/test-login.json`, which is **gitignored**:

```bash
cp env/test-login.example.json env/test-login.json
```

Nothing in the app reads that file — it is a note to yourself. There is no bypass
and no hardcoded account anywhere in the source.

> **The portal is only reachable from inside Tajikistan.** From anywhere else
> every request times out and the app shows "No connection". That is the network,
> not a bug — and it is why the app cannot be demonstrated abroad.

---

## 3. Everyday commands

```bash
./build.sh            # a release APK against the university portal
./build.sh bundle     # an AAB, which is what Google Play takes
./build.sh split      # three smaller APKs, one per processor
./build.sh debug      # a debug APK
./build.sh run        # run on a connected phone or emulator
./build.sh test       # analyze and run the tests
./build.sh doctor     # only check the requirements, build nothing
```

`build.sh` finds Flutter, Java and the Android SDK itself, so prefer it over the
raw commands — but they work:

```bash
flutter run --dart-define-from-file=env/portal.json
flutter analyze
flutter test
flutter gen-l10n          # after editing lib/l10n/app_en.arb
```

Rendering every screen to an image, with no phone or emulator:

```bash
flutter test --update-goldens test/preview/render_screens.dart
```

The PNGs land in `test/preview/out/`, which is gitignored. They are drawn from
the sample semester in `test/support/` — test-only data, which is the only place
in this repository any made-up data lives.

### The working agreement

`flutter analyze` clean, tests passing, the app runnable, this file updated, and
a commit — after every piece of work, not at the end of several.

---

## 4. How it is built

Flutter stable · Riverpod · go_router · strict lints. No Supabase, no Firebase,
no backend of our own.

```
lib/app/       router, shell, theme, providers, bootstrap, config
lib/design/    tokens, typography, components, illustrations, logo painter
lib/domain/    models, resolveDay, scheduleDiff, examPeriods, reminder planner
lib/data/      portal client + parsers, the repository, keystore, caches
lib/features/  auth, today, week, updates, profile, search, shell, shared
lib/services/  notifications, background, widget bridge
lib/l10n/      every user-facing string
android/       the Android app and the Glance home screen widget (Kotlin)
brand/         logo, icons, previews
env/           portal.example.json; portal.json is gitignored
test/          unit, widget and preview tests
```

### Non-negotiables

- **Always dark.** There is no light theme. Do not add one, do not add a toggle.
- **24-hour clock**, local wall-clock time, device time zone. Weeks start Monday.
  Saturday is always shown; Sunday only when it has lessons.
- **One student, one timetable.** The portal sends that student's own lessons,
  each already placed on a date. No groups, no subgroups, no week parity to
  resolve — if you find yourself rebuilding a weekly grid, stop.
- **Unify has no account of its own.** The only identity is the portal's.
- **No demo mode, no sample data, no bypass.** The sample semester the tests pump
  screens with lives in `test/support/`, never in `lib/`.
- **Nothing about a student leaves the phone.** `android:allowBackup="false"` and
  `android/app/src/main/res/xml/data_extraction_rules.xml` keep the keystore and
  the cache out of Google's backup *and* out of a phone-to-phone transfer. Never
  log a token or a password. There is no crash reporter and there will not be
  one.
- **Every user-facing string goes through `lib/l10n/app_en.arb`.** No hardcoded
  strings in widgets. The generated `lib/l10n/app_localizations*.dart` are
  committed and must stay byte-identical to what `flutter gen-l10n` writes.
- Domain logic never imports Flutter. Keep files under about 400 lines. No
  leftover TODOs.

### One repository, one resolver

There is **one repository implementation: the portal** (`PortalRepository`).
Tests inject a fake (`test/support/fake_repository.dart`) over a generated
semester; the app has no second source to fall back to.

**The portal's spelling stops at `lib/data/portal/`.** Everything above it reads
the app's own shapes. Parsing is tolerant: one bad row loses one row, never a
semester.

**`resolveDay(date, data)` is pure, fully tested, and the only way a day is
computed** — screens, widget and reminder planner all use it, so they cannot
disagree about what is on a Tuesday. Week 1 is the Mon–Sun week containing the
semester start.

**Offline-first.** Render from cache immediately, sync behind it, show a quiet
"Offline · updated 2 h ago". The cache is keyed by portal username, so two
students sharing a phone never see each other's timetable.

### What the app is allowed to ask the portal for

One phone is not the problem; an intake of them is. The app used to re-fetch the
whole semester every time it came back to the foreground, so a student switching
between a chat and their timetable through one lecture sent a dozen identical
requests — and `grades/` and `updates/`, which do not exist, were asked for on
every launch by every student in the university.

Every request is now budgeted in **`lib/data/sync_policy.dart`**, in plain
numbers, and `test/domain/request_budget_test.dart` counts what actually goes
out:

| | |
|---|---|
| Opening or resuming | syncs only if the cached semester is older than `freshFor` (15 min). Below that nothing is sent and the cache is what is shown |
| Pull-to-refresh | always reaches the portal — somebody is asking — but not twice inside `pullFloor` (15 s) |
| Two triggers at once | one request. A resume and a pull in the same frame share one in-flight `Future`, as the sign-in renewal already did |
| A portal that could not answer | left alone for `firstBackoff` (1 min), doubling to `maxBackoff` (30 min). A `Retry-After` header beats all of it. A pull still gets through |
| `grades/`, `updates/` | a 404 is remembered (`lib/data/missing_endpoints.dart`) and the call is skipped for `probeMissingEvery` (24 h), so the morning after the portal ships one every phone finds it |
| `photo/` | cached on disk for good; an account with **no** photo is remembered the same way, instead of 404ing once per launch for ever |
| `profile/` | once every `detailsFreshFor` (2 h) rather than beside every schedule — a name does not change between two lessons |
| The background task | **never touches the network.** It re-plans reminders from the cache |

Nothing here is a timer: the app never wakes up to poll, and there is no moment
when every phone in the university syncs at once. These are floors under things
a student sets off themselves. The steady state for one student is one or two
requests per sync and a handful of syncs a day.

### Signing in, and staying signed in

The portal expires bearer tokens on its own schedule and has **no refresh call**.
An app holding nothing but a token therefore has exactly one move when one dies:
ask the student to type their login again — which it did, every few days, and
which is what "the app isn't stable" meant.

So:

- **"Stay signed in"** is a switch on the sign-in screen, on by default. With it
  on, the password goes beside the token in the Android keystore. With it off,
  only the token is kept and an expired one sends them back to sign in.
- **`PortalRepository._authorised`** wraps every call that carries a token. On a
  401 it signs in again with the kept password and retries the call once, and
  gives up if that is refused too — a password the portal has just refused is not
  worth sending a third time.
- **One renewal at a time.** A cold start asks for the semester, the marks, the
  announcements and the photo almost together; with a dead token all four would
  otherwise sign in separately. They share one in-flight `Future`.
- **Only `sync()` may end a session.** The marks, the announcements and the photo
  each have an honest empty state, and none of them is grounds for signing
  anybody out.
- **The sign-in fields are an `AutofillGroup`**, so the phone's own password
  manager offers to save the login and fills it in afterwards.
  `TextInput.finishAutofillContext()` is called on success only, so a mistyped
  password is never what gets offered for saving.
- **"Sign out" deletes everything**: the token, the password, the cached semester
  and the photo.

Being sent back to the sign-in screen now means the *password* was refused — the
student changed it on the portal — not that a token expired.

### What changed, without push

A portal reply only ever describes how things are **now**; nothing in it says a
class was dropped or moved. So **only `scheduleDiff` may say "cancelled"**: it
compares each sync against the one before it, and that is also where the change
notification comes from. There is no push and no server that could send one.

Changes are kept while the day they affect is still ahead and dropped the moment
it is over — that a Tuesday class moved is not worth saying on Wednesday — and
`ChangesToldStore` remembers which ones have already been announced, so a change
is news once rather than a standing complaint.

### Notifications

Three local notifications, no push and no server that could send one.

| Type | Default |
|---|---|
| Evening summary of tomorrow | On, 20:00 |
| Before-class reminder | On, 10 minutes before |
| A sync found the timetable moved | On |

Each one carries the mark twice: `ic_notification`, a white silhouette, as the
small icon Android tints and puts in the status bar, and
`ic_notification_large` — the app icon as it really looks, glow and all — at
the side of the notification itself, which is the one place Android draws it in
colour. Both are generated by `tool/make_android_icons.py` and both are named
in `res/raw/keep.xml`, because a resource that only a Dart string mentions is
one the release shrinker deletes.

All local, in three Android channels. On every sync, and on every resume whether
it synced or not, the whole plan is cancelled and rebuilt for the next seven
days from the latest data, so a reminder can never outlive the lesson it was
about. The background task does the same roughly every six hours **from the
cache**, without touching the network: its job is to roll the seven-day window
forward for a student who has not opened the app in a while. The planner is a pure, unit-tested function
built on `resolveDay`.

Android's notification permission is asked for **once, at the end of signing in**
(`NotificationService.askToNotify`), and skipped entirely when the answer is
already yes. There is no explainer screen — one was removed because it asked the
same question twice, once in Unify's words and once in Android's.

Exact alarms are never prompted for: `USE_EXACT_ALARM` is declared in the
manifest and granted on install. `apply()` still checks `canScheduleExactly()`
and falls back to inexact alarms, so a device that disagrees gets reminders a few
minutes late rather than none.

`UHaptics` returns void and swallows its own failures — awaiting one took a
sign-in down on a device with no vibrator.

### The home screen widget

Native Android (Kotlin + Jetpack Glance), fed from Flutter through `home_widget`.
Small (2×1) shows the NOW/NEXT eyebrow, the subject and "Room 204 · 10:30";
medium (4×2) shows the next three lessons, or tomorrow's first once today is
done. Black background, continuous corners, the same colours — but the system
sans-serif, because widgets generally cannot use bundled fonts. It refreshes
after every sync, and it is fed the already-worded result rather than the raw
timetable, so it cannot disagree with the screens about which class is next.

---

## 5. Design system

The most important section. Unify must look and feel like Apple's own team
designed it: calm, precise, quietly confident, never a generated template. When
in doubt choose less — fewer colours, fewer borders, fewer effects, more space.

### 5.1 Principles

Content is the hero: the subject and the time are always the biggest things on
screen. Hierarchy comes from size, weight and opacity, never from adding colours.
Colour always means something. Text is left-aligned, spacing is generous, and
everything sits on the grid. Small details carry the quality — numbers that don't
jump, continuous corners, spring motion, haptics that confirm.

### 5.2 Colour

Two brand colours, each with exactly one job:

| Token | Hex | Use |
|---|---|---|
| `now` (amber) | `#FFB547` | What is happening now or today: current class, progress ring, the "now" line, today's date, **every primary action** |
| `next` (blue) | `#5CB8FF` | What is coming: next class, tomorrow, links, info badges |

Neutrals:

| Token | Value |
|---|---|
| `bg` | `#000000` — true black, perfect on OLED |
| `surface` | `#1C1C1E` — cards, lesson rows, list groups |
| `surfaceRaised` | `#2C2C2E` — sheets, inputs, selected states |
| `surfaceHighest` | `#3A3A3C` — pressed states, inactive toggles |
| `hairline` | white at 8% — 1px separators and outlines |
| `textPrimary` | `#F5F5F7` |
| `textSecondary` | `#EBEBF5` at 60% |
| `textTertiary` | `#EBEBF5` at 30% — hints, past lessons |
| `danger` | `#FF453A` — only "Cancelled" and destructive actions |

- Text on amber or blue filled buttons is **black**. At most **one filled button
  per screen**.
- Tinted chips: the brand colour at 14% as the background, the full brand colour
  for the text.
- Amber and blue never share a gradient anywhere except the logo.
- **Subject colours** come from a stable hash of the subject name over
  `#FFB547 #5CB8FF #7DDBA3 #FF8A80 #FFD86B #6ED3CF #F59EC4 #B8C4D6`, used **only**
  as a 3px bar on a lesson row and a 6px dot. Never a background, never text.
- **Ambient light**: only on Today, a very soft radial glow behind the header at
  at most 18% opacity — amber 06:00–17:59, blue 18:00–05:59.

### 5.3 Typography

Apple's SF Pro is licensed for Apple platforms only, so **Inter** for text and
**Inter Display** at 20px and above. The files are bundled in `assets/fonts/`
under the SIL Open Font License and are **never fetched at runtime**.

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
| countdown | 44 / 48 | 600 | Inter Display, tabular |

**Tracking tightens as size grows**, using Inter's dynamic metrics:

```
letterSpacing = size × (−0.0223 + 0.185 × e^(−0.1745 × size))
```

About −0.74 at 34px, −0.22 at 17px, 0 at 12px. Inter Display is already tighter,
so titles get about half that if they look cramped.

**Every time, date, countdown and room number uses
`FontFeature.tabularFigures()`**, so digits never jump.

**Eyebrows** — NOW, NEXT, TOMORROW, WHAT CHANGED — are the **only uppercase text
in the app**: caption1, weight 600, +0.6 tracking, in their brand colour.

System text scaling to **1.3×** must never clip or overlap.

### 5.4 Layout, shape and depth

- 4pt grid. Spacing 4 · 8 · 12 · 16 · 20 · 24 · 32 · 40 · 56. Screen side margins
  **20**.
- **Continuous (squircle) corners everywhere**, via Flutter's
  `RoundedSuperellipseBorder`, funnelled through `USquircle` in
  `lib/design/squircle.dart`. Radii: 10 chips, 14 inputs, 18 buttons, 22 cards,
  28 sheet tops.
- Primary buttons are 56 tall and full width, label in headline weight. Touch
  targets ≥ 48dp.
- **No drop shadows.** Depth comes from surface steps and 1px hairlines. Blur
  (sigma ≈ 24 over `surface` at 72%) only on the tab bar, sheets and the
  collapsed top bar.
- iOS patterns: large titles that collapse into a small centred title on scroll,
  a translucent bottom tab bar, bottom sheets with a grabber, grouped inset lists.

### 5.5 Motion and haptics

- Spring physics, never linear and never cartoon-bouncy. About 350ms; sheets
  about 450ms.
- Press feedback: scale to 0.97 with a slight dim, release with a spring. **No
  Material ripples anywhere.**
- Page transitions `CupertinoPageTransitionsBuilder`. The Android back gesture
  must keep working.
- List entry: a subtle staggered fade with an 8px rise, 30ms stagger, **on first
  load only**, never on every rebuild.
- The ring and the countdown animate between updates; digits roll or crossfade.
- Haptics: selection tick on a day change, a segment and a tab change; light on
  primary buttons; medium on success; heavy on error.
- If the system "remove animations" setting is on, plain fades only.

### 5.6 Icons, illustrations and words

- One icon family: **Phosphor**, Regular weight, Fill for the selected tab,
  22–24dp. Vendored into `assets/fonts/` rather than taken from
  `phosphor_flutter`, whose latest release cannot compile on current Flutter.
  Never mix icon sets. **No emoji anywhere.**
- Empty and holiday states use small illustrations drawn in code, in white and
  the two brand colours only — a crescent moon with two stars for "no classes
  tomorrow", a low sun arc for a free day.
- Copy is short, warm and human, in sentence case: "No classes tomorrow. Sleep
  in." · "Physics starts in 12 min · Room 204" · "Room changed: 204 → 311".
  Never "Oops!", never exclamation marks, never a raw error.

### 5.7 Never do — this is what makes apps look generated

- Purple, indigo or violet anything. Rainbow or multi-colour gradients. Gradient
  text.
- Glows, neon, drop shadows, glassmorphism everywhere.
- **The stock Material look.** Never the default `AppBar`,
  `FloatingActionButton`, elevated `Card`, ink ripples, Material `Switch`,
  Material date/time pickers or `SnackBar`. Build custom components, or theme
  Cupertino ones to this system. `test/widget/house_style_test.dart` fails the
  build over it rather than leaving it to a reviewer.
- Emoji as icons, clip-art, stock illustrations.
- Centred paragraphs, borders around everything, mixed radii, tiny faint text.
- Dashboards full of charts and stat tiles that mean nothing.
- Placeholder content, and **no made-up data at all**: an attendance bar is the
  student's own register, or it is not drawn.

### 5.8 Quality bar

Every screen must hold up beside Apple Calendar, Reminders, Weather and Fitness.
If it looks like a template, redesign it before moving on. It must stay smooth on
a mid-range phone, with per-second clock updates kept inside the small widgets
that need them and never whole screens.

### 5.9 The three deliberate exceptions

Three design rules are broken on purpose, and only these three:

1. The attendance warning banner and the absence bar use amber and `danger` —
   colour carrying meaning other than now/next, because the dean's office's own
   number is the one thing on Profile that is about consequence.
2. The profile photo has a hairline ring where the portal's page has a shadow,
   because §5.4 allows no shadows.
3. The register marks on a lesson row carry meaning by glyph, with colour only on
   `absent`.

### 5.10 Logo

**"The ambient U."** A white U, drawn as one stroke with flat-cut terminals,
standing in the same amber-and-blue glow that sits behind the Today header:
amber (now) over one shoulder, blue (next) under the other. The two colours
still mean what they mean everywhere else — they are the light the letter
stands in rather than the letter itself.

```svg
<path d="M332 270 V530 A180 180 0 0 0 692 530 V270"
      fill="none" stroke="#FFFFFF" stroke-width="112"
      stroke-linecap="butt" stroke-linejoin="round"/>
```

This replaced a thicker U with round ends whose two colours blended to white at
the bottom of the bowl. The idea was two lights becoming one; what it looked
like at 48px was a magnet with a highlight on it, because a white band across
the widest part of a stroke reads as glare rather than as a meeting point. The
glow says the same thing without putting it inside the letterform — and it
solves the other problem a black icon has, which is being invisible on a black
wallpaper. `brand/preview.png` is the proof: the mark at 192, 96, 48 and 24px,
and under all three launcher mask shapes.

**The geometry lives in `tool/mark.py`** — the path, the stroke, the mark's box
and the glow — and every tool reads it from there. `lib/design/logo.dart`
carries the same numbers in Dart, because the sign-in screen draws the mark
live. Those two are the only copies; change one and change the other.

| | |
|---|---|
| Master artwork | `brand/app-icon.svg` — glow and mark |
| The mark alone | `brand/logo-mark.svg`, white on nothing |
| Launcher | adaptive icon: the glow as the background layer, the mark as the foreground, scaled so its farthest point sits exactly on the 66dp safe circle, plus a white monochrome layer for Android 13+ themed icons |
| Status bar | laid out to fill its square instead — nothing masks a notification icon and it is ten pixels across |
| Splash | black with the white mark centred, at every density, written straight into `android/app/src/main/res/drawable-*/` |
| Wordmark | lowercase "unify" in Inter Display Bold at about −3% tracking |

`lib/design/logo.dart` animates it on the sign-in screen: the two lights come up
while the stroke draws itself from the top of the left arm round to the top of
the right in about 900ms, then the wordmark fades up. The glow there is pulled
tighter and taken down to about a third of the icon's strength — on a launcher
it has a tile to fill and an edge to stop at, and on a black screen it has
neither.

Re-run all four after changing anything in `tool/mark.py`:

```bash
python3 tool/make_android_icons.py      # launcher, themed and status bar icons
python3 tool/make_splash_images.py      # assets/splash/ AND the splash drawables
python3 tool/make_notification_icons.py # the status bar PNGs
python3 tool/make_preview.py            # brand/preview.png
```

`flutter_native_splash` wrote `drawable-*/splash.png` and `android12splash.png`
once and has not been a dependency of this project since. They are generated by
`make_splash_images.py` now, because a generator nobody can run is how a phone
ends up launching into the previous logo — which is exactly what it did until
the APK was unzipped and looked at. `tool/force_dark_splash.py` stays for the
day the package comes back; it has nothing to do while the themes are already
dark.

Rejected concepts live in `brand/alternatives/`, this round's two among them.
They are design provenance, not junk.

---

## 6. The portal API

Everything Unify talks to. **Four constants in
`lib/data/portal/portal_api.dart` are all the app knows about the portal's
URLs** — if a call moves, that is the only file that changes.

### Conventions

| | |
|---|---|
| Base URL | `https://portal.dii.tj/api/mobile/` |
| Every request | `X-API-Key: <the key from env/portal.json>` |
| After sign-in | `Authorization: Bearer <token>` |
| Trailing slash | **required** — `schedule/`, not `schedule` |
| Reachable from | inside Tajikistan only; elsewhere the host refuses the connection |

The app sends `Accept: application/json` (or `image/jpeg` for the photo) and
`User-Agent: Unify/1.2.0 (Android)`, so portal-side logs can tell its traffic
apart from the website's.

**One request per tap.** A reply of any status is final: the app never re-sends a
call because of what came back. Only a connection that never answered — a
timeout, a refused socket — is retried, once, after 400ms. If a portal log ever
shows a burst of identical requests, it is a bug on this side, and the three
places that could cause it are `_maxAttempts` in `portal_client.dart`, the
`retry` hook in `main.dart`, and the gates in `sync_policy.dart` — see
[§4](#what-the-app-is-allowed-to-ask-the-portal-for) for the whole request
budget.

### What a failure means

| Status | What the app does |
|---|---|
| 401 | wrong details on sign-in; anywhere else the token is dead — sign in again with the kept password and retry the call once, and clear the session only if *that* is refused too |
| 403 | the **API key** was refused, not the student. Must never read as a wrong password |
| 404 | on `photo/` and on a call the portal does not have: "nothing there", not an error |
| 400 | the app asked wrongly — a developer error. Shown as the generic "can't reach the portal", with the portal's own words in the debug trace |
| 429, 5xx | ask again later; the cached semester stays on screen behind "Offline · updated 2 h ago" |
| not JSON | usually an HTML error page from in front of the portal. Treated as unreachable |

A complaint in the body is read from `detail`, `error`, `message` or
`non_field_errors`. It goes to the log, never to the screen.

### `POST login/`

Verified against the live portal. Returns the bearer token every other call
needs.

```bash
curl -X POST https://portal.dii.tj/api/mobile/login/ \
  -H "X-API-Key: $PORTAL_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"student_code": "<student code>", "password": "<password>"}'
```

→ `{"token": "..."}`

**The field is `student_code`.** Not `student_id`, which the portal refuses with
a 400 and `student_code (real) or student_code_proto (prototype) is required`.
`student_code_proto` is the prototype portal; real logins use `student_code`.
That error cost a day, which is why it is written down. A 400 like it is treated
as a bad *reply*, not a bad password — a student must never be sent to reset a
password because the app filled the form in wrong.

The token field is read tolerantly, at the top level or nested one deep under
`data`, `result` or `auth`: `token · access · access_token · auth_token · key ·
jwt`.

Anything the reply says about the student is read at the same time, because this
is the only call that mentions them. All of it optional:

| The app looks for | Shown as |
|---|---|
| `full_name`, `name`, `student_name`, `fio`, `display_name` | the name on Profile |
| `group`, `group_name`, `student_group`, `class` | the line under it |
| `programme`, `program`, `speciality`, `specialty`, `faculty`, `department`, `direction` | the line under it, if there is no group |
| `student_id`, `student_number`, `record_book`, `id` | a row in Profile |
| `username`, `login`, `student_code` | falls back to what they typed |

With none of them, Profile shows the student ID they signed in with. Nothing is
invented.

**The token expires and there is no refresh call.** How long it lasts is still
unknown, but short enough that students were being sent back to the sign-in
screen every few days. See [§4 Signing in](#signing-in-and-staying-signed-in) for
what the app does about it.

### `GET schedule/`

The whole semester in one call: every lesson on its own date, the register entry
for each, and a per-subject summary.

```bash
curl https://portal.dii.tj/api/mobile/schedule/ \
  -H "X-API-Key: $PORTAL_API_KEY" \
  -H "Authorization: Bearer $TOKEN"
```

```json
{
  "date_range": { "first": "2026-09-01", "last": "2026-12-25" },
  "active_semester_id": 17,
  "entries": [
    {
      "date": "2026-09-01",
      "day_of_week": 2,
      "start_time": "08:30",
      "end_time": "09:20",
      "course": "SS 201 — Culturology",
      "lesson_type": "Th",
      "lesson_type_code": "theory",
      "teacher": "Safarbekov Osim",
      "room": "404 CS 2",
      "is_locked": true,
      "attendance": { "status": "present", "label": "Present", "note": "" }
    }
  ],
  "attendance_summary": [
    {
      "course_name": "BIO 108 — Fundamentals of Biotechnology",
      "present": 17, "absent": 0, "late": 0, "excused": 0,
      "not_marked": 79, "total": 96,
      "present_pct": 18, "absent_pct": 0, "late_pct": 0,
      "excused_pct": 0, "not_marked_pct": 82
    }
  ],
  "no_data": false
}
```

| Field | What the app makes of it |
|---|---|
| `date_range.first` / `.last` | the semester. Week 1 is the Mon–Sun week containing `first`, which is where every "Week 7" counts from |
| `active_semester_id` | carried into the cache; nothing is shown from it |
| `entries[].date` | the lesson's day. Authoritative |
| `entries[].day_of_week` | ISO, Monday 1 … Sunday 7. Redundant with `date`, so **ignored** |
| `entries[].start_time` / `end_time` | `HH:MM`, local wall clock. A missing `end_time` is treated as 50 minutes |
| `entries[].course` | `CODE — Name`, em dash. Split into a code and a name; a string with no code-shaped prefix is kept whole as the name |
| `entries[].lesson_type` | short label — `Th`, `Lab`, `Pr`. Shown only when the app cannot classify the code |
| `entries[].lesson_type_code` | `theory`, `laboratory`, `practice` seen so far; see below |
| `entries[].teacher`, `.room` | shown as sent |
| `entries[].is_locked` | a stream lesson (поток). **Not surfaced** |
| `entries[].attendance.status` | `present` · `absent` · `late` · `excused` · `null` |
| `entries[].attendance.label` | the portal's own wording. **Not used** — every string a student reads comes from the app's ARB files |
| `entries[].attendance.note` | the teacher's note, shown as written on the lesson sheet |
| `no_data` | the portal has no semester for this student. Not an error |

**`null` attendance is "not marked", never "absent".** Most of a semester is null
at any moment, because the lesson has not happened or the teacher has not filled
the register in. Treating the two as the same is how a student who has missed
nothing gets told they are failing.

**`lesson_type_code` is not documented**, so the app classifies loosely and in
both alphabets — exam/midterm/final and `экзамен`/`зачёт`, lab and `лаб`, seminar
and `семин`, practice and `практ`, theory/lecture and `лекц` — and falls back to
showing `lesson_type` verbatim for anything it has never seen. Exams matter: the
app reads the exam weeks out of them, since the portal publishes no year table.

#### The percentages are not used

`attendance_summary[]` gives per-subject counts of **lessons**, and `_pct` values
that are percentages. **The percentages divide by `total`, which counts every
lesson of the semester including the ones that have not happened.** In the
recorded reply, BIO 108 is 17 present, 0 absent, 79 not marked out of 96 — and
`present_pct: 18`, for a student who has attended every lesson anyone took a
decision about.

So the app computes its own rate over the lessons someone actually decided about,
and shows the portal's counts beside it so the website's number reconciles:

```
BIO 108 · Fundamentals of Biotechnology
  100%                                        ← attended, of the 17 marked
  17 present · 0 absent · 0 late · 0 excused  ← the portal's counts, as sent
  79 of 96 not marked yet                     ← so the website's 18% reconciles
```

Late counts as attended — they were there. An excused absence is waived: neither
attended nor missed, so it leaves the rate alone. A subject with nothing marked
has no rate at all rather than 0%. A subject in `entries` but not in
`attendance_summary` is counted from its own lessons, so it still reaches the
screen. See `CourseAttendance`.

### `GET photo/`

The student's photo as raw JPEG bytes (`image/jpeg`), not JSON or base64.

```bash
curl https://portal.dii.tj/api/mobile/photo/ \
  -H "X-API-Key: $PORTAL_API_KEY" \
  -H "Authorization: Bearer $TOKEN" -o photo.jpg
```

It cannot be changed from the app, so it is cached hard: written to the cache
directory on first fetch, read from memory afterwards, refreshed only on a new
sign-in, deleted on sign-out. **A 404 means the account has no photo** — an
ordinary state, not an error; the avatar draws the student's initials.

### `GET profile/`

Who the student is, in the portal's own words. **This one exists** — it answers
401 without a token, where `me/` and `student/` answer 404 — and it is where a
real name and surname come from instead of the code someone signed in with.

```bash
curl https://portal.dii.tj/api/mobile/profile/ \
  -H "X-API-Key: $PORTAL_API_KEY" \
  -H "Authorization: Bearer $TOKEN"
```

Nothing in it is insisted on, because the exact shape has not been seen yet:
`lib/data/portal/portal_details_parse.dart` looks for every field under every
name it might plausibly arrive under, at the top level or one container deep,
and a field nobody sends costs a line on a screen and nothing else.

| The app looks for | Shown as |
|---|---|
| `full_name`, `fullname`, `student_name`, `fio`, `display_name` | the name on Profile |
| `last_name`/`surname` + `first_name`/`name` + `patronymic` | assembled surname-first — `Safarbekov Osim`, which is how the portal writes a name everywhere else |
| `major`, `speciality`, `programme`, `faculty`, … | the speciality line |
| `year`, `study_year`, `course` | `Course: 2` |
| `is_active` | the Active badge |
| `absence_hours`, `missed_hours`, `propuski`, … | **the absence figure on Profile** |
| `absence_limit`, `max_absence_hours`, `absence_norm`, … | what it is counted against |
| `{"attendance": {"hours": 30, "limit": 36}}` | the same two, named by what contains them |

A debug build prints what the reply actually said — field names and values, never
the token — for both this call and the login reply (`PortalApi._traceStudent`).
One sign-in on a phone inside Tajikistan is enough to shorten those lists to the
truth.

The merge is additive: what this call says wins over the login reply field by
field, and a field it leaves out keeps the value the login reply gave it
(`StudentProfile.mergedWith`). The username is never taken from here — the cache
and the photo file are keyed on it.

### Calls that do not exist yet

`GET updates/` and `GET grades/` are asked for and answer 404 today, which the
app reads as "the portal does not publish this" and says plainly — once a day
rather than once a launch, see
[§4](#what-the-app-is-allowed-to-ask-the-portal-for).
**There is no grades call — do not invent one.** The shapes being asked for are
in [§7](#7-what-the-portal-still-needs-to-add), and
`test/domain/portal_updates_parse_test.dart` and
`portal_grades_parse_test.dart` are the executable version of the request: when
the endpoints land, the work is confirming those files rather than writing a
parser.

`GET me/` and `GET student/` do not exist either; `profile/` is the one that
does.

**Courses are not needed.** The subject list is the unique courses in
`attendance_summary`, with the teacher read off `entries` — whoever takes most of
a subject's lessons.

### Where this lives

| | |
|---|---|
| The URLs and field names | `lib/data/portal/portal_api.dart` |
| HTTP, headers, failures | `lib/data/portal/portal_client.dart` |
| How often any of it may be called | `lib/data/sync_policy.dart` |
| JSON → the app's own shapes | `lib/data/portal/portal_parse.dart` (the schedule) and `portal_details_parse.dart` (the student) |
| A recorded reply, as a test | `test/support/portal_reply.dart` |
| The key | `env/portal.json`, gitignored |

---

## 7. What the portal still needs to add

*This section can be sent to whoever maintains `portal.dii.tj` as it stands.*

The app already works against `POST login/`, `GET schedule/` and `GET photo/` —
the schedule call in particular gives everything in one request. Three screens
are finished but empty, waiting on data only the portal can expose. **None of
them requires a change to anything that already exists**, and the app behaves
correctly today without them: each screen says "Not available yet" rather than
showing anything invented.

Conventions throughout, as the existing calls already do them: trailing slashes,
`X-API-Key` on every request, `Authorization: Bearer <token>` on everything after
sign-in, JSON.

### 7.1 Announcements — `GET /api/mobile/updates/`

The app has an Updates tab where students read posts from the university:
timetable changes, exam notices, deadlines. There is nowhere for those to come
from today.

A list, in any order — the app sorts. `{"results": [...]}` works too if DRF
pagination is easier.

```json
[
  {
    "id": 12,
    "title": "Midterm timetable published",
    "body": "The midterm timetable is at https://portal.dii.tj/exams/ from Monday. Bring your student card.",
    "published_at": "2026-10-14T09:30:00Z",
    "author": "Dean's office"
  }
]
```

| Field | Required | Notes |
|---|---|---|
| `body` | one of `body`/`title` | plain text. Any `http(s)://` URL in it becomes a tappable link and opens in the phone's browser. No HTML or markdown is parsed — please don't send any |
| `title` | one of `body`/`title` | shown bold above the body |
| `id` | no | number or string. Without one the app derives a stable key from the content |
| `published_at` | no | any ISO 8601 date. Without one the post sorts to the bottom and shows no date |
| `author` | no | "Dean's office", "Administration" — shown small above the title |

If the portal is Django + DRF, this is the whole feature — a model, a
`ModelSerializer`, a `ListAPIView` filtered to `is_published=True`, and a
`ModelAdmin` so staff can post without a developer. Then someone writes a post in
the admin, ticks "published", and it is on every student's phone at the next
sync.

If a post should only go to some students — one faculty, one year — say so and
the filtering can be done on the app side instead.

### 7.2 The student's own details — five fields

*Partly answered: `GET /api/mobile/profile/` exists, and the app now reads it —
see [§6](#get-profile). What is below is the shape being hoped for inside it.
If the reply already carries these under other names, nothing needs to change on
the portal's side: send a sample and the app's list of spellings gets shortened
to it.*

Profile is built to match the portal's own web profile page. The photo, the name
and the code work; the rest is absent because nothing in any reply contains it.

Either on the login reply, beside whatever it already returns, or on
`GET /api/mobile/profile/`. The app does not mind which and reads both the same
way.

```json
{
  "token": "...",
  "full_name": "Sharipov Abubakr",
  "group": "CS-2A",
  "speciality_code": "310304-BENF",
  "major": "Computer science",
  "year": 2,
  "is_active": true
}
```

| Field | Shows as | Also accepted under |
|---|---|---|
| `major` | `Speciality: 310304-BENF Computer science` | `programme`, `program`, `speciality`, `specialty`, `faculty`, `department`, `direction` |
| `speciality_code` | the code, in tabular figures beside the name | `specialty_code`, `programme_code`, `major_code`, `code` |
| `year` | `Course: 2` | `study_year`, `course`, `course_number`, `grade` — number or string |
| `is_active` | an "Active" badge, shown only when true | `active` |

Every one is optional, and the line simply does not appear without it.

### 7.3 Absence hours and the limit — two numbers

**This is the one that matters most.** The portal's web profile shows "Absence
hours this semester: 30 / 36" with a bar and a warning as it fills. The app has
the card built, but `attendance_summary` counts *lessons*, not hours, and
nothing states the limit — so until these arrive the card counts classes missed
out of classes marked, which is true and is not the number a student is judged
on. Two numbers that disagree about whether someone can sit an exam is the worst
thing this app could show, and it is why the figure is taken from the portal the
moment the portal sends one.

Either on `GET profile/`, where the web profile gets it from, under
`absence_hours` and `absence_limit` — the app reads it there first — or at the
top level of the existing schedule reply, beside `date_range`:

```json
{
  "date_range": {"first": "2026-09-01", "last": "2026-12-25"},
  "absence_hours": 30,
  "absence_limit": 36,
  "entries": [],
  "attendance_summary": []
}
```

Also accepted: `absences_hours`, `missed_hours`, `absent_hours`,
`skipped_hours`, `propuski`, and `absence_hours_limit`, `max_absence_hours`,
`absence_norm`, `hours_limit` — plus the two of them nested together under
`absence` or `attendance`. All read as whole numbers, and zero is an answer.
With them the card switches to the portal's own framing automatically — "30 /
36", a bar, and a warning as it fills. If the limit varies by student or
speciality, send that student's own limit.

### 7.4 Marks and GPA — `GET /api/mobile/grades/`

Profile has a Marks section and a GPA card that both say "Not available yet". The
app deliberately has no parser for data it has not seen, because showing students
numbers that might be wrong is worse than showing nothing.

**It is a question first:** what does the portal already have? If marks exist in
a table somewhere, send a sample reply in any shape and the app will be made to
read it rather than asking anyone to reshape it.

If a shape is easier to be given, this one fits the screen:

```json
{
  "gpa": {"current": 3.72, "cumulative": 3.65, "scale": 4.0},
  "courses": [
    {
      "course": "SS 201 — Culturology",
      "total": 78,
      "max": 100,
      "letter": "B+",
      "grades": [
        {"title": "Midterm", "score": 36, "max": 40, "weight": 40},
        {"title": "Final",   "score": 42, "max": 60, "weight": 60}
      ]
    }
  ]
}
```

A flat list — one row per mark, each naming its course — also works if that is
closer to how the data is stored. What the screen needs per subject: each mark's
name, its score, what it was out of, what it is worth, and the subject's total.
Both GPA figures are optional; the card shows whichever arrives.

### 7.5 Two smaller questions

**How long does the bearer token last, and could there be a refresh call?** The
app now keeps the student's password (in the Android keystore, only when they
leave "Stay signed in" on) and signs in again by itself when a token stops
working, because being asked to retype a password every few days was the single
biggest complaint. Knowing the lifetime would let it renew *before* a call fails
rather than after. A refresh endpoint would let it stop keeping a password at
all, which would be better still.

**Is `late` counted as attended?** `attendance_summary[]` gives `present`,
`absent`, `late`, `excused` and `not_marked`, and the app now treats a late
arrival as attendance that costs nothing — which is what the reply itself
implies by keeping the two in separate columns. **Settled by measurement**: a
student held the app next to the portal's own web profile and the app said two
absences more than the registry did, and had exactly two late marks. If the
registry does charge for one, `kLateWeight` in
`lib/domain/models/attendance.dart` is the one constant to change.

### 7.6 One request in return

Please don't change `GET /api/mobile/schedule/` without a heads-up. The app reads
it tolerantly — a missing field loses one field, a bad row loses one row, never
the semester — but `attendance.status`, `date`, `start_time`, `course` and the
`attendance_summary` counts are what every screen is built from.

---

## 8. Testing

```bash
./build.sh test     # flutter analyze, then flutter test
```

277 tests, all passing, and `flutter analyze` must be clean before any commit.

**Unit tests** cover the pure domain: `resolveDay` across semester edges,
`scheduleDiff`, exam periods, the reminder planner, local time, weekdays, search,
course labels, attendance maths, the widget payload, and every portal parser
against recorded replies.

**Portal tests** go further than parsing. `test/domain/portal_request_test.dart`
captures a real request through a `MockClient` and asserts the finished URL and
headers, because "login is broken" is not answerable by reading a constant.
`test/domain/stay_signed_in_test.dart` drives a real `PortalRepository` against a
portal whose tokens die, and counts the logins as well as the outcomes — a
renewal that fires four times on one launch looks perfectly correct from the
screen.

**Widget tests** pump real screens: every screen at 1.3× text and on a 360×640
phone with no overflow (`accessibility_test`), no Material component anywhere
(`house_style_test`), no drop shadows, sign-in and sign-out routed end to end,
TalkBack semantics, tab-to-top, the warm start, and the regression cases that
once shipped broken.

**Preview rendering** draws every screen to a PNG without a device:

```bash
flutter test --update-goldens test/preview/render_screens.dart
```

### Manual checklist

On a real phone, inside Tajikistan, with `env/portal.json` filled in.

**Signing in**
- [ ] A wrong password says so, and stays on the screen.
- [ ] The eye reveals the password, and hides it again.
- [ ] A real student ID and password reach Today — with Android's notification
      prompt on the way, and no screen of Unify's own in front of it.
- [ ] The phone offers to save the login once the portal has accepted it, and
      fills both fields in on a later visit.
- [ ] A wrong password is *not* offered for saving.
- [ ] Force-quit and reopen: straight to Today, no sign-in.
- [ ] Leave it a week with "Stay signed in" on and open it again: still Today.
      This is the one that used to fail.
- [ ] With "Stay signed in" off, the same wait ends at the sign-in screen. That
      is correct — there is nothing kept to renew with.
- [ ] Turn off wi-fi and mobile data, reopen: the timetable is still there, with
      "Offline · updated …" above it.

**Today and Week**
- [ ] Today's lessons match the portal website for the same day.
- [ ] A marked lesson shows Absent / Late / Excused on its row.
- [ ] Tapping a lesson shows the room, teacher, code and register.
- [ ] Week's strip moves a whole week per swipe; December names its exam week.
- [ ] The magnifier finds a subject by name, by code, by teacher and by room.
- [ ] Pull down on Today: it syncs and the indicator goes away by itself.

**Profile**
- [ ] The photo is the student's own and survives a force-quit (it is cached).
- [ ] An account with no photo shows initials, not a broken image.
- [ ] The attendance counts match the portal website exactly.
- [ ] Marks says "Not available yet" — there is no grades endpoint.
- [ ] Sign out returns to the sign-in screen, and the next launch asks again.

**Notifications**
- [ ] Android asks once, at the end of the first sign-in, and does not ask again
      on a phone that has already said yes.
- [ ] "Send a test notification" arrives.
- [ ] With an evening summary on, one arrives at the chosen time.

---

## 9. Releasing

### An APK to send to someone

```bash
./build.sh
```

Lands at `build/app/outputs/flutter-apk/app-release.apk`, about 60 MB. Whoever
installs it has to allow "install unknown apps" once, needs their own portal ID
and password, and has to be on a network that can reach `portal.dii.tj`.

Most of that size is one copy of the Flutter engine per processor type. For a
much smaller file:

```bash
./build.sh split
```

Three APKs of roughly 20 MB each. `app-arm64-v8a-release.apk` is the one almost
every phone made since 2017 wants.

### Before Google Play

1. **A Google Play developer account** — a one-off fee.

2. **The upload key already exists on this machine**, at
   `~/keystores/unify-upload.jks`, with `android/key.properties` pointing at it
   and holding its password. Both are gitignored and readable only by you.

   **Back both up somewhere other than this computer.** A copy of the `.jks` plus
   its password in a password manager is enough; the password is the
   `storePassword` line in `android/key.properties`.

   Losing it is recoverable but slow. Every new app on Play uses Play App
   Signing, so Google holds the key that actually signs what phones install and
   this one only gets your build to Google. If it goes missing: **Play Console →
   Play Store protection → Manage Play app signing → Request upload key reset**,
   which only the account owner can do and takes roughly two days. Nobody loses
   their installs; you just cannot ship that week.

   On a different machine, or if it is lost before the first upload:

   ```bash
   keytool -genkeypair -v -keystore ~/keystores/unify-upload.jks \
       -storetype PKCS12 -keyalg RSA -keysize 2048 \
       -validity 10000 -alias upload
   cp android/key.properties.example android/key.properties
   ```

   Without `key.properties` a release build **stops**. It does not quietly fall
   back to the debug key, because a debug-signed bundle looks exactly like a real
   one until Play rejects it. `./build.sh debug` needs none of this.

   To check what a bundle was signed with:

   ```bash
   jarsigner -verify -verbose:summary -certs \
       build/app/outputs/bundle/release/app-release.aab | head -20
   ```

   It should say `jar verified` and name `CN=Unify`. `CN=Android Debug` means the
   debug key, and Play will refuse it.

3. **An app bundle**, which is the format Play takes:

   ```bash
   ./build.sh bundle
   ```

   It lands at `build/app/outputs/bundle/release/app-release.aab`. An AAB cannot
   be installed with `adb` — use `./build.sh` for something to put on a phone.

   `flutter build appbundle` may print "failed to strip debug symbols" when the
   Android command-line tools are missing. `build.sh` looks inside the bundle
   itself and will tell you whether the native libraries really are stripped, so
   that message alone is not a failure.

4. **The application ID is `com.application.unify`**, changed from
   `com.unify.app` before any upload — the only moment it could be changed at
   all, because Play keys the listing to it permanently. It is fixed now.

5. **Store listing**: a short and a full description, at least two screenshots, a
   512×512 icon (`brand/play-store-icon-512.png` is ready), and a feature
   graphic.

6. **A privacy policy.** Play requires the page to exist even when there is
   almost nothing to say, and here there is almost nothing to say: Unify has no
   account of its own and no server of its own. What it keeps, it keeps on the
   phone.

7. **Data safety form**, answered from what the app actually does:

   - It collects nothing and sends nothing anywhere. The only network calls go to
     the university's own portal, with the student's own credentials.
   - Stored on the device: the portal's bearer token in the Android keystore; the
     student's own password, also in the keystore, and only if they left "Stay
     signed in" on; their cached semester and photo in app storage. None of it is
     included in Android's backup or in a phone-to-phone transfer.
   - "Sign out" deletes all of it.
   - Nothing is shared with third parties. There is no analytics, advertising or
     crash-reporting SDK in the app.

8. **Exact alarms.** The app declares `USE_EXACT_ALARM`, which Play restricts to
   apps whose core function is an alarm clock or a calendar. A timetable with
   "ten minutes before Physics" is the calendar case, and that is what to say if
   the review asks. It is declared because from Android 14 a target of API 34 or
   higher is not granted `SCHEDULE_EXACT_ALARM` by default, which would quietly
   turn every reminder inexact. If the declaration is ever refused, drop
   `USE_EXACT_ALARM` and the app falls back to inexact alarms on its own — late
   rather than never.

### Bumping the version

`version: 1.2.0+5` in `pubspec.yaml` is the source of both `versionName` and
`versionCode`; `UnifyConfig.version` in `lib/app/config.dart` carries the same
string for the About row and the `User-Agent`, and has to be changed with it.
Play will not take the same `versionCode` twice.

---

## 10. Why things are the way they are

Choices worth knowing about, newest first. Everything that no longer exists — the
Supabase schema, the admin panel, join codes, subgroups, the import pipeline,
Firebase push, demo mode — was removed when the portal became the source, and is
not recorded here.

**The absence figure says which lessons it is made of** *(26 Oct 2026)*. "12 of
your 36 hours are gone" is the half of the answer a student doubts, and the
other half was already on the phone: the portal marks every lesson it sends, so
a missed Tuesday is a date, an hour and the name of whoever took it. The card
opens a list of them, by subject, worst first. Where the portal's own total is
higher than the lessons it has dated, the screen says so in a line rather than
showing two numbers that disagree — `absencesBySubject` counts only what the
register calls absent, so the list and the figure above it can never drift.

**The absence figure is the portal's, to the number** *(25 Oct 2026)*. It read
two higher than the portal's own web profile, and two things were doing it. A
late arrival was charged as a whole absence, though `attendance_summary` keeps
`late` in its own column apart from `absent` — the app had invented a stricter
rule than the university and then warned a student about it. And a subject the
portal leaves out of its summary was counted off the timetable and added in,
which the portal's own total cannot see. Both are gone: `kLateWeight` is 0, and
`overallAttendance` sums the portal's own rows whenever there are any. A
subject the summary omits is still listed, still counted for itself, and no
longer changes the one number that has to agree with the registry. Three tests
hold the line, including the reported case as arithmetic.

**Search results open the lesson, not the day** *(25 Oct 2026)*. Tapping a
result jumped to the day it was on, which answered "when" and threw away
everything else the search had already found: a class four weeks out could not
be read at all without navigating to it. A tap opens the lesson sheet now, over
the results, so the next search is still underneath. A "Show in week" button on
the sheet lasted an hour before being cut — the sheet is a page of facts and
the jump was a second way of doing what closing it already does.

**Every request got a budget** *(25 Oct 2026)*. Resuming the app used to
re-fetch the whole semester, unconditionally, so a student switching between a
chat and their timetable through one lecture sent a dozen copies of the same
request; two calls that do not exist were asked for on every launch; and an
account with no photograph was asked about every launch for ever. None of that
is noticeable on one phone and all of it is multiplied by the size of the
university. The gates are in `lib/data/sync_policy.dart` and the counts are
asserted in `test/domain/request_budget_test.dart`, so the next change to this
has to say out loud what it costs. A pull-to-refresh is the one path that always
goes through, because somebody is standing there asking. See
[§4](#what-the-app-is-allowed-to-ask-the-portal-for).

**`GET profile/` turned out to exist** *(25 Oct 2026)*. §7.2 asked for a name
and a speciality, "either on the login reply or on a new `GET profile/`". The
endpoint answers 401 rather than 404, which means it is there — `me/` and
`student/` are the ones that are not. Until this, Profile could only show the
student code someone signed in with. The parser insists on no spelling, because
the exact shape still has not been seen from this side of the border; one
sign-in with a debug build prints what it really says.

**The attendance figure comes from the portal first** *(25 Oct 2026)*. The app
counted absences in lessons because nothing in any reply carried hours. That
number is true and it is not the one the dean's office uses, and two numbers
that disagree about whether someone may sit an exam is the worst thing this app
could show. `profile/` is read for `absence_hours` and `absence_limit` first,
the schedule reply second, and the lesson count only when neither says anything.

**A subject was counted twice when the two replies spelled it differently**
*(25 Oct 2026)*. `attendance_summary` and `entries` both name a subject, and the
app matched them on the printed label — so a subject that arrived with a code in
one and without it in the other was kept twice, and every absence in it showed
up twice on Profile. They are matched on the course code now, or on the name
when either side lacks one, with spacing and case ignored. `sameSubject`.

**The logo stopped blending to white** *(25 Oct 2026)*. "Two lights, one U" put
the meeting point inside the letterform: a white band across the widest part of
a heavy stroke, which at launcher size reads as glare on a magnet rather than as
two things becoming one. The U is white now and the two lights are the glow
behind it — the same glow that sits behind the Today header — which says the
same thing, keeps the letter crisp at 24px, and stops a black icon disappearing
into a black wallpaper. The geometry moved to `tool/mark.py` at the same time,
because three generators each had their own copy of it. See
[§5.10](#510-logo).

**Staying signed in, and the password reversed back in** *(19 Oct 2026)*. The
feedback was one sentence: *"it's not stable by means of every time you've to
login again."* It was not a mistake — it was a decision working exactly as
written, costing far more than it was worth. The portal expires tokens and has no
refresh call, so an app holding only a token could do nothing but ask the student
to retype a password every few days, which is both the worst kind of friction and
a good way to teach someone to type a password into anything that asks. The "Stay
signed in" switch is back, on by default.

The privacy argument that removed it still stands on its own terms — a password
the app does not hold cannot leak from it — and three things answer it: nothing
is held that the phone's own password manager would not hold anyway, and that is
now actively encouraged; the keystore and the cache are excluded from Android's
cloud backup *and* from phone-to-phone transfer, which also closes a real way to
be locked out, since the encrypted file would travel while the hardware key that
decrypts it stayed behind; and turning the switch off gives exactly the old
behaviour.

**The notifications explainer was deleted** *(19 Oct 2026)*. It sat between
signing in and the timetable to ask, in Unify's words, the question Android was
about to ask in its own — with a "Not now" to get past and a mocked-up
notification to look at. The spec asked for it; on a phone it read as a toll
gate. One screen fewer, one route fewer, and "has seen the explainer" is no
longer a third state the router has to carry. It also stopped asking for exact
alarms, which opened a full system settings page — defensible after someone taps
"Turn on notifications", indefensible as part of arriving.

**The portal became the source of the timetable** *(16 Oct 2026)*. One call —
`GET schedule/` — answers the question the whole app was built around: it returns
one student's entire semester, every lesson already on its date, with the
register attached. Everything Unify had built to *reconstruct* a day — join
codes, student groups, subgroups, odd/even weeks, an admin panel, an xlsx/csv
import pipeline, a Supabase schema with validating RPCs, and Firebase push —
existed to carry a timetable from a spreadsheet to a phone. The portal carries
it, so all of it went. The domain lost two of its three layers: `resolveDay` used
to take a course, a subgroup and a date and rebuild the day from a weekly grid, a
parity rule and a list of overrides; it is now "which of these is on this date".

**What a student types is their portal username and password.** The original
spec's "no accounts, no passwords, ever" was a privacy promise made when Unify
had to invent an identity of its own. Signing in to the account a student already
has is a *smaller* intrusion than that promise was protecting them from.

**There is no demo mode.** It was a build flag that swapped in an in-memory
repository and let any username and password through. A real build could not
reach it, but the sample data shipped inside `lib/`, and the instruction was
unambiguous: real auth only. The semester generator survived as
`test/support/sample_semester.dart` — the tests still need a believable timetable
and the previews still render without an emulator — but `lib/` now contains no
made-up anything. The cost is real and worth naming: the app cannot be shown to
anyone outside Tajikistan.

**"Cancelled" is derived, by diffing syncs.** A portal reply only ever describes
how things are now. `scheduleDiff` compares each sync against the one before it,
and that is the only place the app can learn that a class was dropped or moved —
and where the change notification comes from. There is no push, and there does
not need to be: the sync knows what changed, and a local notification is
indistinguishable to the person holding the phone.

**The portal's own percentages are not used.** See
[§6](#the-percentages-are-not-used). `present_pct` divides by every lesson of the
semester including the ones that have not happened, so a student who has attended
all seventeen of their marked lessons is shown "18%".

**Grades and GPA were built ahead of the endpoint**, with the parser written to a
documented shape and a test asserting it, so the day the call answers the cards
appear with no further work. Until then they say "Not available yet" rather than
showing a number the app worked out itself — a guessed endpoint and an invented
number are the same mistake twice.

**`MaterialApp`, with every Material visual switched off.** `CupertinoApp` would
fight the ecosystem: plugins, pickers and overlays all expect Material ancestors.
So Material provides only plumbing — `Navigator`, `Overlay`, `MediaQuery` — and
nothing it draws survives into a screen.

**Native squircles instead of a package.** Current Flutter ships
`RoundedSuperellipseBorder` and `ClipRSuperellipse`, which draw true continuous
curvature, so there is no fallback and one fewer dependency. All of it goes
through `USquircle`.

**Release signing stops rather than falling back.** It used to fall back to the
debug key so a machine with no keystore could still build a release. That was a
mistake: a debug-signed bundle looks exactly like a real one right up until Play
rejects the upload, which is far too late to find out.

**The global error handler is deliberately silent in release.**
`FlutterError.onError` and `PlatformDispatcher.instance.onError` are installed as
the first thing `main` does, so a failure in `bootstrap` is covered too. In debug
they present as always; in release they swallow. There is no crash reporter and
there will not be one, a Dart stack trace in front of someone trying to find
their next class is noise they cannot act on, the screen behind it usually still
works, and whatever failed is retried on the next sync.

**Riverpod's automatic retry is switched off.** Riverpod 3 retries any provider
that throws — ten times, backing off from 200ms to 6.4s — which showed up in a
portal log as a burst of identical requests from one tap. A call that failed has
a cached semester behind it and a quiet "Offline · updated 2 h ago" to say so,
and a student pulls to refresh when they want it tried again.

**Planning reminders coalesces instead of racing.** On a cold start four things
ask for a plan almost at once — the first frame, the preferences loading, the
cache, then the portal — and every one of those calls is fire-and-forget from a
listener with nobody to catch what it throws. Two overlapping passes clear the
same reminders before either re-plans them and, worse, both read the same
"already told them" set before either writes it back, which is how a student gets
told twice that one class moved. One pass at a time now, with a rerun queued if
something asks while it is working.

### Still open

**Text scaling above 1.3×.** The bar is 1.3×, and every screen is tested there
and on a 360×640 phone. Layouts flex rather than clamping `textScaler`, so larger
settings still work — they are just not asserted.

**The token's lifetime.** Unknown. The app recovers from an expired one rather
than predicting it, which works but means the first call after an expiry always
costs a round trip it did not need.


**What `GET profile/` actually contains.** The call exists and the app reads it
tolerantly, under every field name the details might plausibly arrive under. One
sign-in with a debug build inside Tajikistan prints the real answer and shortens
those lists — see [§6](#get-profile).

**Whether `schedule/` could be conditional.** It is the biggest reply by far and
almost always identical to the last one. An `ETag` and a `304` on it would cut
what the portal sends to a fraction, and the app would need a header and a cache
line. Worth asking the portal team for once the rest of [§7](#7-what-the-portal-still-needs-to-add) is in.

---

## 11. Troubleshooting

**`Missing "unzip" tool`** — install `unzip`; see [§2](#2-getting-it-running).

**`flutter: command not found`** — Flutter is not on your `PATH`. Re-read
[§2](#2-getting-it-running), and open a *new* terminal afterwards.

**The first `flutter` command takes forever** — it is downloading the Dart SDK
and build tools, about 600 MB. Once only.

**`No supported devices connected`** — start an emulator, or plug in a phone with
USB debugging on, then `flutter devices` to confirm it is seen.

**Gradle or Java errors** — Unify builds against Java 17. If you have several
JDKs, point Flutter at the one Android Studio ships:

```bash
flutter config --jdk-dir "<path to Android Studio>/jbr"
```

**Every call comes back 403** — `PORTAL_API_KEY` is empty or wrong. A plain
`flutter run` does not pass `env/portal.json`; use `./build.sh run`.

**"No connection" on every request, from outside Tajikistan** — that is the
network. The portal refuses connections from abroad.

**Signed in, then signed out again a few days later** — the portal refused the
stored password, which means it was changed on the portal's own website. Signing
in with the new one is the fix. An *expired token* no longer does this.

**Notifications not arriving** — check the switches in Profile, tap "Send a test
notification" (it reports exactly which step failed), and then check the phone's
battery settings. Xiaomi, Samsung, Huawei, Oppo/Realme and Vivo all kill
background work aggressively, and Unify has to be allowed to run in the
background for scheduled reminders to fire on time.

---

## 12. Project map

| Where | What is in it |
|---|---|
| `README.md` | this file — the spec, the rules, the API and the decisions |
| `build.sh` | one command for everything; checks the toolchain first |
| `lib/app/` | theme, router, providers, bootstrap, build config |
| `lib/design/` | colours, type, components, the squircle, the logo painter |
| `lib/domain/` | models, the resolver, the sync diff, exam periods, the reminder planner — pure Dart, no Flutter import, all tested |
| `lib/data/` | the portal client and its parsers, the repository, the keystore, the caches, and `sync_policy.dart` — how often any of it may be asked for |
| `lib/features/` | the screens |
| `lib/services/` | notifications, background sync, the widget bridge |
| `lib/l10n/` | `app_en.arb` and the generated localisations |
| `android/` | the Android app and the Glance home screen widget |
| `ios/` | the iOS runner, scaffolded and configured, never compiled |
| `brand/` | logo and icon artwork, and the rejected concepts |
| `env/` | `portal.example.json`; `portal.json` and `test-login.json` are gitignored |
| `test/` | unit, widget and preview tests, plus the sample semester |
| `tool/` | `mark.py`, the logo's geometry, and the generators that read it: the launcher, themed and notification icons, the splash images, the brand preview sheet — plus the icon font generator |
