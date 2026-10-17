#!/usr/bin/env python3
"""Derive the launcher-icon and splash layers from the master branding PNG.

`assets/branding/app_icon.png` is a flat two-colour image: a gold serif U on a
navy field, fully opaque to the edges. Every generator downstream wants
something else — a foreground with the navy taken off and the glyph pulled into
the adaptive safe zone, a white silhouette for themed icons, a transparent mark
sized to the Android 12 splash circle — so they are derived here rather than
exported by hand, the same way `tool/make_android_icons.py` derives the vector
layers from `brand/app-icon.svg`.

Re-run after changing the artwork:

    python3 tool/make_branding_images.py
"""
import pathlib

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
BRANDING = ROOT / "assets/branding"
MASTER = BRANDING / "app_icon.png"

# The two colours the master is drawn in. Everything between them is an
# antialiased edge, and how far along it sits is the alpha we want.
NAVY = (0x0A, 0x25, 0x40)
GOLD = (0xC9, 0xA1, 0x4A)

# An adaptive icon is a 108dp canvas and only the inner 66dp circle is
# guaranteed to survive every launcher's mask. `tool/make_android_icons.py`
# explains the reasoning at length: put the glyph's farthest point exactly on
# that circle and it is clipped by nothing, whatever shape the mask is.
ADAPTIVE_CANVAS_DP = 108.0
ADAPTIVE_SAFE_DP = 66.0

# flutter_launcher_icons does not hand the foreground to Android untouched: it
# wraps it in `<inset android:inset="16%">`, so the drawable ends up covering
# 68% of the canvas. Padding the glyph into the safe zone here *as well* shrinks
# it twice and lands a visibly timid icon. So the size below is what the glyph
# must be inside the foreground image for it to come out on the safe circle
# after that inset is applied.
ADAPTIVE_INSET = 0.16

# Android 12+ draws the splash icon on a 1152px canvas and shows only the
# centre 768px circle.
A12_CANVAS = 1152
A12_CIRCLE = 768

# The pre-Android-12 splash is a plain centred bitmap, supplied at 4x so it
# lands at 128dp. A little margin inside that keeps the caps off the edge.
LEGACY_CANVAS = 512
LEGACY_MARGIN = 0.94


def glyph_alpha(im: Image.Image) -> Image.Image:
    """The U alone, as an alpha mask, with its antialiasing intact.

    The master has no transparency: the glyph is gold *on* navy. Projecting each
    pixel onto the navy->gold axis recovers how much of it is glyph, which keeps
    the edge pixels as partial alpha instead of the jagged cut a colour-key
    threshold would leave.
    """
    rgb = im.convert("RGB")
    axis = [g - n for g, n in zip(GOLD, NAVY)]
    denom = sum(c * c for c in axis)
    out = Image.new("L", im.size)
    src, dst = rgb.load(), out.load()
    width, height = im.size
    for y in range(height):
        for x in range(width):
            pixel = src[x, y]
            dot = sum(a * (p - n) for a, p, n in zip(axis, pixel, NAVY))
            value = int(round(255 * min(1.0, max(0.0, dot / denom))))
            dst[x, y] = value
    return out


def trim_box(mask: Image.Image) -> tuple[int, int, int, int]:
    box = mask.getbbox()
    assert box is not None, "the master image has no glyph on it"
    return box


def farthest_radius(mask: Image.Image, box: tuple[int, int, int, int]) -> float:
    """Distance from the glyph's centre to the farthest pixel it actually covers.

    Not the bounding box's diagonal: for a U the corners of the box are empty,
    and sizing to them would shrink the glyph for no reason.
    """
    left, top, right, bottom = box
    cx, cy = (left + right) / 2.0, (top + bottom) / 2.0
    px = mask.load()
    worst = 0.0
    for y in range(top, bottom):
        for x in range(left, right):
            if px[x, y] > 127:
                worst = max(worst, ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5)
    return worst


def place(mask: Image.Image, colour: tuple[int, int, int], canvas: int,
          radius: float, name: str) -> None:
    """Centre the glyph on a transparent canvas, scaled to the given radius."""
    box = trim_box(mask)
    scale = radius / farthest_radius(mask, box)
    cropped = mask.crop(box)
    size = (max(1, round(cropped.width * scale)), max(1, round(cropped.height * scale)))
    resized = cropped.resize(size, Image.LANCZOS)

    out = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    layer = Image.new("RGBA", size, colour + (255,))
    layer.putalpha(resized)
    out.paste(layer, ((canvas - size[0]) // 2, (canvas - size[1]) // 2), layer)

    path = BRANDING / name
    out.save(path)
    print(f"  {path.relative_to(ROOT)}  ({canvas}px canvas, glyph {size[0]}x{size[1]})")


def main() -> None:
    assert MASTER.exists(), f"missing {MASTER}"
    master = Image.open(MASTER).convert("RGBA")
    mask = glyph_alpha(master)

    print("launcher layers:")
    # Rendered large so the generator downsamples rather than upsamples.
    adaptive = 1024
    # How much of the 108dp canvas the inset foreground actually covers, and so
    # how big the glyph has to be inside this image to reach the safe circle.
    covered_dp = ADAPTIVE_CANVAS_DP * (1.0 - 2.0 * ADAPTIVE_INSET)
    safe_radius = adaptive * (ADAPTIVE_SAFE_DP / 2.0) / covered_dp
    place(mask, GOLD, adaptive, safe_radius, "app_icon_foreground.png")
    # Android 13+ recolours this to the wallpaper, so it ships as flat white.
    place(mask, (0xFF, 0xFF, 0xFF), adaptive, safe_radius, "app_icon_monochrome.png")

    print("splash layers:")
    place(mask, GOLD, LEGACY_CANVAS,
          LEGACY_CANVAS / 2.0 * LEGACY_MARGIN, "splash_mark.png")
    place(mask, GOLD, A12_CANVAS, A12_CIRCLE / 2.0, "splash_mark_android12.png")

    print(f"\nadaptive glyph reaches {safe_radius / adaptive * covered_dp:.1f}dp from "
          f"centre once inset, on the {ADAPTIVE_SAFE_DP:.0f}dp safe circle")


if __name__ == "__main__":
    main()
