# Starting Unify

This guide assumes you have never run a Flutter app before. Follow it in order.
Commands are given for **macOS**, **Windows** and **Linux** — run the ones for
your computer.

> **Where things stand.** The app is being built in the phases listed in
> `unify_readme.md` §13. Sections marked *(not built yet)* are coming; everything
> else works today.

---

## 1. What to install

### Flutter

Flutter is the toolkit Unify is written in. It includes Dart, so you don't
install that separately.

- **macOS / Windows:** follow <https://docs.flutter.dev/get-started/install> and
  pick your operating system. Install it somewhere without spaces in the path.
- **Linux:** download the SDK from the same page, or:
  ```bash
  mkdir -p ~/development && cd ~/development
  git clone -b stable https://github.com/flutter/flutter.git
  ```
  Then add it to your `PATH` by putting this at the end of `~/.bashrc` or
  `~/.zshrc` and opening a new terminal:
  ```bash
  export PATH="$HOME/development/flutter/bin:$PATH"
  ```

> **Linux note:** Flutter needs the `unzip` command and will fail with
> `Missing "unzip" tool` without it.
> Ubuntu/Debian: `sudo apt install unzip` · Fedora: `sudo dnf install unzip` ·
> Arch: `sudo pacman -S unzip`.

> **Another Linux note:** cloning with `--depth 1` makes Flutter try to download
> its whole history the first time you run it, which can take an hour. Clone
> without `--depth`, as above.

### Android Studio

Android Studio gives you the Android SDK and an emulator.

1. Install it from <https://developer.android.com/studio>.
2. Open it once and let it finish downloading the Android SDK.
3. In **More Actions → SDK Manager**, make sure an Android SDK platform is
   installed.
4. In **More Actions → Virtual Device Manager**, create a phone emulator (a
   Pixel with a recent Android version is a good default).

Instead of an emulator you can use a real phone: turn on **Developer options**,
then **USB debugging**, and plug it in.

### Check everything

```bash
flutter doctor
```

Work through anything it marks with ✗. You need **Flutter** and **Android
toolchain** to be ✓. You can ignore anything about Chrome, Xcode or Visual Studio
— Unify is an Android app.

The first time, also run:

```bash
flutter doctor --android-licenses
```

and accept them.

### Node.js and Docker

- **Node.js** — only needed later, for deploying the push-notification function.
- **Docker** — only needed if you want to run Supabase on your own computer
  instead of in the cloud.

Neither is needed for the demo.

---

## 2. Run the demo

The demo needs no backend, no keys and no internet. It runs with made-up data
that looks real.

**The short way.** From the project folder:

```bash
./build.sh run
```

That checks everything in section 1 is in place, fetches the project's
dependencies, and starts the app. If something is missing it says exactly what,
and it never asks for your password.

To build a file you can install or send instead of running it live:

```bash
./build.sh
```

**The long way**, if you would rather drive it yourself:

```bash
cd path/to/unify
flutter pub get
flutter run --dart-define=UNIFY_DEMO=true
```

If `flutter run` says no device is connected, start your emulator from Android
Studio's Virtual Device Manager first, or plug in your phone.

**Codes to try**

| Code | What it opens |
|---|---|
| `DEMO26` | The student app, for a group that has subgroups and odd/even weeks |
| `UNIFYADMIN2026` | The admin panel |

**Time travel.** Long-press the "Today" title to set a fake *now*. Use it to see
the early morning, a class in progress, the evening, a weekend and a holiday
without waiting for them. It is demo-only and does nothing in a real build.

**The Design Gallery** — every component in every state, for reviewing the design
— is at the bottom of Settings in a demo build.

### Reviewing the design without a phone

You can render the Design Gallery to images without an emulator:

```bash
flutter test --update-goldens test/preview/render_previews.dart
```

The PNGs land in `test/preview/out/`. They are for looking at, not for asserting
against, so they are not committed.

---

## 3. What works today

The student app is complete, and runs either on demo data or on a real Supabase
project:

- join with `DEMO26`, pick a subgroup, and arrive on Today;
- Today's Now/Next card with its progress ring and countdown, the day timeline
  with breaks and the "now" line, and the Tomorrow card;
