---
id: 301
title: A post and the hero run through each other
status: resolved
symptom: A wooden post beside a bridge shows its lit top and parts of its shaft in front of the hero, while he covers the rest of it.
tags: love,render,S006
created: 2026-12-27
---

Reported from a picture of the hero sheet (2026-12-27), where a figure was set beside the post at the bridge near cell (57,60), perhaps on a spot nobody can
stand on.

To find out in the shipping App: whether the hero, a companion or an enemy gets that close to a post, from every side, pushed back, in a blow, on the
chain, stepping off the bridge. If so a flat figure is wholly before or wholly behind a thing with depth, by where its feet stand: posts, stumps, rocks,
statues, signs, furniture, door frames, and the outline of who is hidden. If not, the tools that make pictures set figures only where the game lets
them stand. Issue 0300 may share the cause.

## What happened

A figure is a flat sheet through its feet and a post a body with depth, so whoever stood on the post's own row ran through it. The spot in the picture
is one the hero can stand on, and it was no rare case: a scan of every spot a step leads to found it on map 00 at trees (473 cells), palms (238), bushes
(237), marsh leaves (178), boulders (156), crystals (105) and posts (42), and indoors at blocks (798), trees (625), pots (307), statues (194) and more.

`StandingDepth.stand` (`love/render/standing_depth.lua`) now gives such a thing one line across its foot in depth, and `StandingDepth.settle` puts a
figure's feet on the pixel lines between: he is wholly before it or wholly behind it. Only depth changes, neither the picture nor the shadows: all 68
sheets of dungeon rooms and three views of the land are the same as before but for what moves by the clock.

The scan finds none of those kinds any more. What still crosses is meant to, or looks right in close pictures: rock faces, stairs and side doors one walks
into, beds (issue 0293), and what is low enough to step over, as spikes, sparks and bones.

`love/render/standing_depth_selftest.lua` tries things of three widths at three heights with feet in 97 places. The capture scene
`spot-MAP-X-Z-FACING` puts the hero on one pixel, and refuses one no step leads to.
