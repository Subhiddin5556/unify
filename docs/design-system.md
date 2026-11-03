# Design system

*The rules the interface is built to.*

[← back to the README](../README.md)

---

The most important section. Unify must look and feel like Apple's own team
designed it: calm, precise, quietly confident, never a generated template. When
in doubt choose less — fewer colours, fewer borders, fewer effects, more space.

### 5.1 Principles

Content is the hero: the subject and the time are always the biggest things on
screen. Hierarchy comes from size, weight and opacity, never from adding colours.
Colour always means something. Text is left-aligned, spacing is generous, and
everything sits on the grid. Small details carry the quality — numbers that don't
jump, continuous corners, spring motion, haptics that confirm.

### 5.2 Colour

Two brand colours, each with exactly one job:

| Token | Hex | Use |
|---|---|---|
| `now` (amber) | `#FFB547` | What is happening now or today: current class, progress ring, the "now" line, today's date, **every primary action** |
| `next` (blue) | `#5CB8FF` | What is coming: next class, tomorrow, links, info badges |

Neutrals:

| Token | Value |
|---|---|
| `bg` | `#000000` — true black, perfect on OLED |
| `surface` | `#1C1C1E` — cards, lesson rows, list groups |
| `surfaceRaised` | `#2C2C2E` — sheets, inputs, selected states |
| `surfaceHighest` | `#3A3A3C` — pressed states, inactive toggles |
| `hairline` | white at 8% — 1px separators and outlines |
| `textPrimary` | `#F5F5F7` |
| `textSecondary` | `#EBEBF5` at 60% |
| `textTertiary` | `#EBEBF5` at 30% — hints, past lessons |
| `danger` | `#FF453A` — only "Cancelled" and destructive actions |

- Text on amber or blue filled buttons is **black**. At most **one filled button
  per screen**.
- Tinted chips: the brand colour at 14% as the background, the full brand colour
  for the text.
- Amber and blue never share a gradient anywhere except the logo.
- **Subject colours** come from a stable hash of the subject name over
  `#FFB547 #5CB8FF #7DDBA3 #FF8A80 #FFD86B #6ED3CF #F59EC4 #B8C4D6`, used **only**
  as a 3px bar on a lesson row and a 6px dot. Never a background, never text.
- **Ambient light**: only on Today, a very soft radial glow behind the header at
  at most 18% opacity — amber 06:00–17:59, blue 18:00–05:59.

### 5.3 Typography

Apple's SF Pro is licensed for Apple platforms only, so **Inter** for text and
**Inter Display** at 20px and above. The files are bundled in `assets/fonts/`
under the SIL Open Font License and are **never fetched at runtime**.

| Style | Size / line height | Weight | Family |
|---|---|---|---|
| largeTitle | 34 / 41 | 700 | Inter Display |
| title1 | 28 / 34 | 700 | Inter Display |
| title2 | 22 / 28 | 700 | Inter Display |
| title3 | 20 / 25 | 600 | Inter Display |
| headline | 17 / 22 | 600 | Inter |
| body | 17 / 22 | 400 | Inter |
| callout | 16 / 21 | 400 | Inter |
| subheadline | 15 / 20 | 400 | Inter |
| footnote | 13 / 18 | 400 | Inter |
| caption1 | 12 / 16 | 500 | Inter |
| caption2 | 11 / 13 | 500 | Inter |
| countdown | 44 / 48 | 600 | Inter Display, tabular |

**Tracking tightens as size grows**, using Inter's dynamic metrics:

```
letterSpacing = size × (−0.0223 + 0.185 × e^(−0.1745 × size))
```

About −0.74 at 34px, −0.22 at 17px, 0 at 12px. Inter Display is already tighter,
so titles get about half that if they look cramped.

**Every time, date, countdown and room number uses
`FontFeature.tabularFigures()`**, so digits never jump.

**Eyebrows** — NOW, NEXT, TOMORROW, WHAT CHANGED — are the **only uppercase text
in the app**: caption1, weight 600, +0.6 tracking, in their brand colour.

System text scaling to **1.3×** must never clip or overlap.

