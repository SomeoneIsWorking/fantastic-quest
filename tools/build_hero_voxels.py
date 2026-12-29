"""Builds the hero of voxels and writes love/assets/hero_voxels.lua (plan 0305).

    uv run --frozen --with numpy python tools/build_hero_voxels.py

The project's own drawing: FFA's hero, seen from the front, the back and the side, was only looked at. He is put together of boxes, and a
voxel is nearly a whole pixel of FFA's, 16 of which are a cell. x is his left, y up and z behind him, from the point between his feet.
"""

from pathlib import Path

import numpy as np

TARGET = Path(__file__).resolve().parent.parent / "love/assets/hero_voxels.lua"
SIDE, TALL = 10, 20

REST, SIDEWAYS, FORWARD, RAISED = "rest", "sideways", "forward", "raised"
# The sword arm: its sleeve and its hand, each a box from one corner to the other.
SWORD_ARM = {
    REST: (((-5, 3, -1), (-3, 6, 1)), ((-5, 1, -1), (-3, 3, 1))),
    SIDEWAYS: (((-6, 4, -1), (-3, 6, 1)), ((-8, 4, -1), (-6, 6, 1))),
    FORWARD: (((-5, 3, -4), (-3, 5, 1)), ((-5, 3, -6), (-3, 5, -4))),
    RAISED: (((-6, 5, -1), (-4, 8, 1)), ((-6, 8, -1), (-4, 10, 1))),
}


class Figure:
    """Voxels as letters; what is put later lies over what was there."""

    def __init__(self):
        self.ink = np.full((2 * SIDE, TALL, 2 * SIDE), ".", dtype="<U1")

    def box(self, low, high, ink):
        self.ink[low[0] + SIDE : high[0] + SIDE, low[1] : high[1], low[2] + SIDE : high[2] + SIDE] = ink

    def dots(self, places, ink):
        for x, y, z in places:
            self.box((x, y, z), (x + 1, y + 1, z + 1), ink)


def legs(s, step):
    for left, right, ahead in ((-3, -1, -step), (1, 3, step)):
        s.box((left, 0, -2 - ahead), (right, 1, 1 - ahead), "k")
        s.box((left, 1, -1 - ahead), (right, 2, 1 - ahead), "r")


def robe(s):
    s.box((-3, 2, -2), (3, 6, 2), "b")
    s.box((-3, 3, -2), (3, 4, 2), "k")
    s.dots([(-1, 5, -2), (0, 4, -2)], "k")


def arms(s, sword, shield_up):
    sleeve, hand = SWORD_ARM[sword]
    s.box(*sleeve, "b")
    s.box(*hand, "s")
    up = 4 if shield_up else 1
    s.box((3, 3 + up, -3), (5, 5 + up, 1), "b")
    # The shield before his left arm, a plate without its corners.
    s.box((3, 1 + up, -5), (8, 5 + up, -4), "k")
    s.box((4, up, -5), (7, 6 + up, -4), "k")
    s.box((4, 1 + up, -5), (7, 5 + up, -4), "b")
    s.dots([(5, 2 + up, -5), (5, 3 + up, -5)], "c")


def band(s):
    """Round the hair, but for the back."""
    ring = s.ink[:, 11, :] != "."
    ring[:, SIDE + 4 :] = False
    s.ink[:, 11, :][ring] = "b"


def eyes(s, shut, before, beside):
    """Two on the face, and one on either side that only shows in profile (love/render/hero_voxels.lua)."""
    for places, z, ink in ((before, -4, "e"), (beside, -3, "p")):
        s.dots([(x, y, z) for x in places for y in ((7,) if shut else (7, 8))], ink)


def box_head(s, shut_eyes):
    s.box((-4, 6, -4), (4, 12, 3), "s")
    # Hair: a cap over the brow and down behind it, a fringe, and tufts.
    s.box((-4, 11, -4), (4, 13, 4), "h")
    s.box((-5, 11, -3), (5, 13, 3), "h")
    s.box((-4, 13, -2), (4, 14, 3), "h")
    s.box((-4, 7, 1), (4, 11, 4), "h")
    s.box((-5, 9, 1), (5, 11, 4), "h")
    s.dots([(-4, 10, -4), (-1, 10, -4), (0, 10, -4), (3, 10, -4), (-4, 9, -4), (3, 9, -4), (-4, 10, -3), (3, 10, -3)], "h")
    for low, high in (
        ((-4, 13, -4), (-2, 15, -2)), ((0, 13, -3), (2, 16, -1)), ((3, 13, -2), (5, 15, 0)), ((-2, 14, 0), (0, 17, 2)), ((-5, 13, 1), (-3, 16, 3)),
        ((2, 14, 1), (4, 16, 3)), ((-6, 11, 0), (-5, 14, 2)), ((5, 11, 0), (6, 14, 2)), ((-3, 12, 4), (-1, 15, 6)), ((1, 11, 4), (3, 14, 6)),
        ((-1, 9, 4), (1, 11, 6)), ((-4, 8, 4), (-2, 10, 5)), ((2, 7, 4), (4, 9, 5)),
    ):
        s.box(low, high, "h")
    band(s)
    eyes(s, shut_eyes, (-3, 2), (-4, 3))
    if shut_eyes:
        s.dots([(-2, 7, -4), (1, 7, -4)], "e")


