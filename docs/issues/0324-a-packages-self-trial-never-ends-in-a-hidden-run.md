---
id: 324
title: A package's own trial never ends in a hidden run
status: resolved
symptom: `--hidden --self-trial` waits for "the last seconds" for good, and on macOS a hidden run puts an icon in the Dock
state_items: S012
created: 2026-12-31
updated: 2026-12-31
---

Found with the Mac package of 0.6.3 as it was before publishing. No player meets it: both words are the maintainer's.

- A hidden run keeps no recording, and the trial waits for one and writes a bug report with it. `SelfTrial.asked` now gives the trial its recorder.
- SDL makes the program an ordinary one with a Dock icon when its video starts. Our LÖVE tells it not to, where `--hidden` is among the words.

Seen on the Mac with the package of c02ba7bc behind a library that stops and logs such calls: the hidden trial ends with `ok`, plainly and as RecompLauncher
starts it, and nothing asked for a window, a Dock icon or sound.
