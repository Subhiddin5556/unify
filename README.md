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

## Run the demo

No Supabase or Firebase needed:

```bash
flutter run --dart-define=UNIFY_DEMO=true
```

Student code `DEMO26`, admin code `UNIFYADMIN2026`.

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
