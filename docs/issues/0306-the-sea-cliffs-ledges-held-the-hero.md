---
id: 306
title: The sea cliff's ledges held the hero
status: resolved
created: 2026-12-29
updated: 2026-12-29
---

# 0306: the sea cliff's ledges held the hero

In releases 0.2.0 to 0.2.2.

On the ivy climb over the sea (map $0F, room (5,6)) the hero could not walk from the first ledge to the strand beside it, so the marsh
cave, and the rest of the story, could not be reached. Found by the scripted play-through.

**Cause:** the hero keeps clear of water beside him (`love/world/stage_sides.lua`). A ledge in the ivy is a `perch`, hung seven
storeys over the shore; the sea below it counted as water beside him.

**Fix:** nobody on a perch is ashore. `love/app/clear_ways_selftest.lua` walks all outdoor ground half a cell at a time, with and without
keeping clear: the ledge was the only place cut off.
