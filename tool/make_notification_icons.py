#!/usr/bin/env python3
"""Draw ic_notification.png at every density.

    .tooling/venv/bin/python tool/make_notification_icons.py

The status bar icon was a VectorDrawable only. Android renders a small icon as
an alpha mask, and a stroke-only vector is a well known way to end up with a
blank square or nothing at all on a real device, which is exactly how it
behaved: the test notification did nothing and said nothing. Shipping real PNGs
at each density removes the question — Android prefers the density-specific
bitmap, and the vector stays behind it as a fallback.

The mark is the same as `tool/make_android_icons.py` draws: the open "U", white
on transparent, since only the shape survives the mask.
"""

import pathlib

from PIL import Image, ImageDraw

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

# The path from the vector, in its 108-unit viewport: down the left side, round
# the bottom, back up the right.
VIEWPORT = 108.0
LEFT, RIGHT = 35.864, 72.136
TOP, CURVE_TOP = 35.864, 54.0
STROKE = 14.705


def draw(size: int) -> Image.Image:
    # Supersample, then shrink: a round cap drawn directly at 24px is a brick.
    scale = 8
    big = size * scale
    image = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    pen = ImageDraw.Draw(image)

    def at(value: float) -> float:
        return value / VIEWPORT * big

    width = max(1, round(at(STROKE)))
    radius = at((RIGHT - LEFT) / 2)
    centre_x, centre_y = at((LEFT + RIGHT) / 2), at(CURVE_TOP)
    white = (255, 255, 255, 255)

    # The two uprights.
    for x in (at(LEFT), at(RIGHT)):
        pen.line([(x, at(TOP)), (x, centre_y)], fill=white, width=width)
    # The bowl.
    pen.arc(
        [centre_x - radius, centre_y - radius, centre_x + radius, centre_y + radius],
        start=0,
        end=180,
        fill=white,
        width=width,
    )
    # Round the open ends, as strokeLineCap="round" does.
    cap = width / 2
    for x in (at(LEFT), at(RIGHT)):
        pen.ellipse(
            [x - cap, at(TOP) - cap, x + cap, at(TOP) + cap], fill=white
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
