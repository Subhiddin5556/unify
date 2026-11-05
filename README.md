# Unify

**Know what's now. Know what's next.**

A timetable app for students at [DII](https://dii.tj). Sign in with the same ID
and password as `portal.dii.tj`, and your semester is on your phone: every
lesson on its own date, your attendance register, your exams — offline, and up
to date whenever there's a signal.

<p align="center">
  <img src="brand/preview.png" alt="The Unify app icon at several sizes and under the three Android launcher mask shapes" width="640">
</p>

There's no Unify account and no sign-up. The university portal is the only
source of data, and a student's own login is the only way in.

---

## Screens

| | |
|---|---|
| **Today** | the class happening now or the one coming next, with a countdown, then the rest of the day as a timeline |
| **Week** | Monday to Saturday, swipe between days or weeks. Search finds a subject, teacher or room and opens it |
| **Updates** | announcements from the university |
| **Profile** | your photo, name and speciality, and your attendance — how many lessons you've missed of the 48 allowed, which ones, and how many you can still afford to miss |

It also caches the whole semester so a relaunch is instant and everything but
signing in works offline, tells you when the timetable changes, schedules local
reminders, and feeds two home screen widgets on both platforms — how many minutes
are left of the lesson you are in, and what you have after it.

Nothing about a student leaves the phone: no analytics, no crash reporter, no
backend of ours.

---

## Built with

Flutter · Riverpod · go_router · Hive, plus `RemoteViews` and WidgetKit for
the home screen widgets. No Firebase and no third-party SDKs.

Android is the main platform; iOS runs on a real iPhone as a release build.

---

## Running it

You need [Flutter](https://docs.flutter.dev/get-started/install) (stable), and
Android Studio for the Android SDK.

```bash
git clone https://github.com/obarotov/unify.git
cd unify
```

**Android** — `build.sh` checks the toolchain, fetches packages, generates the
translations and builds:

```bash
./build.sh run      # on a connected phone or emulator
./build.sh          # a signed release APK
./build.sh test     # the analyser and the test suite
```

**iOS** — plain Flutter, on a Mac with Xcode. It must be a release build:
Flutter's debug mode needs a JIT that a modern iPhone won't run.

```bash
flutter run --release        # on a connected iPhone
flutter build ipa            # an archive to upload
```

First time, open `ios/Runner.xcworkspace` once and set a signing team, and
turn on Developer Mode on the phone (Settings → Privacy & Security).

Nothing needs configuring — the portal's API key has a default in
`lib/app/config.dart` and also lives in `env/portal.json`. The portal only
accepts connections from inside Tajikistan; elsewhere the app builds and runs
but can't sign in.

---

## Documentation

| | |
|---|---|
| [docs/development.md](docs/development.md) | setup, commands, testing, releasing, troubleshooting |
| [docs/architecture.md](docs/architecture.md) | how it's put together |
| [docs/design-system.md](docs/design-system.md) | colour, type, layout, motion |
| [docs/portal-api.md](docs/portal-api.md) | every call the app makes |
| [CONTRIBUTING.md](CONTRIBUTING.md) | house rules and what CI checks |
| [CHANGELOG.md](CHANGELOG.md) | what changed in each version |

```
lib/app/       router, theme, providers, build config
lib/design/    tokens, typography, components
lib/domain/    models and pure logic — no Flutter import
lib/data/      the portal client, parsers, repository, caches
lib/features/  the screens
lib/services/  notifications, background sync, widget bridge
lib/l10n/      every user-facing string
android/  ios/  the native projects
tool/          icon, splash and preview generators
test/          unit, widget and preview tests
```

---

## Status

Working against the live portal: sign-in, the semester, attendance, the photo
and the student's own details. Waiting on the portal: announcements, marks and
GPA. Pull requests welcome — see
[CONTRIBUTING.md](CONTRIBUTING.md).

---

## Licence

Not yet decided. All rights reserved for now — please ask before reusing.
