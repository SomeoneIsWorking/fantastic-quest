---
id: 323
title: RecompLauncher installs, sets up and starts the game
status: in-progress
created: 2026-12-31
---

The user asked for the release "also on RecompLauncher" (2026-12-31). Its guide owns the format: `docs/ADD-SUPPORT.md`, `docs/DEVELOPERS.md` and
`docs/SETUP-INPUTS.md` in `elripalda/RecompLauncher`.

## Design

- `recomplauncher.json` is at the top of the repository and `tools/release/package.py` puts it in the AppImage's root, beside the program in the
  Windows ZIP and beside the app in the Mac ZIP. The one input is the ROM; its size and CRC32 are those of the dump the disassembly rebuilds.
- `love/app/launcher.lua` reads the launcher's words in `conf.lua` and takes them out of the environment, so that nothing the game opens inherits
  them. Our LÖVE has two calls for it: `love.system.takeEnvironmentVariable` (UTF-8 on Windows too) and `love.filesystem.setAppdataDirectory`.
- Everything goes to `RECOMPLAUNCHER_DATA`, in the same `ffa-love2d` folder as elsewhere. The first start copies the saves and settings the player
  already has; the originals are only read. Copying is left out once a ROM or a save lies there.
- The game's own updates are off there, with their page in the options.
- `RECOMPLAUNCHER_MODE=bigpicture` fills the screen; `RECOMPLAUNCHER_PAD` picks the first button pictures.
- `settings.txt` has `key=value` lines since then, which the launcher can change. Lines with a space, from before, are read as well.

## Where it stands (2026-12-31)

- 0.6.3 is the first release with it. The site's own check takes its Windows, Linux and Mac files, with the setup, the settings and the saves.
- Sent to its list as number 29421; its staff look at it. Once it is listed, the README's badge links to its page.
- An install through the launcher itself is not tried: the user wants no copy of it on any machine.
