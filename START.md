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

---

## 2. Run it

```bash
./build.sh run
```

That checks everything in section 1 is in place, fetches the project's
dependencies, and starts the app on a connected phone or emulator. If something
is missing it says exactly what, and it never asks for your password.

To build a file you can install or send instead of running it live:

```bash
./build.sh
```

**The long way**, if you would rather drive it yourself:

```bash
cd path/to/unify
flutter pub get
flutter run --dart-define-from-file=env/portal.json
```

If `flutter run` says no device is connected, start your emulator from Android
Studio's Virtual Device Manager first, or plug in your phone.

You will need the portal's API key in `env/portal.json` and a real student ID
and password to sign in — section 4. There is no demo mode and no sample data:
the app shows one student's real semester or nothing at all.

### Reviewing the design without a phone

Every screen can be rendered to an image with no emulator:

```bash
flutter test test/preview/render_screens.dart --update-goldens
```

The PNGs land in `test/preview/out/` and are gitignored. They are rendered from
a sample semester that lives in `test/support/` — in the tests, not in the app.

## 3. What works today

Sign in with a real student ID and password from the university portal, and the
app shows that student's own semester:

- signing in once: the phone's own password manager offers to save the login,
  and "Stay signed in" lets the app replace an expired portal token by itself,
  so it stops sending you back to the sign-in screen every few days;

- Today's Now/Next card with its progress ring and countdown, the day timeline
  with breaks and the "now" line, and the Tomorrow card;
- Week, with the Mon–Sat strip and swiping between days — swipe the strip
  itself to move a whole week, and an exam or midterm week names itself at the
  top of the day, with how many papers are in it;
- search, from the magnifier in Week: a subject, a subject code, a teacher or a
  room number finds the next four weeks' classes, and tapping one lands on
  that day;
- the lesson sheet, with the register entry for that lesson;
- Profile: the student's photo large at the top, their name, their major and
  year when the portal sends them, one overall attendance figure, a warning
  banner if it has fallen below 75% (or 60%), the notification settings, and
  the way out;
- Updates, for announcements from the university, with any link in a post
  opening in the phone's browser;
- what changed since the last sync — a dropped class stays on the day struck
  through, a moved room carries where it was — as a card on Today and as a
  notification;
- pull down on Today, Week or Profile to sync again;
- offline, the last sync is on screen with a quiet "Offline · updated 2 h ago".

Notifications work: an evening summary of tomorrow, a reminder before each
class, and one when a sync finds that the timetable moved. They are re-planned
from the latest data on every sync, so they never mention a class that is no
longer there. There is also a home screen widget.

**Not there yet**, all three waiting on the portal side — see the end of
`api.md` for the exact shapes to ask for:

- **announcements**, so the Updates tab has something to show;
- **a major and a year**, for the two lines under the name on Profile;
- **marks**. The section says "Not available yet" rather than inventing
  numbers.

## 4. Signing in

The app talks to one server: `https://portal.dii.tj/api/mobile/`. There is no
Unify account, no database of our own, and no demo login — the only way in is a
student's real portal credentials.

### The one thing to configure

```bash
cp env/portal.example.json env/portal.json
```

Then put the portal's API key in it. `env/portal.json` is gitignored, so it
stays on this machine. The base URL already defaults to the real one.

```bash
./build.sh run        # on a connected phone or emulator
./build.sh            # a release APK
```

### Test login

Keep a development login in `env/test-login.json`, which is **gitignored**:

```bash
cp env/test-login.example.json env/test-login.json
```

```json
{
  "STUDENT_ID": "<<< FILL IN: student ID >>>",
  "PASSWORD": "<<< FILL IN: password >>>"
}
```

Nothing in the app reads that file — it is a note to yourself. There is no
bypass and no hardcoded account anywhere in the source: every sign-in goes to
the portal. What is kept afterwards goes in the Android keystore and nowhere
else: the bearer token, and — only while "Stay signed in" is on — the password,
which is what lets the app get a fresh token when the portal expires the old
one instead of asking the student to type it again. Neither is in the backup
Android takes of the phone, and "Sign out" deletes both.

> The portal is only reachable from inside Tajikistan. From anywhere else every
> request times out and the app shows "No connection" — that is the network,
> not a bug.

