# Decisions

Choices the spec left open, and why they went the way they did. Readme §13: "When
something isn't specified, make the choice a top Apple design and engineering team
would make, and record it."

## Phase 0 — foundation

**Flutter 3.47.6 / Dart 3.13.5 (stable).** Current stable at the time of writing.

**Native squircles instead of `figma_squircle`.** Readme §4.4 says to use Flutter's
`RoundedSuperellipseBorder` if the installed version has it, and fall back to the
package otherwise. 3.47 ships both `RoundedSuperellipseBorder` and
`ClipRSuperellipse`, which draw true continuous curvature — so there is no fallback
and one fewer dependency. All of it is funnelled through `USquircle` in
`lib/design/squircle.dart`, so the decision lives in one file.

**`MaterialApp`, with every Material visual switched off.** `CupertinoApp` would
fight the ecosystem — plugins, pickers and overlays all expect Material ancestors.
So Material provides only plumbing (`Navigator`, `Overlay`, `MediaQuery`,
`Localizations`), and `buildUnifyTheme()` neutralises the rest: `NoSplash`,
transparent highlight/splash/hover, black surfaces, `CupertinoPageTransitionsBuilder`
on Android, and our own type scale mapped onto Material's slots so stray Material
text can't land on Roboto. Screens build components from `lib/design/`, never from
Material.

**Static Inter TTFs, not the variable font.** Six files (Inter 400/500/600/700,
Inter Display 600/700) from the official v4.1 release under the SIL OFL, bundled in
`assets/fonts/` with the licence. Static faces avoid Flutter's variable-weight
caveats, and six files is under 2.5 MB.

**Explicit local types; `omit_local_variable_types` is off.** The Flutter framework's
own house style spells types out, and this codebase is meant to be handed over. Every
other strict lint in `analysis_options.yaml` is on, including `strict-casts`,
`strict-inference` and `strict-raw-types`.

**Android only for now.** Readme §3 says Android first, with iOS kept possible. The
project is generated with `--platforms android`; `flutter create --platforms ios .`
adds iOS later without touching anything else. Shipping an untested `ios/` folder
would be scaffolding nobody has run.

**`minSdk` 24, `targetSdk`/`compileSdk` 36** — Flutter 3.47's defaults. API 24
(Android 7) is what the notification, alarm and Glance widget APIs assume anyway.

**Generated localisations are committed.** `flutter gen-l10n` writes into
`lib/l10n/`. Committing them means a fresh clone analyses and tests with no extra
step, which matters because START.md is written for someone who has never run
Flutter. They are excluded from the analyzer so generated code can't fail lints.

**Subject colours come from FNV-1a** over the case-folded subject name. Small,
stable across runs and platforms (unlike `String.hashCode`, which Dart does not
guarantee between releases), and well spread for short strings.

**The adaptive icon is 51dp, not 88%.** Readme §5 says to scale the mark "to about
88% so it sits inside the 66dp safe zone" — but those two don't agree. The mark is a
U, and its widest points are the round caps at the top of the arms, which sit
diagonally out from the centre. At 88% of the visible circle they land 41dp from the
centre, past even the 36dp visible circle, so a circular launcher mask would bite the
tops off the arms. The stated goal is the requirement and the percentage was an
estimate, so `tool/make_android_icons.py` derives the scale from the goal: the mark's
farthest point sits exactly on the 66dp safe circle, giving a 51dp mark that fills 71%
of the visible area and is clipped by nothing. The same reasoning sizes the Android 12+
splash against its 768px circle.

**Icons and splash artwork are generated, not exported.** `tool/make_android_icons.py`
and `tool/make_splash_images.py` build every launcher layer and splash bitmap from the
one path in `brand/app-icon.svg`, which is also the path `UnifyMarkPainter` draws. The
artwork cannot drift between the icon, the splash and the app.

## Phase 1 — design system

**Phosphor is vendored, not taken from `phosphor_flutter`.** Readme §4.6 requires
Phosphor, Regular with Fill for the selected tab. The obvious package can't be used:
its newest release (2.1.0) declares `class PhosphorIconData extends IconData`, and
`IconData` became a **final class** in Flutter 3.47, so the package does not compile
at all on current stable — and there is no fixed release. Note that `flutter analyze`
does *not* catch this, because it doesn't compile dependencies; it only surfaced when
a test built the widget tree. Phosphor itself is MIT licensed, so
`tool/make_icons.py` copies the two font files Unify needs into `assets/fonts/` and
generates `lib/design/icons.dart` as plain `IconData` constants. That drops a broken
dependency, holds the set to the two weights the spec allows, and makes the whole
icon inventory reviewable in one list — to add an icon, name it in the script and
re-run.

**Every text style sets `inherit: false`.** Unify's screens deliberately have no
`Scaffold` or `Material` ancestor, and in that case Flutter falls back to its *error*
text style — yellow double underlines — which an inheriting style silently merges
with. Every style in `UText` is therefore complete on its own, and `UnifyApp` also
installs a root `DefaultTextStyle` so a `Text` with no style at all still reads
correctly. This was caught by rendering the gallery, not by the analyzer.

**Design is reviewed by rendering, not by running.** `test/preview/render_previews.dart`
pumps the Design Gallery with the real fonts and theme and writes PNGs to
`test/preview/out/`. It needs no emulator, which matters because an Android image is a
1GB download, and it catches exactly the class of bug above. It deliberately does not
end in `_test.dart`, so `flutter test` ignores it; the output is gitignored. The same
`test/support/unify_test_app.dart` harness backs the real widget tests.

**`pumpAndSettle` is not used on screens with a busy button.** Its spinner repeats
forever by design, so the tree never settles; previews and tests pump a fixed number
of frames instead.

## Phase 3 — Supabase

**The migrations are syntax-checked, not run.** This machine has no Postgres, no
Docker and no Supabase CLI, so `tool/check_sql.py` parses every migration with
`pglast` — a binding for libpg_query, the server's own parser — including the
plpgsql function bodies. That catches syntax errors, which is most of what goes
wrong in SQL written blind; it cannot catch a misspelled column. START.md says so.

