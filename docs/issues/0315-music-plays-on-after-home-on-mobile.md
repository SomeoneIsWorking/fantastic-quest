---
id: 315
title: Music goes on for a few seconds after Home on mobile
status: investigating
symptom: After the Home button on a phone or tablet the music plays on for a few seconds instead of stopping at once.
state_items: S008
created: 2026-12-31
updated: 2026-12-31
---

# 0315: music after Home on mobile

Reported by the user on 2026-12-31, on mobile (which device was not said).

The engine silenced the sound device when the window was reported minimized. From Android 7 on, SDL reports that when the activity is stopped, which Android puts
off until the launcher has settled, up to seconds; until then the game ran on and played.

Now the engine pauses the device when the window loses the focus, which comes with the press of Home, from the thread that says so (LÖVE fork, `Audio.cpp`), and
resumes it when the focus is back. What the device still holds is one short buffer. The game stands still for as long (`love.focus` in `main.lua`), and the
fingers on the glass are let go.

