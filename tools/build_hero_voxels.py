"""Sculpts the hero of voxels and the wrestler and writes love/assets/hero_voxels.lua and hero_wrestler.lua (plans 0305, 0308).

    uv run --frozen --with numpy python tools/build_hero_voxels.py

The project's own drawing: FFA's hero, seen from the front, the back and the side, was only looked at. Lengths are in FFA's pixels, 16 of
which are a cell, and a voxel is half of one. x is his left, y up and z behind him, from the point between his feet.
"""

from pathlib import Path

import numpy as np

ASSETS = Path(__file__).resolve().parent.parent / "love/assets"
VOXEL = 0.5
SIDE, TALL = 11, 21


def ruler(low, high):
    return np.arange(low + VOXEL / 2, high, VOXEL)


GRID = np.meshgrid(ruler(-SIDE, SIDE), ruler(0, TALL), ruler(-SIDE, SIDE), indexing="ij")

REST, SIDEWAYS, FORWARD, RAISED = "rest", "sideways", "forward", "raised"
# Where the sword arm's elbow and hand are.
SWORD_ARM = {
    REST: ((-5.0, 4.6, -0.4), (-5.4, 3.9, -0.8)),
    SIDEWAYS: ((-5.8, 6.4, -0.6), (-7.6, 6.6, -1.0)),
    FORWARD: ((-3.6, 5.4, -3.6), (-3.0, 5.0, -5.8)),
    RAISED: ((-5.0, 8.2, 0.8), (-6.2, 10.4, 1.0)),
}


class Sculpt:
    """Voxels as letters; what is put later lies over what was there."""

    def __init__(self, lean=0.0, lift=0.0, lying=False):
        x, y, z = GRID
        if lying:
            x, y, z = z, 8.6 - x, 3.6 - y
        y = y - lift
        self.x, self.y, self.z = x, y, z + lean * np.maximum(0, y - 2)
        self.ink = np.full(x.shape, ".", dtype="<U1")

    def put(self, where, ink):
        self.ink[where] = ink

    def ball(self, middle, reach, power=2.0):
        x, y, z = (np.abs((axis - at) / size) ** power for axis, at, size in zip((self.x, self.y, self.z), middle, reach))
        return x + y + z <= 1

    def cone(self, start, end, thick, thin=0.25):
        start, end = np.array(start, float), np.array(end, float)
        way = end - start
        along = ((self.x - start[0]) * way[0] + (self.y - start[1]) * way[1] + (self.z - start[2]) * way[2]) / way.dot(way)
        along = np.clip(along, 0, 1)
        away = sum((axis - at - along * step) ** 2 for axis, at, step in zip((self.x, self.y, self.z), start, way))
        return np.sqrt(away) <= thick + (thin - thick) * along


def legs(s, step):
    for side in (-1, 1):
        ahead = side * step * 1.4
        s.put(s.ball((side * 1.7, 1.0, -0.3 - ahead), (1.5, 1.3, 2.0), 3), "k")
        s.put(s.ball((side * 1.6, 2.4, -ahead / 2), (1.2, 1.2, 1.2)), "r")


def robe(s):
    x, y, z = s.x, s.y, s.z
    cloth = (y > 2) & (y < 7) & ((abs(x) / (3.9 - (y - 2) * 0.18)) ** 2.6 + (abs(z) / (3.1 - (y - 2) * 0.14)) ** 2.6 <= 1)
    s.put(cloth, "b")
    s.put(cloth & ((y < 2.6) | (y > 4.0) & (y < 4.9) | (y > 6.5)), "k")
    s.put(cloth & (z < 0) & (y > 4.9) & (abs(x - (y - 5.6) * 1.1) < 0.7), "k")


