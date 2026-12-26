#!/usr/bin/env python3
"""Draws the title page's logo and writes it to love/render/title_logo.lua: uv run --no-project --with resvg-py --with pillow python packaging/make_logo.py

FANTASTIC over QUEST in the icon's flared capitals, its sword between the large F and Q, in the four shades of the page.
"""

from __future__ import annotations

import argparse
import io
from pathlib import Path

import resvg_py
from make_icons import F, Q
from PIL import Image

OUT = Path(__file__).resolve().parents[1] / "love" / "render" / "title_logo.lua"
WIDE, HIGH = 160, 72
FINE = 8
#: Paper, light, dark and ink, as the rows spell the shades 0 to 3.
SHADES = " .o#"

# Capitals beside the icon's F and Q, 100 wide and 200 high as they are.
CAPITALS = {
    "A": "M34 0 H66 L92 176 Q94 192 102 200 H62 Q68 192 66 178 L63 150 H37 L34 178 Q32 192 38 200 H-2 Q6 192 8 176Z M50 36 L39 122 H61Z",
    "N": "M0 0 H34 L68 112 V24 Q68 8 58 0 H100 Q92 8 92 24 V200 H70 L32 80 V176 Q32 192 42 200 H0 Q8 192 8 176 V24 Q8 8 0 0Z",
    "T": "M2 -4 Q50 6 98 -4 Q100 20 96 48 Q88 26 66 24 V176 Q66 192 78 200 H22 Q34 192 34 176 V24 Q12 26 4 48 Q0 20 2 -4Z",
    "S": ("M86 4 Q92 30 88 58 Q80 24 54 22 Q32 22 32 46 Q32 66 62 88 Q98 112 98 148 Q98 200 48 200 Q26 200 8 194 Q0 168 6 136 "
          "Q16 180 46 182 Q70 182 70 156 Q70 134 40 114 Q4 90 4 50 Q4 -2 52 0 Q72 0 86 4Z"),
    "I": "M14 0 H86 Q68 8 68 24 V176 Q68 192 86 200 H14 Q32 192 32 176 V24 Q32 8 14 0Z",
    "C": ("M90 6 Q98 32 94 62 Q84 22 62 22 Q30 26 30 100 Q30 176 62 180 Q84 178 94 140 Q100 168 92 194 Q76 200 56 200 "
          "Q0 200 0 100 Q0 0 56 0 Q78 0 90 6Z"),
    "U": "M0 0 H46 Q36 8 36 24 V140 Q36 178 54 178 Q72 176 72 140 V24 Q72 8 62 0 H102 Q94 8 94 24 V140 Q94 200 50 200 Q8 200 8 140 V24 Q8 8 0 0Z",
    "E": ("M0 0 Q50 6 92 -4 Q94 20 90 46 Q78 22 38 24 V86 Q56 88 68 70 V126 Q56 106 38 108 V176 Q78 180 94 148 Q96 180 92 204 "
          "Q50 194 0 200 Q10 192 10 176 V24 Q10 8 0 0Z"),
}

SWORD = """
       ###
      #  .#
     #  ..o#
      #.oo#
       ###
       #.#
       #o#
       #.#
       #o#
  ##   #.#   ##
 #..###...###.o#
  #oo..#o#..oo#
   ####ooo####
      ##o##
      # .o#
      # .o#
      # .o#
      # .o#
      # .o#
      # .o#
      # .o#
      # .o#
      # .o#
      # .o#
      # .o#
      # .o#
      # .o#
      # .o#
      # .o#
      # .o#
      # .o#
      # .o#
      # .o#
       #.o#
       #o#
       #o#
        #
        #
""".strip("\n").splitlines()


def placed() -> list[tuple[str, float, float, float, float]]:
    """Every letter as its shape, left, top, width and height in the logo's pixels."""
    letters = [(F, 2, 3, 30, 65), (Q, 58, 34, 27, 32)]
    left = 34.0
    for name in "ANTASTIC":
        wide = 9 if name == "I" else 14
        shape_wide = 14 if name == "I" else wide
        letters.append((CAPITALS[name], left - (shape_wide - wide) / 2, 3, shape_wide, 25))
        left += wide + 2
    left = 94.0
    for name in "UEST":
        letters.append((CAPITALS[name], left, 38, 14, 28))
        left += 16
    return letters


def covered(shape: str, x: float, y: float, wide: float, high: float) -> set[tuple[int, int]]:
    """The pixels at least half inside the letter."""
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {WIDE} {HIGH}"><path d="{shape}" fill-rule="evenodd" '
           f'transform="translate({x} {y}) scale({wide / 100} {high / 200})"/></svg>')
    fine = Image.open(io.BytesIO(bytes(resvg_py.svg_to_bytes(svg_string=svg, width=WIDE * FINE, height=HIGH * FINE))))
    alpha = fine.convert("RGBA").getchannel("A").resize((WIDE, HIGH), Image.Resampling.BOX)
    return {(i % WIDE, i // WIDE) for i, value in enumerate(alpha.tobytes()) if value >= 128}


def draw() -> list[str]:
    page = [[0] * WIDE for _ in range(HIGH)]
    for shape, x, y, wide, high in placed():
        inside = covered(shape, x, y, wide, high)
        core = {(px, py) for px, py in inside if all(at in inside for at in ((px + 1, py), (px - 1, py), (px, py + 1), (px, py - 1)))}
        # The light falls from the left on every upright stroke.
        left = {(px, py) for px, py in core if (px - 1, py) not in core and (px + 1, py) in core}
        for px, py in inside:
            upright = any(all((px, py + up + step) in left for step in range(4)) for up in range(-3, 1))
            page[py][px] = 3 if (px, py) not in core else 1 if upright else 2
    for y, row in enumerate(SWORD):
        for x, mark in enumerate(row):
            if mark != " " or "#" in row[:x] and "#" in row[x:]:
                page[31 + y][37 + x] = SHADES.index(mark)
    return ["".join(SHADES[shade] for shade in row) for row in page]


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.parse_args()
    rows = "".join(f'    "{row}",\n' for row in draw())
    OUT.write_text('-- The logo of the title page, one letter to a pixel: paper " ", light ".", dark "o" and ink "#". Drawn by packaging/make_logo.py.\n'
                   f"return {{\n{rows}}}\n")


if __name__ == "__main__":
    main()
