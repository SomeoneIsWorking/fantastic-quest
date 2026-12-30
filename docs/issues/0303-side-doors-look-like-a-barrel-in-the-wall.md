---
id: 303
title: Side doors look like a barrel lying in the wall
status: resolved
created: 2026-12-27
updated: 2026-12-30
symptom: The shut east door of Lee's room in Kett's mansion does not read as a door; it looks tipped over in the wall.
state_items: S017
---

# 0303: Side doors look like a barrel lying in the wall

Sent from play (2026-12-27) as a picture of the shut east door in the room with the wooden floor; the user found it strange and confirmed that the door is meant,
not the figure beside it. Recorded and left on their word: nothing is started.

Not yet traced in the code; from the pictures only: FFA draws a side door as its front door turned on its side, and so does this game. Beside a back wall seen
from the front, with its height, the turned arch and handles look tipped over.

## Fixed

`love/render/kit_doors.lua` no longer lays the front door on its side. A shut side door is two leaves standing in the gap of the wall between stone
posts, seen from above on their edge, with iron round them and a handle on each towards the room: the same language as the gate in the near wall.
Behind it the way is dark. Looked at in Kett's mansion ($03 (5,1)) in both colourings, leaning too, and in Medusa's cave.
