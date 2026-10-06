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

**Release signing.** Release builds are still signed with the debug key, which
Google Play will not accept. START.md §8 covers what the owner needs to do; it
needs a keystore only they can create.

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
