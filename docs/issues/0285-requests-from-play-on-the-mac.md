---
id: 285
title: What play on the Mac turned up on 2026-12-26
status: resolved
symptom: A list of defects and wishes from the user's own play of 0.1.2 on the Mac, kept together until each is settled.
tags: love,play,requests
created: 2026-12-26
updated: 2026-12-26
state-items:
---

Reported by the user on 2026-12-26 while playing 0.1.2 on the Mac. "Coded" means the change exists and its own check passes; it is done
when the commit that carries it is on `main`.

| # | What | State |
| --- | --- | --- |
| 1 | The ROM picker fails | done |
| 2 | Fades flicker (a recording shows the brightness going back and forth) | done, after 0.1.2 |
| 3 | The minimal HUD gets an XP bar, and hiding HP and MP while idle becomes a choice | done |
| 4 | The options have a scrollbar and submenus | done |
| 5 | Shadows flicker | done, after 0.1.2 |
| 6 | The Dark Lord disappears most of the time while he chases the hero | done, after 0.1.2 |
| 7 | The fall repeats one short piece; it should be one long waterfall | done, after 0.1.2 |
| 8 | The camera jumps at screen changes during the chase | done, after 0.1.2 |
| 9 | The hero should slide down the castle wall | done, after 0.1.2 |
| 10 | An opened chest cannot be destroyed, which FFA allows: a defect of this version, not a wish | done, after 0.1.2 |
| 11 | Story text cannot be hurried | done, after 0.1.2 |
| 12 | No way to save can be found: no key is shown, and M is no key anyone tries. Escape should lead there | done, after 0.1.2 |
| 13 | Menus point with FFA's own hand | done, after 0.1.2 |
| 14 | By a river's bend a step down moves the hero sideways and the step back up returns him, as if onto tiles nobody sees | done, after 0.1.2 |
| 15 | The same sideways jumps at both ends of bridges and on the log bridges | done, after 0.1.2 |
| 16 | The level-up windows show seams | done, after 0.1.2 |
| 17 | The shop shows what a thing does and how it compares with what is worn | done, after 0.1.2 |
| 18 | At the foot of a vine the hero is behind its leaves for the first steps | done, after 0.1.2 |
| 19 | The roots on cave walls look like worms | done, after 0.1.2 |
| 20 | An enemy up or down a ledge can be hit: height does not matter, as in FFA | done, after 0.1.2 |
| 21 | "In use" in the item list means nothing to a player: use the item from the list, or put it on a key | done, after 0.1.2 |
| 22 | In the connected world enemies should come differently from FFA, as asked before; an option chooses the faithful way or the custom one | done, after 0.1.2 |
| 23 | The hero can stand inside the wall of a log hut, at its east end, unseen | done, after 0.1.2 |
| 24 | The planks of a shop counter do not meet at its corner: the short arm has another step and height of board than the long one | done, after 0.1.2 |
| 25 | Through the doorway between two rooms of a house (recording of 16:08, Bogard's house) the hero shows as a white outline over the wall instead of just passing the door | done, see below |
| 26 | The camera stays still while the hero flies with the sword at full Will | done, after 0.1.2 |
| 27 | Flying enemies pass over walls, water and other obstacles, as in FFA | done, after 0.1.2 |
| 28 | Walking toward the doorway between the two rooms of Bogard's house, the first few steps do not move the hero: he walks in place before going through | done, see below |

## 25 and 28: the far doorway

Seen on HEAD from save 05 of the scripted player with Bogard's flag 01.4 cleared: hear him out, `right:64`, then `up` step by step, and `down` again.
His position moves a pixel each tick; the drawing did not follow it, in either direction. From z 17.34 to 16.34 (16 ticks) the hero was held
before the far wall, and from there to the room's edge at 16.0 he was drawn where he stood, inside the wall, so that only his outline showed.

Cause: `IndoorPlace.position` (`love/render/indoor_place.lua`) knew far doorways in rooms of the dungeon kit only, so the back door of a
hand-designed room was a wall to it. In the kit's rooms the same steps were shown, but 26 of them as a quarter of a cell, nearly in place too.

Fix: `love/render/doorway.lua` owns the way through a far door of either kind of room. Each step shows as half a step up the passage, the
arch hides what has gone under it, who is farther in is behind, and the passage has a floor. Looked at in Bogard's house and in the ice cave
of 0270 in both directions. The ways out in the side walls and the near wall are open gaps and never had this.
