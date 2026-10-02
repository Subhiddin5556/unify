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
- Week, with the Mon–Sat strip and swiping between days;
- the lesson sheet, the Updates feed, and Settings;
- odd/even weeks, subgroups, holidays, cancellations and room changes.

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

The database schema, its security rules and its whole write API are in place
(`supabase/`). The home screen widget is the phase still to come.

## 4. Connect a real backend

Unify stores its timetable in **Supabase**. Pick one of these.

### A — a free Supabase project in the cloud (recommended)

1. Sign up at <https://supabase.com> and create a new project. Any region near
   your university is fine. Save the database password somewhere safe.
2. Wait for the project to finish setting up (a minute or two).
3. Open **SQL Editor** in the left sidebar. Run the migration files from
   `supabase/migrations/` **in filename order**, one at a time — open each file,
   copy all of it, paste, and press Run. There are four.
4. Open **Authentication → Sign In / Providers** and turn on
   **Allow anonymous sign-ins**. Unify has no accounts; this is what lets a
   phone talk to the database at all.
5. Set your own private admin code. In the SQL Editor, run:

   ```sql
   select public.set_admin_code('choose a long private code here');
   ```

   It must be at least 12 characters. **Do not use the demo code**, and do not
   put this code in the project or in any chat — it is the key to the admin
   panel. Change it any time by running the same command again; every other
   admin device is signed out when you do.
6. Open **Project Settings → API** and copy:
   - **Project URL**
   - the **publishable** (anon) key — *not* the service role key.
7. Create `env/dev.json` by copying the example:

   ```bash
   cp env/dev.example.json env/dev.json
   ```

   and paste your two values in.
8. Run the app against it:

   ```bash
   flutter run --dart-define-from-file=env/dev.json
   ```

> **Never commit `env/dev.json`.** It is already in `.gitignore`.
> **Never put the service role key in the app.** It bypasses every security
> rule. It is only used inside the `notify` Edge Function, as a Supabase secret.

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
python3 -m venv .venv
.venv/bin/pip install pglast
.venv/bin/python tool/check_sql.py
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

## 6. First real test

*(Not built yet.)*

## 7. Manual test checklist

*(Not built yet.)*

## 8. Sharing and publishing

*(Not built yet.)*

---

## 9. Troubleshooting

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

## 10. Project map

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

## 11. Everyday commands

```bash
flutter run --dart-define=UNIFY_DEMO=true   # run the demo
flutter test                                # run the tests
flutter analyze                             # check the code
flutter build apk --dart-define=UNIFY_DEMO=true   # build a shareable APK
```