def arms(s, sword, step, shield_up):
    elbow, hand = SWORD_ARM[sword]
    swing = step * 1.6
    s.put(s.cone((-3.2, 6.2, 0), (elbow[0], elbow[1], elbow[2] - swing), 1.35, 1.3), "b")
    s.put(s.ball((hand[0], hand[1], hand[2] - swing), (1.15, 1.15, 1.15)), "s")
    up = 2.6 if shield_up else 0
    s.put(s.cone((3.2, 6.2, 0), (4.6, 5.0 + up, -1.8), 1.35, 1.2), "b")
    s.put(s.ball((4.6, 4.6 + up, -2.6), (1, 1, 1)), "s")
    # A round shield before his left arm.
    x, y, z = s.x - 5.0, s.y - 4.9 - up, s.z + 3.4
    along = x * 0.62 - z * 0.78
    round_it = np.sqrt(np.maximum(0, x**2 + y**2 + z**2 - along**2))
    s.put((abs(along) < 0.55) & (round_it < 3.4), "k")
    s.put((abs(along) < 0.55) & (round_it < 2.7), "b")
    s.put((along > 0) & (along < 1) & (round_it < 1), "c")


STRANDS = (
    ((-3.6, 12.8, -2.2), (-4.2, 10.6, -1.4), 0.9), ((-1.7, 13.2, -3.6), (-2.6, 11.5, -3.9), 0.9), ((0.5, 13.2, -4.0), (0, 11.0, -4.2), 0.85),
    ((2.4, 13.2, -3.4), (2.4, 11.6, -3.8), 0.85), ((3.7, 12.8, -2.0), (4.2, 10.5, -1.2), 0.9),
)
SPIKES = (
    ((0, 12.2, 3.4), (0, 12.4, 8.0), 1.9), ((-1.8, 13.6, 2.6), (-2.6, 15.0, 6.6), 1.6), ((2.0, 13.4, 2.6), (3.0, 14.4, 6.6), 1.6),
    ((-1.6, 10.4, 3.0), (-2.2, 9.4, 6.6), 1.6), ((1.8, 10.4, 3.0), (2.2, 9.2, 6.4), 1.6), ((-3.6, 12.0, 1.4), (-6.2, 12.0, 3.2), 1.4),
    ((3.6, 12.0, 1.4), (6.2, 12.2, 3.2), 1.4), ((-3.4, 14, 0), (-5.0, 15.4, 1.6), 1.2), ((3.2, 14, 0), (4.6, 15.6, 1.6), 1.2),
    ((0, 15.2, 1), (0.6, 17.2, 3.0), 1.3), ((-1, 15, -1.5), (-1.8, 16.7, -1), 1.1),
)


def head(s, shut_eyes):
    x, y, z = s.x, s.y, s.z
    s.put(s.ball((0, 10.0, -0.1), (3.8, 3.3, 3.7), 2.6), "s")
    face, neck = (z < -0.4) & (y < 12.0), (z < 0.8) & (y < 8.6)
    s.put(s.ball((0, 12.4, 0.6), (4.7, 3.6, 4.8), 2.3) & ~face & ~neck & (y > 8), "h")
    for strand in STRANDS:
        s.put(s.cone(*strand, 0.3), "h")
    for spike in SPIKES:
        s.put(s.cone(*spike), "h")
    # The band, higher behind, as FFA's side view has it.
    outer = ~s.ball((0, 12.4, 0.6), (4.2, 3.2, 4.3), 2.3)
    s.put((s.ink == "h") & (abs(y - 11.8 - (z + 3) * 0.18) < 0.6) & outer & (z < 3.4) & (z > -2.2) & (abs(x) < 4.9), "b")
    skin = s.ink == "s"
    s.put(skin & (y > 11) & (y < 12), "b")
    for side in (-1, 1):
        across = x * side
        if shut_eyes:
            s.put(skin & (across > 1.0) & (across < 3.0) & (y > 9.0) & (y < 9.5) & (z < -1.9), "e")
        else:
            s.put(skin & (across > 1.45) & (across < 2.55) & (y > 8.6) & (y < 10.4) & (z < -1.9), "e")
            # A thin brow, from which the eye hangs.
            s.put(skin & (across > 1.0) & (across < 3.1) & (y > 10.0) & (y < 10.5) & (z < -1.4), "e")


