# Changelog

What changed in each version a student could install. Dates are when the build
was cut, not when it reached a phone.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and the version is the one in `pubspec.yaml` — `1.2.0+5` is version 1.2.0,
Android versionCode 5.

## Unreleased

### Added

- **Two home screen widgets, rebuilt.** *Current Lesson* is a ring in the app's
  amber that fills as the lesson runs, with the time left counting down in the
  middle of it, the subject and the room beside it, and — where there is room —
  what follows. It knows five states and handles all of them without the app:
  *First lesson in 25 min* before anything starts, the ring while a lesson is
  on, *Break · 8 min* between two of them, *Done for today* with tomorrow's
  first lesson under it, and *No lessons today* on a weekend, naming the next
  school day. *Today's Lessons* is the day as a list — the lesson you are in
  picked out, the ones behind you dimmed, the ones ahead ordinary — and it
  becomes tomorrow's list the moment the last one ends, with a header to say
  so. Both resize from a single row to a full square; both are set in Inter,
  the app's own typeface, with tabular figures so a ticking countdown does not
  shuffle the words beside it.
- **Both widgets are the width of the screen** and land three rows tall, which
  is the shape a ring and a sentence side by side want. They drag taller for
  more of the day and shorter down to a single lesson.
- **They are set in Inter**, the typeface the app is set in, rather than in the
  system's. That takes drawing them rather than laying them out on Android: the
  platform refuses to load a font resource inside the launcher's process,
  whatever the resource table says, so the card, the ring and every word are now
  drawn in our own process and handed over as a picture. The ring is the app's
  own ring while we are at it — the same stroke, the same round cap, the same
  figure and `min` under it as the Today screen.
- **On iOS the countdown ticks by the second**, with the app closed: WidgetKit
  draws `Text(timerInterval:)` and a circular `ProgressView(timerInterval:)`
  itself. Android counts in whole minutes, because a drawn picture cannot tick
  and Inter was worth more than the seconds.

- **The profile photo travels into the top bar.** A circle with the name under
  it, as before — but scrolling shrinks it to 30px and moves it into the bar,
  where it stays with the name beside it while the rest of the screen scrolls
  under. One circle the whole way: it is never faded out and replaced by a
  second copy. Tapping it opens the photo full screen, where it pinches to
  zoom and a flick or a tap closes it. (It was a full-bleed picture across the
  top of the display for a version. A circle is what a student looks like in a
  university record; 350 pixels of face is what they look like on a social
  network.) Accounts with no photo — plenty of them —
  get the same block with the initials at display size, so nothing jumps on
  the day a picture arrives. What used to be stacked under a 120px avatar in a
  card is a grouped list under the photo now: the student code, the speciality
  and the course, one fact to a row with its caption beneath it, and a tap on
  the code copies it.
- **A share bar under each subject** on the Absences breakdown: how much of
  *that* subject is gone, in its own colour, as the 3px bar the design system
  allows a subject's colour to be. Four in a twelve-lesson seminar and four in
  a sixty-lesson lecture course read identically as numbers and are not
  remotely the same semester. No green-amber-red: the limit is for the whole
  semester, not per subject, and a severity scale would be the app inventing a
  rule the university does not have.
- **Today says what the register made of the day**, once the day is over —
  "3 of 3 marked present", "1 of 3 missed", or "Nothing marked yet", which is
  what most of a day looks like until the teachers get to it. The ticks were
  already down the timeline; counting them off a list is work the screen can
  do.
- **A Today button on Week**, while the open day is not today. Swiping three
  weeks out was easy and swiping back was the only way home. It is absent on
  today itself, where it would be a control that looks tappable and does
  nothing.
- **A sign-in that fails says whose fault it is.** "No connection. Check your
  internet and try again." was shown for both a phone with no network *and* a
  portal that would not answer — so an outage at the university sent students
  to their wifi settings, and the red text under the button read like one more
  thing they had typed wrong. The two are now told apart at the point the
  request fails (a name that will not resolve is this phone; a timeout or a
  refusal is the far end), and a failure that is nobody's doing is drawn as a
  quiet blue notice with the offline mark rather than in the red this app uses
  for "you typed this wrong". The portal turning Unify away says that too, in
  those words.
