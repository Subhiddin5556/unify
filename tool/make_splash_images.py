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
import pathlib
import subprocess
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import mark  # noqa: E402  - the shared geometry, beside this file

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/splash"
RES = ROOT / "android/app/src/main/res"

# What Android actually shows. `flutter_native_splash` wrote these once and is
# no longer a dependency of this project, so they are generated here instead —
# which is the only reason the splash and the launcher icon can be relied on to
# be the same mark. They were not, once: the source bitmap was regenerated and
# these were left behind, and a phone kept showing the old logo at launch.
#
# One entry per density, as the multiple of mdpi that Android scales by.
DENSITIES = {"mdpi": 1.0, "hdpi": 1.5, "xhdpi": 2.0, "xxhdpi": 3.0, "xxxhdpi": 4.0}

# Android 12+ splash: 1152px canvas, 768px visible circle.
A12_CANVAS = 1152
A12_CIRCLE = 768

# Pre-Android-12: a plain centred bitmap, supplied at 4x so it lands at 128dp.
LEGACY_PX = 512


def wrapper_svg(canvas: int, mark_px: float) -> str:
    """An SVG that places the mark, at `mark_px` across, centred on `canvas`."""
    scale = mark_px / mark.MARK_BOX
    offset = (canvas - mark_px) / 2.0
    # Place the mark box's top-left corner at `offset`, then draw in master
    # units. The white mark on nothing, standing in the same light the sign-in
    # screen draws around it: launch, sign in and the app itself are then one
    # continuous thing rather than a black-and-white logo in front of a
    # coloured app.
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="{canvas}" height="{canvas}"
     viewBox="0 0 {canvas} {canvas}">
  <g transform="translate({offset},{offset}) scale({scale}) \
translate({-mark.ORIGIN[0]},{-mark.ORIGIN[1]})">
    <path d="{mark.PATH}"
          fill="none" stroke="{mark.MARK_COLOUR}" stroke-width="{mark.STROKE:g}"
          stroke-linecap="butt" stroke-linejoin="round"/>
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


def render_to(path: pathlib.Path, canvas: int, mark_px: float) -> None:
    """The same artwork, written straight into the Android resources."""
    path.parent.mkdir(parents=True, exist_ok=True)
    svg = path.with_suffix(".svg")
    svg.write_text(wrapper_svg(canvas, mark_px))
    subprocess.run(
        ["rsvg-convert", "-w", str(canvas), "-h", str(canvas),
         str(svg), "-o", str(path)],
        check=True,
    )
    svg.unlink()
    print(f"  {path.relative_to(ROOT)}  ({canvas}px)")


def main() -> None:
    print("splash artwork:")
    render("mark", LEGACY_PX, LEGACY_PX)

    # Scale so the mark's farthest point lands exactly on the visible circle.
    a12_mark = (A12_CIRCLE / 2.0) / mark.MAX_RADIUS * mark.MARK_BOX
    render("mark_android12", A12_CANVAS, a12_mark)

    # The same two, at every density, where Android looks for them. Rendered
    # from the vector at each size rather than shrunk from the big one.
    print("android resources:")
    for name, density in DENSITIES.items():
        factor = density / 4.0
        render_to(
            RES / f"drawable-{name}/splash.png",
            round(LEGACY_PX * factor),
            LEGACY_PX * factor,
        )
        for folder in (f"drawable-{name}", f"drawable-night-{name}"):
            render_to(
                RES / folder / "android12splash.png",
                round(A12_CANVAS * factor),
                a12_mark * factor,
            )


if __name__ == "__main__":
    main()