## 5. What the app asks the portal for

| Call | What it is for |
|---|---|
| `POST login/` | the student code and password; returns the bearer token |
| `GET schedule/` | the whole semester, with the register on every lesson and a summary per subject |
| `GET photo/` | the student's photo, cached on disk after the first fetch |
| `GET updates/` | announcements. **Does not exist yet** — the tab says so |

`api.md` has the full shapes, the fields the app reads tolerantly, and the list
of what the portal does not expose yet.

## 6. Manual test checklist

On a real phone, inside Tajikistan, with `env/portal.json` filled in:

**Signing in**
- [ ] A wrong password says so, and stays on the screen.
- [ ] The eye reveals the password, and hides it again.
- [ ] A real student ID and password reach Today — with Android's notification
      prompt on the way, and no screen of Unify's own in front of it.
- [ ] The phone offers to save the login once the portal has accepted it, and
      fills both fields in on a later visit.
- [ ] A wrong password is *not* offered for saving.
- [ ] Force-quit and reopen: it goes straight to Today, no sign-in.
- [ ] Leave it a week with "Stay signed in" on and open it again: still Today.
      This is the one that used to fail — the portal expires the token and the
      app now signs in again behind the scenes.
- [ ] With "Stay signed in" off, the same wait ends at the sign-in screen.
      That is correct: there is nothing kept to renew with.
- [ ] Turn off wi-fi and mobile data, reopen: the timetable is still there,
      with "Offline · updated …" above it.

**Today and Week**
- [ ] Today's lessons match the portal website for the same day.
- [ ] A lesson that has been marked shows Absent / Late / Excused on its row.
- [ ] Tapping a lesson shows the room, the teacher, the code and the register.
- [ ] Week's strip moves a whole week per swipe; December names its exam week.
- [ ] The magnifier finds a subject by name, by code, by teacher and by room.
- [ ] Pull down on Today: it syncs and the indicator goes away by itself.

**Profile**
- [ ] The photo is the student's own, and survives a force-quit (it is cached).
- [ ] An account with no photo shows initials, not a broken image.
- [ ] Every subject from the portal is in Enrolled courses, with its teacher.
- [ ] The attendance counts match the portal website exactly.
- [ ] Marks says "Not available yet" — there is no grades endpoint.
- [ ] Sign out returns to the sign-in screen, and the next launch asks again.

**Notifications**
- [ ] Android asks once, at the end of the first sign-in, and does not ask
      again on a phone that has already said yes.
- [ ] "Send a test notification" arrives.
- [ ] With an evening summary on, one arrives at the chosen time.

## 7. Sharing and publishing

### An APK to send to friends

```bash
./build.sh
```

The file lands at `build/app/outputs/flutter-apk/app-release.apk`, about 60 MB.
Send it however you like; whoever installs it has to allow "install unknown
apps" once.

Most of that size is one copy of the Flutter engine per processor type. For a
much smaller file, build one per processor:

```bash
./build.sh split
```

That produces three APKs of roughly 20 MB each. `app-arm64-v8a-release.apk` is
the one almost every phone made since 2017 wants.

Whoever installs it needs their own portal ID and password to get in, and has
to be on a network that can reach `portal.dii.tj`.

### Before Google Play

The build is ready. What is left is the handful of things only the owner of the
listing can do.

1. **A Google Play developer account** — a one-off fee.

2. **An upload key — this one already exists on this machine.** It is at
   `~/keystores/unify-upload.jks`, with `android/key.properties` pointing at it
   and holding its password. Both are gitignored and readable only by you.

   **Back both up somewhere other than this computer**, today — they are on
   this machine and nowhere else. A copy of the `.jks` file plus its password in
   a password manager is enough; the password is the `storePassword` line in
   `android/key.properties`.

   Losing it is recoverable but slow. Every new app on Play uses Play App
   Signing, which means Google holds the key that actually signs what phones
   install, and this one only gets your build to Google. If it goes missing you
   make a new one and use **Play Console → Play Store protection → Manage Play
   app signing → Request upload key reset**, which only the account owner can
   do and which takes roughly two days. Nobody loses their installs, you just
   cannot ship anything that week.

   On a different machine, or if it is ever lost before the first upload:

   ```bash
   keytool -genkeypair -v -keystore ~/keystores/unify-upload.jks \
       -storetype PKCS12 -keyalg RSA -keysize 2048 \
       -validity 10000 -alias upload
   cp android/key.properties.example android/key.properties
   ```

   Then fill in the four values. Without `key.properties` a release build
   stops — it does not quietly fall back to the debug key, because a
   debug-signed bundle looks exactly like a real one until Play rejects it.
   `./build.sh debug` needs none of this.

   To check what a built bundle was signed with:

   ```bash
   jarsigner -verify -verbose:summary -certs \
       build/app/outputs/bundle/release/app-release.aab | head -20
   ```

   It should say `jar verified` and name `CN=Unify`. `CN=Android Debug` means
   the debug key, and Play will refuse it.

