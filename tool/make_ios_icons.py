#!/usr/bin/env python3
"""Generate the iOS app icon and launch image from the master mark.

The same artwork as everywhere else — `brand/app-icon.svg` for the icon,
`brand/logo-mark.svg` for the launch screen — so the mark cannot drift between
the two platforms the way the Android splash once drifted from the icon.

Reads the sizes out of the asset catalogue rather than carrying its own list,
so a Flutter template that adds or drops an idiom is followed automatically:

    python3 tool/make_ios_icons.py

Two iOS rules this obeys that Android does not have:

* **An app icon may not have an alpha channel.** The App Store rejects one that
  does, and the rejection arrives after upload. Every icon here is flattened
  onto the mark's own black.
* **The launch image is drawn on the storyboard's background**, not on its own,
  so it stays transparent and `LaunchScreen.storyboard` is pinned to black —
  see `tool/make_ios_launch_screen.py`.
"""
import json
import pathlib
import subprocess
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import mark  # noqa: E402  - the shared geometry, beside this file

ROOT = pathlib.Path(__file__).resolve().parent.parent
ASSETS = ROOT / "ios/Runner/Assets.xcassets"
ICON_SET = ASSETS / "AppIcon.appiconset"
LAUNCH_SET = ASSETS / "LaunchImage.imageset"


def render(svg: pathlib.Path, out: pathlib.Path, px: int, *, opaque: bool) -> None:
    out.parent.mkdir(parents=True, exist_ok=True)
    args = ["rsvg-convert", "-w", str(px), "-h", str(px), str(svg), "-o", str(out)]
    if opaque:
        # No alpha channel at all: rsvg always writes RGBA, so the background
        # is filled first and the result flattened below.
        args[1:1] = ["-b", mark.BACKGROUND]
    subprocess.run(args, check=True)
    if opaque:
        _flatten(out)


def _flatten(png: pathlib.Path) -> None:
    """Drop the alpha channel, which the App Store will not accept."""
    from PIL import Image

    with Image.open(png) as image:
        image.convert("RGB").save(png)


def sizes_from(catalogue: pathlib.Path) -> list[tuple[str, int]]:
    """Every filename the catalogue asks for, and how many pixels it wants."""
    contents = json.loads((catalogue / "Contents.json").read_text())
    wanted: list[tuple[str, int]] = []
    for image in contents["images"]:
        name = image.get("filename")
        if not name:
            continue
        points = float(image["size"].split("x")[0])
        scale = int(image.get("scale", "1x").rstrip("x"))
        wanted.append((name, round(points * scale)))
    return wanted


def main() -> None:
    if not ICON_SET.exists():
        raise SystemExit(
            f"{ICON_SET.relative_to(ROOT)} is missing — run "
            "`flutter create --platforms=ios .` first."
        )

    print("app icon:")
    for name, px in sizes_from(ICON_SET):
        render(ROOT / "brand/app-icon.svg", ICON_SET / name, px, opaque=True)
        print(f"  {name}  {px}×{px}")

    if LAUNCH_SET.exists():
        print("launch image:")
        # 160pt of mark, which is the 128dp the Android splash uses rounded to
        # something that divides cleanly by 1, 2 and 3.
        for name, scale in (
            ("LaunchImage.png", 1),
            ("LaunchImage@2x.png", 2),
            ("LaunchImage@3x.png", 3),
        ):
            render(
                ROOT / "brand/logo-mark.svg",
                LAUNCH_SET / name,
                160 * scale,
                opaque=False,
            )
            print(f"  {name}  {160 * scale}×{160 * scale}")


if __name__ == "__main__":
    main()
