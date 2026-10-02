#!/usr/bin/env python3
"""Force the Android launch themes dark.

`flutter_native_splash:create` writes a *light* theme into the day-mode style
files (`values/` and `values-v31/`) and a dark one into the night-mode ones. Unify
is always dark — readme section 3 — so on a phone set to light mode that produces a
white window flash between the splash and Flutter's first frame.

This rewrites the day-mode themes to match the night-mode ones and pins the window
background to true black instead of `?android:colorBackground`, which follows the
system theme.

Run it after every `dart run flutter_native_splash:create`:

    dart run flutter_native_splash:create && python3 tool/force_dark_splash.py
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
RES = ROOT / "android/app/src/main/res"
DAY_VARIANTS = ["values/styles.xml", "values-v31/styles.xml"]
ALL_VARIANTS = DAY_VARIANTS + ["values-night/styles.xml",
                               "values-night-v31/styles.xml"]


def main() -> int:
    changed = 0
    for name in ALL_VARIANTS:
        path = RES / name
        if not path.exists():
            print(f"  skipped (absent): {name}")
            continue
        text = original = path.read_text()
        # Always dark, whatever the phone is set to.
        text = text.replace(
            "@android:style/Theme.Light.NoTitleBar",
            "@android:style/Theme.Black.NoTitleBar",
        )
        # ?android:colorBackground follows the system theme; Unify does not.
        text = re.sub(
            r'(<item name="android:windowBackground">)\?android:colorBackground(</item>)',
            r"\1@android:color/black\2",
            text,
        )
        if text != original:
            path.write_text(text)
            changed += 1
            print(f"  forced dark: {name}")
        else:
            print(f"  already dark: {name}")

    if changed == 0:
        print("\nnothing to change")
    return 0


if __name__ == "__main__":
    sys.exit(main())
