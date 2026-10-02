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

The student app is complete in demo mode:

- join with `DEMO26`, pick a subgroup, and arrive on Today;
- Today's Now/Next card with its progress ring and countdown, the day timeline
  with breaks and the "now" line, and the Tomorrow card;
- Week, with the Mon–Sat strip and swiping between days;
- the lesson sheet, the Updates feed, and Settings;
- odd/even weeks, subgroups, holidays, cancellations and room changes.

Notifications, the real backend, the admin panel and the home screen widget are
the phases still to come.

## 4. Connect a real backend

*(Not built yet — lands in phase 3.)*

## 5. Push notifications

*(Not built yet — lands in phase 5.)*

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