def hero(sword=REST, step=0, lean=0.0, lift=0.0, lying=False, shield_up=False, shut_eyes=False):
    s = Sculpt(lean, lift, lying)
    legs(s, step)
    robe(s)
    arms(s, sword, step, shield_up)
    head(s, shut_eyes)
    return s.ink


def in_the_cart(ink):
    x, y, z = GRID
    ink[y < 5] = "."
    outer = (abs(x) < 6.5) & (abs(z) < 7.5) & (y > 1.5) & (y < 8)
    inner = (abs(x) < 5.5) & (abs(z) < 6.5) & (y > 3)
    ink[(abs(x) >= 5.5) & (y < 8)] = "."
    ink[outer & ~inner] = "r"
    ink[outer & ~inner & ((y > 7) | (y < 2.5))] = "k"
    for side in (-1, 1):
        for end in (-4.5, 4.5):
            wheel = np.hypot(y - 1.6, z - end)
            ink[(abs(x * side - 6.75) < 0.75) & (wheel < 1.7)] = "k"
            ink[(abs(x * side - 7.0) < 0.5) & (wheel < 0.8)] = "c"
    return ink


POSES = {
    "stand": lambda: hero(),
    "walk": lambda: hero(step=1),
    "swing_40": lambda: hero(SIDEWAYS),
    "swing_50": lambda: hero(FORWARD, step=0.5),
    "swing_60": lambda: hero(FORWARD, step=1, lean=0.35, lift=1.0),
    "swing_70": lambda: hero(RAISED, step=0.5),
    "swing_90": lambda: hero(FORWARD, step=0.5, lean=0.12),
    "hurt": lambda: hero(RAISED, lean=-0.18, shield_up=True, shut_eyes=True),
    "down": lambda: hero(lying=True, shut_eyes=True),
    "minecart": lambda: in_the_cart(hero(lift=2.5)),
}


# Where the wrestler's hands are: the sword's, and the other.
SLAPS = {
    REST: ((-6.6, 5.4, -1.6), (6.6, 5.4, -1.6)),
    SIDEWAYS: ((-9.0, 7.2, -1.4), (6.4, 5.4, -2.0)),
    FORWARD: ((-3.4, 6.4, -7.6), (6.0, 6.0, -3.0)),
    RAISED: ((-7.2, 11.6, -0.6), (7.2, 11.6, -0.6)),
}


