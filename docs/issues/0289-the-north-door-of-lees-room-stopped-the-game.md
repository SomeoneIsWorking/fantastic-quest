---
id: 289
title: The north door of Lee's room stopped the game
status: resolved
symptom: Walking north out of 03(4,1), Kett's mansion, beside the middle of the double door, the game ends with "player has no authored presentation surface".
tags: love,render,crash,S005
created: 2026-12-26
updated: 2026-12-26
state-items: S005
---

Reported from play (2026-12-26): crossing the north door of the room with the chalk circle ended the game. The same error as 0239 and 0241.

## Cause

`IndoorPlace.position` draws a sprite clear of the wall behind it, up to 1.34 cells before it. The room ahead has its doors shut until it is
entered, and a room with an exit script is left one tick after the hero crossed the line: for that tick he stands in the next room's near
wall, whose shut door pushed the sprite out of the room, where the stage has nothing. It takes both an exit script and a place beside the
middle, so most crossings went well.

Why 0239 did not find it: its question over every eighth of a cell was asked once by hand, before the push away from the far wall was
added, and stayed out of the tests.

## Fix

- `love/render/indoor_place.lua` keeps the sprite in its room at the near side too.
- `love/app/stand_clear_selftest.lua` asks at every way between all rooms of all maps, a cell deep on both sides, with the doors as they are
  before the room is entered. It fails on the old code at map 02 (10.5, 7.94).
- `Diorama.hero_anchors`: a place without a picture ends no game any more. The hero shows where he last had one and the place is told once on
  the console. The tests, the story player and the captures still stop at it.

Walked in the shipping App through the full width of every opening of maps 01-06 and 08-0F, both ways: nine places on map 03 before, none after.

The game saves by itself nowhere: whoever is thrown out loses everything since the last save.

In players' hands since 0.2.1.
