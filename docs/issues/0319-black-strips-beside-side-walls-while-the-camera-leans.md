---
id: 319
title: Dark bands swing over a room's floor, and black strips beside its side walls grow and shrink, as the phone tilts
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

Seen on the PC, leaning both ways, in rooms of nine kinds of wall. It was not what the user meant.

The user, with strokes drawn over the floor from upper left to lower right: "Shadow stripes show like this on this shot, really hard to see,
they rotate super sensitively with the tilt".

- No shadow makes them. A leaning camera sees the thin lines between the floor's boards a little aslant, and without smoothed edges such a line
  steps a whole pixel here and there. The steps line up from board to board into broad dark bands, whose direction turns with the least tilt.
- Measured against the same picture drawn four times as large and shrunk, and blurred so that only broad patterns are left: at a yaw of 0.4
  degrees the bands' strength is 0.76 without and 0.14 with four samples a pixel, at 0.8 degrees 0.47 and 0.13.
- `TiltShift.SAMPLES` in `love/render/tilt_shift.lua` draws the scene with four samples, and a leaning camera always goes through that canvas.

The user, playing with it on the phone: "everything is fine". What the samples cost on a phone has not been measured.
