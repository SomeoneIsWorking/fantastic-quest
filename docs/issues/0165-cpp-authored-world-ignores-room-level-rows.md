---
id: 165
title: The C++ authored world ignores room level-rows
status: wontfix
symptom: On the AoM-drafted terrain the C++ native world puts the spawn at floor 0 instead of level 3, because AuthoredWorldGeometry::floor_below takes floors only from supports, climbs or a base of 0.
tags: cpp,world,oracle,S005
created: 2026-10-09
updated: 2026-10-09
state-items: S005
---

## Cause

`AuthoredWorldGeometry::floor_below` never reads a room's `level-row` grid. While map $00 carried
hand-authored supports the spawn's floor came from a support, which hid the gap; the AoM re-draft
removed every support and `00-map.terrain` with them.

## Proper fix

Give the C++ authored world the same per-cell floor rule as `love/world/terrain.lua`, through one
shared definition of the terrain grammar. The C++ path is a development oracle, not the product
(G001), so this is behind the LÖVE work.

2026-12-30: not to be fixed. The drafted terrain it speaks of is gone from the game: its world is the hand-designed stages and rooms (docs/plans/0188, 0192), which only the LÖVE game reads. The C++ program is an oracle for FFA's rules and has no part in where the ground lies.