**Never scale a width or a height by `textScaler.scale(someConstant)`.** The
scaler answers "what does a font of this size become", and Android's answer is
a curve: a 12-point label grows by a third where a 46-point one grows by a
twentieth. A box sized by scaling its own pixel height therefore grows far
less than the text inside it. Scale by the ratio the *text's own* size grows
by — `scaler.scale(style.fontSize!) / style.fontSize!` — or sum the real line
heights. Two shipped bugs came from this (a wrapped start time, an overflowing
day strip); `test/widget/accessibility_test.dart` pumps every screen through a
curved scaler to catch the next one.

### 5.4 Layout, shape and depth

- 4pt grid. Spacing 4 · 8 · 12 · 16 · 20 · 24 · 32 · 40 · 56. Screen side margins
  **20**.
- **Continuous (squircle) corners everywhere**, via Flutter's
  `RoundedSuperellipseBorder`, funnelled through `USquircle` in
  `lib/design/squircle.dart`. Radii: 10 chips, 14 inputs, 18 buttons, 22 cards,
  28 sheet tops.
- Primary buttons are 56 tall and full width, label in headline weight. Touch
  targets ≥ 48dp.
- **No drop shadows.** Depth comes from surface steps and 1px hairlines. Blur
  (sigma ≈ 24 over `surface` at 72%) only on the tab bar, sheets and the
  collapsed top bar.
- iOS patterns: large titles that collapse into a small centred title on scroll,
  a translucent bottom tab bar, bottom sheets with a grabber, grouped inset lists.
- **Profile is the one screen with no large title.** Its title is the student's
  name, under a 104px circle. On the way up it is **one object, not a
  cross-fade**: the circle shrinks to 30px and travels into the bar with the
  name beside it, the name's style interpolated from title1 to headline so it
  is laid out crisply at every size, and it stays pinned there. Tapping the
  circle opens the photo full screen. No photo is a first-class state, not a
  fallback — `UAvatar` draws initials at any size. See
  `lib/features/profile/profile_header.dart`.
- **Rows may carry an icon** in a 28dp tile at the chip radius, `surfaceHighest`
  with a `textSecondary` glyph. Monochrome: a tile per hue is how Telegram does
  it and would spend this app's whole colour vocabulary on decoration.
- **Segmented controls** (`USegmented`) are a `surface` track with the selected
  segment on a `surfaceHighest` pill that slides. Never coloured: a chooser
  must not be the loudest thing on a screen. Selection tick on change.

### 5.5 Motion and haptics

- Spring physics, never linear and never cartoon-bouncy. About 350ms; sheets
  about 450ms.
- **Scrolling is iOS's on both platforms** — bouncing physics everywhere, and
  no Material overscroll glow. Pull-to-refresh and the photo header on Profile
  are both built on overscroll, which Android's clamping physics do not have,
  so without this they do nothing at all on an Android phone.
- Press feedback: scale to 0.97 with a slight dim, release with a spring. **No
  Material ripples anywhere.**
- Page transitions `CupertinoPageTransitionsBuilder`. The Android back gesture
  must keep working.
- List entry: a subtle staggered fade with an 8px rise, 30ms stagger, **on first
  load only**, never on every rebuild.
- The ring and the countdown animate between updates; digits roll or crossfade.
- Haptics: selection tick on a day change, a segment and a tab change; light on
  primary buttons; medium on success; heavy on error.
- If the system "remove animations" setting is on, plain fades only.

### 5.6 Icons, illustrations and words

- One icon family: **Phosphor**, Regular weight, Fill for the selected tab,
  22–24dp. Vendored into `assets/fonts/` rather than taken from
  `phosphor_flutter`, whose latest release cannot compile on current Flutter.
  Never mix icon sets. **No emoji anywhere.**
- Empty and holiday states use small illustrations drawn in code, in white and
  the two brand colours only — a crescent moon with two stars for "no classes
  tomorrow", a low sun arc for a free day.
- Copy is short, warm and human, in sentence case: "No classes tomorrow. Sleep
  in." · "Physics starts in 12 min · Room 204" · "Room changed: 204 → 311".
  Never "Oops!", never exclamation marks, never a raw error.

### 5.7 Never do — this is what makes apps look generated

- Purple, indigo or violet anything. Rainbow or multi-colour gradients. Gradient
  text.
- Glows, neon, drop shadows, glassmorphism everywhere.
- **The stock Material look.** Never the default `AppBar`,
  `FloatingActionButton`, elevated `Card`, ink ripples, Material `Switch`,
  Material date/time pickers or `SnackBar`. Build custom components, or theme
  Cupertino ones to this system. `test/widget/house_style_test.dart` fails the
  build over it rather than leaving it to a reviewer.
