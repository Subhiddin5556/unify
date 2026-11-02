# How it is built

*How the app is put together, and the reasoning behind the parts that are not obvious.*

[← back to the README](../README.md)

---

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

The numbers live in **`lib/data/sync_policy.dart`** and the state machine that
applies them is **`lib/data/portal/request_gate.dart`** — no network, no
storage, no portal vocabulary, just "may this go out?" over a clock, which is
why it can be unit-tested on its own in `test/domain/request_gate_test.dart`.

Every request is budgeted in plain
numbers, and `test/domain/request_budget_test.dart` counts what actually goes
out:

| | |
|---|---|
| Opening the app | syncs only if the cached semester is older than `freshFor` (1 h). Below that nothing is sent and the cache is what is shown |
| Coming back to it | needs `resumeFreshFor` (6 h), so in practice a resume sends nothing. Resuming is not a decision — it happens a few times a lecture, and it was most of the traffic |
| Pull-to-refresh | **always** reaches the portal — somebody is asking — but not twice inside `pullFloor` (15 s). This is the path with no long floor under it, and the answer to every wait above: pull if you want it sooner |
| Two triggers at once | one request. A resume and a pull in the same frame share one in-flight `Future`, as the sign-in renewal already did |
| A portal that could not answer | left alone for `firstBackoff` (1 min), doubling to `maxBackoff` (30 min). A `Retry-After` header beats all of it. A pull still gets through |
| `grades/`, `updates/` | a 404 is remembered (`lib/data/missing_endpoints.dart`) and the call is skipped for `probeMissingEvery` (24 h), so the morning after the portal ships one every phone finds it |
| `photo/` | cached on disk for good; an account with **no** photo is remembered the same way, instead of 404ing once per launch for ever |
| `profile/` | once every `detailsFreshFor` (2 h) rather than beside every schedule — a name does not change between two lessons |
| The background task | **never touches the network.** It re-plans reminders from the cache |

Nothing here is a timer: the app never wakes up to poll, and there is no moment
when every phone in the university syncs at once. These are floors under things
a student sets off themselves. The steady state for one student is one or two
requests per sync, and a handful of syncs a day at most — a pull when they want
one, and otherwise an hour between anything the app asks for by itself.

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

On Android each one carries the mark twice: `ic_notification`, a white
silhouette, as the small icon Android tints and puts in the status bar, and
`ic_notification_large` — the app icon as it really looks, glow and all — at
the side of the notification itself, which is the one place Android draws it in
colour. Both are generated by `tool/make_android_icons.py` and both are named
in `res/raw/keep.xml`, because a resource that only a Dart string mentions is
one the release shrinker deletes.

All local, in three channels. On every sync, and on every resume whether
it synced or not, the whole plan is cancelled and rebuilt for the next seven
days from the latest data, so a reminder can never outlive the lesson it was
about. The background task does the same roughly every six hours **from the
cache**, without touching the network: its job is to roll the seven-day window
forward for a student who has not opened the app in a while. The planner is a pure, unit-tested function
built on `resolveDay`.

#### Both platforms, from one enum

`UnifyChannel` describes each notification twice — as an
`AndroidNotificationDetails` and as a `DarwinNotificationDetails` — and
`notificationDetails()` hands over both at once. Nothing in
`NotificationService` resolves a platform implementation without the other
platform's branch beside it.

That rule is there because breaking it cost iOS the entire feature. Every call
in the service used to reach for `AndroidFlutterLocalNotificationsPlugin`
alone, and on an iPhone:

* `initialize` **throws** `ArgumentError('iOS settings must be set…')` when it
  is handed Android settings with no `iOS` beside them. It is not a quiet
  no-op. The `catch` around it left `_ready` false,
* so `apply()` returned without scheduling anything — no reminder, ever —
* and `sendTest` reported "not ready", while `hasPermission` answered a flat no
  to a phone that had said yes, because the Android implementation it asked is
  null there.

Nothing on screen could say any of this, and nothing failed in CI, because the
only platform anybody ran tests on was the one that worked.
`test/domain/notification_platforms_test.dart` is the guard: a channel that
cannot describe itself to iOS fails there.

**Half of the fix is native, and no test on this side can reach it.**
`ios/Runner/AppDelegate.swift` sets
`UNUserNotificationCenter.current().delegate`. The plugin does not do this for
itself — it registers as an *application* delegate and relies on
`FlutterAppDelegate` forwarding the notification-centre callbacks to it, which
only happens once something has made `FlutterAppDelegate` that delegate. Its
own example app has the line in the same place and its README asks for it
outright. Without it, a reminder firing while Unify is on screen is delivered
to the app and shown to nobody, and a tap never reaches
`didReceiveNotificationResponse`, so `onTapped` never fires and the router
never opens the day. Neither fails loudly. If iOS notifications ever go quiet
again, that line and the `InitializationSettings` handed to `initialize` are
the two places to look.

iOS has no channels, so the nearest equivalents carry the same intent — the
channel id as `threadIdentifier`, which stacks a week of reminders into one row
in Notification Centre, and an `InterruptionLevel` standing in for
`Importance`: `active` for a class in ten minutes, `passive` for the evening
summary. `presentBanner` and `presentList` are set explicitly, because without
them a reminder that fires while Unify is open is delivered to the app and
shown to nobody — the iOS failure that looks like it works in testing. No
badge on either platform: nothing here keeps a count.

**iOS holds 64 pending notifications and refuses the rest.** A full week of a
heavy timetable comes to around fifty-five, so this is reached by real students.
`apply()` takes the soonest 64 (`NotificationService.iosPendingLimit`), which
keeps tomorrow and loses next Friday — the right way round, since the next sync
re-plans the window long before its far end arrives.

The notification permission is asked for **once, at the end of signing in**
(`NotificationService.askToNotify`), and skipped entirely when the answer is
already yes. iOS is told `requestAlertPermission: false` at initialisation so
its prompt does not appear during the first launch, before a student has seen
the app; it is asked for on the same beat Android's is. There is no explainer
screen — one was removed because it asked the same question twice, once in
Unify's words and once in the system's.

Exact alarms are never prompted for: `USE_EXACT_ALARM` is declared in the
manifest and granted on install. `apply()` still checks `canScheduleExactly()`
and falls back to inexact alarms, so a device that disagrees gets reminders a few
minutes late rather than none. On iOS that check answers yes outright — there is
no permission to refuse, and a `UNCalendarNotificationTrigger` fires when it says
it will.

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

# Why things are the way they are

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
[the request budget](#what-the-app-is-allowed-to-ask-the-portal-for).

**`GET profile/` turned out to exist** *(25 Oct 2026)*. The portal notes asked for a name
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
[the logo](design-system.md#510-logo).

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
[the portal API notes](portal-api.md#the-percentages-are-not-used). `present_pct` divides by every lesson of the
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
those lists — see [`GET profile/`](portal-api.md#get-profile).

**Whether `schedule/` could be conditional.** It is the biggest reply by far and
almost always identical to the last one. An `ETag` and a `304` on it would cut
what the portal sends to a fraction, and the app would need a header and a cache
line. Worth asking the portal team for once the rest of
[what the portal still needs to add](portal-api.md#what-the-portal-still-needs-to-add)
is in.
