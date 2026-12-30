---
id: 292
title: A seam down the middle of the hero
status: resolved
created: 2026-12-26
state_items: S017
---

# 0292: A seam down the middle of the hero

Reported from play (2026-12-26, probably 0.2.0 on the Mac): a thin upright line, narrower than one of his pixels and light tan, runs down the
middle of the hero's lower half. He faces the viewer with an arm out to the left, on the grass at the west end of a log bridge.

A figure is one mesh with a quad for each inked pixel (`SpriteGeometry.build`), its corners `WorldMeshGpu` rounds on their own,
which was the first guess: neighbours might leave a gap at a scale that is no whole number, as a Retina screen gives.

The guess was wrong: neighbouring quads share their corners exactly, so they round alike. The seams of the level-up windows (0285, 16) are drawn flat
and had a cause of their own.

## What happened

The line was the front edge of the bridge's southern stake, which stood through the hero's flat figure and showed in the middle of it. That is
issue 0301, and is fixed there.