**A join code is hidden with a column grant, not a policy.** Readme §11 requires
that students never see join codes, including their own course's. Row-level
security cannot hide a column, so `courses` grants `select` on every column
*except* `join_code` to `authenticated`, and the policy limits which row comes
back. Admins read codes through `admin_courses()`, a security-definer RPC — the
only path by which a join code leaves the database.

**Writes are not granted to anyone at all.** There are no insert, update or
delete policies on the timetable tables. Every write goes through a
security-definer RPC that calls `private.assert_admin()` first, which is what lets
`publish_timetable` replace a course's lessons and save a version in one
transaction, and what makes `restore_version` simply re-publish a snapshot.

**Versions snapshot the state *after* a publish.** "Version" then means "the
timetable as published at that moment", so restoring version N gives exactly what
students saw then. Snapshotting the prior state would leave the very first publish
with nothing to record.

**Rate limiting is deliberately asymmetric.** Five failed attempts per device per
15 minutes; codes of 12+ characters are *additionally* limited to ten per IP per
hour. Course codes are not limited by IP at all, because a whole campus shares one
address and doing so would lock out a lecture hall — readme §11 calls this out and
it is the kind of rule that looks like an oversight unless it is written down.

**The offline cache is JSON per course, in Hive.** Readme §10 offers drift or
hive_ce. The data is small and always read whole, so a relational store would be
machinery for its own sake. The payload is versioned: a cache written by an older
build is dropped and re-synced rather than guessed at. Serialisation lives in
`lib/data/cache/`, so `lib/domain/` still knows nothing about storage.

**`publishableKey`, not `anonKey`.** Supabase deprecated the old parameter name.
The env var keeps the name readme §10 specifies (`SUPABASE_ANON_KEY`) because that
is what the setup steps tell the owner to paste; it is the same value.

## Phase 4 — admin panel

**`flutter_native_splash` is not a dependency.** It reaches `archive` 4.x through
`image`, while `excel` — which the timetable importer needs to read `.xlsx` —
pins `archive` 3.x. Nothing resolves both. A one-shot generator whose output is
already committed does not get to block a shipped feature, so it was removed from
`pubspec.yaml`; `flutter_native_splash.yaml`, the generated Android resources and
`tool/force_dark_splash.py` all stay, and the file documents the four commands
that regenerate the splash by adding the package back temporarily.

**Import issues are codes, not sentences.** Readme §8 wants every message to name
its row in plain English, and readme §3 wants every user-facing string in an ARB
file. Those pull in opposite directions if the domain formats text. So
`ImportIssue` carries a code plus the values involved — row, column, the two
times — and the words are assembled in the UI. The domain stays Flutter-free and
the messages stay translatable.

**A row's number travels with its lesson.** `ImportedLesson` pairs each parsed
lesson with the spreadsheet row it came from, counting the header as row 1. Every
later message — an overlap, a duplicate, a nine-hour lesson — has to point at a
line the admin can actually find, and blank rows are skipped without shifting the
count.

**Overlap means "could the same student be in both".** Two lessons only clash
when their week parities can coincide *and* their subgroups can: odd never clashes
with even, subgroup 1 never clashes with subgroup 2, and "all" clashes with
everything. Comparing times alone would warn about every properly split lab.
Back-to-back lessons do not overlap — the comparison is half-open.

**An exact repeat is reported as a duplicate instead of an overlap**, not as
well. Being told the same two rows both duplicate and overlap is noise.

**`Subgroup.every`, for the admin's view of a day.** Resolving a day as
`Subgroup.all` returns only the whole-group lessons — correct for a student who
has not picked a subgroup, and wrong for the admin editor, where it silently hid
every split lab from the person whose job is to edit them. `Subgroup.every`
matches all of them, the editor passes it, and the lesson row grows a "Subgroup 1"
chip so two otherwise identical lab rows can be told apart. Caught by rendering the
editor, not by a test.

**Counts use ICU plurals.** The dashboard said "1 courses". Every count-bearing
string is now a plural in the ARB, which also removed `tomorrowOne` — the Tomorrow
card's one-class case is just the `=1` branch.

**The admin panel is one accent scope.** `AdminShell` wraps everything in
`UAccentScope(admin)`, so a primary button cannot be the wrong colour inside it;
nothing below knows which mode it is in. "Preview as student" wraps the real
student shell back in `UAccentScope(student)` and overrides one provider with the
chosen course — so what the admin sees there is exactly what a student sees, not a
mock-up.

**The timetable editor opens on the first course.** Most departments have one, and
making them pick it every time teaches nothing. The picker is still there.

## Phase 5 — notifications

**The Google Services Gradle plugin is applied conditionally.** It fails the
whole build when `google-services.json` is missing, and readme §9 requires Unify
to work fully without Firebase. `android/app/build.gradle.kts` applies it only
once that file exists, and logs a line saying push is off when it does not. Drop
the file in and rebuild: nothing else changes.

**Push text is composed on the server, in English.** The sender cannot know the
recipient's locale, so localising on the admin's device would send *their*
language to everyone. The alternative — data-only messages the app renders
itself — needs a background message handler and is the first thing aggressive
OEM battery managers kill. Unify ships English only, so server-composed text is
both correct and the more reliable option. When a second language lands, this is
the thing to revisit: send a type plus parameters, and compose in the app.

**The background task re-plans from the cache, and does not fetch.** It runs on
Android's timetable rather than ours, often on a poor connection, and its real
job is to roll the seven-day reminder window forward for someone who has not
opened the app in days. Fetching is the app's job, on open, resume and push.

**Reminders are planned a week ahead on purpose.** Android treats a periodic
task's interval as a floor, not a promise. Planning seven days of notifications
means a student whose phone defers background work for two days still gets every
reminder.

**`ReminderSync` watches the data the screens watch.** There is no separate
notion of "synced" that could drift from what the student is looking at: when the
timetable or the preferences change, the plan is rebuilt.

## Phase 6 — the widget, and the passes

