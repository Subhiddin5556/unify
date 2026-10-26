#!/usr/bin/env python3
"""The Unify mark, in one place.

Every tool that draws the mark — the launcher icons, the splash artwork, the
status bar icon, the preview sheet — used to carry its own copy of these
numbers, which is three chances to update two of them. They live here now, and
`lib/design/logo.dart` carries the same geometry in Dart so the sign-in screen
can animate it.

The mark is "the ambient U": a white U with flat-cut terminals standing in the
same amber-and-blue glow that sits behind the Today header. The two colours
still mean what they mean everywhere else in the app — amber is now, blue is
next — but they are the light the letter stands in rather than the letter
itself, which is what stops the meeting point reading as glare at 48px.
"""
import math

# The master artwork is 1024x1024.
CANVAS = 1024.0

# One stroked path: down the left arm, round the bowl, back up the right.
PATH = "M332 270 V530 A180 180 0 0 0 692 530 V270"
LEFT, RIGHT = 332.0, 692.0
TOP, BOWL_TOP = 270.0, 530.0
BOWL_RADIUS = 180.0
STROKE = 112.0

# Stroked and capped flat, the mark occupies a 496x496 box at this corner.
MARK_BOX = 496.0
ORIGIN = (264.0, 270.0)

# The centre of that box, and the farthest point of the mark from it: the
# outer corner of an arm's flat top, which is what a circular mask bites first.
CENTRE = (ORIGIN[0] + MARK_BOX / 2, ORIGIN[1] + MARK_BOX / 2)
MAX_RADIUS = math.hypot(CENTRE[0] - (LEFT - STROKE / 2), CENTRE[1] - TOP)

MARK_COLOUR = "#FFFFFF"

# The glow behind it: amber from over the shoulder, blue from under the other.
# Centre, radius and peak opacity, in master units.
GLOW = (
    {"colour": "#FFB547", "cx": 250.0, "cy": 250.0, "r": 640.0, "alpha": 0.60},
    {"colour": "#5CB8FF", "cx": 800.0, "cy": 820.0, "r": 640.0, "alpha": 0.55},
)


def glow_svg() -> tuple[str, str]:
    """The `<defs>` and the `<rect>`s that paint the glow on a 1024 canvas."""
    defs, rects = [], ['<rect width="1024" height="1024" fill="#000000"/>']
    for i, g in enumerate(GLOW):
        defs.append(
            f'<radialGradient id="glow{i}" cx="{g["cx"]:g}" cy="{g["cy"]:g}" '
            f'r="{g["r"]:g}" gradientUnits="userSpaceOnUse">'
            f'<stop offset="0" stop-color="{g["colour"]}" stop-opacity="{g["alpha"]}"/>'
            f'<stop offset="1" stop-color="{g["colour"]}" stop-opacity="0"/>'
            "</radialGradient>"
        )
        rects.append(f'<rect width="1024" height="1024" fill="url(#glow{i})"/>')
    return "\n    ".join(defs), "\n  ".join(rects)


def on_visible(value: float, canvas: float = 108.0, visible: float = 72.0) -> float:
    """A master coordinate, placed on an adaptive icon's canvas.

    An adaptive icon is a 108dp layer of which only the middle 72dp is ever
    shown, so the glow is laid out against *that* window: a gradient centred
    for the full 108 would have its heart outside anything anyone sees.
    """
    return (canvas - visible) / 2 + value / CANVAS * visible


def hex_alpha(colour: str, alpha: float) -> str:
    """`#FFB547` at 0.6 -> `#99FFB547`, which is how Android writes it."""
    return f"#{round(alpha * 255):02X}{colour.lstrip('#')}"


def layout_safe(safe: float = 66.0, canvas: float = 108.0) -> tuple[float, float]:
    """Scale and padding that put the mark's farthest point on the safe circle.

    For the launcher: an adaptive icon is masked to a shape the app does not
    choose, and only the inner `safe` circle is guaranteed to survive all of
    them. Nothing is clipped on any launcher, at the cost of a mark that sits
    a little inside its tile.
    """
    scale = (safe / 2.0) / MAX_RADIUS
    return scale, (canvas - MARK_BOX * scale) / 2.0


def layout_box(fraction: float = 0.84, canvas: float = 108.0) -> tuple[float, float]:
    """Scale and padding that make the mark fill `fraction` of the canvas.

    For the status bar, where nothing masks the icon and the whole thing is
    about 10px across on the glass: the safe-circle layout would draw a
    hairline in the middle of an empty square.
    """
    scale = canvas * fraction / MARK_BOX
    return scale, (canvas - MARK_BOX * scale) / 2.0