- Week, with the Mon–Sat strip and swiping between days — swipe the strip
  itself to move a whole week, and a midterm, exam or break week names itself
  at the top of the day;
- search, from the magnifier in Week: a subject, a teacher or a room number
  finds the next four weeks' classes, and tapping one lands on that day;
- the lesson sheet, the Updates feed, and Settings;
- odd/even weeks, subgroups, holidays, cancellations and room changes;
- recitations are marked Optional, because attending them is not required;
- tapping the tab you are already on returns that screen to the top.

The admin panel is complete too — type the admin code into the same field on the
welcome screen:

- the dashboard, courses and their join codes;
- the timetable editor, which asks "only this date, or every week?" before it
  changes anything;
- one-day changes: cancel, move a room, move a time, change a teacher, add a
  class;
- importing from `.xlsx`, `.csv` or a published Google Sheet, with every problem
  named by its row and a preview of exactly what would change;
- announcements, version history with restore, the semester, holidays and the
  bell schedule.

Notifications work too: an evening summary of tomorrow, a reminder before each
class, and push for changes and announcements once Firebase is set up
(section 5). Reminders are re-planned from the latest timetable every time the
app syncs, so they never mention a class that has been cancelled.

There is a home screen widget, and the database schema, its security rules and
its whole write API are in place (`supabase/`).

## 4. Connect a real backend

Unify stores its timetable in **Supabase**. Yours is already set up.

### What is already done

Project **Unify**, free tier, region `ap-southeast-1`, in the **Orginizers**
organisation:

| | |
|---|---|
| Project ref | `knqewndfsloitnytvvvl` |
| Project URL | `https://knqewndfsloitnytvvvl.supabase.co` |
| Dashboard | <https://supabase.com/dashboard/project/knqewndfsloitnytvvvl> |

- All six migrations in `supabase/migrations/` are applied — tables, row-level
  security, the code-redemption RPCs and the admin write API.
- The `notify` Edge Function is deployed and active.
- `env/dev.json` is written with the project URL and the publishable key. It is
  gitignored, so it stays on this machine.
- The database is empty: no courses, no admin code, nobody joined.

### Two steps only you can do

**1. Turn on anonymous sign-ins.** Until this is on, the app cannot reach the
database at all — every request fails with *"Anonymous sign-ins are disabled"*.
Unify has no accounts and asks for no email; this is what gives each phone an
identity to attach a membership to.

> Dashboard → **Authentication** → **Sign In / Providers** → scroll to
> **Anonymous sign-ins** → turn it on → **Save**.

**2. Set your own admin code.** Easiest way, in a terminal here:

```bash
./tool/new_admin_code.sh
```

It generates a strong code on this machine, prints it once, and gives you the
one line to paste into the SQL Editor. The code never touches a file or leaves
that terminal. Or choose your own — Dashboard → **SQL Editor** → **New query**:

```sql
select public.set_admin_code('choose a long private code here');
```

At least 12 characters. Type your own — **do not paste it into a chat, a commit,
or anywhere else**, and never use the demo codes (`UNIFYADMIN2026`,
`UNIFYDEVADMIN2026`), which are written down in this repo and so are public.
Run the same command again any time to change it; every other admin device is
signed out when you do.

Entering that code on the welcome screen is what turns a phone into the admin.
There is no button for it and no hint that admin mode exists — a wrong admin
code and a wrong course code give the identical refusal.

Then build the app against your project:

```bash
./build.sh backend
```

> **Never commit `env/dev.json`.** It is already in `.gitignore`.
> **Never put the service role key in the app.** It bypasses every security
> rule. It is only used inside the `notify` Edge Function, as a Supabase secret.

### Setting up a different project from scratch

If you ever start over, or want a separate project for testing:

1. Create a project at <https://supabase.com>. Save the database password.
2. **SQL Editor** → run the files in `supabase/migrations/` **in filename
   order**, one at a time. There are six; the last two matter as much as the
   first four — they are what stops an unauthenticated stranger calling the
   admin RPCs. See `DECISIONS.md` for what went wrong the first time.