- **Where the absences are.** The Absences screen opens with a breakdown by
  subject — what was missed in each, over how many lessons that subject has —
  above the list of which days they were. Four in one subject is a different
  semester from one in each of four, and that was the first question anybody
  asked of the figure on Profile. The counts are the portal's own
  `attendance_summary` rows, the same ones the figure is summed from, so the
  breakdown always adds up to the number it breaks down; where the portal
  sends no summary it is the app's count off the register, and never a mixture
  of the two.
- **A pace, in the skip calculator.** Instead of a fortnight of days with tick
  boxes, the screen now spreads what is left over every teaching day the
  portal has published between now and the end of the semester, and says it as
  a rate: "2 lessons a day", "Nearly 1 lesson a day", or "1 lesson every 3
  teaching days", with the lessons and days it is spread over under it.
  Eighteen left until the midterm and eighteen left until December are the
  same number and two completely different semesters, and the day-picker could
  not tell them apart: it answered "can I miss Thursday" and stopped a
  fortnight out. Rounded down throughout, so the error is always the safe one.
- **A privacy policy inside the app**, at Profile → About. Google Play's User
  Data policy asks for one in Play Console *and* "within the app itself", of
  every app, including one that collects nothing — and Unify had only the
  first. It is the policy itself rather than a link out, because a link is
  only as good as the page behind it and one that 404s during review is worse
  than none: what it keeps and where (the keystore, the cache), that the only
  connection it makes is to `portal.dii.tj` over HTTPS with the student's own
  login, that there is no analytics, advertising or crash reporting in it, and
  that signing out deletes all of it. A test checks every one of those claims
  against the app rather than trusting them, so the sentence and the code
  cannot drift apart.
- **"How many can I miss."** A second row on the attendance card opens a
  calculator built from the student's own timetable: how much of the allowance
  is left, how many whole days ahead that actually covers, and a list of those
  days with what each one costs — tick them and watch the total move. Counted
  off the real days in order rather than divided by an average, so a part-day
  never rounds up, and nothing it is asked to imagine is saved anywhere. The
  card stated a figure; this answers the question a student has while reading
  it.
- **Which lessons.** The attendance card opens the list behind the figure:
  every lesson the register marks absent, oldest first, with the day, the hour
  and who took the class.
- **The student's real name**, read from `GET profile/` along with the
  speciality and the year. Profile no longer shows the student code where a
  name belongs.
- An iOS build that runs on a real iPhone. `./build.sh iphone` installs a
  **release** build, because Flutter's debug build runs Dart in a JIT that a
  modern iPhone will not run — so the mode that existed before could not be
  installed on the phone it was for. `./build.sh iphone-debug` keeps hot
  reload for a simulator. See
  [docs/development.md](docs/development.md#on-an-iphone).
- Continuous integration: the analyser, the formatter, the generated
  translations and the full suite on every push and pull request.
- **A home screen widget that counts the lesson down, on both platforms.** It
  answers the two questions a timetable is actually opened for — how much
  longer is this, and what have I got after it — without opening anything:
  "NOW · 23 min left", the subject, "until 11:20 · Room 204", a bar filling
  across the bottom, and the next lesson under it. Android is Jetpack Glance,
  iOS is a new WidgetKit extension in Swift, and both draw the same thing.
  **Dragging it bigger adds more of the day rather than bigger text**: 2×1 is
  the countdown and the subject, 4×1 adds the room, 4×2 adds the progress bar
  and what follows, 4×3 adds the three lessons after that. On iOS the three
  sizes map to small, medium and large, and on iOS 16 and later it also goes
  on the **lock screen** as a rectangle, a circular gauge or an inline line —
  where the minutes left of a lecture can be read without unlocking anything.
  Once today is done it switches to tomorrow, and past tomorrow it names the
  weekday, so a Sunday evening shows Monday's first class. (The widget before
  this one was handed a finished picture — "Room 204 · 10:30" — worked out by
  the app at the moment it last synced. A countdown cannot be drawn that way:
  the app is not running at 10:37 to redraw it. So the widgets are now given
  the **week ahead** instead, with absolute start and end instants and every
  word they can draw, and each platform works out the minute for itself:
  Android schedules its own next redraw with `AlarmManager`, iOS words the
  minutes ahead as a WidgetKit timeline. Which lessons exist, which were
  cancelled and how a room is worded are all still decided in Dart, on the
  same `resolveDay` the screens use, so a widget still cannot show a class the
  app does not.)
