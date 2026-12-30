---
id: 288
title: Two hands pointed in the menu
status: resolved
created: 2026-12-26
state_items: S017
---

# 0288: Two hands pointed in the menu

Reported from play (2026-12-26): in the item window a hand stood at the heading ITEM and another at the first item, and the second nearly
touched the item's picture. The user finds two cursors wrong, and wants the open page marked by a line under its name.

`NativeMenuRender.layout` gave the open page a hand of its own beside the chosen line's. The level-up page did the same in two places: a
hand at every number that grows, and one at the way chosen while another asked Yes or No. The options opened over a question or a list left
the hand under them standing.

- `Window.pointer` (love/render/ffa_window.lua) only notes the hand; the last noted is the one `Window.show_hand` draws, so a screen has
  one, and none in a window that lies under the options.
- `Window.underline` marks what is chosen but not pointed at: the open page, the way to grow being confirmed, the numbers it raises.
- Since plan 0296 the pages stand at the side; the one hand goes to their names or into the list, never both.
- A picture stands half a letter further from the hand.

`love/render/ffa_hud_selftest.lua` counts the hands of a page, an empty page, a question, the options over a question and the level-up.

In players' hands since 0.2.1.
