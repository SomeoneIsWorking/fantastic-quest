---
id: 297
title: Items and spells on buttons of their own
status: done
created: 2026-12-26
state_items: S017
---

# 0297: Items and spells on buttons of their own

Asked for on 2026-12-26: items and spells can each be put on a key or a controller button, independently of each other, like Ocarina of Time.

- With the hand on an item or a spell, one of the binding buttons puts it on that button at once. On another button already it moves, and what
  that button held takes its old one. The same button again takes it off.
- The binding buttons are 1 to 4 on the keyboard; on a controller those really free, at least three, a held shoulder with the face buttons
  if single ones are lacking. Controls changes them.
- In play a corner shows what is bound: the picture in a small frame, its key or button, how many are left, paler when it cannot be used. It
  belongs to both status bars and hides with the one in use; an empty slot takes no place. On touch the frames are the buttons.
- The menu's lowest line names the binding buttons while the hand is on something that can be bound, and a bound line has its button's picture.
- Pressed in play it uses the item or casts by the menu's rules, costs and waits. With none left it does no harm and says so; the binding stays.
- Saved with the game slot; older saves have none. The C and V keys and the wheels stay as they are.
- Nothing of that other game's pictures, sounds or button colours. Weapons are not asked for.

## What was built (2026-12-27)

- `love/game/bound_buttons.lua` owns what is on the four buttons (kept in the inventory and saved as `inventory_bound`, which a save without them
  lacks), `love/app/item_use.lua` the use from the menu and from a button, `love/render/bound_buttons.lua` the plates and the caps.
- Keys 1 to 4. On a controller the right trigger, the two sticks pressed in, and a first back paddle where there is one: those are the free buttons, so no
  held shoulder is needed. Options, Controls has two rows for each of the four, which go through the free keys and buttons only.
- The corner is the upper right one, under FFA's bar where that reaches so far. Every potion has the same picture in FFA and spells have none, so a plate
  also has the name; a spell has its cost where an item has its count.
- What would do nothing (full HP, none left, too little MP) is refused as in the menu, and a line under the plates says why. The C and V keys spend as before.
- Weapons were not asked for. The same would fit them: the weapon wheel already changes them in play, and a button could do so directly.
- Not tried with a real controller or on a phone: both were driven through their input code and looked at in hidden pictures.