def wrestler(sword=REST, step=0, lean=0.0, lift=0.0, lying=False, shut_eyes=False):
    """The hero's name is Sumo, after all: bare and round, in a belt, with a topknot."""
    s = Sculpt(lean, lift, lying)
    x, y, z = s.x, s.y, s.z
    for side in (-1, 1):
        ahead = side * step * 1.5
        s.put(s.ball((side * 3.0, 1.0, -0.6 - ahead), (1.9, 1.2, 2.4), 3), "s")
        s.put(s.cone((side * 2.9, 1.2, -ahead), (side * 2.4, 4.0, 0), 1.9, 2.3), "s")
    s.put(s.ball((0, 6.2, 0), (5.4, 4.0, 4.6), 2.2), "s")
    belly = s.ink == "s"
    s.put(belly & (y > 3.4) & (y < 5.4), "r")
    s.put(belly & (y > 2.0) & (y < 4) & (abs(x) < 1.3), "r")
    s.put(belly & (y > 4.9) & (y < 5.4), "k")
    s.put(s.ball((0, 4.4, 4.6), (1.6, 1.2, 1.0)), "r")
    s.put(belly & (np.hypot(x, y - 6.4) < 0.5) & (z < -3.5), "b")
    for hand, side in zip(SLAPS[sword], (-1, 1), strict=True):
        swing = side * step * 1.4
        s.put(s.cone((side * 4.4, 8.2, 0), (hand[0], hand[1], hand[2] + swing), 1.7, 1.2), "s")
        s.put(s.ball((hand[0], hand[1], hand[2] + swing), (1.35, 1.35, 1.35)), "s")
    # The head: full cheeks, hair combed back from a high brow, the knot on top with its string.
    s.put(s.ball((0, 12.2, -0.4), (4.7, 3.7, 4.2), 2.5), "s")
    face = z < 1.0 - np.clip(y - 11.5, 0, 9) * 0.55
    s.put(s.ball((0, 12.9, 0.4), (4.9, 3.4, 4.2), 2.4) & ~face & (y > 10.6), "h")
    s.put(s.cone((0, 15.6, 2.4), (0, 17.4, 1.8), 1.0, 1.4), "h")
    s.put(s.ball((0, 16.4, 2.2), (1.5, 0.5, 1.5)), "c")
    s.put(s.ball((0, 17.8, 0.8), (1.6, 0.9, 2.1)), "h")
    skin = s.ink == "s"
    for side in (-1, 1):
        across = x * side
        front = across < 2.9
        beside = (across > 3.5) & (z > -2.9)
        lids = (11.1, 11.6) if shut_eyes else (10.7, 12.3)
        s.put(skin & (across > 1.5) & (front | beside) & (y > lids[0]) & (y < lids[1]) & (z < -1.8), "e")
        s.put(skin & (across > 1.0) & (across < 4.4) & (abs(y - 12.9 - across * 0.15) < 0.4) & (z < -1.2), "e")
        s.put(skin & (np.hypot(across - 3.5, y - 10.1) < 0.8) & (z < -1.6), "a")
    s.put(skin & (abs(x) < 0.9) & (y > 9.4) & (y < 10.0) & (z < -2), "e")
    return s.ink


WRESTLER = {
    "stand": wrestler,
    "walk": lambda: wrestler(step=1),
    "swing_40": lambda: wrestler(SIDEWAYS),
    "swing_50": lambda: wrestler(FORWARD, step=0.5),
    "swing_60": lambda: wrestler(FORWARD, step=1, lean=0.3, lift=1.0),
    "swing_70": lambda: wrestler(RAISED, step=0.5),
    "swing_90": lambda: wrestler(FORWARD, step=0.5, lean=0.12),
    "hurt": lambda: wrestler(RAISED, lean=-0.18, shut_eyes=True),
    "down": lambda: wrestler(lying=True, shut_eyes=True),
    "minecart": lambda: in_the_cart(wrestler(lift=2.5)),
}


def surface(ink):
    """The voxels one can see from somewhere; the inside is left out."""
    full = ink != "."
    padded = np.pad(full, 1)
    inside = np.ones_like(full)
    for axis in range(3):
        for way in (-1, 1):
            inside &= np.roll(padded, way, axis)[1:-1, 1:-1, 1:-1]
    return np.where(full & inside, "#", ink)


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


def write(target, title, poses):
    lines = [
        f"-- {title}, written by tools/build_hero_voxels.py: change him there. Each line is a layer, from the ground up; in it the rows go",
        "-- from before him to behind him and each from his right to his left, a run of voxels as its length and its ink. `#` is inside and seen by nobody.",
        f"return {{ width = {len(ruler(-SIDE, SIDE))}, poses = {{",
    ]
    for name, make in poses.items():
        ink = surface(make())
        lines.append(f"    {name} = {{")
        full = np.nonzero((ink != ".").any(axis=(0, 2)))[0]
        for y in range(full.max() + 1):
            rows = [packed(ink[:, y, z]) for z in range(ink.shape[2])]
            lines.append(f'        "{"/".join(rows)}",')
        lines.append("    },")
    lines.append("} }")
    target.write_text("\n".join(lines) + "\n")
    print(target.name, target.stat().st_size, "bytes")


def main():
    write(ASSETS / "hero_voxels.lua", "The hero in voxels (plan 0305)", POSES)
    write(ASSETS / "hero_wrestler.lua", "The hero as a wrestler, in voxels (plan 0308)", WRESTLER)


if __name__ == "__main__":
    main()
