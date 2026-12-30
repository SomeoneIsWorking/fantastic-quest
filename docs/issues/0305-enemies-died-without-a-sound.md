---
id: 305
title: Enemies died without a sound
status: resolved
symptom: An enemy falls to pieces in silence.
tags: love,audio
created: 2026-12-29
updated: 2026-12-29
---

Reported from play (2026-12-29).

FFA plays effect $0B as a killed creature bursts (npcKilledExplosionInit 03:4E4A). That behaviour was never ported, since the port draws its own end of a creature,
and its sound was forgotten with it. `love/app/blow_effects.lua`, which draws the end, now asks for the sound as well.

FFA's bosses die without one. Here they burst for a while, so each flash of the falling boss has the same sound, and the end.

`love/app/blow_effects_selftest.lua` counts what is asked for.
