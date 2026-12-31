---
id: 314
title: Enter does nothing in the bug report on mobile
status: investigating
symptom: On a phone or tablet the bug report cannot be completed with Enter.
state_items: S012
created: 2026-12-31
updated: 2026-12-31
---

# 0314: Enter in the bug report on mobile

Reported by the user on 2026-12-31, on mobile (which device was not said).

Two causes, both read from the code:

- Android's keyboard reports each letter it types as a key as well. The game took that for a real keyboard, put the hand off the glass, and the form said
  "ENTER DONE   ESC BACK": keys a phone does not have.
- The keyboard's own Enter did go to the next line, but the keyboard stayed and lies over the lines, so nothing was seen to happen and "Save the report" was
  out of reach.

Now the hand stays on the glass while the form is written in, and Enter puts the keyboard away, so that the lines are there to be touched. A touch on the
words brings it back.

