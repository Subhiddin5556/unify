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

- **The app asks the portal for far less.** Opening it syncs at most once an
  hour instead of once every fifteen minutes, and **coming back to it from
  another app sends nothing at all** unless the cache is six hours old —
  resuming is not a student asking for anything, and it happens a few times a
  lecture. Pull-to-refresh is unchanged and is the way to get changes the
  moment they exist: it always reaches the portal, and every screen has it.
- **Absences are shown against 46 per semester**, the university's stated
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
