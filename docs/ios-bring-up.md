# Bringing Unify up on iOS

Everything iOS in this repository has been **written and never compiled**. There
is no Mac on the machine it was built on, so `ios/UnifyWidget/` — 1,708 lines of
Swift — plus the `AppDelegate`'s background-task and notification wiring, the
stories composer and viewer, and the whole icon set have never met a compiler,
let alone a phone.

This is the order to fix that on a Mac that has nothing on it.

Read `README.md` → **iOS** first; it is shorter and it is still correct. This
file is the fresh-machine version, and it records four things the README does
not yet know about.

---

## 0. What it costs before anything works

**An Apple Developer Program membership — $99 a year. Not optional for this
app.** The home screen widgets read the timetable out of an App Group
(`group.com.application.unify`), and **a free Apple team cannot create an App
Group at all.** Without the membership the build does not fail at the widget —
it fails to *provision*, with an error about entitlements that never mentions
widgets, and you will lose an afternoon to it.

Everything up to and including running in the simulator works without paying.
Running on your own iPhone, archiving, and TestFlight do not.

**The stories domain**, if stories are to ship switched on. It has to be
`https://` with a real certificate. iOS refuses a self-signed one, and the only
cleartext exception in `Info.plist` is `NSAllowsLocalNetworking`, which covers a
laptop on the same Wi-Fi and nothing else.

---

## 1. Only you can do these

Interactive, needs your Apple ID, mostly waiting. Budget an hour, most of it
download.

### 1.1 Xcode

App Store → Xcode → Install. About 17 GB. It needs an Apple ID to download;
that can be any Apple ID, it does not have to be the paid one yet.

Then, in a terminal:

```bash
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
sudo xcodebuild -runFirstLaunch
sudo xcodebuild -license accept
sudo softwareupdate --install-rosetta --agree-to-license   # Apple Silicon
```

`build.sh` already checks for `xcodebuild` and prints the first two of those if
it is missing, so if you skip this the script will tell you.

### 1.2 Sign Xcode in to the paid account

Xcode → Settings → Accounts → **+** → Apple ID → sign in with the Apple ID that
holds the Developer Program membership.

Two different things share one sign-in here, and it is worth being clear about
which is which: the **Apple ID** is who you are, the **Developer Program
membership** is what that Apple ID is allowed to do. An Apple ID with no
membership shows up in Xcode as a "Personal Team" and cannot create the App
Group.

After signing in, the team should appear under Accounts → Manage Certificates.

### 1.3 The App Group and the two App IDs

At <https://developer.apple.com/account> → Certificates, Identifiers & Profiles
→ **Identifiers**:

1. **+** → App Groups → `group.com.application.unify`
2. **+** → App IDs → `com.application.unify`
3. **+** → App IDs → `com.application.unify.UnifyWidget`
4. Open each of those two App IDs → Capabilities → tick **App Groups** →
   Configure → select the group from step 1.

**Both** App IDs need it. The app writes the timetable into the group and the
widget reads it; one side missing means a widget that builds, installs and then
shows nothing, with no error anywhere.

The strings are not free choices — they must match `ios/Runner/Runner.entitlements`,
`ios/UnifyWidget/UnifyWidget.entitlements` and `WidgetBridge.appGroupId` in Dart.

### 1.4 App Store Connect

<https://appstoreconnect.apple.com> → My Apps → **+** → New App, bundle id
`com.application.unify`. Needed only when you are ready to upload; the simulator
and device runs do not care.

### 1.5 Your iPhone

Settings → Privacy & Security → **Developer Mode** → on (the phone reboots).
Plug it in, unlock it, tap **Trust**.

---

## 2. Then hand it over

Clone the repo on the Mac and give Claude this:

> This is the Unify repo on a fresh Mac. Xcode is installed and signed in to a
> paid Apple Developer account; the App Group `group.com.application.unify`
> exists and is enabled on both `com.application.unify` and
> `com.application.unify.UnifyWidget`. Work through `docs/ios-bring-up.md` part
> 3, in order. Stop and tell me at the first thing that fails rather than
> working around it, and show me the simulator screenshots as you take them.

---

## 3. What I do from there

