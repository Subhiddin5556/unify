# Unify

A timetable app for students at [DII](https://dii.tj). Sign in with the same ID
and password as `portal.dii.tj`, and the semester is on your phone: every lesson
on its own date, the attendance register, the exams — offline, and up to date
whenever there is a signal. Two home screen widgets show what is on now and the
rest of the day.

The university portal is the only source of data and a student's own login is
the only way in: no Unify account, no sign-up, and nothing about a student
leaves the phone. Flutter, with native widgets on both platforms.

The portal only answers from inside Tajikistan. Everywhere else the app builds
and runs, but sign-in does not.

---

## Setup

[Flutter](https://docs.flutter.dev/get-started/install) on the stable channel,
Android Studio for the Android SDK, and — for iOS only — a Mac with Xcode.

```bash
git clone https://github.com/obarotov/unify.git
cd unify
./build.sh doctor      # checks the toolchain and says what is missing
```

Nothing to configure: `env/portal.json` is in the repository and holds the
portal's API key. If this repository is ever made public, have the portal team
rotate that key first.

## Android

```bash
./build.sh run        # on a connected phone or emulator
./build.sh debug      # a debug APK
./build.sh            # a signed release APK
./build.sh bundle     # an AAB, which is what Google Play takes
./build.sh test       # the analyser, the tests, and the widgets' Kotlin tests
```

| | where it lands |
|---|---|
| `./build.sh debug` | `build/app/outputs/flutter-apk/app-debug.apk` |
| `./build.sh` | `build/app/outputs/flutter-apk/app-release.apk` |
| `./build.sh bundle` | `build/app/outputs/bundle/release/app-release.aab` → upload to Play |

A release needs `android/key.properties` and the upload keystore it points at —
copy `android/key.properties.example` and fill it in. Without it a release
*stops*, rather than quietly producing a debug-signed file Play will reject.

## iOS

On a Mac, once:

1. `./build.sh xcode` opens the project.
2. Signing & Capabilities → pick a team on **both** targets, `Runner` **and**
   `UnifyWidgetExtension`. Forgetting the second fails the whole build.
3. On the iPhone: Settings → Privacy & Security → **Developer Mode** → on.

```bash
./build.sh iphone     # a release build onto a connected iPhone
./build.sh ios        # an archive and an .ipa, to upload to the App Store
```

`./build.sh iphone` installs straight onto the phone and leaves no file behind.
Release, not debug: Flutter's debug mode needs a JIT a modern iPhone will not
run.

`./build.sh ios` writes two things:

| | |
|---|---|
| `build/ios/archive/Runner.xcarchive` | the archive |
| `build/ios/ipa/*.ipa` | one `.ipa` beside it |

To upload, either **double-click the `.xcarchive`** — that opens it in Xcode and
puts it in Window → Organizer, where Distribute App is — or drag the `.ipa` into
[Transporter](https://apps.apple.com/app/transporter/id1450874784). The archive
does *not* appear in Organizer on its own: `flutter build ipa` writes it into
`build/`, not into Xcode's own archive folder.

### Without a Mac

`codemagic.yaml` is the same `./build.sh ios` run on somebody else's Mac, and
is what to use when there isn't one here. It needs one thing set up by hand:
an App Store Connect API key added in the Codemagic UI under the name
`unify-asc-key`. Nothing else — `env/portal.json` is committed, so the
checkout already has the portal key.

It signs **both** bundle ids, `com.application.unify` and
`com.application.unify.UnifyWidget`, for the same reason the Xcode instructions
above ask for a team on both targets. The App Group still has to exist on the
Apple Developer account and be enabled on both App IDs; Codemagic cannot create
one, and the failure arrives as a provisioning error that says nothing about
widgets.

`ios/Podfile` is committed rather than generated mid-build, so the pods resolve
from a file that has been read.

The widgets need an **App Group** (`group.com.application.unify`), which a free
Apple team cannot create — without a paid Developer Program account the build
fails to *provision*, with an error about entitlements that says nothing about
widgets. And if you archive from Xcode rather than through `build.sh`, run
`flutter build ios --config-only --dart-define-from-file=env/portal.json` first,
or the app ships with no portal key.

## Version numbers

`version: 1.2.0+28` in `pubspec.yaml` is the whole of it. Before the `+` is the
version a student reads; after it is the build number — Android's `versionCode`,
iOS's `CFBundleVersion`.

Only `./build.sh bundle` and `./build.sh ios` add one to it, so it counts
releases rather than builds and testing on a phone is free. Commit
`pubspec.yaml` with the release: a store refuses an upload whose number it has
already seen. The version itself is yours — edit that line, and the same string
in `lib/app/config.dart`.

---

All rights reserved. Not yet licensed; please ask before reusing.
