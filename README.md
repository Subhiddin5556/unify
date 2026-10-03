# Unify

*Know what's now. Know what's next.*

An Android app that gives every student at the university a timetable that is
always up to date. The admin publishes it; students join their group by typing a
short course code — no accounts, no passwords.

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

That produces a release APK that runs on made-up data with no backend at all.
Student code `DEMO26`, admin code `UNIFYADMIN2026`.

| | |
|---|---|
| `./build.sh` | a release APK, demo mode |
| `./build.sh backend` | a release APK against `env/dev.json` |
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
lib/domain/    models, resolveDay, week parity, reminder planner, import pipeline
lib/data/      repositories (supabase + demo), cache, sync
lib/features/  onboarding, today, week, updates, settings, admin/…
lib/services/  notifications, push, background, widget bridge
android/       app + Glance widget (Kotlin)
supabase/      migrations, functions/notify, seed.sql
templates/     timetable template and sample data
brand/         logo, icons, previews
```