Each step says what it proves, because a step that proves nothing is not worth
the minutes.

### 3.1 Toolchain

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
brew install --cask flutter
brew install cocoapods node librsvg
```

- **CocoaPods is required**, whatever `build.sh` says. `needs_macos()` — which
  runs on `./build.sh ios`, `iphone` and `xcode` — prints "no CocoaPods, and
  none needed … there is no Podfile anywhere in it" and carries on. That was
  true when it was written and is **now wrong**: `ios/Podfile` was committed
  later, deliberately, and `codemagic.yaml` runs `pod install` against it. So a
  Mac without CocoaPods is waved past the door and fails inside the build
  instead. Fixing that message is step 3.9.
- **Node** for the stories server (`package.json` wants ≥ 22.6 — it uses the
  built-in `node:sqlite`, so there is no native database to compile).
- **librsvg** only if the icons are ever regenerated here (`tool/make_brand.py`
  and friends shell out to `rsvg-convert`).

Then `flutter doctor -v` and `./build.sh doctor`, and fix whatever they name.
The repo was built on Flutter 3.47.6 stable.

### 3.2 The first compile — the moment of truth

```bash
flutter pub get
flutter build ios --debug --no-codesign --dart-define-from-file=env/portal.json
```

No Apple account needed for this one. It resolves and installs pods, compiles
every plugin's Swift and Objective-C, validates the asset catalogue, merges
`Info.plist` and checks every pod against the iOS 15 deployment target.

**This is where months of unverified Swift either compiles or does not.** If
anything in this whole document breaks, it breaks here.

### 3.3 Check the widget actually came along

The widget needs no command of its own. `UnifyWidgetExtension` is a target
dependency of `Runner` and is copied in by an *Embed Foundation Extensions*
phase, so **3.2 compiles it** — and `Runner` is the only shared scheme in the
project, so there is nothing else to build. That is also why 3.2 is the step
that matters: it is where `UnifySchedule.swift` (703 lines) and
`UnifyWidgetViews.swift` (644) are parsed for the first time ever. Swift is
strict about things Dart and Kotlin forgive — memberwise initialiser ordering,
for one.

What is worth checking is that the `.appex` is really inside the app, because a
broken embed phase is silent:

```bash
find build/ios/iphoneos/Runner.app -name "*.appex" -maxdepth 2
```

Nothing listed means the app builds, installs, and has no widget — with no
error anywhere.

### 3.4 Pin the pods

```bash
cd ios && pod install && cd ..
git add ios/Podfile.lock
```

`ios/Podfile.lock` has never existed, because generating it needs a Mac.
Committing it stops the pod versions drifting between builds.

### 3.5 Run it in the simulator, and look at it

```bash
xcrun simctl boot "iPhone 16 Pro"      # real Dynamic Island insets
open -a Simulator
flutter run -d <id> --dart-define-from-file=env/portal.json
xcrun simctl io booted screenshot /tmp/shot.png
```

I can read PNGs, so this is a real check and not a guess: sign-in, Today, the
stories row, the home screen icon, the widget on the home screen. The viewer
offsets its chrome by `MediaQuery.paddingOf(context)` rather than guessing, but
"handled in code" and "clears the Dynamic Island on an iPhone 16" are different
claims and only the screenshot settles the second.

### 3.6 Drive the composer with a real photo

```bash
xcrun simctl addmedia booted /path/to/photo.jpg
xcrun simctl privacy booted grant photos com.application.unify
```

Then through the composer to publish, screenshotting each step. Also worth
revoking the permission (`revoke photos`) to see the refusal path, which should
show a toast rather than crash.

### 3.7 The HEIC question, finally answered

```bash
sips -s format heic photo.jpg --out photo.heic
xcrun simctl addmedia booted photo.heic
```

iPhones store photos as HEIC. `image_picker_ios`'s own test table says it
converts HEIC to JPEG before Dart sees it, and the stories server never trusts a
filename — it hands raw bytes to sharp, which has HEIF decode compiled in. Both
of those are *arguments*. `sips` can make a genuine HEVC-flavoured HEIC, which
nothing on Linux could, so here the argument becomes a test.

### 3.8 End to end against the real server

Run the stories server (`npm start` in the stories-server repo, or point
`STORIES_BASE_URL` at the live domain), sign in as `26070012`, publish a story
with a photo, read it back, take it down.

### 3.9 Fix what this trip exposes

At minimum the stale CocoaPods message in `needs_macos()`, plus whatever 3.2
and 3.3 turn up.

### 3.10 Device, then archive

```bash
./build.sh iphone     # release build straight onto the connected iPhone
./build.sh ios        # archive + .ipa for App Store Connect
```

`./build.sh iphone` is a *release* build on purpose — Flutter's debug mode needs
a JIT a modern iPhone will not run. Before archiving, bump `version:` in
`pubspec.yaml`; App Store Connect refuses a build number it has seen.

---

## 4. Landmines, already known

**The privacy manifest is now wrong.** `ios/Runner/PrivacyInfo.xcprivacy`
declares an empty `NSPrivacyCollectedDataTypes` and states that nothing about a
student is transmitted off the device. With stories, a staff account uploads a
photo, text and their own name to your server. Before any upload it needs
**Photos or Videos**, **User Content** and **Name** declared, with matching
answers in App Store Connect's App Privacy questionnaire. The file's own comment
says "If any of it changes, this file changes with it" — this is that moment.
The same correction is owed to Play's Data safety form.

**Codemagic skips the stories safety check.** `build.sh` refuses a store build
whose `STORIES_BASE_URL` is not `https://`, because the cleartext exception is
debug-only and an `http://` address compiled into a release fails silently on
every phone as "the row never appears". `codemagic.yaml` calls `flutter build
ipa` directly, so that guard never runs there. Either add the check to
`codemagic.yaml` or keep `STORIES_BASE_URL` https everywhere.