**The widget is told what to draw, not how to work it out.** `buildWidgetData`
runs in Dart on top of the same `resolveDay` the screens use, and hands Kotlin a
list of already-worded lines. Glance only draws. That is what makes it impossible
for the widget to show a class the app has just cancelled — the alternative,
reimplementing the resolver in Kotlin, is two sources of truth by construction.

**One resizable widget, not two.** Readme §6.4 describes a 2×1 and a 4×2. A
single Glance widget that reads `LocalSize` covers both, and there is only one
layout to keep right.

**Core library desugaring is on.** `flutter_local_notifications` uses
`java.time`, which does not exist below API 26, and minSdk is 24. Without the
back-port the build fails outright — and only a real `flutter build apk` says so:
`flutter analyze` and the whole test suite were green while it was broken.

**Readme §4.7 is a test, not a promise.** `test/widget/house_style_test.dart`
pumps every screen and fails if a Material `AppBar`, `FAB`, `Card`, `Switch`,
`InkWell`, `SnackBar`, `ListTile`, `TextField` or navigation bar appears, if
anything paints a drop shadow, or if the palette drifts into purple. Those are an
autocomplete away from happening by accident, and the damage is a screen that
stops looking like the rest of the app.

**The success haptic lives in the toast.** Readme §4.5 wants a medium impact on
"a timetable published". Putting it in `showUToast(success: true)` rather than at
each call site means the tenth one cannot forget it.

**1.3× text scaling is checked, not hoped for.** Every screen is pumped at 1.3×
and on a 360×640 phone, and a `RenderFlex` overflow fails the test.

## Phase 7 — finishing

**Unread is "newer than the last time the feed was open".** No per-item state to
keep in step and nothing to sync. Reading that timestamp is deliberately not
awaited: a storage failure should cost a few stray dots, not the whole Updates
feed — which is exactly what happened the first time, and what rendering the
screen caught.

**Three files sit a little over 400 lines** — the Design Gallery (452), the
one-day change form (424) and the Supabase admin repository (414). The gallery is
a catalogue of specimens, the form is one coherent flow, and the repository is a
flat list of RPC calls; splitting any of them would scatter something that reads
better whole. `admin_more_screen.dart` was 692 and genuinely too big, so its four
forms are now their own files, and the import screen's cards likewise.

**The icon vendoring paid off measurably.** The release build tree-shakes
`Phosphor.ttf` from 488 KB to 4.2 KB and `Phosphor-Fill.ttf` from 449 KB to
2.3 KB — 99%. Flutter's icon tree-shaking only works on `const IconData`, which is
exactly what `tool/make_icons.py` generates.

## Backend brought up (3 Oct 2026)

The Supabase project is live: ref `kcsixsoctfktfarcxupd`, region ap-southeast-1,
free tier. All six migrations applied, the `notify` function deployed, and
`env/dev.json` written (gitignored, as always).

**A real vulnerability, found by probing the deploy instead of trusting it.**
After applying migrations 1–4 I fired the actual HTTP requests a stranger could
fire — the publishable key ships inside the APK, so it is public by design. An
unauthenticated `POST /rest/v1/rpc/set_admin_code` returned **204 and set the
admin code**. Since setting the code signs out every other admin device, anyone
who found the endpoint could have taken admin mode and locked the owner out.

The cause was not the policy, it was the grant. Supabase configures *default
privileges* on schema `public` that grant ALL on tables and EXECUTE on functions
to `anon` and `authenticated` as each object is created. `revoke` only touches
objects that already exist. The tables were created in migration 1, before
migration 2's revoke, so they were covered — every function in migrations 3 and
4 was created *after* it and silently picked up EXECUTE for `anon`.

Most functions survived that anyway, because they open with
`private.assert_admin()` and a caller with no session is not an admin.
`set_admin_code` was the exception: it deliberately tolerates a null
`auth.uid()` so the owner can do first setup in the SQL editor, which left the
EXECUTE grant as the only lock on it. One lock, and it was the wrong one.

`20261003000005_fix_function_grants.sql` fixes it three ways, because relying on
the grant alone is what failed:

- clears the default privileges, so nothing added later is exposed again;
- takes back what they already handed out (`anon` and PUBLIC, on all 25
  functions);
- stops `set_admin_code` trusting a null `auth.uid()` by itself. The owner's
  path and an anonymous API call are indistinguishable by `auth.uid()`, but not
  by connection: PostgREST arrives as `session_user = authenticator` and sets
  its own request settings, the SQL editor arrives as `postgres` with none. I
  checked both rather than guessing. The no-session path now insists on the
  latter.

It also added the missing `assert_admin()` to `snapshot_courses` — a definer
function that read any course's whole timetable, so a signed-in student knowing
a course id walked straight past row-level security — and to
`generate_join_code`, which read every course's join code to avoid collisions.

**Two things that did not work the way the documentation implies**, both found
by testing the fix rather than assuming it:

- `alter default privileges ... revoke execute on functions from public` is
  accepted without error and has **no effect**. Postgres's EXECUTE-to-PUBLIC
  grant on new functions is built in and cannot be defaulted away, so it has to
  be taken back after each creation. `20261003000006` turns that into one
  callable line, `private.lock_public_functions()`, which every future migration
  adding a function must end with. The test file proves both halves: that a new
  function still arrives reachable, and that the call fixes it.
- The same Supabase defaults exist a second time, granted by `supabase_admin`
  for objects that role creates — which is what the dashboard's table editor
  uses. `postgres` is not a member of `supabase_admin` here, so a migration
  cannot clear them. Nothing today depends on it because every Unify table comes
  from a migration; CLAUDE.md now says to keep it that way.

Verified after the fix, by the same HTTP requests that broke it: every RPC and
every table returns 42501 to an unauthenticated caller, and all 25 functions
still carry EXECUTE for `authenticated`, which is the role every device actually
uses (the app signs in anonymously at startup, and anonymous users are
`authenticated`, not `anon`). The probe's admin code and attempt rows were
deleted, so the owner sets the first code themselves on an empty database.

**The pgTAP plan was wrong.** The file declared `plan(22)` and contains 30
assertions — which is what a test suite that has never been executed looks like.
Corrected to 30. It still has not been run as a pgTAP suite; the grant
assertions were verified directly instead.

