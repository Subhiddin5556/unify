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

## Open

**Text scaling.** Readme §4.3 requires 1.3× never to clip. Layouts flex rather than
clamping `textScaler`, so larger settings still work; this gets a real pass in phase 6.
