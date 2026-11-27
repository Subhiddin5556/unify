#!/usr/bin/env python3
"""The Unify mark, in one place.

Every tool that draws the mark — the launcher icons, the splash artwork, the
status bar icon, the preview sheet — used to carry its own copy of these
numbers, which is three chances to update two of them. They live here now, and
`lib/design/logo.dart` carries the same geometry in Dart so the sign-in screen
can animate it.

The mark is **two bars and one sun**, on DII navy.

It is DII's `ii` borrowed whole — two bars with square dots over them, the
letterforms the university's own mark is built from — with one change: *the
first dot becomes Unify's round amber sun*, and a horizon runs underneath.
Anyone at DII reads the university's letterforms before they read anything
else; everyone else reads two columns of a timetable with today marked. Both
readings are correct, which is the whole idea.

The amber is **DII's** `#FFC600`, not the app's `#FFB547`. The two are close
enough to look like a mistake rather than a choice when they are seen
together, so on the mark the university's value wins. The app's own amber is
untouched: it means *now* on every screen and that is a separate decision.

Five shapes rather than one path, which is the thing to know before changing
any of this: [elements] is the whole drawing, and every generator walks it
rather than hand-coding a letterform the way they used to.
"""
import math

# The master artwork is 1024x1024.
CANVAS = 1024.0

# ─────────────────────────────────────────────────────────────────────────────
# The design, in the 100x100 box it was drawn and approved in.
#
# Kept in those numbers rather than converted by hand: this is the record of
# what was chosen, and re-typing five shapes into master coordinates is five
# chances to put one of them a pixel out. Everything below is this, scaled.
# ─────────────────────────────────────────────────────────────────────────────
DESIGN = 100.0

MARK_COLOUR = "#FFFFFF"
SUN_COLOUR = "#FFC600"

# The sun: round, amber, and the only coloured thing on the mark. It sits
# higher than the square dot beside it, which is what makes it read as rising
# rather than as the second half of a pair.
_SUN = (33.0, 26.0, 9.5)

# The bars, and the square dot over the second one. The left bar is at full
# strength and everything to the right of it is held back, so the eye lands on
# the sun and the column under it — on *today*, with the rest of the week
# standing quietly beside it.
_BAR_LEFT = (26.0, 42.0, 14.0, 34.0, 2.5)
_DOT_RIGHT = (54.0, 26.0, 14.0, 14.0, 2.5)
_BAR_RIGHT = (54.0, 42.0, 14.0, 34.0, 2.5)

# The horizon the two of them stand on.
_HORIZON = (18.0, 84.0, 58.0, 6.0, 3.0)

BAR_ALPHA = 1.0
QUIET_ALPHA = 0.55
HORIZON_ALPHA = 0.35

# ─────────────────────────────────────────────────────────────────────────────
# Where that sits on the master canvas.
#
# `MARK_BOX` at `ORIGIN` is the square the mark is laid out in, and every
# generator fits *that* box rather than the canvas — so `UnifyMark(size: 96)`
# really is 96px of mark. The drawing is taller than it is wide, so its height
# fills the box and it is centred across it.
# ─────────────────────────────────────────────────────────────────────────────
MARK_BOX = 576.0
ORIGIN = (224.0, 224.0)
CENTRE = (ORIGIN[0] + MARK_BOX / 2, ORIGIN[1] + MARK_BOX / 2)

_X0 = _HORIZON[0]
_X1 = _HORIZON[0] + _HORIZON[2]
_Y0 = _SUN[1] - _SUN[2]
_Y1 = _HORIZON[1] + _HORIZON[3]

SCALE = MARK_BOX / (_Y1 - _Y0)
_OFFSET = (
    ORIGIN[0] + (MARK_BOX - (_X1 - _X0) * SCALE) / 2.0,
    ORIGIN[1],
)


def _x(value: float) -> float:
    return _OFFSET[0] + (value - _X0) * SCALE


def _y(value: float) -> float:
    return _OFFSET[1] + (value - _Y0) * SCALE


def _s(value: float) -> float:
    return value * SCALE


SUN_CENTRE = (_x(_SUN[0]), _y(_SUN[1]))
SUN_RADIUS = _s(_SUN[2])


def _rect(spec: tuple[float, float, float, float, float], alpha: float) -> dict:
    x, y, w, h, r = spec
    return {
        "kind": "rect",
        "x": _x(x),
        "y": _y(y),
        "width": _s(w),
        "height": _s(h),
        "radius": _s(r),
        "colour": MARK_COLOUR,
        "alpha": alpha,
    }


