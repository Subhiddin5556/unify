# Unify

*Know what's now. Know what's next.*

An Android app that gives every student at the university a timetable that is
always up to date. A student signs in with the ID and password they already
have for the student portal, and the app shows their own semester: every lesson
on its own date, their attendance, and the exams.

| | |
|---|---|
| **The spec** | [`unify_readme.md`](unify_readme.md) — the full product and design spec. The source of truth. |
| **Setting it up** | [`START.md`](START.md) — from zero to a running app in a few minutes. |
| **Working on it** | [`CLAUDE.md`](CLAUDE.md) — the rules every change must follow. |
| **Why things are the way they are** | [`DECISIONS.md`](DECISIONS.md) |
| **What the portal still needs to add** | [`PORTAL-REQUEST.md`](PORTAL-REQUEST.md) — forward it to DII IT |

## Build it

One command. It checks the requirements, fixes what it can, and builds:

```bash
./build.sh
```

That produces a release APK that signs in against the real student portal.
There is no demo mode: the only way in is a student's own portal login, and the
portal is only reachable from inside Tajikistan.

| | |
|---|---|
| `./build.sh` | a release APK against the university portal |
| `./build.sh bundle` | an AAB, which is what Google Play takes |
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
lib/data/      portal client and parsers, the repository, keystore, caches
lib/features/  auth, today, week, profile, search
lib/services/  notifications, background, widget bridge
android/       app + Glance widget (Kotlin)
brand/         logo, icons, previews
```
