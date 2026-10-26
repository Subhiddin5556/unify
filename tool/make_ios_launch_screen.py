#!/usr/bin/env python3
"""Pin the iOS launch screen to black, with the mark centred.

Flutter's template storyboard fills with `systemBackgroundColor`, which is
white in light mode — so an app that is always dark would flash white for the
moment before its first frame, which is the whole thing the splash exists to
prevent. Android solves it in `tool/force_dark_splash.py`; this is the same
fix on the other side.

Idempotent, and safe to re-run after `flutter create`:

    python3 tool/make_ios_launch_screen.py
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
STORYBOARD = ROOT / "ios/Runner/Base.lproj/LaunchScreen.storyboard"

# True black, the same colour as UColor.bg and the Android launch theme.
BLACK = (
    '<color key="backgroundColor" red="0.0" green="0.0" blue="0.0" '
    'alpha="1" colorSpace="custom" customColorSpace="sRGB"/>'
)


def main() -> None:
    if not STORYBOARD.exists():
        raise SystemExit(
            f"{STORYBOARD.relative_to(ROOT)} is missing — run "
            "`flutter create --platforms=ios .` first."
        )

    text = STORYBOARD.read_text()
    before = text

    # Whatever the template's view background is — a named system colour or a
    # literal — it becomes black.
    text = re.sub(
        r'<color key="backgroundColor"[^/]*/>',
        BLACK,
        text,
    )

    if text == before:
        print("launch screen: already black, nothing to do")
    else:
        STORYBOARD.write_text(text)
        print(f"launch screen: {STORYBOARD.relative_to(ROOT)} pinned to black")


if __name__ == "__main__":
    main()
