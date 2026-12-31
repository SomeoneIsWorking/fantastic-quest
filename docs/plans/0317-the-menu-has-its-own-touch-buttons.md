---
id: 317
title: The menu has touch controls of its own, which lie over nothing
status: in-progress
created: 2026-12-31
state_items: S012
---

# 0317: Touch in the menu

Asked for by the user on 2026-12-31: "Menu should have custom touch UI because it overlaps the menu".

In a menu the direction pad and the round buttons of play lie over the pages, the list and the help line. A menu needs neither: its pages and lines are touched
themselves, and what can be done with the chosen line stands as buttons in a place kept free for them. The same goes for the other panels: options, shop, saves,
the level-up and the title's lists.

## What was built

`love/app/touch_panel.lua` has the fingers while any window is open, and the pad and buttons of play are gone then. A name opens its page; a line that is a thing
gets the hand; a line that is a command or a setting is done at once. A push moves a long list. The rest stands in the window's foot as buttons, which each menu's
rules name (`actions`): Use, Put on (the bag, 1 to 4), Equip, Buy, Sell, Previous, Next, Back, Close. What cannot be undone is asked, and only its button answers.
The naming screen has Erase under its letters, the list of saves has Back, a talk goes on wherever it is touched, and yes and no are touched themselves.
