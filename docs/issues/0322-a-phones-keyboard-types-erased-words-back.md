---
id: 322
title: On a phone, words erased in the bug report come back
status: resolved
symptom: In the bug report's form on Android, an erased word returns while something else is typed, so the wanted text cannot be written
state_items: S012
created: 2026-12-31
updated: 2026-12-31
---

The user's words, 2026-12-31: "I was trying to erase the text but "losing" kept coming back and I couldn't type what I wanted to type"
(Gboard 18.8).

- A phone's keyboard edits a copy of the text, and SDL types the difference into the game. SDL's `deleteSurroundingText` erased in the game and
  not in the copy; `deleteSurroundingTextInCodePoints` and `replaceText` changed the copy and not the game; a sent delete key left the copy alone;
  and the keyboard was never told where its cursor stands.
- Shown on the virtual phone with a test keyboard that sends one request at a time: with SDL's class the erased "losing" stayed in the copy and
  was typed back by a later correction. Gboard 14 does not send such requests, and Gboard 18 does not run there.
- `mend_keyboard` in `tools/release/package.py` changes SDL's class as the Android package is made: whatever changes the copy goes to the game,
  erasing goes through the copy, and the keyboard is told of every change. With it the copy and the game's text agree after each request.

The game's silence in the same report was not a fault of the game: the phone's log shows the volume keys taking the media volume from 30 to 0
in the second the assistant opened, and the game's sound going on afterwards.
