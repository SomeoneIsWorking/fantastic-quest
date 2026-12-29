# 0311: the floor showed through tables and stools as the camera leaned

**Status:** open. The repair is written (2026-12-29) and has not been run yet. In releases up to 0.4.0.

Seen by the user on the phone in the house where the hero wakes: with the camera leaning steeper, the near half of the round table and both stools went
dark and their feet showed through.

What one walks before or behind counts in depth as a sheet, upright on a line across its foot and flat on the ground before it
(`love/render/standing_depth.lua`). The flat part was laid down for the camera at rest. A steeper one meets the ground nearer to the thing, so that part
sank under the floor. The shader now moves it by how much the camera leans (`StandingDepth.LAID`, `Projection.steeper`). It holds for everything drawn
that way, trees and statues too. `love/render/standing_depth_selftest.lua` asks it for a table and a stool at every lean the camera can take.

To do: run that test, and look at the same room with the camera leaning each way.
