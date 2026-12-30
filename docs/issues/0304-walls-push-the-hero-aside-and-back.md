---
id: 304
title: Walls push the hero aside, and at their end he slides back
status: resolved
symptom: Along walls the hero's picture moves sideways and returns a moment later, again and again.
tags: love,walk
created: 2026-12-29
updated: 2026-12-29
---

Reported from play (2026-12-29): "it'd be fine if it shifted then stayed there but it doesn't".

FFA lets the hero stand half in a wall. Here walls have a body, so his picture is pushed clear of them, up to half a cell. Only the picture was moved: where
the wall ended he slid back to his place.

- `love/render/hero_hold.lua`: his picture stays where the wall pushed it and walks on from there, until something else pushes it.
- `love/app/stand_aside.lua`: indoors, where the push is half a cell, his place follows his picture, one line of the 8 px grid. Not against a wall he
  presses on, for doors and signs ask how close he comes; not onto a tile with a script, nor one that carries him.
- Walking along a wall's face, the end of that wall no longer pushes him, and indoors he has no pixel of air beside a wall, which moved him by one at each.

Measured with a random walk of 660,000 steps through 561 rooms: of what moved his picture across his way, 5.9 pixels in 1000 steps went back, before 27.1; steps
that moved it more than 2.3 pixels at once: 3, before 2805. Creatures are still drawn as before.
