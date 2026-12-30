---
id: 311
title: The floor showed through tables and stools as the camera leaned
status: resolved
created: 2026-12-29
updated: 2026-12-29
---

# 0311: the floor showed through tables and stools as the camera leaned

In releases up to 0.4.0.

Seen by the user on the phone in the house where the hero wakes: with the camera leaning steeper, the near half of the round table and both stools went
dark and their feet showed through.

What one walks before or behind counts in depth as a sheet, upright on a line across its foot and flat on the ground before it
(`love/render/standing_depth.lua`). The flat part was laid down for the camera at rest. A steeper one meets the ground nearer to the thing, so that part
sank under the floor. The shader now moves it by how much the camera leans (`StandingDepth.LAID`, `Projection.steeper`). It holds for everything drawn
that way, trees and statues too. `love/render/standing_depth_selftest.lua` asks it for a table and a stool at every lean the camera can take.

Seen in the same room with the camera at rest and leaning each way, and in a wood on the overworld. Moving the flat part alone let the dark rim under the table top
show through in a few pixels, so the upright part moves with it.
