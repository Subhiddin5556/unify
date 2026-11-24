#!/usr/bin/env python3
"""The Unify mark, in one place.

Every tool that draws the mark — the launcher icons, the splash artwork, the
status bar icon, the preview sheet — used to carry its own copy of these
numbers, which is three chances to update two of them. They live here now, and
`lib/design/logo.dart` carries the same geometry in Dart so the sign-in screen
can animate it.

The mark is **the day arc**: the sun's path over a horizon, with an amber dot
sitting where you are in the day. Amber still means *now*, exactly as it does
on every screen in the app, and it is the one thing on the mark that is
coloured — the arc and the horizon are white, held back so the dot is what
the eye lands on.

Three shapes rather than one path, which is the thing to know before changing
any of this: [elements] is the whole drawing, and every generator walks it
rather than hand-coding a letterform the way they used to.
"""
import math

# The master artwork is 1024x1024.
CANVAS = 1024.0

# The arc: a half circle, bowing up from its two ends.
ARC_CENTRE = (512.0, 576.0)
ARC_RADIUS = 229.0
ARC_STROKE = 30.0

# The horizon under it.
BASE_Y = 668.0
BASE_X0, BASE_X1 = 240.0, 784.0
BASE_STROKE = 32.0

# How far along the arc the dot sits, and so where in the day it is. Not a
# half: a sun at the top of its arc is a clock at noon and nothing else, while
# two thirds along reads as a day in progress, which is the thing the app is
# about.
DOT_FRACTION = 0.68
DOT_RADIUS = 75.0


def _on_arc(fraction: float) -> tuple[float, float]:
    """A point on the arc, measured from the left-hand end."""
    angle = math.pi + fraction * math.pi
    return (
        ARC_CENTRE[0] + ARC_RADIUS * math.cos(angle),
        ARC_CENTRE[1] + ARC_RADIUS * math.sin(angle),
    )


DOT_CENTRE = _on_arc(DOT_FRACTION)

MARK_COLOUR = "#FFFFFF"
DOT_COLOUR = "#FFB547"

# Both the arc and the horizon are held back so the amber dot is the only
# thing at full strength: the eye lands on *now*, and the day's path is what
# it lands on top of. These two numbers are the design as drawn — read off
# the approved artwork rather than guessed at.
#
# They were briefly 1.0 and 0.55, because an arc this quiet does fade at the
# smallest launcher size. That was reverted: an icon is judged at the size
# people actually see it, and the one place that really is ten pixels across
# — the status bar — ignores both numbers and draws flat white. See
# `elements(mono=True)`.
ARC_ALPHA = 0.38
BASE_ALPHA = 0.22

# Stroked and capped round, the mark occupies this square at this corner.
MARK_BOX = 576.0
ORIGIN = (224.0, 224.0)
CENTRE = (ORIGIN[0] + MARK_BOX / 2, ORIGIN[1] + MARK_BOX / 2)

# The farthest point of the mark from that centre: the outer edge of the
# horizon's right-hand cap, which is what a circular mask bites first.
MAX_RADIUS = math.hypot(BASE_X1 - CENTRE[0], BASE_Y - CENTRE[1]) + BASE_STROKE / 2


def elements(mono: bool = False) -> list[dict]:
    """The mark, back to front.

    `mono` drops the horizon and flattens the colour, for the status bar: at
    ten pixels across, three shapes in three strengths is a smudge, and an arc
    with a dot on it is still recognisably this mark.
    """
    arc = {
        "kind": "arc",
        "centre": ARC_CENTRE,
        "radius": ARC_RADIUS,
        "stroke": ARC_STROKE,
        "colour": MARK_COLOUR,
        "alpha": 1.0 if mono else ARC_ALPHA,
    }
    dot = {
        "kind": "dot",
        "centre": DOT_CENTRE,
        "radius": DOT_RADIUS,
        "colour": MARK_COLOUR if mono else DOT_COLOUR,
        "alpha": 1.0,
    }
    if mono:
        return [arc, dot]
    return [
        {
            "kind": "line",
            "from": (BASE_X0, BASE_Y),
            "to": (BASE_X1, BASE_Y),
            "stroke": BASE_STROKE,
            "colour": MARK_COLOUR,
            "alpha": BASE_ALPHA,
        },
        arc,
        dot,
    ]


def path_of(element: dict, scale: float = 1.0, pad: float = 0.0) -> str:
    """One element as SVG/VectorDrawable path data, already transformed.

    Both formats speak paths and neither speaks circles, so the dot is drawn
    as two half-arcs rather than as a shape either of them would have to be
    told about separately.
    """

    def tx(value: float) -> float:
        return (value - ORIGIN[0]) * scale + pad

    def ty(value: float) -> float:
        return (value - ORIGIN[1]) * scale + pad

    def n(value: float) -> str:
        return f"{value:.3f}".rstrip("0").rstrip(".")

    if element["kind"] == "line":
        x0, y0 = element["from"]
        x1, y1 = element["to"]
        return f"M{n(tx(x0))},{n(ty(y0))} L{n(tx(x1))},{n(ty(y1))}"

    if element["kind"] == "arc":
        cx, cy = element["centre"]
        r = element["radius"] * scale
        return (
            f"M{n(tx(cx - element['radius']))},{n(ty(cy))} "
            f"A{n(r)},{n(r)} 0 0 1 {n(tx(cx + element['radius']))},{n(ty(cy))}"
        )

    cx, cy = element["centre"]
    r = element["radius"] * scale
    left = tx(cx - element["radius"])
    middle = ty(cy)
    return (
        f"M{n(left)},{n(middle)} "
        f"a{n(r)},{n(r)} 0 1 0 {n(2 * r)},0 "
        f"a{n(r)},{n(r)} 0 1 0 {n(-2 * r)},0 Z"
    )


def stroke_of(element: dict, scale: float = 1.0) -> float | None:
    """The stroke width at a scale, or None for the dot, which is filled."""
    return None if element["kind"] == "dot" else element["stroke"] * scale


def mark_svg(scale: float = 1.0, pad: float = 0.0, mono: bool = False) -> str:
    """The whole mark as SVG elements, at a layout."""
    out = []
    for element in elements(mono):
        d = path_of(element, scale, pad)
        opacity = (
            "" if element["alpha"] >= 1.0 else f' opacity="{element["alpha"]:g}"'
        )
        width = stroke_of(element, scale)
        if width is None:
            out.append(f'<path d="{d}" fill="{element["colour"]}"{opacity}/>')
        else:
            out.append(
                f'<path d="{d}" fill="none" stroke="{element["colour"]}" '
                f'stroke-width="{width:g}" stroke-linecap="round"{opacity}/>'
            )
    return "\n  ".join(out)


# Nothing behind it. The mark stands on flat black: the amber and blue glow
# that used to sit back there was the app's ambient light borrowed for an
# icon, and on a launcher it read as a smudge rather than as light. The only
# colour on the mark now is the dot, which is the only part that means
# anything.
BACKGROUND = "#000000"


def glow_svg() -> tuple[str, str]:
    """The `<defs>` and the `<rect>`s behind the mark on a 1024 canvas.

    Kept as a pair so the generators that call it did not all have to change
    when the glow went: there are simply no defs and one flat rect now.
    """
    return "", f'<rect width="1024" height="1024" fill="{BACKGROUND}"/>'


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