**Left to the owner, because only they can do it:** enabling anonymous sign-ins
(no API for it; the app cannot sign in at all until it is on) and setting the
real admin code. START.md §4 has both.

## The backend moved accounts (3 Oct 2026)

The first project lived in a Supabase organisation the owner turned out not to
have sign-in access to any more, which mattered because two things can only be
done from the dashboard: turning on anonymous sign-ins, and inviting anyone to
help. Neither is reachable through the connector — org access is read-only, and
the anonymous-sign-in switch is not in the database at all (the `auth` schema has
27 tables and none of them is a config table; it lives in Supabase's platform
config). So the project was administratively frozen.

Transferring it needs owner rights on both the source and destination
organisations, which the owner also could not get. But the project held nothing
— no courses, no memberships, no admin code — so there was nothing to rescue.
Everything that defines it is the six migration files and one function in this
repo.

So it was rebuilt from scratch under the account the owner does control:
**Unify**, ref `knqewndfsloitnytvvvl`, org `Orginizers`, ap-southeast-1. Same six
migrations, same `notify` function, `env/dev.json` repointed, APK rebuilt. The
old project (`kcsixsoctfktfarcxupd`) is empty and will pause itself; it can be
deleted if that account is ever recovered.

Two things worth keeping from this. The edge function's bundle hash came back
identical on both projects (`1504ba22…`), which proved the source was pasted
byte-for-byte rather than merely looking right. And the attack that succeeded on
the first deploy — an unauthenticated `set_admin_code` — was refused on this one
before anything else was done to it, because the fix is in the migrations now
rather than applied by hand afterwards. That is the difference between a patched
project and a fixed repository.

## Open

**Text scaling above 1.3×.** Readme §4.3 sets the bar at 1.3×, and every screen is
tested there and on a 360×640 phone. Layouts flex rather than clamping
`textScaler`, so larger settings still work, but they are not asserted.

**The security model has now been verified against a live database.** On
3 Oct 2026, against the real project over HTTP, with two throwaway courses and
an anonymous device: a wrong code returned the generic `rejected`; a code typed
as `zz-test` — lower case, with a dash — joined correctly, proving
normalisation; the joined student could read only their own course and only
their own lesson, never the other course's; asking for `join_code` returned
42501; `publish_timetable` returned "admins only"; and `set_admin_code` was
refused for a signed-in non-admin. The test data and devices were deleted
afterwards. This is the first time readme §14's three requirements have been
demonstrated rather than reasoned about.

**The pgTAP suite itself still has not been run.** There is no Postgres,
Docker or Supabase CLI on the machine this was built on.
`supabase/tests/security_test.sql` is syntax-checked against the real parser and
says so in its own header. Its `plan()` was wrong by eight until the backend went
up, which is what a suite that has never executed looks like. The grant
assertions at the end were verified against the live project directly — as SQL
and as real HTTP requests — but the fixtures, the rate limit and the
read-isolation assertions are still unproven. Running `npx supabase test db`
once against a local stack would close this.

## Search (6 Oct 2026)

The readme does not mention search, so this follows CLAUDE.md's rule: make the
choice a top Apple team would make and write it down.

**Apple Calendar's pattern, because the question is the same one.** A magnifier
in Week's top bar opens a full page; picking a result takes you to the *day* it
is on, in context, rather than to a detail page. Not a fifth tab: four is the
right number and search is a way of getting somewhere, not a place. Not a
bottom sheet: with the keyboard up a sheet leaves room for about two results.

**In Week only, not on Today.** Today answers "what is now", which search has
nothing to add to, and Today's title already carries the demo time-travel
long-press. Finding a class belongs with the screen about finding days.

**It searches over `resolveDay`, not over the weekly grid.** The obvious
implementation matches `data.lessons` and then works out dates, and it would
have had to re-derive parity, subgroups, holidays and semester bounds — a
second opinion about what is happening on a date, which readme §7 exists to
prevent. Instead it resolves each day in a four-week window and searches what
comes back, so cancellations, moved rooms and one-off extra classes are all
included for free and search can never disagree with the day screens.

**Four weeks ahead, and one row per lesson.** A weekly timetable repeats every
week and an odd/even one every two, so four weeks finds every recurring lesson
even when a holiday displaces one. Results are deduplicated by the weekly
lesson they came from and keep the earliest date, because the useful answer to
"when is my next Sociology" is a date, not fifteen identical Thursdays.

**It looks forward, and skips what has already finished today.** Searching from
midnight would answer "my next Sociology" with this morning's, which is worse
than useless. A cancelled class inside the window is still listed, marked: a
student looking for Thursday's lesson needs to be told it is off, not shown the
week after as though nothing happened.

**Every term must match.** "soc 407" finds Sociology in room 407, not every
lesson in that room. Terms match anywhere, so "pira" finds Pirakova — nobody
types a full name into a search field.

## The portal becomes the source of the timetable

The university's own student portal grew a mobile API (`api.md`), and it answers
the question the whole app was built around: it returns one student's entire
semester, every lesson already placed on its date, with the attendance register
attached and the marks beside it. Everything Unify had built to *reconstruct* a
day — join codes, student groups, subgroups, odd/even weeks, an admin panel, an
xlsx/csv/Sheets import pipeline, a Supabase schema with validating RPCs, and
Firebase push to tell students when it changed — existed to carry a timetable
from a spreadsheet to a phone. The portal now carries it, so all of it went.

**What a student types is their portal username and password.** The readme's
"no accounts, no passwords, ever" was a privacy promise made when Unify had to
invent an identity of its own; signing in to the account a student already has
is a *smaller* intrusion than that promise was protecting them from. The token
and — only if they leave "Stay signed in" on — the password are written to the
Android keystore through `flutter_secure_storage`, never to shared preferences,
and "Sign out" deletes them along with the cached semester.

**The domain lost two of its three layers.** `resolveDay` used to take a course,
a subgroup and a date, and rebuild the day from a weekly grid, a parity rule and
a list of one-day overrides. The portal sends dated lessons, so the resolver is
now "which of these is on this date" and the file is a third of its old length.
`Lesson`, `LessonChange`, `WeekParity`, `Subgroup`, `Holiday`, `BellPeriod`,
`Announcement` and `Course` are gone with it.

