# Unify

*Know what's now. Know what's next.*

An Android app that gives every student at the university a timetable that is
always up to date. A student signs in with the username and password they
already have for the student portal, and the app shows their own semester:
every lesson on its own date, their attendance, their marks, and the exams.

| | |
|---|---|
| **The spec** | [`unify_readme.md`](unify_readme.md) — the full product and design spec. The source of truth. |
| **Setting it up** | [`START.md`](START.md) — from zero to the demo in a few minutes. |
| **Working on it** | [`CLAUDE.md`](CLAUDE.md) — the rules every change must follow. |
| **Why things are the way they are** | [`DECISIONS.md`](DECISIONS.md) |

## Build it

One command. It checks the requirements, fixes what it can, and builds:

```bash
./build.sh
```

That produces a release APK that runs on made-up data with no portal at all.
Demo mode takes any username and any password.

| | |
|---|---|
| `./build.sh` | a release APK, demo mode |
| `./build.sh portal` | a release APK against the university portal |
| `./build.sh split` | smaller APKs, one per processor |
| `./build.sh debug` | a debug APK |
| `./build.sh run` | run on a connected phone or emulator |
| `./build.sh test` | analyze and run the tests |
| `./build.sh doctor` | only check the requirements |

It never needs sudo. Anything it cannot fix itself, it explains.

## Layout

```
lib/app/       router, shell, theme
lib/design/    tokens, typography, components, illustrations, logo painter
lib/domain/    models, resolveDay, sync diff, exam weeks, reminder planner
lib/data/      portal client and parsers, repositories (portal + demo), cache
lib/features/  auth, today, week, courses, search, settings
lib/services/  notifications, background, widget bridge
android/       app + Glance widget (Kotlin)
brand/         logo, icons, previews
```
