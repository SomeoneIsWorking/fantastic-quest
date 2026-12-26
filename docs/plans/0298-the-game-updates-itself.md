---
id: 298
title: The game updates itself
status: planned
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