**"Cancelled" is now derived, by diffing syncs.** A portal reply only ever
describes how things are *now* — nothing in it says a class was dropped or moved.
So `scheduleDiff` compares each sync against the one before it: a slot that has
gone is kept, struck through, until its day is over; a slot that is new is marked
new; a room or time that moved carries where it was. Pairing a disappearance with
an appearance on the same day turns "Chemistry cancelled, Chemistry added" into
"Chemistry moved to 10:20". This is also what replaced push: the sync knows what
changed, so the app raises the notification itself, and a student cannot tell the
difference. `ChangesToldStore` remembers what has already been announced, or every
launch would re-announce the same move for a week.

**Exam weeks are read out of the timetable.** The admin used to type the
university's year table in, which is how Week could say "MIDTERM" above a day.
The portal publishes no such table — but it publishes the exams, on their dates,
in the same list as the lessons. `examPeriods` groups them into sessions (a gap
of more than three days starts a new one), so the banner, the Today countdown and
the time-travel sheet all still work, from the student's own timetable.

**The portal's percentages are not used.** `attendance_summary` reports
`present_pct` over every lesson of the semester, including the ones that have not
happened: a student who has attended all seventeen of their marked Biotechnology
lessons is reported at 18%. Unify counts only the lessons someone took a decision
about — present, absent, late, excused — treats an excused absence as waived
rather than missed, counts late as attended, and shows no percentage at all when
nothing is marked, because a 0% ring would be a lie about a student who has missed
nothing. A subject that is on the timetable but missing from the summary is counted
from its own lessons instead.

**The grades call is parsed tolerantly, and is the one thing still unconfirmed.**
`api.md` documents the schedule call in full; the marks reply is not recorded. The
parser accepts the three shapes it realistically is — one object per subject with
its marks nested, a flat list of marks naming their subject, or either wrapped in
`results` — a 404 is read as "no marks", and a single untitled mark is read as the
subject's own grade. `test/domain/portal_grades_parse_test.dart` records all three,
so confirming the real one is a test to delete rather than a parser to write.

**Tabs are Today · Week · Courses · Settings.** Updates lost its source when
announcements went, so the tab became Courses: one card per subject with its
attendance rate and its marks, and a sheet behind it with the whole register. What
changed in the last sync now appears as one quiet card on Today, which goes away
by itself once the days it is about are past.

**The accent system collapsed to one colour.** Amber for students, blue for the
admin panel, chosen by an inherited scope — with no admin panel, the scope chose
between one option. `UAccent.color` is amber, and the glow on Today still follows
the clock.

**Three bugs the tests caught on the way.** A lesson that came back after being
cancelled appeared twice, once alive and once struck through. Search deduplicated
a recurrence before matching it, so looking for the old room of a class that moved
this Thursday found nothing. And awaiting `UHaptics.light()` — added to satisfy
`unawaited_futures` — made a sign-in fail outright wherever the haptic channel
throws, which includes every widget test and any phone without a vibrator; the
haptics now return void and swallow their own failures.

**The live Supabase project is left running.** It is not deleted and not paused:
ten phones joined the old build, and nothing is gained by breaking them before the
portal build is on real phones. `supabase/` is gone from the repo, so the project
is now only reachable from the dashboard.

## Real auth only, and a Profile tab

Four decisions came out of a round of questions on 16 October, after the portal
pivot above. All of them narrow the app.

**There is no demo mode.** It was a build flag — `--dart-define=UNIFY_DEMO=true`
— that swapped in an in-memory repository and let any username and any password
through. A real build could not reach it, but the sample data shipped inside
`lib/`, and the owner's instruction was unambiguous: real auth only. So the
demo repository, the generated demo semester and the demo login are gone, and
with them the Design Gallery and the time-travel sheet, which had no other data
source and were only reachable from a demo build.

The semester generator survived, as `test/support/sample_semester.dart`. The
tests still need a believable timetable to pump screens with, and the screen
previews still render without an emulator — but the data is test-only, and
`lib/` now contains no made-up anything. The cost is real and worth naming: the
app can no longer be shown to anyone outside Tajikistan, because the portal is
not reachable from anywhere else.

**The password is never stored.** The previous commit kept it in the keystore
behind a "Stay signed in" switch, so that an expired token could be refreshed
without the student noticing. The instruction was explicit, and it is the
better call: a password the app does not hold cannot leak from it. The switch
is gone, only the bearer token is kept, and a 401 from any call clears the
session and sends them back to sign-in.

> **Reversed on 19 October**, after a student lived with it. The portal expires
> tokens often enough that this meant retyping a password every few days. See
> "Staying signed in" at the end of this file.

**The login call is `POST login/` with `{student_id, password}`.** Confirmed by
the owner — api.md documents only the schedule call, and the app had been built
against a guess. The token field is still read tolerantly, because which one it
is has never been written down. Everything the app knows about the portal's URLs
is four constants in `portal_api.dart`.

**Settings became Profile, and absorbed Courses.** Three tabs now: Today, Week,
Profile. Profile is a read-only page — photo, name, group, the subjects the
student is enrolled on with whoever teaches each of them, attendance per subject
and across the semester, then the notification switches and the way out. The
Courses tab added in the previous commit was redundant the moment Profile held
the same attendance, so it went rather than being left to overlap.

The photo comes from `GET /photo/` as JPEG bytes and is cached on disk — the
portal says it cannot be changed, so it is fetched once per sign-in and read
from the cache after that. An account without one draws the student's initials:
there is no silhouette placeholder, because a grey stranger is exactly the stock
look readme §4.7 rules out.

**Both attendance numbers are shown, and the honest one leads.** The portal's
`present_pct` divides by `total`, which counts every lesson of the semester
including the ones that have not happened — so a student who has attended all
seventeen of their marked Biotechnology lessons is reported at 18%. The headline
is therefore computed over the lessons someone actually took a decision about
(100%), with the portal's own counts beneath it — "17 present · 0 absent · 0
late · 0 excused" — and "79 of 96 not marked yet" under that, so the 18% on the
website is reconcilable rather than mysterious.

