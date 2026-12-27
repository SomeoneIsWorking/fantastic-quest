---
id: 293
title: Who sleeps lies wrongly in the bed
status: fixed
created: 2026-12-26
state_items: S017
---

# 0293: Who sleeps lies wrongly in the bed

Reported from play (2026-12-26), in two steps. The hero lies in bed and a short white line shows on the blue blanket: the outline drawn for a
figure hidden behind something. It is not wanted under a bed's cover. And he lies wrongly: his whole upper body is on top of the blanket in the
middle of the bed, only his feet under its lower fold. His head belongs on the pillow and his body under the cover.

To do:

- One property of beds, where the pillow is and where the cover begins, for every bed whichever way it stands, for the hero and all who sleep.
  Only the head shows, and nothing of the outline.
- The rules stay: where he counts as standing, waking, stepping out. Getting in and out must not jump in an ugly way, and he does not lie there
  while FFA shows him standing beside the bed. Look at the pose FFA has for it.
- Behind walls and trees the outline stays. Look at other covers meant to hide: the minecart, the boat, plants, water.
- Pictures of each kind of bed, before and after.

## What was done

FFA has no sleeping picture for a bed: whoever steps on its foot stands there, over the blanket. That cell is what counts as in bed, and no rule
of it changed. `BedPlace` (`love/render/bed_place.lua`) moves the picture alone: over the first 0.4 of a cell the figure slides up to the pillow and turns on
its back, and what lies past the cover's fold is left out. Where the cover begins is `StageFurniture.BED`, which the bed's own drawing uses, so it holds
for every bed of the game (all of them point north) and for all who step on one. In a leap or a blow he stands. In or beside a bed there is no outline and
under the cover no shadow.

`love/render/bed_place_selftest.lua` goes in from the end and from both sides: no jump, and the cover under the chin. Seen in Kett's mansion 03(3,0) from
the end and in the family's house 03(0,1) across it.

The other covers: the minecart is a picture of its own that has the hero in it, the raft carries him on top, and grass hides less than the outline
needs. Behind trees, rock and walls the outline is as before.
