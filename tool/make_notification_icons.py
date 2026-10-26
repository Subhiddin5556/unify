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

    width = max(1, round(mark.STROKE * scale * big))
    radius = mark.BOWL_RADIUS * scale * big
    centre = (x(mark.LEFT + mark.BOWL_RADIUS), y(mark.BOWL_TOP))
    white = (255, 255, 255, 255)

    # The two uprights, flat-topped, as strokeLineCap="butt" draws them.
    for arm in (mark.LEFT, mark.RIGHT):
        pen.line([(x(arm), y(mark.TOP)), (x(arm), centre[1])], fill=white, width=width)
    # The bowl. Pillow draws an arc's width *inwards* from the box it is given,
    # while a stroke is centred on its path — so the box is the outer edge of
    # the stroke, not the path. Without the half-width the bowl comes out fat
    # enough to close over its own counter, which is what it did.
    outer = radius + width / 2
    pen.arc(
        [centre[0] - outer, centre[1] - outer,
         centre[0] + outer, centre[1] + outer],
        start=0,
        end=180,
        fill=white,
        width=width,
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
