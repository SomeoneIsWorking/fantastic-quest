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

## Where it stands (2026-12-27): not begun, larger than planned

Nothing in the game or in the engine was changed for it. What was found:

- The module is C++20, comes with CMake and needs Lucent. The engine is C++17 and is built in three other ways for the releases: Visual C++ through megasource
  (Windows), LÖVE's Xcode project, which has no CMake (macOS), and Gradle (Android). Nothing in the module's sources or notes speaks of Visual C++. Only
  the Linux build is a plain CMake one. Windows and macOS each need a way of their own first, and each try is a hosted run.
- Under Wine it can only be tried with a Windows engine from such a run.
- The engine is cached between versions, so the game's version has to reach `startup()` from the package, not from the engine's build.
- Android: the module's Java sources and manifest go into the wrapper, and `package.py` takes the INTERNET permission away today.
- The release workflow attests nothing yet; it needs `id-token: write`, `attestations: write` and the attest step.
- No key is missing: the working key is on this computer, and both public keys stand in the ports that update themselves.

Next: Linux alone from the engine to the title page, tried against the module's local server; then Windows, macOS and Android one by one. The row,
the line on the title page and the setting are the same for all.