3. Do the two steps above: anonymous sign-ins, then your admin code.
4. **Project Settings → API** → copy the **Project URL** and the
   **publishable** key — *not* the service role key — into `env/dev.json`
   (start from `cp env/dev.example.json env/dev.json`).

If you add a migration of your own that creates a function, end it with
`select private.lock_public_functions();` and grant execute explicitly to
`authenticated`. CLAUDE.md explains why in two lines.

### B — Supabase on your own computer

Needs **Docker Desktop** running.

```bash
npx supabase init     # only the first time, if supabase/config.toml is missing
npx supabase start
npx supabase db reset # applies the migrations, then seed.sql
```

`supabase start` prints a URL and an anon key — put those in `env/dev.json`.

The local seed creates three courses (`DEMO26`, `CSBTWO`, `MATH26`) and sets a
**development** admin code of `UNIFYDEVADMIN2026`. That code is written down
here and in `supabase/seed.sql`, so it is not a secret: never use it on a real
project.

### Checking the SQL before you run it

There is no database on the machine this was built on, so the migrations are
syntax-checked against PostgreSQL's own parser instead:

```bash
python3 -m venv .tooling/venv
.tooling/venv/bin/pip install pglast
.tooling/venv/bin/python tool/check_sql.py
```

That catches typos, not missing tables — applying them is still the real test.

## 5. Push notifications

Reminders — the evening summary and the before-class nudge — already work with
no setup at all: they are scheduled on the phone itself. This section is only
for **push**: telling students straight away when you cancel a class or send an
announcement.

Unify runs perfectly well without it. Skip this section and everything else
still works.

### Create a Firebase project

1. Go to <https://console.firebase.google.com> and create a project. Google
   Analytics is not needed.
2. Add an **Android** app to it. The package name must be exactly:

   ```
   com.unify.app
   ```

   (If you changed `applicationId` in `android/app/build.gradle.kts`, use that.)
3. Download **`google-services.json`** and put it at:

   ```
   android/app/google-services.json
   ```

   It is already gitignored. Rebuild the app — push is now switched on. Without
   that file the build simply tells you push is off and carries on.

### Let the server send pushes

4. In the Firebase console: **Project settings → Service accounts → Generate new
   private key**. A `.json` file downloads. **This file can send notifications to
   every student — treat it like a password.** It never goes in the app or in
   this project.
5. Give it to Supabase as a secret:

   ```bash
   npx supabase secrets set FCM_SERVICE_ACCOUNT="$(cat path/to/service-account.json)"
   ```

6. Deploy the function that sends them:

   ```bash
   npx supabase functions deploy notify
   ```

That is all. Publishing a timetable, making a one-day change or sending an
announcement now pushes the students it affects.

### How it works, briefly

Each phone subscribes to two FCM topics: `course_<id>` for its own course, and
`all`. There are no device tokens and no accounts, so there is nothing to leak.
The `notify` function checks that the caller is an admin before it sends
anything, and it is the only place the service account exists.

## 6. Publishing a timetable, start to finish

This is the job you will do every term, and once a week when something moves.
Do it yourself — nothing here needs a laptop command or a database.

### Once per term: the semester

**More → Semester.** Set **Starts** and **Ends** to the real term dates, and
leave **Week 1 is** on *odd* unless your faculty counts the other way. This is
what makes the app say "the semester hasn't started yet" instead of showing an
empty Tuesday in August, and it is what odd/even week lessons are counted from.

**More → Holidays** for anything with no classes, and **More → Bell schedule**
if your university has fixed periods — set it and the importer will warn you
when a lesson's times don't line up with one.

### The spreadsheet

**More → Get the template** shares `unify-timetable-template.xlsx`. It has the
heading row, three filled-in examples, and a second sheet called *How to fill*
describing every column. Open it in Excel, Google Sheets, or anything else.

One row per lesson. Five columns are required and seven are optional:

| column | needed | what goes in it |
|---|---|---|
| `course` | **yes** | the course's **short name**, exactly — `CS`, `MATHCS`. Case does not matter |
| `day` | **yes** | `Monday`–`Sunday`, `Mon`–`Sun`, or `1`–`7` |
| `start` | **yes** | 24-hour. `08:30`, `8:30` and `8.30` all work |
| `end` | **yes** | must be after `start` |
| `subject` | **yes** | what students will read |
| `type` | no | Lecture, Seminar, Lab, Practice, Other. Blank means Lecture |
| `room` | no | `403 CS 1`, `SPORTS HALL` — anything |
| `building` | no | if you keep it separate from the room |
| `teacher` | no | shown under the subject |
| `week` | no | `all`, `odd`, `even`. Blank means all |
| `subgroup` | no | `all`, `1`, `2`. Blank means all |
| `notes` | no | one line students see on the lesson |

Column order does not matter. Extra columns are ignored. Save as `.xlsx` or
`.csv`, and get it onto the phone — Telegram to yourself is the quickest.

### The import

**Dashboard → Import timetable → Choose a file.**

Nothing is saved yet. You get a preview first, with three things in it:

- **Problems to fix** — blocking. Each one names the row and the reason, like
  *"Row 7: '25:00' is not a time. Write it as 08:00."* Fix the sheet and choose
  the file again.
- **Things to check** — warnings you can publish through: a lesson outside the
  bell schedule, two lessons overlapping, a room used twice at once.
- **The difference** — what will be added, changed and removed, per course.

If the file mentions a course that does not exist, the preview offers **Create
these courses**. That works, but it names the new course after its short name,
and there is no rename in the app — so if you want a course called *Computer
Science Year 1* rather than *CS*, make it yourself first in **Courses → New
course**.

Then **Publish & notify**.

### What publishing actually does

**It replaces, per course.** Every course mentioned in the file has its whole
weekly timetable replaced by what the file says. Courses *not* mentioned are not
touched at all. So a file with only `CS` in it republishes CS and leaves the
other nine alone — which is the usual way to fix one group.

One-day changes that pointed at a lesson the file removed go with it. The
preview warns you about exactly that before you publish.

**Every publish is saved.** **More → History** lists them with a date and a
summary, and restores any one of them through the same path as a normal publish.
Nothing you publish is unrecoverable.

### Moving one lesson, not the timetable

For "Thursday's 11:20 is cancelled" or "Monday's lecture is in a different
room", do **not** republish. **Dashboard → One-day change** cancels, moves, or
adds a single lesson on a single date. Students see it marked on that day, and
the weekly timetable underneath is untouched.

### A worked example

Say the Friday lab for `CS` moves room from next week. You would:

1. open your spreadsheet, change that one row's `room`;
2. delete every row that is not `CS`, so only CS gets republished;
3. save, send it to your phone;
4. **Import timetable → Choose a file** — the preview shows one changed lesson;
5. **Publish & notify**.

Students with the CS code see it the next time they open the app.

## 7. Your first real test

Do this once, with a real backend connected (section 4). It takes about ten
minutes and proves the whole loop works.

You need **two** devices, or one device and one emulator: one is you, the admin,
and the other is a student.

1. **Become the admin.** Open Unify, and into the code boxes type the private
   admin code you set in section 4. The boxes merge into one wide field as you
   pass the sixth character — that is the admin path, and students never see it
   because they never type a seventh character. The panel turns blue.

2. **Make a course.** Courses → New course.
   - Short name: `CS-2A` (this is what the import file refers to it by)
   - Full name: whatever students should see
   - Turn on *Splits into subgroups*

   Note the six-character join code it gives you.

3. **Import a timetable.** Dashboard → Import timetable → Choose a file, and
   pick `templates/sample-timetable.csv` from this project.
   - It will tell you `CS-2B` and `MATH-1A` are not courses yet. Either turn on
     **Create these courses**, or go back and make them first.
   - Read the preview. It says exactly what would be added, changed or removed.
   - Leave **Notify students** on, and press Publish.

4. **Become a student.** On the second device, open Unify and type the join code
   from step 2. Pick a subgroup. You should land on Today, with the real
   timetable on it.

