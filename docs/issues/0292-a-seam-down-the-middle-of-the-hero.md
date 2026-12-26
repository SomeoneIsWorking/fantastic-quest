---
id: 292
title: A seam down the middle of the hero
status: open
created: 2026-12-26
state_items: S017
---

# 0292: A seam down the middle of the hero

Reported from play (2026-12-26, probably 0.2.0 on the Mac): a thin upright line, narrower than one of his pixels and light tan, runs down the
middle of the hero's lower half. He faces the viewer with an arm out to the left, on the grass at the west end of a log bridge.

Not reproduced yet. A figure is one mesh with a quad for each inked pixel (`SpriteGeometry.build`), its corners `WorldMeshGpu` rounds on their own:
two neighbours may leave a gap at a scale that is no whole number, as a Retina screen gives. That is a guess.

To do: show it at such sizes, places between pixels and several poses; make a gap impossible for every figure and thing; see whether the
seams of the level-up windows (0285, 16) had the same cause; a test over scales and places.
