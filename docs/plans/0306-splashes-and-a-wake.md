---
id: 306
title: Splashes in puddles and a wake behind the chocobo
status: done
created: 2026-12-29
---

# 0306: Splashes in puddles and a wake behind the chocobo

Asked for on 2026-12-29: an effect when walking through puddles, and one when swimming with the chocobo. The look is left open.

- A step in a puddle throws a few drops and leaves a ring that widens and fades.
- The swimming chocobo has foam at its breast and leaves a wake of two spreading lines. Standing still, rings go out from it now and then.
- Both in FFA's pixels and in the water's own shades.

## Done, 2026-12-29

- `love/app/water_effects.lua` watches the hero's moves: a splash every half cell through a marsh pool or a dungeon's puddle, larger under a
  mount; foam, a wake and, at rest, rings for the swimming chocobo. `love/render/water_ripples.lua` draws them as pixels on the water's own
  grid, in its ramp's lightest shades, in one mesh. Nothing of it lies on a bank.
- Looked at in the game, in colour and in the Game Boy's shades: a marsh pool, a cave's puddle, a lake and a river.
- Only the hero does it; creatures and companions leave the water as it is.
