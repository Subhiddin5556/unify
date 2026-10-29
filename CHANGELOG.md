# Changelog

What changed in each version a student could install. Dates are when the build
was cut, not when it reached a phone.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and the version is the one in `pubspec.yaml` — `1.2.0+5` is version 1.2.0,
Android versionCode 5.

## Unreleased

### Added

- **Which lessons.** The attendance card opens the list behind the figure:
  every lesson the register marks absent, oldest first, with the day, the hour
  and who took the class.
- **The student's real name**, read from `GET profile/` along with the
  speciality, the year and the Active badge. Profile no longer shows the
  student code where a name belongs.
- An iOS build that runs on a real iPhone. `./build.sh iphone` installs a
  **release** build, because Flutter's debug build runs Dart in a JIT that a
  modern iPhone will not run — so the mode that existed before could not be
  installed on the phone it was for. `./build.sh iphone-debug` keeps hot
  reload for a simulator. See
  [docs/development.md](docs/development.md#on-an-iphone).
- Continuous integration: the analyser, the formatter, the generated
  translations and the full suite on every push and pull request.

### Changed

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
