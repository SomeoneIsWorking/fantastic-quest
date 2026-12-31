---
id: 316
title: A game Android killed in the background goes on where the player left it
status: planned
created: 2026-12-31
state_items: S007, S017
---

# 0316: Back where the player left

Asked for by the user on 2026-12-31: a mobile game that Android has killed in the background must resume where the player left it, as if it had only been away.

What it has to do:

- The state is on disk before the call that reports the leave returns, since Android gives no notice of the kill.
- It lies in a slot of its own, apart from the player's saves, written to a new file that then takes the old one's place.
- It holds the version that wrote it. One that is unreadable or from another version is dropped, the game starts as usual and the saves are untouched.
- Leaving from the game's own menu clears it.
- The aim is the exact moment, not the nearest place. What cannot be brought back is named here after a try.

Tried with: Home, `adb shell am kill`, and the launcher.

The game writes it with what it has for its saves. A shared library, `game-suspend`, is being made for the C++ ports; its Android part is used here only if
it fits LÖVE without a second way of doing the same.
