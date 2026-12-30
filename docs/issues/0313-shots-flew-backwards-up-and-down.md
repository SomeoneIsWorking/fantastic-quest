---
id: 313
title: Monsters' shots and blows went backwards when facing up or down
status: resolved
symptom: A monster facing up or down shot out of its own back; the arrow, trident or fireball pointed one way and flew the other.
state_items: S010
created: 2026-12-30
updated: 2026-12-30
---

# 0313: shots flew backwards up and down

The user had seen enemies' projectiles backwards.

- `NpcProjectile`'s turn of the shot's vector (rotateVector 09:41AD) had north and south exchanged since the first port of the shots. The
  picture was right, so a shot fired up pointed up and flew down. Left and right were right. The same turn places a swung
  weapon (types with flags $60) and a companion's attacks ($38, $3A), so those landed behind whoever struck, too.
- A swung weapon kept the picture of the way its owner faced when the swing began. FFA turns it with its owner (09:4087).
- A shot aimed at the hero (flags $72) from the lowest line of a room counted its shooter at the top of the next room, and flew
  away from the hero. The shooter now counts in its own room (`Playfield.source_of`), and the hero from there.

`love/game/npc_projectile_selftest.lua` fires every type in all four directions and compares the flight with the picture; the
older checks fired only to the right.
