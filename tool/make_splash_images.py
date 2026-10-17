#!/usr/bin/env python3
"""Render the splash-screen artwork from the master mark.

`flutter_native_splash` needs two bitmaps, and both are geometry problems rather
than design problems, so they are derived rather than exported by hand:

* `mark.png`          - the pre-Android-12 splash image, supplied at 4x density.
* `mark_android12.png` - Android 12+ draws the splash icon on a 1152px canvas and
                         only the centre 768px circle is shown, so the mark is
                         scaled to touch that circle exactly.

Re-run after changing the artwork:

    python3 tool/make_splash_images.py
"""
import math
import pathlib
import subprocess

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/splash"
MARK = ROOT / "brand/logo-mark.svg"

# Master artwork geometry, shared with tool/make_android_icons.py.
MARK_BOX = 520.0
ORIGIN = (252.0, 245.0)
STROKE = 150.0
MAX_RADIUS = math.hypot(512.0 - 327.0, 505.0 - 320.0) + STROKE / 2.0

# Android 12+ splash: 1152px canvas, 768px visible circle.
A12_CANVAS = 1152
A12_CIRCLE = 768

# Pre-Android-12: a plain centred bitmap, supplied at 4x so it lands at 128dp.
LEGACY_PX = 512


def wrapper_svg(canvas: int, mark_px: float) -> str:
    """An SVG that places the mark, at `mark_px` across, centred on `canvas`."""
    scale = mark_px / MARK_BOX
    offset = (canvas - mark_px) / 2.0
    # Place the mark box's top-left corner at `offset`, then draw in master units.
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="{canvas}" height="{canvas}"
     viewBox="0 0 {canvas} {canvas}">
  <defs>
    <linearGradient id="light" x1="252" y1="0" x2="772" y2="0"
        gradientUnits="userSpaceOnUse">
      <stop offset="0" stop-color="#FFB547"/>
      <stop offset="0.3" stop-color="#FFB547"/>
      <stop offset="0.5" stop-color="#FFFFFF"/>
      <stop offset="0.7" stop-color="#5CB8FF"/>
      <stop offset="1" stop-color="#5CB8FF"/>
    </linearGradient>
  </defs>
  <g transform="translate({offset},{offset}) scale({scale}) \
translate({-ORIGIN[0]},{-ORIGIN[1]})">
    <path d="M327 320 V505 A185 185 0 0 0 697 505 V320"
          fill="none" stroke="url(#light)" stroke-width="{STROKE}"
          stroke-linecap="round"/>
  </g>
</svg>
"""


def render(name: str, canvas: int, mark_px: float) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    svg = OUT / f".{name}.svg"
    svg.write_text(wrapper_svg(canvas, mark_px))
    png = OUT / f"{name}.png"
    subprocess.run(
        ["rsvg-convert", "-w", str(canvas), "-h", str(canvas),
         str(svg), "-o", str(png)],
        check=True,
    )
    svg.unlink()
    print(f"  {png.relative_to(ROOT)}  ({canvas}px canvas, mark {mark_px:.0f}px)")


def main() -> None:
    assert MARK.exists(), f"missing {MARK}"
    print("splash artwork:")
    render("mark", LEGACY_PX, LEGACY_PX)

    # Scale so the mark's farthest point lands exactly on the visible circle.
    a12_mark = (A12_CIRCLE / 2.0) / MAX_RADIUS * MARK_BOX
    render("mark_android12", A12_CANVAS, a12_mark)


if __name__ == "__main__":
    main()