- **`./build.sh xcode`** — opens the project in Xcode with the generated
  config already written, which is also the window that sets the signing team
  on the two targets that now need one.

### Changed

- **The attendance card says where you stand, in every zone.** Under the
  figure was a footnote explaining that 48 is the university's stated
  allowance rather than the portal's own — the card answering a question about
  its own provenance, in the one place a student looks to find out whether
  they are all right. In its place is the standing itself, in the colour the
  figure and the bar are already in: "Good attendance — keep it up" under half
  the allowance, "Watch your attendance" past half, the sentence about being
  barred past three quarters, and "You are over the limit" past it — because
  being barred stops being a risk once it has happened.
- **The pace card is the answer and the date it runs to.** The lessons-and-
  days line under it, and the note about spreading evenly, were both true and
  neither was read: somebody who opens a calculator wants the figure, not the
  arithmetic behind it.
- **The ID on Profile is the login username again.** It briefly preferred the
  portal's own `student_id`; where the two differ, the one worth showing is
  the one a student can check against their own login.

- **The absences screen is two named sections**, not a card with a list under
  it: "By subject" — how many, and in what — then "All 7 lessons", the dated
  register entries. They answer different questions. *How many in Physics* is
  what a student asks of the figure on Profile; *which Tuesday* is what they
  ask when they think a mark is wrong, which is the commonest reason the
  screen is opened at all.
- **The first row on Profile is the student ID**, labelled as such — the
  portal's own `student_id` where it sends one, and the sign-in name where it
  does not. "Student code" was the app's own word for it; every form and every
  exam hall says ID.

- **A time no longer wraps on a phone with larger text.** "08:30" broke its
  last digit onto a second line, and the day strip above it overflowed by six
  pixels, on exactly the setting most likely to be switched on by someone who
  needs it. Both came from the same mistake: a width and a height were scaled
  by asking what a *46-point* font becomes. Android's text scaling is a curve
  that grows small text far more than large, so the boxes grew by a twentieth
  while the 12- and 15-point text inside them grew by a third. Both now follow
  the size the text is really set in, and every screen is tested against a
  curved scaler as well as a linear one — which is what found the second bug.
- **Tomorrow is said once on Today.** After the last class the hero said "done
  for today" and named tomorrow's first lesson, two cards above a Tomorrow
  card naming the same lesson again — and only the lower one could be tapped
  to open the day. The hero now says it is over and stops.
- **Signing out asks the question and nothing else.** The sheet explained that
  the timetable is removed from the phone and comes back on the next sign-in.
  True, and not what anybody is reading at the moment they have decided to
  sign out.
- **The absence breakdown is one line a subject** — `MATH 201 Linear Algebra
  … 4 / 44` — instead of a count with "of 44 lessons" stacked under it, which
  put a second column of small grey numbers down the card and made every row
  two lines tall for one fact.
- **"The portal publishes no limit…" is gone from the skip calculator.** It is
  still on the attendance card, where the figure is first met and the question
  is actually asked.

- **A build you can send.** Every Android build now also lands in
  `build/share/` named after its version — `unify-1.2.0+14.apk` — and the
  script's last words are about that file rather than about `adb`. Flutter
  names every build it writes `app-release.apk`, which makes a copy from last
  week in somebody's Downloads indistinguishable from the one just built: the
  install does nothing visible and the build gets blamed. The version in the
  name cannot be misread, and Profile → About shows the same number to confirm
  what is actually running.