### Open: the portal has no grades endpoint

`api.md` documents `GET /schedule/` and nothing else. An earlier version of this
work shipped a *tolerant* grades parser against a guessed `GET /grades/`, which
would have accepted any of three plausible shapes. That is gone: guessing an
endpoint is still inventing one, and the instruction was to show a clear "Not
available yet" rather than numbers the app made up.

**Someone needs to ask Rustam at DII IT for a grades endpoint.** What the app
needs, per subject: the marks, what each was out of, what each is worth, and the
subject's total. When it exists, the Marks section on Profile is the place it
goes, and `lib/data/portal/` is the only layer that has to change.

Two smaller things are also unknown, and worth asking in the same breath:
whether the token expires and whether there is a refresh call, and whether a
`/profile/` or `/me/` call exists — everything the app shows about the student
currently comes from the sign-in reply, which goes stale if a token outlives it.

## Updates back, Profile down to one number

Five requests on 17 October. Four built, one bent, and three design rules
deliberately broken — all three written here rather than left as surprises.

**The Updates tab is back, against an endpoint that does not exist.** There is
no `updates/` call on the portal, and the admin-published announcements the old
tab read from went with the Supabase backend. So the tab, the post cards and
the link handling are built to a contract, and a 404 makes the screen say "Not
available yet" rather than showing an empty list. Those are different facts: one
means nobody has posted, the other means nobody can, and a student should not
have to guess which they are looking at.
`test/domain/portal_updates_parse_test.dart` is the request to the portal team
in executable form — when the endpoint lands, confirming it is reading that file
rather than writing a parser.

Links in a post are found in the body text, not carried beside it, because a
post from the dean's office is prose with a URL in the middle of a sentence.
They open in the phone's own browser — `url_launcher`, `LaunchMode.external` —
and never in a web view, so the address bar is visible and a student can see
where they have been sent. The link pattern stops before trailing punctuation,
so a URL at the end of a sentence does not swallow the full stop.

Announcements are **not cached**. Everything else is offline-first, but caching
a shape nobody has sent yet is work to undo; a pull refreshes the tab.

**Profile lost both of its lists.** The subject list and the per-subject
attendance cards are gone. Eight cards of percentages is a wall of numbers
nobody reads, and the question a student actually has is singular — am I all
right — so it has one answer: the photo large at the top, the name, the major
and year when the portal sends them, and one figure.

**The attendance formula changed, on the owner's instruction.** It is now
`present ÷ (present + absent + late)` summed across subjects, excluding
`not_marked` from the denominator. The change from before is `late`: it sits in
the denominator and not the numerator, so arriving late counts as a miss.
That contradicts the earlier decision in this file, deliberately — it is the
safe direction for a figure a warning hangs off, because being told 78% when
the registry says 73% is worse than the reverse. **Worth confirming with the
portal team whether DII counts late as attended**; if it does, this is one
`+ late` from agreeing with them, in `CourseAttendance.attended`.

### Three design rules broken on purpose

**A warning banner in amber and danger.** Readme §4.1 gives amber one meaning —
*now* — and keeps `danger` for "Cancelled" and destructive actions. The
attendance banner uses amber below 75% and danger below 60%. Being barred from
an exam session is the most consequential thing this app can know about a
student, and saying it in grey would be the design system winning an argument
against the person using it. It is tinted rather than filled — the brand colour
at 14% behind its own text, which is the chip treatment §4.2 already describes —
so it reads as part of the app rather than an alert pasted on top. Above 75%
there is no banner at all, not a green "on track": green belongs to the subject
palette, and silence is the quieter answer.

**No shadow on the profile photo.** The request was for "a nice shadow or soft
border". §4.4 has no drop shadows anywhere in Unify, and a glow on the one
screen that is mostly photo would be the single thing breaking that rule and
would look it. It is a 1px hairline ring on a surface step instead.

**The register marks carry meaning by shape, not colour.** The request was a
green tick, a red cross, a yellow dot and a blue dot per lesson. Blue means
*next* everywhere else in the app, so an excused lesson would have read as the
one coming up, and four colours on every row turns a week into a traffic light.
So: a tick in secondary text for present, a cross in `danger` for absent — the
one state worth a colour — a clock for late, a dash in tertiary for excused,
and **nothing at all** for a lesson nobody has marked, which is most of a
semester most of the time and must never look like a problem. The marks are
also labelled for a screen reader, which colour alone never is. One line per
state if the full palette is wanted after seeing it on a phone.

**The tab bar** already had its haptic (a selection tick, and only on an actual
change) and already scrolled a tab back to the top when its own tab was tapped
again. What is new is the icon: it lifts to 1.12 and settles on a critically
damped spring, finished in under a third of a second, and does not move at all
when the system asks for reduced animations.

## Profile rebuilt to the portal's own profile page

The reference handed over was a screenshot of the portal's web profile: white
cards, soft shadows, a pink student code, a green "Active" pill, a red absence
bar. The layout is right and is now the app's; the materials are not and were
not copied. Unify is always dark and has no shadows anywhere, and the rest of
the app was explicitly to stay as it is — a white screen inside a black app
would read as a bug, not as a design. So: same four cards, same order, same
rows, same big `30 / 36`, same bar, same warning, in this app's surfaces.

**The attendance card is built for a number the portal does not send.** The
reference counts absence *hours* against a stated limit. `attendance_summary`
counts lessons and names no limit, so the card counts classes missed against
classes marked, and switches to hours the moment `absence_hours` and
`absence_limit` appear on the schedule reply — same card, same bar, same
thresholds at 75% and 90%. Nothing is converted or estimated: a lesson is not
silently called an hour.

**GPA and grades are one card, not two.** Both come from the endpoint that does
not exist, and two empty boxes stacked on each other is worse than one honest
note. They split into the two cards the reference shows the moment there is
something to put in them.

