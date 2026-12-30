---
id: 290
title: A song began anew in the next room
status: resolved
symptom: Going from room to room of one house the music starts again from its beginning.
tags: love,audio,S007
created: 2026-12-26
updated: 2026-12-26
---

Reported from play (2026-12-26), at a passage between two rooms of Kett's mansion.

Rooms name their song in their scripts whenever they are entered or left. FFA's engine compares it with the one it plays (0f:402E) and starts
only another; `Audio:music_request` started every one. `Audio:_advance_music` now asks as the engine does, and a new song waits, as there,
until an effect gives channel 1 back. After a jingle or silence the song begins anew, as in FFA.

`love/game/audio_selftest.lua` covers the rule, `love/app/companion_passages_selftest.lua` the rooms of the mansion.

In players' hands since 0.2.1.