- **Pulling works on Android.** Scroll physics are now iOS's on both platforms.
  Android's clamp it at the top instead of letting it overscroll, and
  everything Unify builds on a pull needs that overscroll to exist: the
  pull-to-refresh control on Today, Week, Updates and Profile never once fired
  on an Android phone, and the new photo header had nothing to zoom on. The
  app already uses iOS page transitions and iOS large titles on Android; this
  is the same decision applied to the one gesture it had missed, and Material's
  own overscroll glow goes with it.
- **Settings rows carry an icon**, in a small rounded tile at the head of the
  row — Telegram's shape, in this app's colours. Telegram gives every tile its
  own hue; `docs/design-system.md` gives colour one job each, so these are a
  surface step with a grey glyph, and the one coloured tile on the screen is
  the red on "Sign out".
- **A reminder for a recitation says attendance is not required.** The
  timetable has carried an "Optional" chip on these for a while and the lesson
  sheet explains it, but only to a student who had opened the app — and a
  reminder is the one place where the app speaks first. It now reads "A
  recitation — attendance is not required" *before* the room: at twenty past
  eight the question being asked is whether to set off at all, and the room is
  the half of the line that can afford to be cut off. Read from the portal's
  own `lesson_type_code`, the same field the chip comes from; a class the
  register counts says only where it is, exactly as before.
- **The absence limit is the university's number, and is no longer written into
  the app.** It is a build setting — `UNIFY_ABSENCE_LIMIT` in
  `env/portal.json`, now **48** — so the day the university changes it, the fix
  is that line and a rebuild rather than a patch to `lib/domain/`. The portal's
  own figure still wins outright wherever it sends one, it is now read off the
  schedule reply by the same seventeen-spelling code that reads it off
  `profile/` (the two disagreed, and the schedule reply is one of the two
  places `docs/portal-api.md` asks for it), and once it has arrived it is kept
  across syncs — a card reading "30 / 36" on one launch and "30 / 48" on the
  next is telling a student two different things about whether they can sit
  their exams.
- **The card says where its limit came from**, in one line under the bar:
  either the portal publishes it for you, or it publishes none and this is the
  university's stated allowance. "48 of what, decided by whom" is the question
  the figure raises, and the two answers are not worth the same.
- **Profile carries less.** The "Active" badge is gone — it told a student
  something they could already tell from being signed in, and it was the only
  chip on a screen with no other chips — and so is everything that fed it, a
  field that was merged, cached, written to the keystore and compared for
  nobody. The student code stays, because it is what the university identifies
  them by and the only thing on the screen that says *which account* is signed
  in, but it is secondary grey now instead of accent amber at semibold: the
  loudest thing on Profile should not be a number the student already knows.
  The "Grades · GPA — Not available yet" card is one grey line, having been the
  largest thing on the screen that said nothing about the student.
- **The app asks the portal for far less.** Opening it syncs at most once an
  hour instead of once every fifteen minutes, and **coming back to it from
  another app sends nothing at all** unless the cache is six hours old —
  resuming is not a student asking for anything, and it happens a few times a
  lecture. Pull-to-refresh is unchanged and is the way to get changes the
  moment they exist: it always reaches the portal, and every screen has it.
- **Absences are shown against 48 per semester**, the university's stated
  allowance, with the bar and the zones back: green while there is room, amber
  past half, red past three quarters. The portal publishes no limit, and a
  count on its own left "30" meaning nothing to the person it is about. The
  portal's own value still wins the moment it sends one.
- **The absence list reads newest first** and each row opens the lesson, with
  the subject's colour down the left and the register's mark in the corner —
  the same row and the same detail sheet as Today and Week. It was the one
  place in the app where a lesson was named and could not be opened, and the
  one being checked was at the bottom of a list that grows all semester.