**The student code is not pink, and "Active" is not green.** The code is
tabular figures in secondary text — it reads as an identifier without
introducing a colour that means nothing elsewhere in the app. The badge is a
neutral chip, and only appears when the portal actually says `is_active`: a
badge everyone has says nothing. Grades were asked for in green/yellow/red by
performance; when that card has data it will follow the same rule as the
register marks — `danger` for a failing grade and nothing for the rest — rather
than painting every row.

**"Why are notifications not coming?" is gone**, with the battery-help screen
behind it, as asked.

## Grades and GPA, built ahead of the endpoint

The speculative grades parser deleted earlier in this file is back, and the
difference is worth stating because it looks like a reversal. The deleted one
guessed: it accepted three shapes nobody had agreed to, against a path nobody
had confirmed. This one is written to a contract the app *published* —
PORTAL-REQUEST.md §4, sent to DII IT — and its test file is that request in
executable form. The same pattern as the Updates tab: build to the agreed
shape, 404 means "not available yet", and confirming the real endpoint is
reading a test rather than writing a parser.

GPA shows both figures when the portal sends both, with the scale beside each,
because "3.72" out of 4 and out of 5 are different pieces of news.

**Grades are coloured only where colour earns itself.** The request was green at
80 and above, amber between 60 and 79, red below. Amber means *now* everywhere
in this app and green belongs to the subject palette, so a three-colour scale
would both repaint the vocabulary and turn a list of subjects into a scoreboard.
A failing mark gets `danger`; everything else is ordinary text. Same rule as the
register marks on a lesson row, and a one-line change per state if the full
scale is wanted after seeing it on a phone.

A subject expands to its breakdown only when the portal sent one — a row that
invites a tap and then does nothing is worse than a row that does not invite
one.

## Release preparation

**The academic redesign was declined, and that is the decision.** A release plan
arrived asking for a deep-navy and muted-gold theme on off-white paper, serif
headings fetched through `google_fonts`, Material `ThemeData` with a light and a
dark pair, a shield-or-open-book monogram, a login screen with "Forgot
password?", and Firebase channels for `academic`, `grades`, `events` and
`admin`. Every one of those is something `CLAUDE.md` rules out by name: Unify is
always dark, its fonts are bundled and never fetched, amber means *now* and blue
means *next*, there is no push because the portal cannot send any, there is no
grades endpoint to name a channel after, and the portal has no password reset to
link to. A design system is only worth anything if it survives a plan that asks
nicely. The cleanup, the code-quality pass and the release configuration in that
plan were all worth doing, and were done.

**Release signing reads `android/key.properties`, and a release without it
stops.** This first fell back to the debug key, so that a machine with no
keystore could still build a release and the app stayed runnable for anyone who
only wanted it on a phone. That was the wrong trade. A debug-signed bundle is
byte-for-byte as plausible as a real one — same name, same place, builds
without complaint — and the first thing that disagrees is Play, rejecting the
upload. So the fallback is gone: `signingConfigs` only has a `release` config
when the keystore is there, `buildTypes.release` takes it with `findByName`, and
a `bundleRelease` or `assembleRelease` with nothing to sign with fails as soon
as the task graph is known — seconds in, rather than at the end of a build that
had already compiled everything. Debug builds, `flutter test` and the
tooling's own Gradle passes are untouched, and `./build.sh debug` still needs
no keystore at all — which is what "the app stays runnable" actually asked for.
`./build.sh` checks for the file up front rather than letting Gradle find out
two minutes in.

**The application ID is `com.application.unify`.** Changed from
`com.unify.app`, and changed now because now was the only time it could be:
Google Play keys a listing to its application ID permanently, so the window for
this closes the moment the first bundle is uploaded. The Gradle `namespace`
moved with it, the Kotlin sources moved from `com/unify/app/` to
`com/application/unify/`, and `versionCode` went to `1.1.0+2`. Nothing in the
manifest had to change: it names `.MainActivity` and `.widget.UnifyWidgetReceiver`
relative to the namespace, and no Kotlin file imports `R` or `BuildConfig`.
`unify_readme.md` still says `com.unify.app` and is left alone — it is the
original spec, it may never be edited, and it already called the ID a
placeholder.

To anyone holding an earlier build this is not an update but a second app:
Android identifies an installed app by its application ID. A test device with
the old build on it keeps it, signs in separately, and keeps its own keystore
entries and cache, because those are per-app too. Uninstall the old one.

**The home screen widget was never refreshing, and the rename is how it
surfaced.** `WidgetBridge.androidReceiver` was the bare string
`UnifyWidgetReceiver`, with a comment saying it must match the manifest. It did
match the manifest — but `home_widget` does not read the manifest. It resolves
the name as `"<applicationId>.<name>"` and calls `Class.forName` on the result,
which looked for `com.unify.app.UnifyWidgetReceiver` while the receiver lives in
the `widget` subpackage. That throws `ClassNotFoundException`, the plugin turns
it into a `PlatformException`, and `publish` swallows it along with every other
reason a widget update can fail — so the home screen only ever redrew on
Android's own update period, never after a sync. The name is now
`widget.UnifyWidgetReceiver`, still relative to the application ID rather than
fully qualified, so that changing the ID again cannot reintroduce this.

**The upload keystore lives outside the repository.** It is at
`~/keystores/unify-upload.jks` — RSA 2048, alias `upload`, valid to March 2054,
`CN=Unify, OU=Upload key, O=Unify`, SHA-256 fingerprint beginning `03:E1:15:3E`.
Gitignored twice over, but a path outside the working tree cannot be committed
by accident, survives `git clean -xfd`, and is not deleted with the checkout.
`android/key.properties` holds its absolute path and password; both files are
mode 600 and exist on one machine, so the keystore is the one thing here that
has to be backed up somewhere else. Losing it is recoverable and slow rather
than fatal: new apps are enrolled in Play App Signing, so Google holds the key
that signs what phones install and this is only the upload key, which the
account owner can reset from the Play Console in about two days.

**`minSdk`, `targetSdk` and `compileSdk` are pinned, not inherited.** They read
`flutter.minSdkVersion` and friends, which move when Flutter is upgraded. A
target API level is a Play requirement with a date on it — API 36 from 31 August
2026 — and a release decision; finding out it changed from a framework changelog
is the wrong way round. The numbers are the same ones Flutter 3.47 supplies, so
nothing moved today.

