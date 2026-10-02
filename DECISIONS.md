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

## Open

**Text scaling.** Readme §4.3 requires 1.3× never to clip. Layouts flex rather than
clamping `textScaler`, so larger settings still work; this gets a real pass in phase 6.