- **Signing in fails fast and says the ordinary thing.** A wrong login now
  reads "Incorrect username or password", and a failure that is not the
  student's fault reads "Couldn't sign in. Please try again." instead of
  naming the portal or, in one case, printing a build instruction at them. A
  request that times out is no longer sent a second time, which halved the
  worst case from a minute to thirty seconds: a reply that did not come in the
  first wait was not going to come in the second.
- **iOS builds with plain `flutter`**, and `build.sh` is the Android path. The
  key has a default, so `flutter run --release` signs in exactly as a scripted
  build does; `./build.sh iphone` still works but is no longer the documented
  route. The README is shorter and is about the project again.

- **Every attendance number comes from the portal.** The card read "12 / 36"
  where the 36 was a constant in the source; it now shows lessons missed out
  of lessons published, both the register's own counts. With no limit from the
  portal there is no warning either — a threshold the app invents is one a
  student cannot check.
- **A late arrival is not an absence.** The portal keeps `late` in its own
  column, and counting it against the limit made the app stricter than the
  university.
- Search results open the lesson, instead of jumping to the day it is on.
- A new mark: a white U standing in the amber-and-blue glow from behind the
  Today header, replacing the thick two-tone U that read as glare at 48px.

### Fixed

- **The widget stopped working when it was dragged taller.** The tall layout
  used a bare `<View>` as a divider, `android.view.View` is not annotated
  `@RemoteView`, and `RemoteViews` refuses to inflate anything that is not — so
  the widget was fine at two rows and showed "problem loading widget" at three.
  There is one layout now and it is a single `ImageView`, so there is nothing
  left to refuse.
- **Tapping a home screen widget opened "Page not found".** It opens Today.
  Jetpack Glance put a synthetic `glance-action:CALLBACK?appWidgetId=…` URI on
  the widget's launch intent — to keep two widgets' pending intents distinct —
  and Flutter's deep linking, which defaults to on, handed that string to the
  router as a page to open. Each widget now carries a URI the app wrote and
  reads back deliberately, the router answers anything it has never heard of by
  going home rather than by showing an error, and Flutter's implicit deep
  linking is switched off: Unify has no app links and no auth callback, so
  nothing else was using it.

- **`./build.sh iphone` finds the phone again.** It had come to ask Flutter and
  nobody else, and a phone Xcode has not finished *preparing* — paired,
  symbols fetched — is a phone Flutter cannot see. So the script worked when
  Xcode happened to be open on the project and stopped dead when it was not,
  which is exactly how it looked from the outside: the same build, the same
  cable, the same phone, and "No iPhone found". It now asks Flutter, then
  Xcode's own device list, then **opens the workspace in Xcode** to let it
  prepare the device and asks both again — and if all of that comes back
  empty it still hands the build to `flutter run -d ios` rather than stopping,
  because Flutter and Xcode between them can often find what the script
  could not. The three reasons a connected phone stays invisible (Developer
  Mode off, an untapped Trust prompt, Xcode still working) are printed as
  advice next to a build that is already running, instead of as a wall in
  front of one that is not.
- **An iOS build no longer demands CocoaPods.** `needs_macos` stopped with
  "CocoaPods is not installed" on a Mac that had everything it needed: this
  project's plugins arrive through Swift Package Manager and there is no
  Podfile anywhere in it. A machine with Xcode and nothing else was being
  turned away at the door.
- **A Mac without python3 can run `./build.sh iphone`.** Picking the phone out
  of `flutter devices --machine` used to require it and `die` without it; the
  same two fields now come out with `sed` when python3 is missing.
- **Signing in with the wrong details no longer freezes the app.** Both fields
  were disabled for the length of the request, while one of them held focus —
  and disabling a focused text field tears down its keyboard connection, which
  re-enabling does not bring back, because focus never changed and so nothing
  fires to reopen one. The error appeared and the button came back, and the
  boxes could not be typed into again: from the outside, an app that has to be
  killed from recent apps. **The fields are never disabled now** — only the
  button goes busy — and the keyboard is dismissed before the request rather
  than pulled out from under a disabled field.