5. **Change something.** Back on the admin device: Dashboard → One-day change.
   Pick the course, pick tomorrow, pick a lesson, choose *Cancel the class*, add
   a note, and press Publish & notify.

   The student device should get a notification within a few seconds. Open it:
   it should land on that day, with the lesson struck through and your note
   underneath.

6. **Check the reminders.** On the student device, Settings → Send a test
   notification. If nothing arrives, go to *Notifications not arriving?* on the
   same screen — some phones need a battery setting changed.

7. **Add the widget.** Long-press an empty part of the student device's home
   screen → Widgets → Unify. Drag it on. It shows what's on now or next, and
   resizes: narrow shows one class, wide shows the next three. Tapping it opens
   Today.

If all seven work, the app is working.

---

## 8. Manual test checklist

Go through this before sharing a build with anyone.

### Joining

| Do this | Expect |
|---|---|
| Open the app for the first time | The logo draws itself, then the code boxes appear |
| Type five characters | Continue stays greyed out |
| Type a wrong six-character code | The boxes shake, and "That code doesn't match any course." |
| Paste `cs-2a 26` style text with spaces and dashes | Spaces and dashes are ignored, letters are uppercased |
| Type a correct course code | The boxes fill amber, a checkmark draws, then the subgroup question |
| Type the admin code | The boxes merge into one wide field; the admin panel opens |
| Type a seventh character then delete it | The field splits back into six boxes |

### Today

| Do this | Expect |
|---|---|
| Open Today during a class | NOW, the subject, and a ring counting the minutes left |
| Open Today between classes | NEXT, the subject, and a countdown |
| Open Today after the last class | "You're done for today" and tomorrow's first class |
| Look at a cancelled lesson | Struck through, a red Cancelled chip, the admin's note |
| Look at a moved lesson | An amber chip reading `204 → 311` |
| Look at the timeline mid-morning | A thin amber line sits above the first unfinished lesson |
| Tap the Tomorrow card | Week opens on tomorrow |
| Open Today on a Sunday | A moon, and "No classes this weekend." |
| Open Today during a holiday | The holiday's name |
| Turn system font size up to the largest setting | Nothing is clipped or overlapping |

### Week

| Do this | Expect |
|---|---|
| Swipe left and right | The day changes with a small haptic tick, past Saturday into next week |
| Look at the strip | Today's number is amber; days with changes have a dot |
| Tap a lesson | A sheet with the time, room, building, teacher and notes |

### Odd and even weeks, and subgroups

| Do this | Expect |
|---|---|
| Compare two consecutive weeks | Odd-week lessons appear in one, even-week ones in the other |
| Change your subgroup in Settings | The labs change to your subgroup's room and time |
| Look at the pill on Today | "Week 6 · Even", matching the semester you set |

### Notifications

| Do this | Expect |
|---|---|
| Settings → Send a test notification | One arrives immediately |
| Set the evening summary to a minute from now, wait | "Tomorrow: 4 classes" with the first one named |
| Cancel a class the admin had scheduled a reminder for | No reminder arrives for it |
| Tap a reminder | The app opens on that day |

### The widget

| Do this | Expect |
|---|---|
| Add the Unify widget to the home screen | What's on now, or next |
| Make it narrow | One class |
| Make it wide | The next three |
| Tap it | Today opens |
| Cancel a class from the admin panel, then look again | It is gone from the widget |

### Admin

| Do this | Expect |
|---|---|
| Import a file with a bad time | "Row 14: ..." naming the row and what is wrong; Publish stays disabled |
| Import a file with two lessons that clash | A warning, but Publish still works |
| Import the same file twice | The second preview says everything is unchanged |
| Tap a lesson in the editor | "Only Tue, 13 Oct" or "Every week" |
| Long-press a lesson | Copy it to other days, or delete it |
| More → History → Restore an old version | The timetable goes back, and a new version is recorded |
| Regenerate a join code | The old code stops working; students already joined stay |
| Exit admin mode | Back to the student app, amber again |

---

## 9. Sharing and publishing

### An APK to send to friends

```bash
flutter build apk --release --dart-define-from-file=env/dev.json
```