3. **An app bundle**, which is the format Play takes:

   ```bash
   ./build.sh bundle
   ```

   It lands at `build/app/outputs/bundle/release/app-release.aab`, and it is
   smaller than the APK because Play builds each phone its own download from
   it. An AAB cannot be installed with `adb` — use `./build.sh` for something
   to put on a phone.

4. **The application ID.** It is `com.application.unify`, changed from
   `com.unify.app` before any upload — which was the only moment it could be
   changed at all, because Play keys the listing to it permanently. It is fixed
   now.

5. **Store listing**: a short and full description, at least two screenshots, a
   512×512 icon (`brand/play-store-icon-512.png` is ready), and a feature
   graphic.

6. **A privacy policy.** Play requires the page to exist even when there is
   almost nothing to say, and here there is almost nothing to say: Unify has no
   account of its own and no server of its own. What it keeps, it keeps on the
   phone.

7. **Data safety form.** Answer it from what the app actually does:

   - It collects nothing and sends nothing anywhere. The only network calls go
     to the university's own portal, with the student's own credentials.
   - Stored on the device: the portal's bearer token, in the Android keystore;
     the student's own password, also in the keystore, and only if they asked
     to stay signed in; their cached semester and photo, in app storage.
   - "Sign out" deletes all of it.
   - Nothing is shared with third parties, and there is no analytics,
     advertising or crash-reporting SDK in the app.

8. **Exact alarms.** The app declares `USE_EXACT_ALARM`, which Play restricts
   to apps whose core function is an alarm clock or a calendar. A timetable
   with "ten minutes before Physics" is the calendar case, and that is what to
   say if the review asks. It is declared because from Android 14 a target of
   API 34 or higher is not granted `SCHEDULE_EXACT_ALARM` by default, which
   would quietly turn every reminder inexact. If the declaration is ever
   refused, drop `USE_EXACT_ALARM` and the app falls back to inexact alarms on
   its own — late rather than never.

## 8. Troubleshooting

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

## 9. Project map

| Where | What's in it |
|---|---|
| `unify_readme.md` | The full spec. The source of truth for everything. |
| `CLAUDE.md` | The rules every change must follow. |
| `DECISIONS.md` | Choices the spec left open, and why. |
| `lib/app/` | Theme, router, app shell |
| `lib/design/` | Colours, type, components, the logo painter |
| `lib/domain/` | Models, the resolver, the sync diff — all pure Dart, all tested |
| `lib/data/` | The portal client and its parsers, the repository, the caches |
| `lib/features/` | The screens |
| `lib/services/` | Notifications, push, background sync, the widget bridge |
| `lib/l10n/` | Every user-facing string |
| `android/` | The Android app and the home screen widget |
| `brand/` | Logo and icon artwork |
| `test/` | Unit and widget tests |

---

## 10. Everyday commands

```bash
./build.sh run        # run it on a connected phone
./build.sh test       # analyze, then run the tests
./build.sh            # a release APK
./build.sh bundle     # an AAB for Google Play
```

`./build.sh` finds Flutter, Java and the Android SDK itself and explains
anything it cannot fix, so it is worth preferring over the raw commands:

```bash
flutter run --dart-define-from-file=env/portal.json
flutter test
flutter analyze
```

Rendering every screen to images, without a phone or emulator:

```bash
flutter test --update-goldens test/preview/render_screens.dart
```

The PNGs land in `test/preview/out/`, which is gitignored. They are rendered
from the sample semester in `test/support/` — test-only data, which is the only
place in this repo any made-up data lives.
