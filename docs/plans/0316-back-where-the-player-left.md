---
id: 316
title: A game Android killed in the background goes on where the player left it
status: done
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

## What was built

`love/live_state.lua` writes the running game's tables, and the functions that hold state, as they are; what the game decodes from the ROM is named and not
written. `love/app/moment.lua` keeps that as `moment/left.bin` when the game is left, forgets it when the player is back, and takes it up at a start. A moment
that twice failed to get the game going is dropped.

## Seen

On a virtual phone (Android 15), with Home, `adb shell am kill` and the launcher, by picture before and after:

- The menu open at a page: the same page and the same bag. In play: the same place.
- The naming screen with a letter rubbed out, and the first boss in the middle of the fight: both went on.
- An unfinished bug report: the words are back, with a picture of the game. The last seconds of play went with the game, so that report has none.
- Quit in the menu leaves no moment, and the next start is the title.

On the PC, 882 moments along the whole story (one every fifteen seconds of play) were all taken up. 865 played on for five seconds exactly as the game they
came from. The other 17 differed from the process that recorded them, mostly by half a step, but were the same as each other when loaded, kept, and loaded
again. That process had the story player's own hooks in it, so its difference is put down to those; this was not proven.

A moment is 100 to 230 KB. The first takes about 0.2 s on the PC, later ones 3 ms.

## Not brought back, or not seen

- Keys and fingers held at the moment of leaving are let go.
- The song goes on at its place, which the audio test checks; nobody listened to it on a phone.
- Not tried on a real phone or tablet.