The file lands at `build/app/outputs/flutter-apk/app-release.apk`, about 60 MB.
Send it however you like; whoever installs it has to allow "install unknown
apps" once.

Most of that size is one copy of the Flutter engine per processor type. For a
much smaller file, build one per processor:

```bash
flutter build apk --release --split-per-abi --dart-define-from-file=env/dev.json
```

That produces three APKs of roughly 20 MB each. `app-arm64-v8a-release.apk` is
the one almost every phone made since 2017 wants.

For a demo build with no backend at all:

```bash
flutter build apk --release --dart-define=UNIFY_DEMO=true
```

### Before Google Play

Unify is ready to build, but publishing needs a few things only you can do:

1. **A Google Play developer account** — a one-off fee.
2. **An upload key.** Create one, put it in `android/key.properties` (already
   gitignored), and reference it from `android/app/build.gradle.kts`. Right now
   release builds are signed with the debug key, which Play will not accept.
3. **An app bundle** rather than an APK:

   ```bash
   flutter build appbundle --release --dart-define-from-file=env/dev.json
   ```

4. **Store listing**: a short and full description, at least two screenshots, a
   512×512 icon (`brand/play-store-icon-512.png` is ready), and a feature
   graphic.
5. **A privacy policy.** Unify collects no names, emails or phone numbers, which
   makes this short — but Play requires the page to exist.
6. **Data safety form**: declare that no personal data is collected. The only
   thing stored about a device is which course it joined.

---

## 10. Troubleshooting

**`Missing "unzip" tool`** — install `unzip`; see section 1.

**`flutter: command not found`** — Flutter isn't on your `PATH`. Re-read
section 1, and open a *new* terminal afterwards.

**The first `flutter` command takes forever** — it is downloading the Dart SDK
and build tools, about 600 MB. This happens once.

**`No supported devices connected`** — start an emulator, or plug in a phone with
USB debugging turned on, then run `flutter devices` to confirm it is seen.

**Gradle or Java errors** — Unify builds against Java 17. If you have several
JDKs, point Flutter at the one Android Studio ships:
```bash
flutter config --jdk-dir "<path to Android Studio>/jbr"
```

---

## 11. Project map

| Where | What's in it |
|---|---|
| `unify_readme.md` | The full spec. The source of truth for everything. |
| `CLAUDE.md` | The rules every change must follow. |
| `DECISIONS.md` | Choices the spec left open, and why. |
| `lib/app/` | Theme, router, app shell |
| `lib/design/` | Colours, type, components, the logo painter |
| `lib/domain/` | Models, and the timetable logic — all pure Dart, all tested |
| `lib/data/` | Repositories: one Supabase implementation, one demo implementation |
| `lib/features/` | The screens |
| `lib/services/` | Notifications, push, background sync, the widget bridge |
| `lib/l10n/` | Every user-facing string |
| `android/` | The Android app and the home screen widget |
| `brand/` | Logo and icon artwork |
| `templates/` | The timetable template and sample data |
| `test/` | Unit and widget tests |

---

## 12. Everyday commands

```bash
flutter run --dart-define=UNIFY_DEMO=true          # run the demo
flutter run --dart-define-from-file=env/dev.json   # run against your backend
flutter test                                       # run the tests
flutter analyze                                    # check the code
flutter build apk --release --dart-define=UNIFY_DEMO=true   # a shareable APK
```

Checking the database side, if you have Docker and a local Supabase running:

```bash
npx supabase test db     # the security tests in supabase/tests/
```

Those prove the three things that matter most: that `redeem_code` succeeds,
fails and rate-limits correctly; that a student cannot read another course or
see a join code; and that a non-admin cannot write anything. They were written
without a database to run them against, so expect to adjust a fixture the first
time — the assertions are the point.

Checking the SQL without a database at all:

```bash
python3 -m venv .venv && .venv/bin/pip install pglast
.venv/bin/python tool/check_sql.py
```

Rendering the design to images, without a phone or emulator:

```bash
flutter test --update-goldens test/preview/render_previews.dart
flutter test --update-goldens test/preview/render_screens.dart
```

The PNGs land in `test/preview/out/`.