def elements(mono: bool = False) -> list[dict]:
    """The mark, back to front.

    `mono` drops the horizon and flattens the colour, for the status bar and
    the Android 13+ themed layer: both of them keep the shape and throw the
    colour away, and at ten pixels across a third strength of white is a
    smudge rather than a detail.
    """
    sun = {
        "kind": "dot",
        "centre": SUN_CENTRE,
        "radius": SUN_RADIUS,
        "colour": MARK_COLOUR if mono else SUN_COLOUR,
        "alpha": 1.0,
    }
    bars = [
        _rect(_BAR_LEFT, 1.0 if mono else BAR_ALPHA),
        _rect(_DOT_RIGHT, 1.0 if mono else QUIET_ALPHA),
        _rect(_BAR_RIGHT, 1.0 if mono else QUIET_ALPHA),
    ]
    if mono:
        return [*bars, sun]
    return [_rect(_HORIZON, HORIZON_ALPHA), *bars, sun]


def _extent(element: dict) -> float:
    """How far the element reaches from [CENTRE]."""
    if element["kind"] == "dot":
        cx, cy = element["centre"]
        return math.hypot(cx - CENTRE[0], cy - CENTRE[1]) + element["radius"]
    far = 0.0
    for x in (element["x"], element["x"] + element["width"]):
        for y in (element["y"], element["y"] + element["height"]):
            far = max(far, math.hypot(x - CENTRE[0], y - CENTRE[1]))
    return far


# The farthest point of the mark from its centre, which is what a circular
# mask bites first. Measured over the drawing rather than stated, because the
# answer moved every time a shape did and a stale constant here is an icon
# with a corner shaved off on one launcher.
MAX_RADIUS = max(_extent(element) for element in elements())


def path_of(element: dict, scale: float = 1.0, pad: float = 0.0) -> str:
    """One element as SVG/VectorDrawable path data, already transformed.

    Both formats speak paths and neither speaks circles or rounded
    rectangles, so the sun is drawn as two half-arcs and every bar as a
    closed outline with four corner arcs.
    """

    def tx(value: float) -> float:
        return (value - ORIGIN[0]) * scale + pad

    def ty(value: float) -> float:
        return (value - ORIGIN[1]) * scale + pad

    def n(value: float) -> str:
        return f"{value:.3f}".rstrip("0").rstrip(".")

    if element["kind"] == "rect":
        x0 = tx(element["x"])
        y0 = ty(element["y"])
        w = element["width"] * scale
        h = element["height"] * scale
        r = min(element["radius"] * scale, w / 2, h / 2)
        return (
            f"M{n(x0 + r)},{n(y0)} "
            f"h{n(w - 2 * r)} "
            f"a{n(r)},{n(r)} 0 0 1 {n(r)},{n(r)} "
            f"v{n(h - 2 * r)} "
            f"a{n(r)},{n(r)} 0 0 1 {n(-r)},{n(r)} "
            f"h{n(-(w - 2 * r))} "
            f"a{n(r)},{n(r)} 0 0 1 {n(-r)},{n(-r)} "
            f"v{n(-(h - 2 * r))} "
            f"a{n(r)},{n(r)} 0 0 1 {n(r)},{n(-r)} Z"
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
    """The stroke width at a scale, or None for a filled shape.

    Nothing on this mark is stroked — the bars are filled outlines, which is
    what keeps their corners square to the grid at every size. Kept because
    every generator asks, and a mark with a stroked element in it is one
    change away.
    """
    return None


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


# What the icon tile is. DII navy, which is the whole reason this mark reads as
# the university's: the letterforms are theirs and so is the ground they stand
# on. Only the icon uses it — the splash and the sign-in screen draw the mark
# on the app's own black, because that is the colour the app opens into and a
# navy flash followed by a black screen is a seam.
BACKGROUND = "#07294D"


def glow_svg() -> tuple[str, str]:
    """The `<defs>` and the `<rect>`s behind the mark on a 1024 canvas.

    Kept as a pair so the generators that call it did not all have to change
    when the glow went: there are simply no defs and one flat rect now.
    """
    return "", f'<rect width="1024" height="1024" fill="{BACKGROUND}"/>'


def hex_alpha(colour: str, alpha: float) -> str:
    """`#FFC600` at 0.6 -> `#99FFC600`, which is how Android writes it."""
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
    about 10px across on the glass: the safe-circle layout would draw the
    mark in the middle of an empty square.
    """
    scale = canvas * fraction / MARK_BOX
    return scale, (canvas - MARK_BOX * scale) / 2.0
