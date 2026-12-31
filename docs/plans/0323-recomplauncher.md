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

## Left

- An install through the launcher itself.
- Its list at recomplauncher.com: a project is sent in through its form, by the GitHub account it belongs to.

## Where 0.6.3 stands (2026-12-31, paused)

- Tag `v0.6.3` is c02ba7bc, with a draft release that holds no files yet. The four packages come from hosted run 53002510875 and the APK is signed.
- Tried and passed: the Linux package, the same started as RecompLauncher does, and the Windows package under Wine.
- Not yet: the APK on the virtual phone, the Mac package (issue 0324), and the whole project check of this commit. All three were withdrawn before they ran.
- After those: sign the list of files and upload, publish, let 0.6.2 update itself, renew the installs, and send the game to the launcher's list.