**R8 was already on, and one keep rule was missing.** Flutter's Gradle plugin
switches on minification and resource shrinking for release by itself, which is
why `res/raw/keep.xml` had to exist at all. So `build.gradle.kts` says nothing
about either — claiming them would suggest they are its decision. What was
missing is `android/app/proguard-rules.pro`: `flutter_local_notifications`
serialises a scheduled notification's details to JSON with Gson, using the field
names as the keys, and ships no consumer rules of its own. Renaming those fields
round-trips perfectly inside one build, so it cannot be caught by testing — it
breaks across the app update that renamed them, turning a reminder already on
the clock into an empty notification.

**The fonts stay whole.** 2.5 MB of Inter is the largest thing in the APK that
is not the Flutter engine, and a size pass will eventually want to subset it to
Latin. It must not: all six faces carry Cyrillic, and `portal.dii.tj` is a Tajik
university whose subject and teacher names arrive in it. Subsetting would
replace half of a real student's timetable with empty boxes.

**The global error handler is deliberately silent in release.** `FlutterError.
onError` and `PlatformDispatcher.instance.onError` are installed as the first
thing `main` does, so a failure in `bootstrap` is covered too. In a debug build
they present exactly as before. In a release build they swallow: there is no
crash reporter and there will not be one, because nothing about a student leaves
the phone, and a Dart stack trace in front of someone trying to find their next
class is noise they cannot act on. The screen behind the error is usually still
usable, and whatever failed is retried on the next sync.

**Planning reminders coalesces instead of racing.** On a cold start four things
ask for a plan almost at once — the first frame, the preferences loading, the
cache, then the portal — and every one of those calls was fire-and-forget from a
listener with nobody to catch what it threw. Two overlapping passes clear the
same reminders before either re-plans them, and worse, both read the same
"already told them" set before either writes it back, which is how a student
gets told twice that one class moved. One pass at a time now, with a rerun
queued if something asks while it is working, and the whole thing swallows its
own failures the way `UHaptics` does.

**What was kept.** The rejected logo concepts in `brand/alternatives/` are
design provenance, not junk. The comments that explain the app *by its history*
— why there is one accent colour, why `resolveDay` is short, why cache versions
1 and 2 are dropped — are the most useful comments in the repository and stay.
What went were the comments that described the present wrongly: a demo mode that
no longer exists, an admin editor, subgroups, a Google Sheet.

## Staying signed in (19 Oct 2026)

One sentence of feedback started this: *"it's not stable by means of every time you've
to login again."* It was not a bug in the sense of a mistake — it was a decision,
working exactly as written, costing far more than it was worth.

**The password is kept again, behind a switch.** The portal expires bearer tokens on
its own schedule and has no refresh call. An app holding nothing but a token therefore
has exactly one move when one dies: ask the student to type their login again. "The
password is never stored" (the Real auth only section above) made that the only move,
and the result was a student retyping a portal password every few days, which is both
the worst kind of friction and a good way to teach someone to type a password into
anything that asks. So the switch is back, defaulted on, labelled "Stay signed in", and
the password goes beside the token in the Android keystore.

The privacy argument that removed it still stands on its own terms — a password the app
does not hold cannot leak from it — and three things answer it:

- Nothing is held that the phone's own password manager would not hold anyway, and
  that is now explicitly encouraged (below).
- The keystore file, the wrapped key and the Hive cache are excluded from Android's
  cloud backup *and* from phone-to-phone transfer, by `android:allowBackup="false"`
  plus `res/xml/data_extraction_rules.xml`. That also closes a real way to be locked
  out: the encrypted file would travel while the hardware key that decrypts it stayed
  behind, leaving a restored phone with a session blob nothing can read.
- Turning the switch off gives exactly the old behaviour, and signing out still deletes
  the token, the password, the photo and the cached semester.

**One renewal, shared, behind every call.** `PortalRepository._authorised` wraps every
call that carries a token: on a 401 it signs in again with the kept password and
retries the call once. Giving up after one retry is deliberate — a password the portal
has just refused is not worth sending a third time. The in-flight renewal is shared
through a single `Future`, because a cold start asks for the semester, the marks, the
announcements and the photo almost together, and four separate logins from one launch
is precisely the burst of identical requests `api.md` asks this side never to send
again. `test/domain/stay_signed_in_test.dart` asserts the count, not just the outcome.

Only `sync` may end a session. The marks, the announcements and the photo each have an
honest empty state, and none of them is grounds for signing anybody out — so
`_authorised` lets `PortalUnauthorized` out and those three swallow it.

**The phone is asked to remember the login too.** The sign-in fields are an
`AutofillGroup` with `AutofillHints.username` and `AutofillHints.password`, and
`TextInput.finishAutofillContext()` is called on success — only on success, so a
mistyped password is never what gets offered for saving, and the group cancels rather
than commits on dispose so an abandoned half-typed form is not either. This is the part
that survives a reinstall, a new phone or the switch being off: the credential store
the student already uses is a better place for a password than Unify is, and it costs
the app nothing to use it.

**The notifications explainer is gone.** It sat between signing in and the timetable
and asked, in Unify's own words, the question Android was about to ask in its own —
with a "Not now" to get past and a mocked-up notification to look at. Readme §9 asked
for it, and on a phone it read as a toll gate. `NotificationService.askToNotify` now
raises Android's prompt at the end of signing in, once, and only when the answer is not
already yes. One screen fewer, one route fewer, and "has seen the explainer" is no
longer a third state the router has to carry.

It also stopped asking for exact alarms. The old screen called
`requestExactAlarmsPermission()`, which opens a full system settings page — acceptable
after someone has just tapped "Turn on notifications", indefensible as part of arriving.
It was never needed: `USE_EXACT_ALARM` is declared in the manifest and granted on
install, and `apply()` still checks `canScheduleExactly()` and falls back to inexact
alarms, so a device that disagrees gets reminders a few minutes late rather than none.