- **The spinner cannot outlive the request.** Every exit from signing in now
  runs through one place that stops it, there is a watchdog under the whole
  attempt for a platform channel that never answers, and the notification
  prompt on the way out is no longer awaited — a plugin that does not come
  back used to leave a granted sign-in sitting behind a spinner.
- **The portal says which half was wrong, and the screen now says it too.** A
  username nobody has comes back 404 and a wrong password 401; the app was
  flattening both into "Incorrect username or password." It now reads "No
  account found with this username" under the username field, or "Incorrect
  password" under the password field — small red text under the field it is
  about, with that field's hairline in the same colour, cleared the moment
  that field is typed in. Empty fields are named before anything is sent, and
  Sign in no longer greys itself out, because a button that can only refuse a
  tap cannot say what is missing.
- **iOS received no notifications at all, and said nothing about it.** Every
  call in `NotificationService` resolved the Android implementation of the
  plugin and nothing else, and on an iPhone the very first one — `initialize`,
  handed Android settings with no `iOS` beside them — **throws**
  `ArgumentError`. It is not a quiet no-op. The catch around it left the
  service not ready, so from then on the whole reminder plan was dropped in
  silence, "Send a test notification" reported a generic failure, and
  `hasPermission` answered a flat no to a phone that had said yes. Nothing on
  screen could say why, and nothing failed in CI, because the only platform
  anybody ran tests on was the one that worked.

  Every notification is now described for both platforms from one place
  (`UnifyChannel.notificationDetails`), with the iOS equivalents of what
  Android gets: the channel id as a thread identifier, so a week of reminders
  stacks into one row in Notification Centre rather than nine; an interruption
  level standing in for importance, so a class in ten minutes lights the screen
  and the evening summary does not; and `presentBanner`/`presentList` set
  explicitly, without which a reminder firing while Unify is open is delivered
  to the app and shown to nobody — the iOS failure that looks like it works in
  testing. The permission prompt is asked for on the same beat Android's is,
  just after signing in, rather than during the first launch. A blocked test
  now names iOS's own Settings path instead of sending an iPhone to
  "Settings → Apps → Unify", which does not exist there.

  The other half of it was native: `AppDelegate.swift` now sets
  `UNUserNotificationCenter.current().delegate`, which the plugin does not do
  for itself and its README asks for outright. Without it a reminder firing
  while the app is on screen is shown to nobody, and tapping one never opens
  the day it was about.
- **A heavy week would have lost tomorrow's reminders on iOS.** iOS holds 64
  pending notifications and refuses the rest; six days of eight lessons plus
  the evening summaries comes to around fifty-five, so a real timetable reaches
  it. `apply` now schedules the soonest 64, which keeps tomorrow and loses next
  Friday — the right way round, since the next sync re-plans the window long
  before its far end arrives.
- **Every build called itself the same thing.** `pubspec.yaml`'s build number —
  the `+5`, which is Android's `versionCode` and iOS's `CFBundleVersion` — was
  never moved by anything, and `UnifyConfig.version` was a second hand-written
  copy of `1.2.0` beside it. So Settings → About read `v1.2.0` on every build
  ever made here, and the one question a phone gets asked, *is the fix in this
  one*, had no answer but to go looking for the fix. `build.sh` now adds one to
  the build number on every build and passes both halves in, About reads
  `v1.2.0 (6)`, and the script prints the same number so the terminal and the
  phone can be compared. `UNIFY_NO_BUMP=1` builds without touching
  `pubspec.yaml`, and a test fails while `pubspec.yaml` and `config.dart`
  disagree about the version.
- **`./build.sh run` was the one mode that stamped nothing into the build.**
  `--dart-define` is per invocation, and that line had been left out of it.
