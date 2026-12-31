---
id: 320
title: A start that goes back into the game is black for seconds on a phone, with the touch buttons over it
status: resolved
symptom: Opened again after the phone ended it, the game shows only the touch buttons on black for a few seconds
state_items: S012
created: 2026-12-31
updated: 2026-12-31
---

Said by the user on 2026-12-31: "it was black screen for a few seconds with touch UI".

The threads that build the places first read the whole overworld, which the title screen's time used to hide; plan 0316's start has no title
screen. The map the hero is on is now read first, and of the overworld only its pictures (`StageWorkshop.begin`). On the PC the first piece
of the room came after 0.10 s instead of 0.54 s. A wait longer than a quarter of a second shows "Loading" without the buttons.
