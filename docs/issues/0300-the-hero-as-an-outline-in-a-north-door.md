---
id: 300
title: The hero is an outline in a north door again
status: open
symptom: Going north through a door beside its middle, the hero shows for about 0.4 s as a white outline over the wall between the rooms. In a room a white line crosses who stands before him.
tags: love,render,S010
created: 2026-12-27
updated: 2026-12-27
state-items: S010
---

Seen in the films of the 0.2.1 packages, 03(4,1) to 03(4,0) at x = 44.5; 0.2.0 has it too. Row 25 of issue 0285 fixed the same for the middle of the door.

- While the camera slides, he stands in the next room's lower wall, whose doorway the stage draws over him, and `SpriteGpu:draw_behind` marks him.
- That outline is drawn after all figures, so it also shows through a creature or the companion who stands half a cell before him.
