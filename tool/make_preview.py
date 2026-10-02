#!/usr/bin/env python3
"""Render brand/preview.png - the sheet that proves the icon reads when small.

Shows the app icon at 192, 96, 48 and 24px, and at one size inside the three
launcher mask shapes (circle, squircle, rounded square), so the owner can confirm
the mark survives both shrinking and masking before anything ships.

    python3 tool/make_preview.py
"""
import math
import pathlib
import subprocess

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "brand/preview.png"

SIZES = [192, 96, 48, 24]
MASK_SIZE = 140
CANVAS_W, CANVAS_H = 720, 660
MARGIN = 40
BASELINE = 330          # Row 1 icons share a bottom edge.
MASK_TOP = 452

SHEET_BG = "#141416"
TEXT = "#F5F5F7"
DIM = "#8E8E93"


def squircle_path(size: int, n: float = 4.5, steps: int = 160) -> str:
    """A superellipse |x/a|^n + |y/a|^n = 1, which is what a squircle mask is."""
    a = size / 2.0
    points = []
    for i in range(steps + 1):
        theta = 2.0 * math.pi * i / steps
        c, s = math.cos(theta), math.sin(theta)
        x = a * math.copysign(abs(c) ** (2.0 / n), c)
        y = a * math.copysign(abs(s) ** (2.0 / n), s)
        points.append(f"{x + a:.2f},{y + a:.2f}")
    return "M" + "L".join(points) + "Z"


def icon_at(x: float, y: float, size: float, clip: str | None = None) -> str:
    scale = size / 1024.0
    inner = f'<use href="#icon" xlink:href="#icon"/>'
    if clip:
        inner = f'<g clip-path="url(#{clip})">{inner}</g>'
    return (f'<g transform="translate({x},{y}) scale({scale:.6f})">'
            f"{inner}</g>")


def build() -> str:
    parts: list[str] = []

    # Row 1 - sizes, sharing a bottom edge so shrinking is easy to judge.
    x = MARGIN
    labels = []
    for size in SIZES:
        y = BASELINE - size
        parts.append(icon_at(x, y, size))
        labels.append(
            f'<text x="{x}" y="{BASELINE + 26}" fill="{DIM}" font-size="14" '
            f'font-family="sans-serif">{size}px</text>'
        )
        x += size + 32

    # Row 2 - the three launcher mask shapes.
    mask_labels = ["Circle", "Squircle", "Rounded square"]
    mx = MARGIN
    for i, clip in enumerate(["mCircle", "mSquircle", "mRounded"]):
        parts.append(icon_at(mx, MASK_TOP, MASK_SIZE, clip))
        parts.append(
            f'<text x="{mx}" y="{MASK_TOP + MASK_SIZE + 26}" fill="{DIM}" '
            f'font-size="14" font-family="sans-serif">{mask_labels[i]}</text>'
        )
        mx += MASK_SIZE + 40

    return f"""<svg xmlns="http://www.w3.org/2000/svg"
     xmlns:xlink="http://www.w3.org/1999/xlink"
     width="{CANVAS_W}" height="{CANVAS_H}"
     viewBox="0 0 {CANVAS_W} {CANVAS_H}">
  <defs>
    <radialGradient id="bg" cx="512" cy="0" r="760" gradientUnits="userSpaceOnUse">
      <stop offset="0" stop-color="#17171B"/>
      <stop offset="1" stop-color="#000000"/>
    </radialGradient>
    <linearGradient id="light" x1="252" y1="0" x2="772" y2="0"
        gradientUnits="userSpaceOnUse">
      <stop offset="0" stop-color="#FFB547"/>
      <stop offset="0.3" stop-color="#FFB547"/>
      <stop offset="0.5" stop-color="#FFFFFF"/>
      <stop offset="0.7" stop-color="#5CB8FF"/>
      <stop offset="1" stop-color="#5CB8FF"/>
    </linearGradient>

    <g id="icon">
      <rect width="1024" height="1024" fill="url(#bg)"/>
      <path d="M327 320 V505 A185 185 0 0 0 697 505 V320"
            fill="none" stroke="url(#light)" stroke-width="150"
            stroke-linecap="round"/>
    </g>

    <clipPath id="mCircle" clipPathUnits="userSpaceOnUse">
      <circle cx="512" cy="512" r="512"/>
    </clipPath>
    <clipPath id="mSquircle" clipPathUnits="userSpaceOnUse">
      <path d="{squircle_path(1024)}"/>
    </clipPath>
    <clipPath id="mRounded" clipPathUnits="userSpaceOnUse">
      <rect width="1024" height="1024" rx="228" ry="228"/>
    </clipPath>
  </defs>

  <rect width="{CANVAS_W}" height="{CANVAS_H}" fill="{SHEET_BG}"/>
  <text x="{MARGIN}" y="56" fill="{TEXT}" font-size="22"
        font-family="sans-serif" font-weight="bold">Unify — app icon</text>
  <text x="{MARGIN}" y="104" fill="{DIM}" font-size="13"
        font-family="sans-serif" letter-spacing="1.2">SIZES</text>
  {''.join(parts[:len(SIZES)])}
  {''.join(labels)}
  <text x="{MARGIN}" y="{MASK_TOP - 24}" fill="{DIM}" font-size="13"
        font-family="sans-serif" letter-spacing="1.2">LAUNCHER MASKS</text>
  {''.join(parts[len(SIZES):])}
</svg>
"""


def main() -> None:
    tmp = OUT.with_suffix(".svg")
    tmp.write_text(build())
    subprocess.run(
        ["rsvg-convert", "-w", str(CANVAS_W * 2), "-h", str(CANVAS_H * 2),
         str(tmp), "-o", str(OUT)],
        check=True,
    )
    tmp.unlink()
    print(f"wrote {OUT.relative_to(ROOT)} ({CANVAS_W * 2}x{CANVAS_H * 2})")


if __name__ == "__main__":
    main()
