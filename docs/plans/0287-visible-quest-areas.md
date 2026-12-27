---
id: 287
title: The player sees a quest area's border, for leaving it cancels the quest
status: done
created: 2026-12-26
state_items: S007
---

# 0287: Visible quest areas

## What the user said

- 2026-12-26: a quest area should be visible, so that the player knows that leaving it cancels the quest. That is what leaving the screen does in the
  original, and this world has no screens to tell by. Asked for months ago and not recorded then.
- In the connected world enemies should also come another way than in FFA, with an option for the faithful way (2026-12-26, issue 0285 entry 22). The option
  exists: Enemies, "Come back" or "As in FFA" (issue 0159).

## Design

- An area shows its border exactly while leaving would lose something: its story waits for all its enemies, it is not finished, and the player is in it.
- That is the rule the game already has for a quest area (`Scripts.runs_story`, the area's state), with no list by hand.
- The rules stay: leaving is always possible, cancels and starts the area over; finishing takes the border away at once. An ordinary area shows none.
- It is in both settings of Enemies, for leaving cancels in both.
- It reads as a warning, not as a wall, and hides no ground, enemy or hero.

## What it became (2026-12-27)

- A dashed line of light lies on the ground wherever one can step out, with a glow fading into the area; it is brighter near the hero, and the dashes run.
  It follows cliffs, water and bridges, lies before a door in the far wall, and marks only an open door: a shut one lets nobody out.
- An exit reached by a tile's script counts only while that tile bears it, as in play: stairs that come after a boss show no mark before.
- It goes with the last enemy, and on leaving. It is asked for again four times a second.
- FFA has no small notice that would fit a cancelled quest (it has the dialogue window, which stops the game), so there is none.
- `love/app/quest_border_selftest.lua` visits all 33 areas: 23 show their ways out with their enemies there. Three have no way out during the fight:
  00(15,2), an islet only a boat leaves; 01(6,7), an arena without a door; 01(1,4), whose stairs come afterwards.
- Seven had no enemies on a plain visit, for the story brings them later or its flags are missing: 01(0,0), 0F(5,0), 0F(1,5), 03(4,1), 0A(3,5), 0A(2,6)
  and 0A(2,7). The same rule shows their border once enemies are there; nobody has seen that in play.
- Doubtful: in 01(0,5) the way out by the vine is a single short dash beside it, easy to miss.
- Pictures: `tools/capture_scene.py quest-MAP-X-Y`, for example `quest-00-13-10`.

## The areas

A script for "all enemies beaten" that does something makes a quest area. There are 33 among the 954 built rooms:

| Kind | How many | Rooms, as map(x,y) |
| --- | --- | --- |
| A boss, or a fight the story starts | 20 | 01: (0,0) (3,0) (4,3) (4,4) (0,5) (1,7) (4,7) (6,7); 03(4,1); 04(6,0); 08(0,1); 0D(3,7); 0E: (0,2) (3,4); 0F: (4,0) (5,0) (3,4) (5,4) (1,5) (7,7) |
| A chest, in some of them with a door that opens | 8 | 00: (13,10) (15,2); 03(2,7); 05(5,3); 08(0,5); 09(1,1); 0B(0,2); 0C(1,7) |
| Two tiles of the floor or wall change | 3 | 0A: (3,5) (2,6) (2,7) |
| Talk and a story flag | 1 | 01(1,4) |
| The music stops and a story flag is set | 1 | 00(9,8) |

## Not decided

How ordinary enemies appear stays as it is. Only the room the hero stands in has enemies; the next room's appear when he crosses the border, in view
where one place holds several rooms: at 445 borders one can walk across (324 of them on the open land). Nothing changes there unless the user asks.