- Emoji as icons, clip-art, stock illustrations.
- Centred paragraphs, borders around everything, mixed radii, tiny faint text.
- Dashboards full of charts and stat tiles that mean nothing.
- Placeholder content, and **no made-up data at all**: an attendance bar is the
  student's own register, or it is not drawn.

### 5.8 Quality bar

Every screen must hold up beside Apple Calendar, Reminders, Weather and Fitness.
If it looks like a template, redesign it before moving on. It must stay smooth on
a mid-range phone, with per-second clock updates kept inside the small widgets
that need them and never whole screens.

### 5.9 The three deliberate exceptions

Three design rules are broken on purpose, and only these three:

1. The attendance warning banner and the absence bar use amber and `danger` —
   colour carrying meaning other than now/next, because the dean's office's own
   number is the one thing on Profile that is about consequence.
2. The profile photo has a hairline ring where the portal's page has a shadow,
   because this system allows no shadows.
3. The register marks on a lesson row carry meaning by glyph, with colour only on
   `absent`.

### 5.10 Logo

**"The ambient U."** A white U, drawn as one stroke with flat-cut terminals,
standing in the same amber-and-blue glow that sits behind the Today header:
amber (now) over one shoulder, blue (next) under the other. The two colours
still mean what they mean everywhere else — they are the light the letter
stands in rather than the letter itself.

```svg
<path d="M332 270 V530 A180 180 0 0 0 692 530 V270"
      fill="none" stroke="#FFFFFF" stroke-width="112"
      stroke-linecap="butt" stroke-linejoin="round"/>
```

This replaced a thicker U with round ends whose two colours blended to white at
the bottom of the bowl. The idea was two lights becoming one; what it looked
like at 48px was a magnet with a highlight on it, because a white band across
the widest part of a stroke reads as glare rather than as a meeting point. The
glow says the same thing without putting it inside the letterform — and it
solves the other problem a black icon has, which is being invisible on a black
wallpaper. `brand/preview.png` is the proof: the mark at 192, 96, 48 and 24px,
and under all three launcher mask shapes.

**The geometry lives in `tool/mark.py`** — the path, the stroke, the mark's box
and the glow — and every tool reads it from there. `lib/design/logo.dart`
carries the same numbers in Dart, because the sign-in screen draws the mark
live. Those two are the only copies; change one and change the other.

| | |
|---|---|
| Master artwork | `brand/app-icon.svg` — glow and mark |
| The mark alone | `brand/logo-mark.svg`, white on nothing |
| Launcher | adaptive icon: the glow as the background layer, the mark as the foreground, scaled so its farthest point sits exactly on the 66dp safe circle, plus a white monochrome layer for Android 13+ themed icons |
| Status bar | laid out to fill its square instead — nothing masks a notification icon and it is ten pixels across |
| Splash | black with the white mark centred, at every density, written straight into `android/app/src/main/res/drawable-*/` |
| Wordmark | lowercase "unify" in Inter Display Bold at about −3% tracking |

`lib/design/logo.dart` animates it on the sign-in screen: the two lights come up
while the stroke draws itself from the top of the left arm round to the top of
the right in about 900ms, then the wordmark fades up. The glow there is pulled
tighter and taken down to about a third of the icon's strength — on a launcher
it has a tile to fill and an edge to stop at, and on a black screen it has
neither.

Re-run all four after changing anything in `tool/mark.py`:

```bash
python3 tool/make_android_icons.py      # launcher, themed and status bar icons
python3 tool/make_splash_images.py      # assets/splash/ AND the splash drawables
python3 tool/make_notification_icons.py # the status bar PNGs
python3 tool/make_preview.py            # brand/preview.png
```

`flutter_native_splash` wrote `drawable-*/splash.png` and `android12splash.png`
once and has not been a dependency of this project since. They are generated by
`make_splash_images.py` now, because a generator nobody can run is how a phone
ends up launching into the previous logo — which is exactly what it did until
the APK was unzipped and looked at. `tool/force_dark_splash.py` stays for the
day the package comes back; it has nothing to do while the themes are already
dark.

Rejected concepts live in `brand/alternatives/`, this round's two among them.
They are design provenance, not junk.
