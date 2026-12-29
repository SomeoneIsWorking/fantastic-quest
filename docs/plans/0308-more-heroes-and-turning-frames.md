---
id: 308
title: More looks of the hero, and frames between his four ways
status: done
created: 2026-12-29
---

# 0308: More looks of the hero, and frames between his four ways

Asked for on 2026-12-29: "a few more Sumo variants, use your imagination", and "turning frames especially for spinning attack and such".

- A few more looks in Options, Picture, Hero, each a character of its own and still Sumo: drawn over FFA's poses as the others are
  (`love/render/hero_looks.lua`), so that steps, weapons and hits know nothing of them.
- FFA has four ways to face. Pictures for the four between them show for a moment when he turns, and through the whole of a spin.
  The voxel hero has them from any side; the flat looks need them drawn.
- The rules keep to the four ways: only the picture turns.

## Built, 2026-12-29

- Knight, Ninja and Chocobo suit: heads and inks drawn over FFA's poses (`love/render/hero_costumes.lua`, `love/assets/hero_costumes.lua`).
  Wrestler: a second model in voxels, bare, in a belt and with a topknot (`tools/build_hero_voxels.py`).
- The ways between are drawn in `love/assets/hero_turns.lua`, one set for standing and one for the spin; the costumes dress them, Pip has his
  own and the voxels turn. `love/app/hero_turn.lua` says when they show: 3 ticks in a quarter turn, 2 and 2 right round, and in a spin
  whenever the sword is between two ways.
- A Moogle, a mount, a script's poses and a hit have none.
- Seen in the game: the wrestler's spin, his body going round with the sword. The other looks were looked at pose by pose outside it.