# How far a round layer of the head goes to either side, row by row from the face to the back.
NARROW, ROUND, WIDE = (0, 2, 3, 3, 3, 3, 2, 0), (2, 3, 4, 4, 4, 4, 3, 2), (3, 4, 5, 5, 5, 5, 4, 3)


def disc(s, layers, reach, ink, rows=range(8)):
    for row in rows:
        if reach[row]:
            s.box((-reach[row], layers[0], row - 4), (reach[row], layers[1], row - 3), ink)


def round_head(s, shut_eyes):
    disc(s, (6, 7), NARROW, "s")
    disc(s, (7, 12), ROUND, "s")
    # Hair: a cap over the brow and down behind it, a fringe, and tufts.
    disc(s, (11, 13), WIDE, "h")
    disc(s, (13, 14), ROUND, "h")
    disc(s, (7, 9), ROUND, "h", range(5, 8))
    disc(s, (9, 11), WIDE, "h", range(5, 8))
    s.dots([(-1, 10, -4), (0, 10, -4), (-3, 10, -3), (2, 10, -3), (-4, 10, -2), (3, 10, -2), (-4, 9, -2), (3, 9, -2)], "h")
    for low, high in (
        ((-3, 13, -4), (-1, 15, -2)), ((0, 13, -3), (2, 16, -1)), ((3, 13, -2), (5, 15, 0)), ((-2, 14, 0), (0, 17, 2)), ((-5, 13, 0), (-3, 16, 2)),
        ((2, 14, 1), (4, 16, 3)), ((-6, 11, 0), (-5, 14, 2)), ((5, 11, 0), (6, 14, 2)), ((-3, 12, 3), (-1, 15, 5)), ((1, 11, 3), (3, 14, 5)),
        ((-1, 9, 4), (1, 11, 5)), ((-3, 8, 3), (-1, 10, 5)), ((1, 7, 3), (3, 9, 5)),
    ):
        s.box(low, high, "h")
    band(s)
    eyes(s, shut_eyes, (-2, 1), (-3, 2))


def hero(head, sword=REST, step=0, lean=0, lift=0, shield_up=False, shut_eyes=False):
    s = Figure()
    legs(s, step)
    robe(s)
    arms(s, sword, shield_up)
    head(s, shut_eyes)
    if lean:
        for y in range(3, TALL):
            s.ink[:, y] = np.roll(s.ink[:, y], -lean * (1 if y < 8 else 2), axis=1)
    if lift:
        s.ink = np.roll(s.ink, lift, axis=1)
    return s.ink


def lying(head):
    """On his back, his head to the left."""
    ink = hero(head, shut_eyes=True)
    laid = np.full_like(ink, ".")
    for x, y, z in np.argwhere(ink != "."):
        laid[SIDE + 7 - y, 5 - (z - SIDE), x] = ink[x, y, z]
    return laid


def in_the_cart(head):
    s = Figure()
    s.ink = hero(head, lift=2)
    s.ink[:, :5] = "."
    s.box((-10, 0, -10), (-6, 9, 10), ".")
    s.box((6, 0, -10), (10, 9, 10), ".")
    s.box((-6, 2, -6), (6, 8, 6), "r")
    s.box((-6, 7, -6), (6, 8, 6), "k")
    s.box((-5, 3, -5), (5, 8, 5), ".")
    s.box((-4, 3, -3), (4, 8, 3), "b")
    for x in (-7, 6):
        for z in (-5, 3):
            s.box((x, 0, z), (x + 1, 3, z + 2), "k")
            s.dots([(x, 1, z)], "c")
    return s.ink


HEADS = {"round": round_head, "box": box_head}


def poses(head):
    return {
        "stand": hero(head),
        "walk": hero(head, step=2),
        "swing_40": hero(head, SIDEWAYS),
        "swing_50": hero(head, FORWARD, step=1),
        "swing_60": hero(head, FORWARD, step=1, lean=1, lift=1),
        "swing_70": hero(head, RAISED, step=1),
        "swing_90": hero(head, FORWARD, step=1, lean=1),
        "hurt": hero(head, RAISED, step=1, shield_up=True, shut_eyes=True),
        "down": lying(head),
        "minecart": in_the_cart(head),
    }


def packed(line):
    runs, last, count = [], None, 0
    for letter in [*line, None]:
        if letter == last:
            count += 1
            continue
        if last is not None:
            runs.append(f"{count if count > 1 else ''}{last}")
        last, count = letter, 1
    if runs and runs[-1].endswith("."):
        runs.pop()
    return "".join(runs)


def main():
    lines = [
        "-- The hero in voxels (plan 0305), written by tools/build_hero_voxels.py: change him there. Each line is a layer, from the ground up; in it the rows go",
        "-- from before him to behind him and each from his right to his left, a run of voxels as its length and its ink.",
        "-- He has two heads to choose from.",
        f"return {{ width = {2 * SIDE}, heads = {{",
    ]
    for kind, head in HEADS.items():
        lines.append(f"{kind} = {{")
        for name, ink in poses(head).items():
            lines.append(f"    {name} = {{")
            full = np.nonzero((ink != ".").any(axis=(0, 2)))[0]
            for y in range(full.max() + 1):
                rows = [packed(ink[:, y, z]) for z in range(ink.shape[2])]
                lines.append(f'        "{"/".join(rows)}",')
            lines.append("    },")
        lines.append("},")
    lines.append("} }")
    TARGET.write_text("\n".join(lines) + "\n")
    print(TARGET.name, TARGET.stat().st_size, "bytes")


if __name__ == "__main__":
    main()
