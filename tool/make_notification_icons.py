#!/usr/bin/env python3
"""Draw ic_notification.png at every density.

    .tooling/venv/bin/python tool/make_notification_icons.py

The status bar icon was a VectorDrawable only. Android renders a small icon as
an alpha mask, and a stroke-only vector is a well known way to end up with a
blank square or nothing at all on a real device, which is exactly how it
behaved: the test notification did nothing and said nothing. Shipping real PNGs
at each density removes the question — Android prefers the density-specific
bitmap, and the vector stays behind it as a fallback.

The mark is the same as `tool/make_android_icons.py` draws: the U, white on
transparent, since only the shape survives the mask.
"""

import pathlib
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import mark  # noqa: E402  - the shared geometry, beside this file

ROOT = pathlib.Path(__file__).resolve().parent.parent
RES = ROOT / "android/app/src/main/res"

# Android's baseline for a notification icon is 24dp.
DENSITIES = {
    "mdpi": 24,
    "hdpi": 36,
    "xhdpi": 48,
    "xxhdpi": 72,
    "xxxhdpi": 96,
}


def draw(size: int) -> Image.Image:
    # Supersample, then shrink: a 14px-wide stroke drawn directly at 24px is a
    # brick, and the bowl comes out as a staircase.
    scale = 8
    big = size * scale
    image = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    pen = ImageDraw.Draw(image)

    # Master units onto this bitmap, at the same layout the vector uses: the
    # mark filling its square, since nothing masks a status bar icon.
    scale, pad = mark.layout_box(canvas=1.0)

    def x(value: float) -> float:
        return ((value - mark.ORIGIN[0]) * scale + pad) * big

    def y(value: float) -> float:
        return ((value - mark.ORIGIN[1]) * scale + pad) * big

    white = (255, 255, 255, 255)

    # The mono mark: the arc, and the dot sitting on it. The horizon is left
    # out — see mark.elements — because three shapes at ten pixels across is
    # a smudge.
    for element in mark.elements(mono=True):
        if element["kind"] == "arc":
            cx, cy = element["centre"]
            width = max(1, round(element["stroke"] * scale * big))
            radius = element["radius"] * scale * big
            # Pillow draws an arc's width *inwards* from the box it is given,
            # while a stroke is centred on its path — so the box has to be the
            # outer edge of the stroke, not the path.
            outer = radius + width / 2
            centre = (x(cx), y(cy))
            pen.arc(
                [centre[0] - outer, centre[1] - outer,
                 centre[0] + outer, centre[1] + outer],
                start=180,
                end=360,
                fill=white,
                width=width,
            )
        else:
            cx, cy = element["centre"]
            r = element["radius"] * scale * big
            pen.ellipse(
                [x(cx) - r, y(cy) - r, x(cx) + r, y(cy) + r],
                fill=white,
            )

    return image.resize((size, size), Image.LANCZOS)


def main() -> None:
    for name, size in DENSITIES.items():
        out = RES / f"drawable-{name}/ic_notification.png"
        out.parent.mkdir(parents=True, exist_ok=True)
        draw(size).save(out)
        print(f"  {out.relative_to(ROOT)}  {size}×{size}")


if __name__ == "__main__":
    main()