**Signing has to be set on both targets.** `Runner` **and**
`UnifyWidgetExtension`. Forgetting the second fails the whole build. The README
says this about Xcode and `codemagic.yaml` says it about CI, because it is the
single most common way this build fails.

**Archiving from Xcode by hand needs one command first.**

```bash
flutter build ios --config-only --release --dart-define-from-file=env/portal.json
```

Otherwise the app ships with no portal key. `./build.sh xcode` does this for you.

**Two Info.plist keys were removed and have to come back with stories.** This
build ships with `STORIES_BASE_URL` empty, so the composer is unreachable and
an unused photo permission would only raise a question at review. The day
stories are switched on, put both back in `ios/Runner/Info.plist` — **without
the usage description iOS terminates the app the instant the picker opens**,
it does not fail politely:

```xml
<key>NSPhotoLibraryUsageDescription</key>
<string>Choose a photo to put on a story for your students. Only staff accounts can post one, and Unify never looks at your library otherwise.</string>
<!-- Only needed to reach a stories server on a laptop over the local
     network. A public https host needs no ATS exception at all. -->
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsLocalNetworking</key>
    <true/>
</dict>
```

**iOS 18 dark and tinted icons are absent.** `AppIcon.appiconset/Contents.json`
has no `appearances` entries, so iOS generates a tinted version itself. Not
required, and on a black tile with one amber dot it will look acceptable. The
monochrome layer already exists for Android if you want a hand-made one.

---

## 5. You may not need the Mac at all

**`codemagic.yaml` in the repository root is a complete signed iOS pipeline** —
analyser, tests, certificates for both bundle ids, pods, `.ipa`, artefacts,
email. It needs exactly one thing set up by hand: an App Store Connect API key
added in the Codemagic UI under the name `unify-asc-key`.

It runs on a `mac_mini_m2` that is not yours. The App Group still has to exist
on your developer account — no CI can create one — so **part 1.3 is required
either way**, and so is the membership.

`.github/workflows/ci.yml` also now has an `ios` job on `macos-latest` that
compiles the app unsigned and uploads `Podfile.lock`. That needs no Apple
account at all, and it is the cheapest way to find out whether 3.2 passes:
push the branch and read the log.

**What a hosted Mac cannot do** is 3.5 through 3.7 — booting a simulator,
granting the photo permission, driving the composer, looking at the result. If
all you want is an `.ipa`, use Codemagic. If you want to know the thing actually
works, you want the Mac.
