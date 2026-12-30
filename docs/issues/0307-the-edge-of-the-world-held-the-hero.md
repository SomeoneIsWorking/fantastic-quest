---
id: 307
title: The edge of the world held the hero
status: resolved
created: 2026-12-29
updated: 2026-12-29
---

# 0307: the edge of the world held the hero

In releases 0.2.0 to 0.2.2.

On foot the hero could not walk over the east or west edge of the round overworld, which the way to the Kraken's cave needs. Found by
the scripted play-through at chapter 40.

**Cause:** the hero keeps clear of water beside him (`love/world/stage_sides.lua`), and past the edge of the map the stage holds only the
sea it draws there. What is walked on lies on the other side.

**Fix:** what is beside him is asked through `Stage:cell_beyond`, which knows the other side. `love/app/clear_ways_selftest.lua` crosses
the edges now, and fails on the old code.
