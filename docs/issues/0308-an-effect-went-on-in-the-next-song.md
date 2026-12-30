---
id: 308
title: An effect went on in the next song
status: resolved
created: 2026-12-29
updated: 2026-12-29
---

# 0308: an effect went on in the next song

In releases up to 0.3.0.

Reported from play: when the girl has been taken in the night at Kett's and the hero wakes, a sound like a spell comes over and over again
until he leaves the room; "like a parody version of the song".

**Cause:** it is the mansion's song. The night turns the music off, and the last effect ends in that silence. FFA's engine then gives
channel 1 back with its sweep at zero (0f:414d); ours did so only while a song played. The effect's sweep stayed on, and as no note of a
song writes that register, every note on channel 1 slid like the effect, until the next effect that ended over the song took it away.

**Fix:** `Audio:_restore_channel_1` writes what FFA's engine writes, song or none. `love/game/audio_selftest.lua` plays a song after each
effect that ends in silence, and fails on the old code.
