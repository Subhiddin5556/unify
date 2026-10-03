# Unify — rules for every session

`unify_readme.md` is the full spec and the source of truth. **Never edit or delete it.**
Read it before any non-trivial change. This file is the short version of the rules that
must hold in every commit.

## Identity

App name **Unify**, tagline *Know what's now. Know what's next.*
Version `1.1.0+1`, application ID `com.unify.app`.
Android first, Flutter, so iOS stays possible. English UI, but **every user-facing string
goes through gen-l10n ARB files** — no hardcoded strings in widgets.

## Non-negotiables

- **Always dark.** There is no light theme. Do not add one, do not add a toggle.
- **24-hour clock.** Local wall-clock time, device time zone. Weeks start Monday.
  Saturday always shown; Sunday only when it has lessons.
- **One course code = one student group.** A group may have subgroups 1 and 2.
- No accounts, no passwords, no names, no emails, no phone numbers. Ever.
- The app must run fully with **no Supabase and no Firebase** (demo mode, push simply off).

## Design system (readme §4 is the authority)

Colour has meaning: **amber `#FFB547` = now**, **blue `#5CB8FF` = next**.
Blue is also every primary action in admin mode. Nothing else is coloured.

| token | value |
|---|---|
| `bg` | `#000000` |
| `surface` | `#1C1C1E` |
| `surfaceRaised` | `#2C2C2E` |
| `surfaceHighest` | `#3A3A3C` |
| `hairline` | white @ 8% |
| `textPrimary` | `#F5F5F7` |
| `textSecondary` | `#EBEBF5` @ 60% |
| `textTertiary` | `#EBEBF5` @ 30% |
| `danger` | `#FF453A` — only "Cancelled" and destructive actions |

- Text on amber/blue filled buttons is **black**. At most **one filled button per screen**.
- Tinted chips: brand colour @ 14% background, full brand colour text.
- Amber and blue never share a gradient outside the logo.
- Subject colours come from a stable hash of the subject name over
  `#FFB547 #5CB8FF #7DDBA3 #FF8A80 #FFD86B #6ED3CF #F59EC4 #B8C4D6`,
  used **only** as a 3px row bar and a 6px dot — never background, never text.
- Type: **Inter** for text, **Inter Display** ≥20px, bundled in `assets/fonts/`, never
  fetched at runtime. Scale and weights per readme §4.3. Tracking tightens with size:
  `letterSpacing = size × (−0.0223 + 0.185 × e^(−0.1745 × size))`.
- Every time, date, countdown and room number uses `FontFeature.tabularFigures()`.
- Eyebrows (NOW / NEXT / TOMORROW / ADMIN) are the **only uppercase text in the app**:
  caption1, w600, +0.6 tracking.
- 4pt grid. Spacing 4·8·12·16·20·24·32·40·56. Screen side margins **20**.
- Continuous (squircle) corners everywhere. Radii: 10 chips, 14 inputs/code boxes,
  18 buttons, 22 cards, 28 sheet tops.
- Primary buttons 56 tall, full width, headline weight. Touch targets ≥48dp.
- **No drop shadows.** Depth comes from surface steps and 1px hairlines. Blur
  (sigma ≈24 over `surface` @72%) only on tab bar, sheets, collapsed top bar.
- Motion is spring, ~350ms (sheets ~450ms). Press = scale 0.97 + slight dim.
  Page transitions `CupertinoPageTransitionsBuilder`; Android back gesture must work.
  Honour "remove animations" → plain fades.
- Haptics: selection tick on day change/segments, light on primary buttons,
  medium on success, heavy on error.
- Icons: **Phosphor only**, Regular (Fill for the selected tab), 22–24dp. No emoji anywhere.
- Copy is short, warm, sentence case. No "Oops!", no exclamation marks, no raw errors.
- Text scaling to 1.3× must never clip or overlap.

### Never (readme §4.7) — this is what makes apps look generated

No purple/indigo/violet. No rainbow or multi-colour gradients, no gradient text.
No glows, neon, drop shadows, glassmorphism everywhere. No emoji icons or clip-art.
No centred paragraphs, no borders around everything, no mixed radii, no tiny faint text.
No meaningless charts or stat tiles. No placeholder content — demo data must look real.

