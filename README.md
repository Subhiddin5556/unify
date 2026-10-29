# Unify

**Know what's now. Know what's next.**

A timetable app for students at [DII](https://dii.tj). Sign in with the same ID
and password as `portal.dii.tj`, and your own semester is on your phone: every
lesson on its own date, your attendance register, your exams — offline, and up
to date whenever there is a signal.

<p align="center">
  <img src="brand/preview.png" alt="The Unify app icon at several sizes and under the three Android launcher mask shapes" width="640">
</p>

There is no Unify account, no server of ours and no sign-up. The university
portal is the only source the app has, and a real student's own login is the
only way in.

---

## What it does

**Today** — the class happening now or the one coming next, with a countdown
ring, then the rest of the day as a timeline with its breaks marked.

**Week** — Monday to Saturday, swipe between days or swipe the strip to change
week. Exam and midterm weeks name themselves. Search finds a subject, a code, a
teacher or a room anywhere in the next four weeks and opens it.

**Updates** — announcements from the university. The portal has no endpoint for
these yet, so the tab says so rather than showing an empty list that reads as
silence from the dean's office.

**Profile** — your photo, name and speciality, and your attendance: how many
lessons you have missed, of how many, and **which ones** — every absence in
date order with the day, the hour and who took the class. Marks and GPA are
built and waiting on an endpoint that does not exist yet.

And quietly, without being asked: it renders from its cache so a relaunch on
the bus is instant, says "Offline · updated 2 h ago" when it cannot reach the
portal, works out what changed since the last sync and tells you, keeps a week
of reminders planned ahead, and feeds a home screen widget.

| | |
|---|---|
| Reminders | an evening summary of tomorrow, a nudge before each class, and a notification when the timetable moves — all local, no push, no server |
| Widget | the next class on the home screen, small or medium |
| Offline | the whole semester is cached; everything but signing in works without a connection |
| Privacy | nothing about a student leaves the phone. No analytics, no crash reporter, and the keystore and cache are kept out of Android backups |

---

## Built with

Flutter · Riverpod · go_router · Hive · Jetpack Glance for the Android widget.
No backend of our own, no Firebase, no third-party SDK of any kind.

Android is the shipping platform. The iOS build runs on a real iPhone, as a
release build — Flutter's debug mode needs a JIT that a modern iPhone will not
run, so `./build.sh iphone` makes a release one. See
[docs/development.md](docs/development.md#on-an-iphone).

---

## Getting started

You need [Flutter](https://docs.flutter.dev/get-started/install) (stable) and
Android Studio for the SDK. Then:

```bash
git clone https://github.com/obarotov/unify.git
cd unify
./build.sh run          # on a connected phone or emulator
```

`build.sh` is the one command for everything — it checks the toolchain, fetches
packages, generates the translations and then builds:

| | |
|---|---|
| `./build.sh` | a signed release APK |
| `./build.sh run` | run on a connected Android phone or emulator |
| `./build.sh iphone` | a release build on a connected iPhone (macOS only) |
| `./build.sh test` | the analyzer and the full test suite |
| `./build.sh bundle` | an `.aab` for Google Play |
| `./build.sh doctor` | check the requirements and stop |

**Nothing to configure.** The app sends a shared API key with every request. It
lives in `env/portal.json`, which is in the repository for collaborators, and
is also the default in `lib/app/config.dart` so that a build made outside
`build.sh` — an Xcode Run, an archive, a cloud IPA builder — can still sign in.
To change it, change both.

The portal only accepts connections from inside Tajikistan. Elsewhere the app
builds and runs, and the sign-in screen is as far as it gets.

---

## Documentation

| | |
|---|---|
| [docs/development.md](docs/development.md) | setting up, everyday commands, testing, releasing, troubleshooting |
| [docs/architecture.md](docs/architecture.md) | how it is put together, and why the non-obvious parts are the way they are |
| [docs/design-system.md](docs/design-system.md) | colour, type, layout, motion, the logo |
| [docs/portal-api.md](docs/portal-api.md) | every call the app makes, and what the portal still needs to add |
| [CONTRIBUTING.md](CONTRIBUTING.md) | how to set up, what CI checks, and the rules that are load-bearing |
| [CHANGELOG.md](CHANGELOG.md) | what changed in each version |

---

## Project layout

```
.github/       CI, issue and pull request templates, dependabot
lib/app/       router, theme, providers, bootstrap, build config
lib/design/    tokens, typography, components, the logo painter
lib/domain/    models and pure logic — no Flutter import, all tested
lib/data/      the portal client and parsers, the repository, caches
lib/features/  the screens
lib/services/  notifications, background sync, the widget bridge
lib/l10n/      every user-facing string
android/       the Android app and the Glance home screen widget
ios/           the iOS runner, configured but never compiled
brand/         logo and icon artwork
tool/          generators for the icons, splash and preview sheet
test/          unit, widget and preview tests
```

---

## Contributing

Pull requests are welcome — [CONTRIBUTING.md](CONTRIBUTING.md) has the setup,
the checks and the house rules. The short version:

```bash
./build.sh test     # analyser clean, 334 tests green
```

- **The app is always dark.** There is no light theme; please do not add one.
- **Every user-facing string** goes through `lib/l10n/app_en.arb`. No hardcoded
  text in widgets.
- **Nothing is invented.** If the portal does not send it, the screen says so
  rather than showing a plausible number. This matters most on attendance,
  where a figure that disagrees with the registry is worse than no figure.
- **`lib/domain/` never imports Flutter**, so it stays testable without a
  widget tree.

Every push and pull request runs the analyser, the formatter, a check that the
generated translations are current, the full test suite and an Android build.

---

## Status

Working against the live portal: sign-in, the semester, attendance, the photo,
and the student's own details. Waiting on the portal: announcements, marks and
GPA, and an absence limit to read the absence count against — the shapes being
asked for are written up in
[docs/portal-api.md](docs/portal-api.md#what-the-portal-still-needs-to-add).

---

## Licence

Not yet decided. All rights reserved for now — ask before reusing.
