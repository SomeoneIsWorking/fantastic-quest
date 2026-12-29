---
id: 311
title: Things in hand on the minimal status bar, with prompts for the hand that plays
status: done
created: 2026-12-29
---

# 0311: Things in hand on the minimal status bar, with prompts for the hand that plays

Asked for on 2026-12-29: "Let's show equipped things in the custom HUD with prompt buttons that adapt to input device".

- With the minimal status bar the weapon, the item and the spell in hand stand in the right lower corner, each with the button that uses it, the item with its number and the
  spell with its cost. One that cannot be used now is paler. They are away while a menu, a shop or a talk has the buttons (`love/render/equipped_hud.lua`).
- The button is the one of the hand that plays, from its first press: Z, C and V at the keyboard; A, X and Y on an Xbox controller; the cross, the square and the triangle on a
  PlayStation one; B, Y and X on a Nintendo one, whose letters lie the other way about (`love/button_names.lua`). On a phone's glass the three buttons show what they hold.
- The hints and messages of the menus, the shop, the title and the naming screen name the same buttons; with a controller they still said Z and X before. So do the four item buttons
  and their rows in the options.

Seen in captures at the keyboard, with an Xbox and a PlayStation controller and on the glass. Not tried with a controller in the hand yet, nor seen with a Nintendo one.
