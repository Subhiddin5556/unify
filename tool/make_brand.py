#!/usr/bin/env python3
"""Generate the master artwork in brand/ from the shared geometry.

Every one of them already said "Generated from tool/mark.py" in a comment, but
nothing generated them: they were kept by hand, which is exactly the drift the
mark module exists to prevent. `make_android_icons.py` and `make_ios_icons.py`
rasterise `brand/app-icon.svg`, so a hand-edit that missed one number would
have shipped two different marks on two platforms.

It also renders `play-store-icon-512.png`, the icon the Play Console listing
shows beside the app's name. That one was last written by hand in October and
still carried the previous mark, which is precisely the failure this file is
meant to make impossible: the store would have advertised one logo while the
launcher drew another.

Run this first, then the per-platform generators:

    python3 tool/make_brand.py
"""
import pathlib
import subprocess
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import mark  # noqa: E402  - the shared geometry, beside this file

ROOT = pathlib.Path(__file__).resolve().parent.parent
BRAND = ROOT / "brand"

# scale 1 and pad = ORIGIN leaves the master coordinates untouched, which is
# what makes these files readable: `M240,668` is the horizon, in the same
# numbers mark.py states it in.
PAD = mark.ORIGIN[0]
assert mark.ORIGIN[0] == mark.ORIGIN[1], "path_of takes one pad for both axes"

FILES = {
    "app-icon.svg": (
        "two bars and one sun, on DII navy. The\n"
        "       university's own letterforms, with the first dot turned into Unify's\n"
        "       amber sun. The sun is the only colour on the icon.",
        f'<rect width="1024" height="1024" fill="{mark.BACKGROUND}"/>\n  ',
        False,
    ),
    "logo-mark.svg": (
        "the mark alone, on nothing, for the splash\n"
        "       screen and anywhere the background is supplied by what is behind it —\n"
        "       which in this app means the black it opens into, not the icon's navy.",
        "",
        False,
    ),
    "logo-mark-mono.svg": (
        "for the Android 13+ themed icon layer and\n"
        "       the status bar, both of which keep the shape and throw the colour away.\n"
        "       The horizon is dropped: at ten pixels across, four strengths is a smudge.",
        "",
        True,
    ),
}

TEMPLATE = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
  <!-- Generated from tool/mark.py - {note} -->
  {background}{paths}
</svg>
"""


# Play wants exactly 512x512 and applies its own rounding, so this is the
# square tile rather than anything pre-masked.
STORE_ICON_PX = 512


def main() -> None:
    for name, (note, background, mono) in FILES.items():
        out = BRAND / name
        out.write_text(
            TEMPLATE.format(
                note=note,
                background=background,
                paths=mark.mark_svg(scale=1.0, pad=PAD, mono=mono),
            )
        )
        print(f"  {out.relative_to(ROOT)}")

    store = BRAND / "play-store-icon-512.png"
    subprocess.run(
        ["rsvg-convert", "-w", str(STORE_ICON_PX), "-h", str(STORE_ICON_PX),
         str(BRAND / "app-icon.svg"), "-o", str(store)],
        check=True,
    )
    print(f"  {store.relative_to(ROOT)} ({STORE_ICON_PX}px)")


if __name__ == "__main__":
    main()
