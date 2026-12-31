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

## One set of buttons (2026-12-31)

The user, from the phone: "this screen is confusing, right now bag and 1 are candy but it doesn't say anywhere and I don't think we need bag and 1,2,3,4,
you can remove bag and show if something already assigned", and of the buttons in play: "candy is impossible to see, same as the axe, they are TOOO small".

- The item in hand (the C key, the bag on the glass) is gone. The four buttons are all there are, and the first has its places: C beside 1 on the keyboard, X on
  a controller, beside the attack button on the glass. The other three on a controller are the right trigger and the sticks.
- What an older save has in hand goes on the first free button when it is loaded (`BoundButtons.adopt`), unless it is on one already.
- On the glass the menu's buttons 1 to 4 show what they hold, and so does the one for the spell.
- The first buttons with pictures, names and counts on tags were turned down by the user ("Everything all over the place" of the menu, "Absolute horror" of
  the play screen). What stands now: in the menu each button has its number at the left, the picture at the right and the name below, all in one size. In play
  all buttons but the attack button have one size and stand in two arcs round it, each with one picture and an item with its count; no names, no boxes.
- So that a picture is enough, each potion and spell stone has a colour of its own and each spell a drawing (`love/render/thing_art.lua`); the magic wheel has
  them too. In the Game Boy's shades the potions still look alike, and the menu's names tell them.
- `--capture-touch DENSITY` draws the buttons as large as a phone of that density does; without it a PC's picture had them a third of their size.
- The Mattock has no button of its own on the glass any more ("you show mattocks but not their count, I think you can remove the dedicated mattock button"). It
  is on one of the four with its count, and still swings only at what it breaks. A new one, and one found on no button when a save is loaded, goes on a free
  button. The S key and the right shoulder stay for a keyboard and a controller, where nothing on the screen stands for them.
- A spell on a button of the glass has its cost ("also like MP costs maybe"), and so has each spell in the open magic wheel.
- The two wheels' buttons were rings with a sword and a star in them ("I know these are wheels but it's not clear really"). Each is now a small wheel: three
  little plates with different weapons or spells, and the word WEAPON or MAGIC under them.
