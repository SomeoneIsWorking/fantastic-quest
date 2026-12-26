---
id: 286
title: The game is called Fantastic Quest
status: in-progress
created: 2026-12-26
state_items: S012, S017
---

# 0286: The game is called Fantastic Quest

Asked for by the user on 2026-12-26: the remake gets a name of its own, "Fantastic Quest", made of Final Fantasy Adventure (the American
title) and Mystic Quest (the European one), in place of "ffa", and an FQ icon in place of the FFA one.

## What a player sees changes

- The window's title, the first screen of a new install, the menu entry, the program, app and package names, the README and the text of releases.
- One icon, FQ in the style of the one before, for every system (`packaging/make_icons.py`), and on the window itself.
- The title page shows a Fantastic Quest logo in place of the one read from the ROM. The coordinator decided this on 2026-12-26 from the user's wish
  that the game carry the name; the user has not judged the logo yet. It is a pixel picture in the page's four shades, with the icon's F, Q and
  sword (`packaging/make_logo.py`); no letter comes from the original's logo. The original is not named on the page.

## What stays, so that nobody loses anything

- Saves and settings: LÖVE's folder is named by `t.identity` in `conf.lua`, `ffa-love2d`, and is never shown. It stays, so nothing has to be moved.
  So do the names and the mark of the save files, and the ROM handed over as `handed/ffa.gb`.
- The Android id, the signing key, the macOS bundle id and the Linux app id (`io.github.SomeoneIsWorking.ffa`): a new one would be another app.
- AppImages up to 0.1.2 look for `ffa-*-x86_64.AppImage.zsync` in the newest release. Each release carries its `.zsync` under that name as well
  as under the new one, both leading to the new file. An AppImage updated through the old name keeps it, as zsync asks.
- The original game, its ROM, its disassembly and "FFA's own" in the options, which mean the original.
- The word ffa in code, file names and tools.

## What renaming the project itself would touch (not done; the user decides)

- The GitHub repository `SomeoneIsWorking/ffa`: its links redirect after a rename as long as no new repository takes the old name. Then the
  AppImage's update address, the README's links, the metainfo's homepage, submodule and clone addresses, and the workspace's tools and records
  that name it. AppImages already installed ask GitHub's API for the old name and depend on that redirect.
- The repository's description, "Final Fantasy Adventure in 3D: a native remake that reads its data from your own ROM".
- There is no Pages site and no launcher listing now. Listings, if any are made, start with the new name.
- The published teaser and Short on YouTube and the releases up to 0.1.2 carry the old name in their titles.

## Progress

- [x] The names and the icon. Shown on Linux: the package made with 0.1.2's engine opens with the ROM and a save in the folder 0.1.2 made, and zsync
  brings 0.1.2's AppImage to the new file through the old name (from a local server, not GitHub).
- [x] The logo on the title page, seen in the Game Boy's shades and in colour, at 160x144 and at an upright phone's screen size.
- [ ] The first release under the name, which also proves the update from 0.1.2, macOS and Windows
