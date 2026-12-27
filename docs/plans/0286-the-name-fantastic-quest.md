---
id: 286
title: The game is called Fantastic Quest
status: done
created: 2026-12-26
state_items: S012, S017
---

# 0286: The game is called Fantastic Quest

Asked for by the user on 2026-12-26: the remake gets a name of its own, "Fantastic Quest", made of Final Fantasy Adventure (the American
title) and Mystic Quest (the European one), in place of "ffa", and an FQ icon in place of the FFA one.

## What a player sees changes

- The window's title, the first screen of a new install, the menu entry, the program, app and package names, the README and the text of releases.
- One icon, FQ in the style of the one before, for every system (`packaging/make_icons.py`), and on the window itself.

## What stays, so that nobody loses anything

- Saves and settings: LÖVE's folder is named by `t.identity` in `conf.lua`, `ffa-love2d`, and is never shown. It stays, so nothing has to be moved.
  So do the names and the mark of the save files, and the ROM handed over as `handed/ffa.gb`.
- The Android id, the signing key, the macOS bundle id and the Linux app id (`io.github.SomeoneIsWorking.ffa`): a new one would be another app.
- AppImages up to 0.1.2 look for `ffa-*-x86_64.AppImage.zsync` in the newest release. Each release carries its `.zsync` under that name as well
  as under the new one, both leading to the new file. An AppImage updated through the old name keeps it, as zsync asks.
- The original game, its ROM, its disassembly and "FFA's own" in the options, which mean the original.
- The title page shows the logo decoded from the player's ROM: the original's own art. **A Fantastic Quest logo in its place was tried on 2026-12-26
  (2e829e22, the agents' idea), and the user rejected it the same day. Draw no other one unless the user asks.**
- The word ffa in code, file names and tools.

## The repository's name

Agreed by the user on 2026-12-26 and done that day: `SomeoneIsWorking/ffa` became `SomeoneIsWorking/fantastic-quest`. The local folder stays `ffa`.

**Never make a new repository called `SomeoneIsWorking/ffa`.** It would end GitHub's redirect, on which every AppImage up to 0.1.2 depends for its
updates, and so do old links.

- Checked: the old page, clone address, release page and every 0.1.2 file open through the old name, and `appimageupdatetool` finds and fetches the
  0.1.2 AppImage through the address inside it.
- New packages carry the new address. The teaser and Short on YouTube and the releases up to 0.1.2 keep the old name in their titles.
- There is no Pages site and no launcher listing; a listing would start with the new name.

## Progress

- [x] The names and the icon. Shown on Linux: the package made with 0.1.2's engine opens with the ROM and a save in the folder 0.1.2 made, and zsync
  brings 0.1.2's AppImage to the new file through the old name (from a local server, not GitHub).
- [x] The repository.
- [x] The first release under the name, 0.2.0 on 2026-12-26 (plan 0197). A real 0.1.2 AppImage found it through GitHub under the old address and
  became 0.2.0, with its ROM and save. macOS and Android show the name and icon in their packages and were not started on a device.
