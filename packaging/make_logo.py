#!/usr/bin/env python3
"""Draws the product's name as a picture, icons/logo.png: uv run --no-project --with resvg-py --with pillow python packaging/make_logo.py

The project's own drawing: the flared gold capitals of the icon (make_icons.py), with its sword and star beside the second word.
"""

from __future__ import annotations

from make_icons import F, OUT, Q, SWORD, letter, render, star

# As F and Q: 200 high, and as wide as said beside them.
LETTERS = {
    "F": (F, 80),
    "Q": (Q, 114),
    "A": ("M34 -2 Q50 3 66 -2 Q74 70 94 176 Q98 194 108 200 Q88 196 64 201 Q75 190 72 172 L67 138 L33 138 L28 172 Q25 190 36 201 Q16 197 -4 200 "
          "Q6 194 10 176 Q30 70 34 -2Z M50 44 L37 119 L63 119Z", 104),
    "N": ("M-4 0 Q14 6 30 -2 L77 132 L77 26 Q76 8 66 0 Q84 4 106 0 Q95 8 95 26 L96 205 Q86 201 78 195 L28 62 L28 174 Q28 192 40 201 "
          "Q18 196 -4 201 Q9 192 9 174 L9 22 Q7 8 -4 0Z", 104),
    "T": ("M-2 4 Q4 -4 8 -6 Q50 6 92 -6 Q98 0 102 4 Q98 22 94 42 Q86 22 62 20 L62 174 Q63 192 74 201 Q50 196 26 201 Q37 192 38 174 L38 20 "
          "Q14 22 6 42 Q2 22 -2 4Z", 100),
    "S": ("M92 -4 Q90 24 92 48 Q80 18 54 17 Q30 18 30 44 Q32 64 60 84 Q98 108 97 146 Q94 200 48 203 Q28 203 14 194 Q8 198 4 204 "
          "Q6 170 2 144 Q16 184 48 185 Q74 184 74 156 Q73 134 44 114 Q6 90 7 52 Q10 2 54 -3 Q70 -3 80 6 Q88 2 92 -4Z", 98),
    "I": ("M-2 0 Q22 6 46 0 Q35 10 34 26 L34 174 Q35 192 46 201 Q22 196 -2 201 Q9 192 10 174 L10 26 Q9 10 -2 0Z", 44),
    "C": ("M94 -4 Q92 24 94 52 Q80 18 58 17 Q26 20 25 98 Q27 180 60 183 Q82 182 98 150 Q98 176 92 192 Q76 203 54 203 Q3 200 1 100 "
          "Q3 2 52 -3 Q70 -3 82 6 Q90 2 94 -4Z", 98),
    "U": ("M-4 0 Q18 6 42 0 Q31 8 31 26 L31 146 Q33 182 54 183 Q76 182 77 146 L77 26 Q77 8 66 0 Q86 5 106 0 Q95 8 95 26 L95 148 "
          "Q92 202 50 203 Q10 202 8 148 L8 26 Q8 8 -4 0Z", 104),
    "E": ("M-2 0 Q44 8 88 -4 Q85 14 78 32 Q62 20 32 21 L32 84 Q50 86 64 76 Q62 94 59 110 Q48 101 32 102 L32 180 Q66 184 90 156 "
          "Q92 180 86 201 Q44 196 -2 201 Q9 190 10 174 L10 26 Q9 10 -2 0Z", 90),
}
GAP = 13


def word(text: str, x: float, y: float, scale: float) -> tuple[str, float]:
    drawn = ""
    for character in text:
        shape, wide = LETTERS[character]
        drawn += letter(shape, x, y, scale, scale)
        x += (wide + GAP) * scale
    return drawn, x


def main() -> None:
    upper, _ = word("FANTASTIC", 24, 34, 0.98)
    lower, end = word("QUEST", 60, 262, 1.1)
    sword = f'<g transform="translate({end - 62:.1f} 196) scale(.74)">{SWORD}</g>'
    shine = star(end + 128, 418, 108, 34, 16)
    # The canvas of make_icons is 512 square; the name is drawn 1024 wide in it and cut to its picture.
    whole = f'<g transform="scale(.5)">{shine}{upper}{lower}{sword}</g>'
    picture = render(whole, 2560)
    picture = picture.crop(picture.getbbox())
    picture = picture.resize((1280, round(picture.height * 1280 / picture.width)))
    picture.save(OUT / "logo.png", optimize=True)
    print(picture.size)


if __name__ == "__main__":
    main()