**No stock Material.** Never use the default `AppBar`, `FloatingActionButton`, elevated
`Card`, ink ripples, Material `Switch`, Material date/time pickers, or `SnackBar`.
Build custom components, or theme Cupertino ones to this system.

Every screen must hold up beside Apple Calendar, Reminders, Weather and Fitness.
If it looks like a template, redesign it before moving on.

## Architecture

Flutter stable · Riverpod · go_router · strict lints.

```
lib/app/       router, shell, theme
lib/design/    tokens, typography, components, illustrations, logo painter
lib/domain/    models, resolveDay, week parity, reminder planner, import parse/validate/diff
lib/data/      repositories (supabase + demo), cache, sync
lib/features/  onboarding, today, week, updates, settings, admin/{...}
lib/services/  notifications, push, background, widget bridge
```

- **Every repository interface has two implementations: Supabase and Demo.**
  Demo is in-memory with realistic data generated *relative to the current date*, so Now
  and Next are always visible. `--dart-define=UNIFY_DEMO=true` selects Demo.
- **One resolver.** `resolveDay(course, subgroup, date, data)` is pure and fully tested, and
  is the *only* way a day is computed — screens, widget and reminder planner all use it, so
  they cannot disagree. Week 1 is the Mon–Sun week containing the semester start.
- **Offline-first.** Render from cache immediately, sync behind it. Show a quiet
  "Offline · updated 2 h ago". Admin editing requires a connection.
- Domain logic never imports Flutter. Keep files under ~400 lines. No leftover TODOs.

## Config and secrets

`env/dev.json` (gitignored) holds `SUPABASE_URL` and `SUPABASE_ANON_KEY`; run with
`--dart-define-from-file=env/dev.json`. `env/dev.example.json` is committed.
**The service-role key and the real admin code never appear in the app or the repo.**
The service-role key is used only inside Edge Functions.

## Database and security

Tables per readme §11. Every device uses Supabase **anonymous sign-in**, invisible to the user.

- `redeem_code(code)` is a security-definer RPC: normalise to A–Z0–9 → match an active
  course join code → else, if ≥12 chars, match the admin hash → else record the failure and
  return **one generic error**.
- Rate limits: 5 failed attempts per device / 15 min; codes ≥12 chars also 10 per IP / hour.
  Do **not** rate-limit course codes hard per IP — a whole campus shares one address.
- Students read only their own course plus announcements for everyone or their course.
  They can never list courses or see join codes.
- Only `is_admin()` writes, and **all timetable writes go through validating RPCs** that save
  a version in the same transaction.
- Admin code ≥12 chars, bcrypt-hashed in `private.admin_secret`. Changing it signs out all
  other admin devices.
- Join codes are generated from `ABCDEFGHJKMNPQRSTUVWXYZ23456789` (no look-alikes).

**Every migration that adds a function to `public` must end with
`select private.lock_public_functions();`** — and grant execute explicitly to
`authenticated` for the ones the app calls. Postgres grants EXECUTE on each new
function to PUBLIC and that grant is built in: `alter default privileges` cannot
remove it. Skipping this once is how an unauthenticated caller got to
`set_admin_code` on the first live deploy. `supabase/tests/security_test.sql`
fails if a function is left reachable.

Tables created by hand in the Supabase dashboard are owned by `supabase_admin`,
whose default privileges still grant everything to `anon` and `authenticated`
and cannot be cleared from a migration. **Add tables in migrations, not the
dashboard.**

## Demo mode

`--dart-define=UNIFY_DEMO=true`. Student code `DEMO26` (has subgroups and odd/even
lessons), admin code `UNIFYADMIN2026`. Long-press the Today title to time-travel.

## Working agreement

Build in readme §13 phase order. After **every** phase: `flutter analyze` clean, tests pass,
the app runs, `START.md` updated, and commit. Keep the app runnable at all times.

When the spec doesn't say, make the choice a top Apple design and engineering team would
make — then write it down here under "Decisions".

## Decisions

Recorded as they are made; see `DECISIONS.md` for the running log.
