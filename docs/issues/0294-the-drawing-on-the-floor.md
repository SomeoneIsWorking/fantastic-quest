---
id: 294
title: The drawing on the floor of Lee's room
status: fixed
created: 2026-12-26
updated: 2026-12-27
state_items: S017
---

# 0294: The drawing on the floor of Lee's room

Reported from play (2026-12-26): the chalk drawing on the floor of Lee's room, 03(4,1) in Kett's mansion, and later (2026-12-27) the lids of the coffins in
the same room, carried signs that are not wanted. The drawing on the floor was changed, and every room, wall, window and spell was looked through for more.

## What FFA has there

Read from the ROM's own pixels (USA):

- Lee's room has a bare floor of stone with a carpet at its south door, and bare walls. So have the other rooms with a chalk drawing: 03(5,7), 03(2,3), 03(2,7),
  05(4,2) and 06(3,3). The drawing was this game's own dressing.
- No room of FFA has coffins along a wall. Its coffin (metatile $44, and the lid $6A: 02(3,6), 03(2,7), 05(3,1), 06(2,4)) has a notched wedge on the lid.
  None of its pictures has a cross on a coffin, a grave or anything else.
- The great magic circle ($48, $49, $58, $59, 25 rooms) is a ring on black with four bright points toward the corners, a smaller one each way behind
  them, a square and an eye in the middle.

## What changed

- The chalk drawing and the coffins along the walls are gone from every room, since FFA has neither: the original decides what these rooms hold.
- The great circle is drawn after FFA's picture.
- FFA's own lying coffins have its wedge on the lid.
- Arrow slits have no crossbar. One painted sign of `Hung.glyphs` and three of the glowing ones of `Hung.runes` were too close to real ones and are plain
  strokes now.
- Looked at and left: the compass of eight points, the moon and the tree in the floors, the sky chart, the eye on banners, the window with the tree, FFA's
  star of map 01, the shelves of the dead, and the spells, whose stars have four and eight rays.

## Asked for besides (2026-12-27)

- The old drawing is out of the git history since 2026-12-27: every commit from 2026-12-23 on has a new ID, its circle is empty inside, and authors, dates, files
  and releases are as before. The history before that is a bundle in `env-assets/history`. A branch made before it (the local `fan-play`) still holds the old commits
  and must not be pushed or merged.
- 0.2.2 is out since 2026-12-27, and AppImages of 0.1.2 and 0.2.1 updated to it from the public page.
- Still open, not carried out on 2026-12-27: the releases 0.1.0, 0.1.1, 0.1.2, 0.2.0 and 0.2.1, whose packages still have the old drawing, are deleted without their tags. Their notes are in
  `docs/old-releases.md`, their files in `env-assets/old-releases`, checked against the page's digests. After it: 0.2.2 is still the latest, old AppImages find it, no
  link leads nowhere.
