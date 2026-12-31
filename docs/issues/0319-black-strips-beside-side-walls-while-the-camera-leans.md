---
id: 319
title: Black strips along a room's side walls grow and shrink as the phone tilts
status: resolved
symptom: Indoors, tilting the phone makes dark bands along the left and right walls widen and narrow, like shadows that dance
state_items: S012
created: 2026-12-31
updated: 2026-12-31
---

The user's report from the phone, 2026-12-31: "Shadows dancing weirdly with phone tilt", in a room of Kett's mansion (map $03).

- The cast shadows stand still: the report's recording, each picture laid flat on the floor, shows their edges in one place throughout, and
  the PC draws the report's picture alike at the same lean.
- What moved were gaps. The room kit and the older rooms modelled only the faces that look south; a side wall had a top and nothing under
  it, so a leaning camera saw the black behind the room.
- Side walls now have their faces (`wall_sides` in `love/render/kit.lua`, `side` in `love/render/stage_room.lua`): the look's own wall,
  turned and pressed flat.
- The shader took a surface's side by the resting camera, to which such a face is edge on; it now uses the leaning one's (`sun_eye`).

Seen on the PC, leaning both ways, in rooms of nine kinds of wall. The user has not said yet whether this is what they meant.
