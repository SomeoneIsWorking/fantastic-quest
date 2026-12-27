---
id: 296
title: One menu, its tabs at the side
status: done
created: 2026-12-26
state_items: S017
---

# 0296: One menu, its tabs at the side

Asked for on 2026-12-26: the options are too hidden; they belong in the menu, and more tabs across do not fit, so the tabs stand one under
another at the side. The options' "Keys" is to be called "Controls". The minimal status bar can keep HP and MP shown but not the
experience; that should be possible as well.

- The open tab has the line under its name, and one hand shows (issue 0288).
- System is a tab: Options first, then saving, loading and quitting. The title page keeps its own Options with the same pages.
- Enter and M open the menu, Escape opens it at System, where saving is, and goes back a step everywhere.
- It works by touch and on an upright phone.
- Controls lists the keys; plan 0297 adds what it binds.
- "Experience stays" beside the choice for HP and MP, in the same words; settings from before keep what they had.

## As built (2026-12-27)

- `love/game/native_menu.lua`: the hand is in the open page's list or at the pages' names (`at_tabs`). M and Enter open Item with the hand in the list, so an
  item is used as fast as before; an empty list leaves it at the names. Left, X and Escape go from the list to the names, and from there X and Escape close.
  Up and down at the names turn the page. Enter closes from anywhere.
- System: Options, saving, loading, Map, Ask your companion, Quit, which asks once more and says that what is not saved is lost.
- The options stay a window at the side, so the picture they change is seen; the menu waits under them and is there again after X.
- `NativeMenuRender.at` tells what a finger touches: a page's name opens it, a line brings the hand, the line with the hand is chosen.
- One window size for all pages, 44 letters, three pixels to one on an upright phone 1080 wide.
- `hud_experience_stays`, off for those who come from an older version; the file then has no such line.

Tried in the shipping App by keys: Escape, Options, Status bar, Experience to always shown, back, Enter, the idle bar with only the experience, the pages, Quit.
