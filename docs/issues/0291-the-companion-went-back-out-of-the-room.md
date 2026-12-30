---
id: 291
title: The companion went back out of the room
status: resolved
symptom: After the hero goes through a doorway, west or north above all, the girl sometimes does not come along.
tags: love,companion,S010
created: 2026-12-26
updated: 2026-12-26
state-items: S010
---

Reported from play (2026-12-26) in Kett's mansion, on one try and not on the next.

## What happened

She always came along: on entering a room a companion stands where the hero does (03:4C38), however far behind it was. In the doorway her next
steps are drawn by lot, and nothing held her in the room. When the lot said back, she walked out into the room just left, which is not shown.
Or she stopped on the line of the lower doorway, which is the next room's, and was not drawn. On maps 02 and 04 that was 15 of 153 crossings.

FFA stops an object's step at its picture's edge (04:400E). `NpcMotion` and, on ice, `NpcSlide` had that, but flag $40, which companions
carry, lets one half out, and here that half is in the next room, whose own edges are far away. Where rooms join the flag now counts for nothing, for enemies too, who
could leave a room and so never be beaten, and who stands past the edge already goes no farther. `Diorama.jump_anchors` draws who stands on
a room's lower edge in that room.

`love/app/companion_passages_selftest.lua` walks every open way of the mansion with her, twice each, and watches four seconds of steps.
The same walk was done once over all maps, two to four tries at each opening: she stays in every one.
Loads through stairs, doors, warps and falls put her at the hero's side by the same `Follower.enter_room`; all 355 of them were gone through once
with her, four seconds each. After the stairs from 0D(7,3) she stopped on the clearing's lower edge and was not drawn: `Diorama.jump_anchors`
gave that edge to its room indoors only, and now does outdoors too. A save brings her back the same way.
Rooms 0F(1,4), 01(1,4) and 03(3,0) take a companion away by their own scripts.

In players' hands since 0.2.1.
