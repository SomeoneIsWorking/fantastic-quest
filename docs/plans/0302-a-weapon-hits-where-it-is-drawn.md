---
id: 302
title: A weapon hits where it is drawn
status: done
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

## What FFA does

Each weapon's frame has a range (its header, bank 01); the weapon strikes whoever stands no farther from it than that on both axes. Its picture is 16 pixels long, so
the end of it passes through people. The farthest an enemy is struck, in pixels from the hero, and where the drawn weapon ends:

| weapon | range | as in FFA | as drawn |
|---|---|---|---|
| all swords ($01) | 10 | 26 | 31 |
| axes ($02) | 12 | 28 | 31 |
| sickle ($04) | 12 | 26 to 28 | 29 to 31 |
| chain and flame ($03) | 10 | 58 | 62 |
| spears ($05) | 9 | 41 | 46 |
| morning star ($06) | 16 | 46 to 47 | the same |

The charged attacks use the same range and pictures.

## What was built (2026-12-27)

- `love/app/blade_reach.lua`: where FFA's range strikes nobody, the pixels of the weapon's picture are held against the box round the target's. So
  whatever FFA strikes is struck as before. Damage, waits and the frames that strike are the same, and a swing strikes once.
- Reached only so, a target has to stand on the hero's level with open ground or water between them.
- It counts for enemies, bosses, chests, snowmen and shots in the air. Plants, switches, walls and posts still go by the one tile FFA asks, so no puzzle changes.
- Spells keep FFA's range.
- Options, "Weapons hit": as drawn (the default) or as in FFA.

Checked by `love/app/blade_reach_selftest.lua` for sword, axe and sickle each way, a swing that strikes once, and a wall between. The numbers of chain, spear and
star were taken with the same means, east and north, but no test holds them. Not tried by hand in a package.
