# Unify — rules for every session

`unify_readme.md` is the original spec. **Never edit or delete it.** Read it before any
non-trivial change — but read this file first, because the app has moved on from it in
one large way and the readme has not been edited to match:

> **The university portal is now the source of the timetable.** A student signs in with
> their `portal.dii.tj` username and password, and the app pulls their own semester:
> every lesson already on its date, the register, the marks and the exams. There is no
> Supabase, no Firebase, no join codes, no subgroups, no admin panel and no import
> pipeline. Wherever the readme describes those, this file wins. `api.md` documents the
> portal's calls, and `DECISIONS.md` records why.

## Identity

App name **Unify**, tagline *Know what's now. Know what's next.*
Version `1.2.0+5`, application ID `com.application.unify`.
Android first, Flutter, so iOS stays possible. English UI, but **every user-facing string
goes through gen-l10n ARB files** — no hardcoded strings in widgets. The generated
`lib/l10n/app_localizations*.dart` are committed and must stay byte-identical to what
`flutter gen-l10n` writes.

## Non-negotiables

- **Always dark.** There is no light theme. Do not add one, do not add a toggle.
- **24-hour clock.** Local wall-clock time, device time zone. Weeks start Monday.
  Saturday always shown; Sunday only when it has lessons.
- **One student, one timetable.** The portal sends that student's own lessons, each
  already placed on a date. No groups, no subgroups, no week parity to resolve — if you
  find yourself rebuilding a weekly grid, stop.
- **Unify has no account of its own.** The only identity is the portal's, and the only
  things kept are the bearer token, the few facts the portal told us about the student
  and — behind "Stay signed in" — their portal password, all in the Android keystore:
  never in shared preferences, never off the device.
- **No demo mode, no sample data, no bypass.** The portal is the only source the app
  has and a real student's own login is the only way in. The sample semester the tests
  pump screens with lives in `test/support/`, never in `lib/`.
- **Nothing about a student leaves the phone.** The token, the password behind "Stay
  signed in" and the cached semester live in the Android keystore and in Hive, and
  `android:allowBackup="false"` plus `res/xml/data_extraction_rules.xml` keep all of it
  out of Google's backup and out of a phone-to-phone transfer. Never log a token or a
  password. There is no crash reporter and there will not be one.
- **A student types their login once.** The portal expires bearer tokens on its own
  schedule and has no refresh call, so the password is kept beside the token — only
  while "Stay signed in" is on — and `PortalRepository._authorised` replaces a dead
  token by signing in again, once, behind every call that carries one. Being asked to
  sign in again means the *password* was refused, not the token. The sign-in fields are
  also an `AutofillGroup`, so the phone's own password manager offers to save the login
  and fills it in on a fresh install.

## Design system (readme §4 is the authority)

Colour has meaning: **amber `#FFB547` = now**, **blue `#5CB8FF` = next**.
Every primary action is amber. Nothing else is coloured.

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
- Eyebrows (NOW / NEXT / TOMORROW / WHAT CHANGED) are the **only uppercase text in
  the app**:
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
- Haptics: selection tick on day change/segments and on a tab change, light on
  primary buttons, medium on success, heavy on error. `UHaptics` returns void and
  swallows its own failures — awaiting one took a sign-in down on a device with no
  vibrator.
- Icons: **Phosphor only**, Regular (Fill for the selected tab), 22–24dp. No emoji anywhere.
- Copy is short, warm, sentence case. No "Oops!", no exclamation marks, no raw errors.
- Text scaling to 1.3× must never clip or overlap.

### Never (readme §4.7) — this is what makes apps look generated

