---
id: 310
title: Options, map and companion as names of the menu, any number of saves, longer names
status: done
created: 2026-12-29
---

# 0310: Options, map and companion as names of the menu, any number of saves, longer names

Asked for on 2026-12-29, of the menu's SYSTEM page: "Options, Map and Ask shouldn't be here, we also shouldn't be limited to 2 save slots and character names can
be allowed to be longer", and "Options should be part of this screen like a tab".

- **Menu:** ITEM, KEY, MAGIC, EQUIP, MAP, ASK, OPTIONS, SYSTEM. The options' rows stand in the panel and change there. MAP and ASK have no list: choosing the name shows
  the map or talks to the companion, and ASK is there only while someone is with the hero. SYSTEM has Save, Load and Quit. On the title and under a script the options
  still open by themselves.
- **Saves:** as many as one likes. Save lists a new save first and then the ones there are, last first, with name, level and time; writing over one and loading ask once
  more. Continue on the title has the same list. The two slots of older versions are saves 1 and 2 of it (`love/game/save_store.lua`).
- **Names:** eight letters. FFA broke the lines of its talk for four, so with a longer name they are broken anew and a line too many goes to a page of its own
  (`love/game/message_fit.lua`). With names of up to four letters every line is FFA's. Tried on all 426 messages with two names of eight letters: no line too wide, no page too
  tall, no word lost, 40 pages more.

Load with no saves moved the hand up to Save, so that the next press began a save; it stays on Load since 2026-12-29. Four tests had only counted the
menu's lines or spelled out its pages, and did not see it; they now check where the hand goes and what a press does.