- **`build.sh` offered an APK it had not just built.** "Done" listed every
  `.apk` sitting in `build/app/outputs/flutter-apk/` and then said "install the
  file above" — and `app-debug.apk`, left there by some earlier run and sorting
  first, is what that pointed at. Nothing clears that folder, so the file could
  be days old. Installing it is indistinguishable from the build not working:
  the app comes up on the old version with none of the changes in it. It now
  lists only what this run wrote, names the file in the install command, warns
  about the older ones by name, and fails loudly if the build wrote nothing at
  all. The same freshness check guards the AAB, which was uploadable to Play
  from a previous build.
- **Sign-in never reached the portal on iOS.** The API key arrived only through
  `--dart-define`, which reaches a `flutter build` and nothing else — so an
  Xcode Run, a Product → Archive and every cloud IPA builder produced an app
  with no key, and the app will not send a login it knows the portal must
  refuse. Android never showed it, because `build.sh` is the only way an APK
  gets made. The key now has a default, as the base URL already did, so any
  build signs in however it was made.
- **Sign-in gave up on a handshake that was still going.** It had the same
  15-second budget as every other call, but it is the first connection the app
  makes, so it pays for a cold DNS lookup and a cold TLS handshake first —
  measured at 22 seconds against this portal on a first attempt, and 0.76 for
  the same request a moment later. It now waits 30 seconds, because it is the
  one call with no cached semester behind it: a student who has just typed
  their password has nothing to look at, and a short wait only buys them being
  told to check a connection that works.
- **A wrong API key told every student their password was wrong.** The portal
  refuses a key with `401 {"error": "Invalid API key"}` — not the 403 the app
  was watching for, and the same status a refused student gets. The body is now
  read, so this says Unify is at fault instead of sending students off to
  change a password that was fine.
- **A mistyped student ID read as a dead portal.** The portal rejects an
  unknown student code with a 404, not the 401 a wrong password gets — and a
  404 is what every other call means by "no such endpoint", so nothing on the
  way up handled it. Sign-in said "Unify can't reach the portal right now" and
  sent students to check their wi-fi while the portal was answering them
  normally. It now says the username and password didn't work, and the same
  404 during a silent token renewal asks them to sign in again instead of
  reporting an outage.
- **Logins failed on iOS.** The Keychain refused to store the session without
  an entitlement, so the portal accepted a login and the first sync ended it a
  moment later with no error shown.
- Requests from an iPhone said `User-Agent: Unify/1.2.0 (Android)`, which hid
  iOS traffic in the portal's logs while an iOS problem was being chased.
- **A subject was counted twice** when the portal spelled it differently in
  `entries` and `attendance_summary`, which inflated the absence figure.
- **"08:00" wrapped** to two lines in the time column at large text sizes.
- The app no longer re-fetches the whole semester every time it is resumed, or
  asks for calls the portal does not have on every launch.

### Removed

- **The duplicated font files.** `res/font/` held a second copy of two Inter
  faces, 840 KB of APK, for an `android:fontFamily` the platform was never going
  to read. The widgets load the one copy Flutter already bundles.
- **Jetpack Glance**, and with it Compose from the Android build. The home
  screen widgets are `RemoteViews` now, which is in the platform — the reason
  being `Chronometer`, which Glance has no composable for and which is the only
  thing on Android that keeps a countdown ticking with the app out of memory.
  Two AndroidX artifacts and a Kotlin compiler plugin left the build with it.

- **The day picker in the skip calculator.** Ticking days to add them up was a
  calculator somebody had to operate to learn anything; the pace says the same
  arithmetic without being asked, and keeps saying it past the fortnight the
  list could reach.


## 1.2.0 — 19 October 2026

- Stay signed in: the password goes in the Android keystore, so a token the
  portal expires is replaced without sending anybody back to the sign-in
  screen.
- The six separate documents became one README.

## 1.1.0 — 17 October 2026

- The portal became the source of the timetable: one call returns the whole
  semester, every lesson already on its date, with the register attached.
- Profile rebuilt to match the portal's own profile page.

## 1.0.0 — October 2026

- First build: Today, Week, Updates and Profile, local reminders and a home
  screen widget.
