---
id: 299
title: Three looks of the hero
status: planned
created: 2026-12-26
state_items: S017
---

# 0299: Three looks of the hero

Settled on 2026-12-26: the hero's Game Boy look is liked where he faces down, the side view confuses, and the look of a later remake is liked too. One row in
Options, "Hero", chooses among three:

1. Vanilla: exactly as he is now.
2. Reimagined: vanilla from the front and the back; from the side a new head, built as the game builds the side heads of its other people and wearing his
   own spiky black hair and colours. Whole pixels. Body, arms, feet, shield and weapon places stay vanilla's. Narrow eye, hair low over it, a sharp
   profile; never a round, open, big-eyed face.
3. 2006: the look of the remake of that year: red spiky hair, light skin, more colours and softer shading. The project's own drawing. A picture of that game is a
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
