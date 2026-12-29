---
id: 299
title: Three looks of the hero
status: done
created: 2026-12-26
state_items: S017
---

# 0299: Three looks of the hero

Settled on 2026-12-26: the hero's Game Boy look is liked where he faces down, the side view confuses, and the look of a later remake is liked too. One row in
Options, "Hero", chooses among three:

1. Vanilla: exactly as he is now.
2. Reimagined: vanilla's own sprite, changed only around the eyes in the side poses, so that the face reads like the edit described below. Hair and its
   outline, the back of the head, jaw, body, arms, shield, feet and size stay vanilla's to the pixel; front and back stay as they are.
3. Pip, first called 2006: the look of the remake of that year: red spiky hair, light skin, more colours and softer shading. The project's own drawing. A picture of that game is a
   reference to look at: nothing is taken from it and it stays out of git.

- All three share the walk's steps, the places where weapons join and the hits. Every pose exists in each: walking, each weapon, hurt, asleep, falling, in the
  cart, on the chocobo, and the statuses, Dark above all, which has to read. A release has no pose that falls back to vanilla.
- The change shows at once, with him beside the row where the menu has room. Reimagined becomes the default once it is approved.
- Vanilla's pixels are the ROM's: what is made of them is put together while the game runs. None of the ROM's art goes into git.
- First a sheet for judging: the three in rows, front, both sides and back, standing and walking, one attack, at play size on grass and on a dark floor, and
  enlarged. The other poses after that.

Verdict on the first sheet (2026-12-27): 2006 is not much like that game's hero but will do, and stays as drawn. A Reimagined with a new head made out of the front
view was strongly disliked: it changed his design and made him small and childish. The eyes were the only complaint, seen in the blow to the left. A second
idea, of which its author is unsure: double the pixels and thin the dark round the eyes at that size. The second sheet shows vanilla, two edits in whole
pixels and one in quarter pixels, for standing, a step and a blow; the other poses wait for the choice.

Verdict on the second sheet (2026-12-27): all edits of vanilla's side face are out, quarter pixels too. Touching up that face is a dead end. The new idea is to draw
the side view as the game does those of two others, Bogard (NPC $79) and the man in black with the cloak (NPC $BE, `gfxNpcLastGuy`).

How the game builds their side heads, and most of its people's:

- The face stands at the front edge, 4 or 5 pixels wide behind a straight dark line for the profile. There is no nose; a row of dark pixels is the jaw.
- The eye is one hook: a brow 3 pixels long that runs back into the hair, one dark pixel under its front end. One light pixel stays open before it and
  joins forehead and cheek. Vanilla's hero has that pixel dark, so his brow reaches the profile and reads as a mustache.
- Under the eye come one or two light rows and then the jaw, with no other marks but one brown pixel at its corner.
- The hair is the biggest mass, reaches past the face in front, by a flat forelock (Bogard) or by strands with a gap before the face (the man in black),
  and trails behind. In the step the head sinks a row, and the hair and cloak spread to the back.

The third sheet has two heads made so: hanging strands, and a jutting forelock over the brown fringe he has in front.

Verdict on the third sheet (2026-12-27): the strands look like a girl's, and no head is to be drawn anew at all. The face opening of the forelock head is liked, with the eye's dark
line shortened, as edited by hand in the step: the brown band above, clear skin, a brow of two pixels with one dark pixel under its front end, an open light
pixel before it, nothing dark lying low across the face. The original's own pixels are to be changed around the eyes until they read like that.

Verdict on the fourth sheet (2026-12-27): the band stays where vanilla has it. With band and eyes a pixel higher he looked wrong.

Built on 2026-12-27:

- `love/render/hero_looks.lua` makes a look's pose set out of the ROM's when it is first asked for. Reimagined changes four to six pixels of the side face in
  standing, the step, three swings and the cart; hurt and down read well and stay, front and back too. In the blow the eye's lower pixel meets the
  raised arm's outline: keeping it clear would take pixels outside the face.
- `love/assets/hero_2006.lua` holds the project's drawing in sixteen inks for every pose of his. A Moogle and a chocobo are FFA's in all three.
- Each ink has one of FFA's shades, used in the Game Boy's colours, in Dark, and while he is struck or cannot be hurt.
- Options, Picture, "Hero"; Reimagined is the default. He stands beside the row, from the front and the side, where the screen has room.
- The companions keep FFA's three colours and look flatter beside the hero of 2006.

Verdict on 2026-12-29: that Reimagined is deleted. The new one is vanilla's sprite at twice the fineness with the eyes changed slightly, so that they no longer look like a
mustache, and compared with the front view. 2006 is called Pip, for he looks like a pipsqueak.

- Of six side eyes drawn at half a pixel, the one liked is a thin brow, half a pixel high, that ends short of the profile, with the eye under its front end. It
  is what the front view has: a flat line with the eye hanging from it. Two of FFA's pixels are split in four for it, a few more where a hand or
  the cart's rim comes right below. Everything else is vanilla's to the pixel.
- A pose may hold split pixels (`fine`, `love/render/sprite_geometry.lua`), so no picture is drawn with four times the pixels for the sake of an eye.
- A setting saved as "2006" is read as Pip. The project's file is `love/assets/hero_pip.lua`.
