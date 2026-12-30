---
id: 312
title: A monster's shot stopped at the water's edge
status: resolved
symptom: Arrows, fire and the like vanished where water, a chasm or a tree stump begins, so whoever stood across a stream was safe from them.
state_items: S010
created: 2026-12-30
updated: 2026-12-30
---

# 0312: a monster's shot stopped at the water's edge

In releases up to 0.4.0.

**Cause:** creatures, the hero's weapons and the boats each move by their own collision mode of checkTileCollision (00:190F), but the shots of monsters
and bosses asked for walkable ground (issue 0166 had left that open). From 361 banks of map $00 not one shot got out over the water.

**Fix:** a shot (mode 2) flies over whatever FFA's tile leaves open to it, bit $100 at its middle, and keeps its height there (`Air.shots`,
`love/world/air.lua`). A swung weapon (mode 0) is stopped by nothing. `love/app/stand_clear_selftest.lua` shoots across.
