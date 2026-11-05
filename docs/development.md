# Getting it running

*Setting the project up, the everyday commands, testing, releasing and troubleshooting.*

[← back to the README](../README.md)

---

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

Put the portal's API key in it. `env/portal.json` is **committed** on purpose —
the note in `.gitignore` gives the reasoning — so a fresh clone already has a
working one and this step is only for changing it. Both values default to the
real ones in `lib/app/config.dart`, so **any** build signs in, however it was
made.

```json
{
  "PORTAL_BASE_URL": "https://portal.dii.tj/api/mobile/",
  "PORTAL_API_KEY": "<<< the mobile API key >>>"
}
```

A debug build still asserts loudly if the key is somehow empty, because an
empty `X-API-Key` gets `401 {"error": "Invalid API key"}` from the portal and
that looks exactly like a broken login without being one. The default is what
makes a build nobody passed the file to work anyway — which is the whole reason
it exists: `--dart-define` reaches a `flutter build` and nothing else, so an
Xcode Run, a Product → Archive or a cloud IPA builder never saw the key, and
sign-in on an iPhone never reached the portal at all.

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
task. Apple's toolchain runs on macOS only: there is no cross-compiler and no
way round it, so everything below has to happen on a Mac with Xcode.

**`./build.sh iphone` is the path, and plain Flutter is the fallback.** The
script asks for neither a JDK nor an Android SDK in its iOS modes, and it does
not ask for CocoaPods at all — this project's plugins come through Swift
Package Manager, and there is no Podfile in it. What it adds over a bare
`flutter run` is the build number and the stamp (`v1.2.0 (6)` in Settings →
About, where a hand-built copy says only `v1.2.0`, so two of them cannot be
told apart) and finding the phone, which is the part that is worth having:

```bash
./build.sh iphone            # release, on the connected iPhone
./build.sh iphone-debug      # the same, debug, hot reload where it will run
./build.sh iphone <udid>     # when you want to name it yourself
./build.sh xcode             # open the project in Xcode, ready to build
./build.sh ios               # an archive to upload
```

Nothing in the app needs the script, though: the API key has a default in
`lib/app/config.dart`, so a bare `flutter run` signs in exactly as a scripted
build does.

```bash
git clone https://github.com/obarotov/unify.git && cd unify
flutter run --release        # on a connected iPhone
flutter build ipa            # an archive to upload
```

**It has to be a release build.** Flutter's debug build runs Dart in a JIT,
which a physical iPhone will not do on a modern iOS without provisioning that a
free Apple ID does not get. Hot reload is therefore a simulator-only thing:

```bash
flutter run                  # debug, with hot reload — simulator
```

**There is no `flutter build --release`.** `flutter build` needs a target, so
that command fails without building anything and leaves whatever was last
installed on the phone — which is a convincing way to believe a fix did not
work. The iOS targets are `flutter build ios`, `flutter build ipa`, or
`flutter run --release`.

**How `./build.sh iphone` finds the phone**, because it used to be the thing
that went wrong. It asks three sources in order, and stops at the first answer:

1. `flutter devices`, whose answer is the one `flutter run -d` will agree with.
2. Xcode's own list (`xcrun xctrace list devices`, after an `xcrun devicectl
   list devices` to start CoreDevice discovery). A phone Xcode has not
   *prepared* — paired, symbols fetched — is a phone Flutter cannot see, and
   this is the step that was missing: the script worked when Xcode happened to
   be open on the project and failed when it was not.
3. Opening `ios/Runner.xcworkspace` in Xcode in the background, which is what
   prepares a connected device, then asking both lists again for half a minute.

If all three come back empty it **still builds**, with `-d ios`, and lets
Flutter and Xcode settle it between them — which they often can. The previous
version stopped at step 1 and printed a wall of advice instead of a build,
which is the worst outcome available: a student with a phone in their hand and
no app on it.

Before the first run, once:

1. Open `ios/Runner.xcworkspace` in Xcode — the workspace, not the project.
2. Runner → Signing & Capabilities → tick **Automatically manage signing** and
   pick a team. A free Apple ID works and installs for seven days at a time;
   the $99/year Developer Program is needed for TestFlight or the App Store.
3. Do the same for the **UnifyWidgetExtension** target — the home screen
   widgets are a second target with its own bundle id
   (`com.application.unify.UnifyWidget`) and its own signing. Forgetting it
   fails the whole build, not just the widgets. `./build.sh xcode` opens the
   window that sets both.

   Everything else about that target is already in
   `ios/Runner.xcodeproj/project.pbxproj` and needs no clicking: the five Swift
   files, the App Group entitlement, and the two Inter faces — referenced
   straight out of `assets/fonts/`, so there is one copy of each in the
   repository — built into the extension and declared in its own `UIAppFonts`.
   An extension does not inherit the host app's fonts, and the failure is
   silent: `Font.custom` falls back to the system face and the widget merely
   looks slightly wrong. If the countdown ever looks like San Francisco rather
   than Inter, that list is the first place to look.

   Android needs none of this and cannot use it: a widget there is drawn, not
   laid out, because the platform will not load a font resource in the
   launcher's process. See *The home screen widgets* in
   `docs/architecture.md`, which is also the answer to "why is the Android ring
   counting minutes when the iPhone's counts seconds".
4. On the iPhone: **Settings → Privacy & Security → Developer Mode → on**, and
   let it restart. iOS 16 and later will not run your own builds without it,
   it is off by default, and the switch only appears once the phone has been
   plugged into a Mac with Xcode. This is the usual answer to "it is plugged
   in and trusted and nothing can find it".
5. On the iPhone: trust the Mac, and afterwards Settings → General → VPN &
   Device Management → trust the developer certificate.

**"No devices found"** is answered by `flutter devices`. If the phone is not in
that list, nothing — Flutter or Xcode — can install to it, and the cause is on
the phone: Developer Mode (above), an untapped Trust prompt, or Xcode still
preparing the device (Window → Devices and Simulators says so, and the first
time on a new iOS version it takes a few minutes). Discovery over USB can also
simply be slower than Flutter's 10-second default:

```bash
flutter devices --device-timeout 30
flutter run --release -d <the id it prints>
```

`./build.sh ios` builds an archive for upload instead.

**If every login fails on the phone**, the screen says which of three things
happened, and each one points somewhere different:

- *"Incorrect username or password."* — the portal was reached and it rejected
  the sign-in. Note that it rejects an **unknown student code with a 404**, not
  a 401, which the app used to report as an unreachable portal; see
  [`POST login/`](portal-api.md#post-login).
- *"No connection. Check your internet and try again."* — nothing answered. The
  portal accepts connections from inside Tajikistan only, so a Mac or a
  simulator anywhere else gets a refused connection however correct the build
  is.
- *"Couldn't sign in. Please try again."* — the portal refused Unify itself, or
  sent a reply the app could not read. The commonest cause is a key it does not
  accept, which it answers with a **401 naming the key** rather than a 403.

A release build prints no `[portal]` trace, so those three messages are the
whole diagnostic on a real phone. A debug build on a simulator prints the URL,
the status and the first part of every reply.

Two things used to hide behind "it cannot reach the API", and both are worth
remembering. The key arrived only through `--dart-define`, which reaches a
`flutter build` and nothing else — so an Xcode Run, a Product → Archive and
every cloud IPA builder produced an app with no key, and `signIn` will not send
a login it knows the portal must refuse, so nothing reached the portal at all.
And a 401 meaning "Invalid API key" was read as a wrong password, so a build
with the wrong key told every student their own password was refused. Both are
fixed; the key has a default and the 401 body is read.

The Keychain was the other one. iOS answers `-34018` to an app whose
entitlements it does not like, and a store that cannot keep a session meant
the portal accepted a login and the first sync ended it a moment later, with
no error anywhere. `ios/Runner/Runner.entitlements` fixes the cause;
`KeystorePortalCredentials` keeps this launch's session in memory so that a
store which still refuses costs a sign-in on the next launch and nothing else.

**What will not work on the first run, and is not a bug:**

- **The home screen widgets need an App Group, and a free Apple team cannot
  make one.** The WidgetKit extension exists (`ios/UnifyWidget/`), declares
  both widgets, and is built and embedded by every iOS build — but the app and
  the extension are separate processes: the timetable crosses between them
  through
  `group.com.application.unify`, declared in `Runner.entitlements` and
  `UnifyWidget.entitlements`. That group has to exist on the Apple Developer
  account the build is signed with, and the Developer Program ($99/year) is
  what can create one. On a free personal team the build fails to *provision*,
  with an error about entitlements that says nothing about widgets — if that
  is where you are, the honest options are the paid account or deleting the
  `com.apple.security.application-groups` key from both entitlements files and
  the `UnifyWidgetExtension` target from the project. The app itself does not
  care either way: `WidgetBridge.publish` swallows its own failures, as does
  `ReminderSync._reschedule` around it.
- **A widget tap can only be tested on a device or a simulator**, because it is
  a launch URL and there is nothing to launch in a test. It goes to
  `/schedule/today`; what to check is that the app lands on Today from a cold
  start and from a warm one, and that it never shows "Page not found" — see
  *Tapping a widget* in `docs/architecture.md` for why that was the old
  behaviour. `test/app/widget_launch_test.dart` covers everything below the
  platform channel, including the URI Glance used to send.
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

# Everyday commands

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

# Testing

```bash
./build.sh test     # analyze, flutter test, then the widgets' Kotlin tests
```

477 Dart tests and 19 Kotlin ones, all passing, and `flutter analyze` must be
clean before any commit.

**Unit tests** cover the pure domain: `resolveDay` across semester edges,
`scheduleDiff`, exam periods, the reminder planner, local time, weekdays, search,
course labels, attendance maths, the widget payload, and every portal parser
against recorded replies.

**The home screen widgets are tested on four sides**, because they are the one
feature whose logic does not all live in Dart:

- `test/domain/widget_data_test.dart` — what Dart publishes: the whole day
  including the lessons already behind you, nothing from yesterday, no
  cancelled class, seven days and not the eighth.
- `android/app/src/test/.../UnifyWidgetDataTest.kt` — the clock, which is
  Kotlin. Thirty-two cases: each of the five states and how it words itself,
  "Ending now" in the last seconds, a break told from a morning, a gap of hours
  that is neither, the figure in the ring and its unit, the day's list dimming
  and highlighting as the clock moves, a Friday evening showing Monday under
  Monday's own name, and when each widget asks to be redrawn next. JVM only, no
  emulator, run by `./build.sh test` when there is an Android SDK.

  What it does **not** cover is the drawing. `UnifyCanvas` needs a real
  `Canvas`, a real `Typeface` and a real screen density, none of which exist in
  a JVM unit test — so its arithmetic has been checked by hand against Inter's
  own metrics at every size the providers allow, and the thing itself has to be
  looked at on a phone. If a widget ever comes out with text over the edge of
  the card, that is where it will have happened, and the sizes to try are a
  one-row 4×1 and a 4×3 on a launcher that gives a four-cell widget only
  Android's nominal 250dp.
- `test/app/widget_launch_test.dart` — where a tap lands: the two widgets' URIs
  map to `/schedule/today`, anything unrecognised opens the home screen rather
  than an error, and a stranger still gets the sign-in screen. The
  `glance-action:CALLBACK?appWidgetId=…` URI that used to open "Page not found"
  is in there by name.
- `test/domain/widget_payload_test.dart` — the contract between Dart and the
  two native sides. It reads `UnifyWidgetData.kt` and `UnifySchedule.swift` as
  text, pulls out every JSON key they expect, and fails if Dart no longer
  publishes one — or if Dart publishes one neither of them draws. Nothing else
  can catch that: a renamed field compiles everywhere and shows up as a blank
  line on a home screen. Swift's own half of the arithmetic has no test here,
  because testing Swift needs Xcode; the cases in the Kotlin file are the
  specification it is written against.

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
- [ ] A real student ID and password reach Today — with the system's
      notification prompt on the way, and no screen of Unify's own in front of
      it. **On an iPhone too**: that prompt is the first thing to check, since
      an iOS build where it never appears is one where no reminder ever will.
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
- [ ] The attendance counts match the portal website exactly, **and so does the
      limit they are counted against**. If the website says a number other than
      `UNIFY_ABSENCE_LIMIT` in `env/portal.json`, that file is what to change.
- [ ] Under the bar: "The portal publishes no limit…". If it instead says the
      limit is the portal's own, the portal has started sending one — tell
      whoever maintains it that section 7.3 of `portal-api.md` is answered.
- [ ] "How many can I miss" opens, leads with what is left, and ticking the days
      ahead moves the total. Back out and the figure on the card is unchanged:
      it is a calculator, and nothing it is asked to imagine is saved.
- [ ] No "Active" badge under the name. It is gone on purpose.
- [ ] Marks is one grey line, not a card — there is no grades endpoint.
- [ ] Sign out returns to the sign-in screen, and the next launch asks again.

**Notifications** — *run this whole section on an iPhone as well as on Android.
It was Android-only code until 1.3.0, and an iPhone silently received nothing.*
- [ ] It asks once, at the end of the first sign-in, and does not ask again on a
      phone that has already said yes.
- [ ] "Send a test notification" arrives. If it says it was blocked, the message
      names *this* platform's Settings path — Settings → Notifications → Unify
      on an iPhone, not Android's.
- [ ] With an evening summary on, one arrives at the chosen time.
- [ ] A before-class reminder arrives while the app is **open on screen**, not
      only while it is closed. On iOS that is what `presentBanner` is for, and
      it is the failure that looks like it works in testing.
- [ ] On iOS, a week of reminders stacks into one row in Notification Centre
      rather than filling it.


---

# Releasing

### An APK to send to someone

```bash
./build.sh
```

**Send `build/share/unify-<version>+<build>.apk`** — about 60 MB. Flutter's own
output is still at `build/app/outputs/flutter-apk/app-release.apk`; the copy in
`build/share/` is the same file under a name that says which build it is, and
it is the one to attach to a chat. That name is the whole point: every build
Flutter writes is called `app-release.apk`, so last week's copy in somebody's
Downloads is indistinguishable from today's, and installing the wrong one looks
exactly like a build that changed nothing. The five most recent are kept and
older ones are deleted.

Whoever installs it has to allow "install unknown apps" once for whatever app
the file arrived in, needs their own portal ID and password, and has to be on a
network that can reach `portal.dii.tj`. It installs straight over the copy
already on the phone and keeps its data — no adb, no USB debugging, nothing to
turn on beforehand.

**Checking what somebody is running:** Profile → About shows `v1.2.0 (14)`. The
number in brackets is the build, and it matches the one in the filename.

If an install fails with "App not installed", the copy on the phone was signed
with a different key — a debug build where this is a release one. Android will
not replace it: uninstall Unify on the phone first, which erases its data.

Most of the 60 MB is one copy of the Flutter engine per processor type. For a
much smaller file:

```bash
./build.sh split
```

Three APKs of roughly 20 MB each. `app-arm64-v8a-release.apk` is the one almost
every phone made since 2017 wants, and it is the one copied into
`build/share/`.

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

6. **A privacy policy, in two places.** Play's User Data policy asks for one
   "in the designated field within Play Console, **and** a privacy policy link
   or text within the app itself" — of every app, including one that collects
   nothing. Missing the second half is the commonest reason a first upload
   comes back.

   **The in-app half is done**: Profile → About → *Privacy policy* opens
   `PrivacyScreen`, which is the policy itself rather than a link out, so there
   is no page to 404 during review. `test/domain/privacy_claims_test.dart`
   checks its claims against the app — the only host in `lib/`, no analytics
   or advertising or crash-reporting dependency, `allowBackup=false`, no
   cleartext — so a dependency added in a hurry fails a test instead of making
   the policy a lie.

   **The Console field still needs a URL.** Host the same text on any page you
   control; the strings are `privacy*` in `lib/l10n/app_en.arb`. Add a contact
   line to the hosted copy if you want one — the in-app text deliberately
   names no address.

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
   "ten minutes before Physics" is the calendar case — a calendar app
   surfacing notifications for upcoming events, which is the wording of the
   permitted use — and that is what to say if the review asks.

   **It needs the permissions declaration form** on the App content page in
   Play Console. Declaring a restricted permission in the manifest without the
   matching declaration is itself a rejection, separately from whether the use
   case qualifies, so fill it in before the first upload rather than after the
   first refusal. It is declared because from Android 14 a target of API 34 or
   higher is not granted `SCHEDULE_EXACT_ALARM` by default, which would quietly
   turn every reminder inexact. If the declaration is ever refused, drop
   `USE_EXACT_ALARM` and the app falls back to inexact alarms on its own — late
   rather than never.

### Bumping the version

`version: 1.2.0+5` in `pubspec.yaml` is the source of both `versionName` and
`versionCode`, and its two halves move for different reasons.

**The build number — the `+5` — `build.sh` handles.** Every build adds one to
it and writes it back, so Settings → About reads `v1.2.0 (6)` and the number
the script printed is the number on the phone. That is what makes "I installed
it and the fix isn't there" answerable: before this, every APK ever built here
said `v1.2.0` and there was nothing to compare it with. Commit the bumped
`pubspec.yaml` along with the build. `UNIFY_NO_BUMP=1 ./build.sh` builds
without touching it.

**The version — the `1.2.0` — is yours.** It says what a release contains, so
no script should decide it. Change it in two places:

```
pubspec.yaml          version: 1.3.0+5
lib/app/config.dart   static const String pubspecVersion = '1.3.0';
```

The second is a fallback rather than a duplicate with opinions: `build.sh`
passes the real version in with `--dart-define`, and the constant is what a
build that did not come through `build.sh` shows — an Xcode Run, a cloud
builder — for the same reason the API key has a default.
`test/domain/version_test.dart` fails while the two disagree, so it cannot go
stale quietly.

Play will not take the same `versionCode` twice.


---

# Troubleshooting

**`Missing "unzip" tool`** — install `unzip`; see [what to install](#what-to-install).

**`flutter: command not found`** — Flutter is not on your `PATH`. Re-read
[what to install](#what-to-install), and open a *new* terminal afterwards.

**The first `flutter` command takes forever** — it is downloading the Dart SDK
and build tools, about 600 MB. Once only.

**`No supported devices connected`** — start an emulator, or plug in a phone with
USB debugging on, then `flutter devices` to confirm it is seen.

**Gradle or Java errors** — Unify builds against Java 17. If you have several
JDKs, point Flutter at the one Android Studio ships:

```bash
flutter config --jdk-dir "<path to Android Studio>/jbr"
```

**Every call comes back `401 {"error": "Invalid API key"}`** — the key is
wrong. Check it against `env/portal.json` and the default in
`lib/app/config.dart`; it may have been rotated. Note that the portal answers
this with a **401, not a 403**, and a 401 is also what a refused student gets —
the app tells them apart by the body.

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

**Notifications not arriving on iOS specifically** — if the test row reports
"couldn't send it" rather than "blocked", the service never started, and the
one way that happens is `InitializationSettings` reaching `initialize` without
its `iOS` half: that throws `ArgumentError`, the catch in `initialise` leaves
`_ready` false, and from then on every reminder is dropped in silence. This is
exactly how iOS went without notifications until 1.3.0.
`test/domain/notification_platforms_test.dart` fails if a channel loses its
Darwin details, but the settings handed to `initialize` are not something a
test can reach — so if iOS ever goes quiet again, read that call first.
