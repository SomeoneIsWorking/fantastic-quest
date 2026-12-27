---
id: 302
title: A weapon hits where it is drawn
status: planned
created: 2026-12-27
state_items: S007
---

# 0302: A weapon hits where it is drawn

Asked for on 2026-12-27: the sword's hit area should match its picture; the original's is shorter than the sword it draws.

- First measure: for each direction and frame of the swing the drawn blade against the box that hits, and where the original takes it from. The same for
  axe, sickle, spear, chain, morning star, each kind of sword and the charged attacks. List where they differ.
- The sword then hits where its blade is drawn, from the drawn shape itself and no numbers set by hand, and also everywhere the original's box did. Which
  frames hit, the damage, the waits and one hit a swing stay. Another weapon follows only where its box is shorter than its picture too.
- What else the blade touches by the same box (plants, switches, chests, walls) goes along where it makes sense. Nothing is hit through a wall or at another
  height by the longer reach, and no puzzle a weapon triggers can be skipped by it.
- Enemies' own boxes stay.
- A row in Options beside Enemies, in the same words: matching the picture (the default) or as in FFA.
- Tests in the shipping App: an enemy at the blade's tip is hit in all four directions, one a pixel past it is not, and FFA's setting is as before. A
  picture of blade and box over each other, before and after.

Comes after the looks (0292 to 0295, 0299 to 0301) and before the updater (0298).
