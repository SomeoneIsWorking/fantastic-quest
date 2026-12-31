---
id: 298
title: The game updates itself
status: in-progress
created: 2026-12-26
state_items: S017
---

# 0298: The game updates itself

Asked for on 2026-12-26. Up to 0.2.0 only the AppImage carries zsync information, for tools outside the game.

- The shared `self-update` module does it, no second updater. It is C++ and wants calls at the beginning and end of `main`, so it goes into
  our LÖVE fork, which hands the game its status and three calls: check, update, restart.
- Desktop: a quiet check at the start, a line on the title page, a row with the version under System and Options. The player decides; play is never
  interrupted, offline is silent, a setting turns the check off, and ROM, saves and settings are left alone.
- Android: the module gives the APK to the system's installer.
- The packages get names without a version; the zsync names `ffa-*` and `fantastic-quest-*` go on reaching the new file.
- Releases are signed with the ports' one key set; no new key. The hosted build has to attest its packages for that.
- Tried before a release: old to new with the module's local server on Linux and under Wine, and a broken, a cut off and a wrongly signed
  download, each leaving the old game working.

## How it is built (2026-12-30)

- Our LÖVE carries a copy of the module, of the Lucent files under it and of fmt's headers (`src/libraries/self_update`, `lucent`, `fmt`), compiled by
  LÖVE's own CMake file (Linux, Windows, Android) and Xcode project (macOS). The oldest compilers and systems of the releases have no `std::format`.
- The engine knows nothing of this game. A package has a text file `update.txt` beside the program (`src/modules/system/Update.h` there), written by
  `tools/release/package.py`: name, repository, version, the package's file name and the two public keys. Without the file, as in a copy run from its
  source, nothing is ever asked.
- `love/app/game_update.lua`: a quiet question at the start, the line at the foot of the title page, and the options' page "New versions" (on the title and
  in the game's menu): get it, restart into it, and the switch for the question at the start. In play a restart is asked for twice, since what is not saved
  is lost.
- An update that does not start is taken back, and the older version then finds the settings of the newer one: `love/app/settings.lua` keeps lines it does
  not know instead of refusing the file.
- The packages' names hold no version any more. The names of the two `.zsync` files still fit what older AppImages look for.
- `--update-trial` renews an older package from what its `update.txt` names, without a key pressed.

## Tried (2026-12-30)

Linux, on this computer, with a server of the module's `local_release.py` and keys of the test's own: 0.5.0 found, fetched and checked 0.5.1, was replaced
by it, and 0.5.1 started. With another key's signature, a package changed after signing and a download that broke off, the old game stayed as it was.

A version that ends at once was taken back.

Windows: under Wine the hosted package, as another version, renewed itself with the real game from a folder named `Łukasz`. On a hosted Windows and a
hosted Mac (`try-update.yml`) the package's own engine and updater did it with a stand-in game, since no ROM may be there: a good version came in place and
started; a wrongly signed one, an altered one and one that broke off were refused; one that ended at once was taken back.

From the real page, on Linux: the released package labelled 0.4.9, with the real keys, found 0.5.0 on GitHub, was replaced by the released file to the byte, and
0.5.0 started.

## Open

- Android: 0.5.0 became 0.5.1 on a virtual phone (2026-12-31): Android asks to allow the game as a source, then "Try again", then its own
  Update. The game closes for it and is opened again by hand. Not tried on a real device.
