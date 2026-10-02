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

## Open

**Text scaling.** Readme §4.3 requires 1.3× never to clip. Layouts flex rather than
clamping `textScaler`, so larger settings still work; this gets a real pass in phase 6.