No purple/indigo/violet. No rainbow or multi-colour gradients, no gradient text.
No glows, neon, drop shadows, glassmorphism everywhere. No emoji icons or clip-art.
No centred paragraphs, no borders around everything, no mixed radii, no tiny faint text.
No meaningless charts or stat tiles. No placeholder content, and no made-up data at
all: an attendance bar is the student's own register, or it is not drawn.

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
lib/domain/    models, resolveDay, scheduleDiff, examPeriods, reminder planner
lib/data/      portal client + parsers, the repository, keystore, caches
lib/features/  auth, today, week, profile, search
lib/services/  notifications, background, widget bridge
```

- **One repository implementation: the portal.** Tests inject a fake
  (`test/support/fake_repository.dart`) over a generated semester; the app has no
  second source to fall back to.
- **The portal's spelling stops at `lib/data/portal/`.** Everything above it reads the
  app's own shapes. Parsing is tolerant: one bad row loses one row, never a semester.
- **Only `scheduleDiff` may say "cancelled".** A portal reply describes how things are
  now, so what changed is found by comparing a sync against the one before it — which
  is also where the change notification comes from. There is no push.
- **One resolver.** `resolveDay(date, data)` is pure and fully tested, and
  is the *only* way a day is computed — screens, widget and reminder planner all use it, so
  they cannot disagree. Week 1 is the Mon–Sun week containing the semester start.
- **Offline-first.** Render from cache immediately, sync behind it. Show a quiet
  "Offline · updated 2 h ago". The cache is keyed by portal username.
- Domain logic never imports Flutter. Keep files under ~400 lines. No leftover TODOs.

## Config and secrets

`env/portal.json` (gitignored) holds `PORTAL_BASE_URL` and `PORTAL_API_KEY`; run with
`--dart-define-from-file=env/portal.json`. `env/portal.example.json` is committed with
placeholders. The base URL has a default, so the app builds without the file — it just
cannot reach the portal.

`api.md` is gitignored: it has held real student credentials. Never commit it, and
never paste a real username, password or token into another file, a test fixture or a
commit message.

A student's own password is written only to the Android keystore, and only when they
asked to stay signed in. "Sign out" deletes the token, the password and the cached
semester.

## Portal API

Documented in `api.md`. Four constants in `lib/data/portal/portal_api.dart` are
everything the app knows about the portal's URLs — if a call moves, that is the only
file to change.

- `POST login/` — `student_id` and `password`; the token is read tolerantly (`token` /
  `access` / `access_token` / …), as is whatever the reply says about the student.
- `GET schedule/` — the whole semester, flat, with `attendance` on every entry and an
  `attendance_summary` per subject. Documented fully in `api.md`.
- `GET photo/` — the student's photo, as JPEG bytes. Cached on disk; a 404 means they
  have none, and the avatar draws their initials.
- **There is no grades call.** Do not invent one.
- Every call carries `X-API-Key`; everything after sign-in also carries the bearer
  token. A 401 on a token is answered by signing in again with the kept password and
  retrying the call once — `PortalRepository._authorised`, which coalesces, so four
  calls with one dead token send one login and not four. Only a 401 on *that* login,
  or no kept password at all, clears the session and sends the student to sign-in.

**The portal's own percentages are not used.** `present_pct` divides by every lesson
of the semester, including the ones that have not happened, so a student who has
attended all seventeen of their marked lessons is shown "18%". Rates are computed over
the lessons someone actually took a decision about — see `CourseAttendance`.

## Screens

**Today · Week · Updates · Profile.** Plus the way in, and nothing between them:
signing in lands on Today, and Android's notification prompt is raised at the end of
signing in (`NotificationService.askToNotify`). There is no onboarding screen and no
explainer — one was removed because it asked the same question twice. Exact alarms are
never prompted for: `USE_EXACT_ALARM` is in the manifest and granted on install.

- **Profile** is read-only, in four cards matching the portal's own web profile:
  identity (photo, name, student code, Active badge, speciality, course), attendance
  (absence hours against the limit when the portal sends them, classes missed against
  classes marked until it does, with a bar and a warning at 75% and 90%), then grades
  and GPA — which have no endpoint and say so. No per-subject lists.
- **Updates** reads `GET updates/`, which **does not exist yet**: a 404 makes it say
  "Not available yet" rather than showing an empty list that reads as silence.
- Three things wait on the portal: announcements, a major and year, and marks. Each
  shows an honest state and **none of them may be invented**. `api.md` has the shapes.

Three design rules are broken on purpose, and only these three: the attendance
warning banner and the absence bar use amber and `danger`; the profile photo has a
hairline ring where a shadow was asked for (§4.4 allows no shadows); the register
marks on a lesson row carry meaning by glyph with colour only on `absent`.
`DECISIONS.md` says why.

**Profile's reference design is the portal's light-theme web page.** Match its
layout, order and content; never its materials — Unify is always dark, has no
shadows, and keeps amber and blue meaning now and next.

## Working agreement

Build in readme §13 phase order. After **every** phase: `flutter analyze` clean, tests pass,
the app runs, `START.md` updated, and commit. Keep the app runnable at all times.

When the spec doesn't say, make the choice a top Apple design and engineering team would
make — then write it down here under "Decisions".

## Decisions

Recorded as they are made; see `DECISIONS.md` for the running log.
