---
id: 197
title: Downloads for every system, and buttons on a phone's screen
status: in-progress
created: 2026-12-25
state_items: S017
---

# 0197: Downloads for every system, and buttons on a phone's screen

"No bro, make releases, Android, macOS, Windows, Linux" and "Add touch controls too, for mobile" (the user). Until now a player had to
build the engine.

## How a release is made

1. Raise the version in `pyproject.toml` (and `uv.lock`), commit, push.
2. `gh workflow run release.yml`. Each job builds our LÖVE fork by LÖVE's own recipe for that system, from pinned commits, and
   `tools/release/package.py` puts the game in. The game is only tracked files, without tests; nothing of the ROM can get in.
3. Download the run's files (`gh run download`), sign the APK with `tools/release/sign_android.py`, and try each package: Linux and Windows
   (under Wine) here, the APK on a device.
4. `gh release create vX.Y.Z --draft --title "Fantastic Quest X.Y.Z"`, upload the files, publish. Both `.zsync` files go with it: the one named
   `ffa-…` is what AppImages up to 0.1.2 look for (plan 0286).

## Buttons on the glass

- A finger presses the key its button stands for, so the game's rules know nothing of it. The pad also works where the thumb comes down
  beside it. In menus and talks the buttons are A and B only, and the hints name those.
- A keyboard or controller sends them away; the next touch brings them back and does nothing else.
- Android's back gesture opens the options. The file chooser hands over a `content://` name, which LÖVE's `openNativeFile` reads.

- A tap shorter than a frame is held for the one frame that takes it (`love/input.lua`).
- The naming screen says which button keeps the name, and A on a full name keeps it: FFA leaves a new player to guess Start.

## Tried on the tablet (Huawei BKY-W09, 2800 x 1840, 60 Hz), 2026-12-25

Choosing a file with an accented name, the title, both names and the first fight by touch; Home and back. LÖVE crashed whenever Android
took its window (the file chooser, Home): fixed in our fork (`Graphics::recreateSwapChain` waits for the app to be back). In the first
arena a frame takes 18.7 ms on average and one in eight is late, so it is just short of a steady 60.

## Released: 0.1.0, 2026-12-25

The released files themselves were tried:

- Windows, under Wine, as a user and from a folder named `Łukasz`: title, naming, into the first fight.
- Linux AppImage with OpenGL: the same screens, into the first fight.
- Android, signed, on the tablet: naming by taps, into the arena.
- macOS: built, never started.

## Released: 0.1.1, 2026-12-25

The speed work of issue 0259, the title music, landscape, the new naming screen and the minimal status bar. The released files were tried:

- Windows, under Wine with Vulkan, as `Łukasz`: title, naming, the first fight won. (With Vulkan switched off this Wine's DXVK crashes
  before the game starts, so its test needs Vulkan.)
- Linux AppImage: OpenGL into the first fight; Vulkan through the fight to Willy in the cell.
- Android, signed, over 0.1.0 on the tablet: title, naming by taps, into the arena.
- macOS: built, never started.

## Released: 0.1.2, 2026-12-26

Spells of light, hits and falls, Expert difficulty, the bigger pack, and the issues found by playing by hand (0261 to 0284). The whole
project check passed, and the released files were tried:

- Windows, under Wine with Vulkan, as `Łukasz`: title, naming, the first fight won.
- Linux AppImage, with Vulkan: through the first fight to Willy in the cell.
- Android, signed, over 0.1.1 on the tablet: title, naming by taps, into the first fight.
- macOS: built, never started.

## Released: 0.2.0, 2026-12-26

The name Fantastic Quest and its icon (plan 0286), and what play on the Mac turned up (issue 0285). The project check passed, no package holds a
piece of the ROM, and the released files were tried:

- Windows, under Wine, as `Łukasz` and from a folder of that name: a save that 0.1.2 loads too, played on from.
- Linux AppImage: the same, and 0.1.2 updated to it through GitHub.
- Android: signed with the same key, name and icon read from the package; no device was at hand.
- macOS: built, its signature checked by the build, name and icon read from the package; not started.

## Released: 0.2.1, 2026-12-27

The two hands, the end of the game at the north door of Lee's room, songs that began anew and the companion who stayed out of sight (issues 0288 to
0291). The project check passed, no package holds a piece of the ROM, the published files are the tried ones to the byte:

- Windows, under Wine, as `Łukasz`: from a save into the side room of Kett's mansion and back.
- Linux AppImage: through the north door and back and the side room, with the companion, one song all the way. 0.2.0 and 0.1.2 updated to it
  from the public page and are that file afterwards.
- Android: signed with the same key; not on a device yet, none was connected.
- macOS: built, not started.

## Released: 0.2.2, 2026-12-27

The menu with its pages at the side (plan 0296), the looks (issues 0292 to 0295, 0300, 0301, plan 0299) and the clean history (issue 0294). The project check passed,
no package holds a piece of the ROM, and all four hold the same 567 files of the game (the Windows one with Windows' line ends):

- Windows, under Wine, as `Łukasz`: a save of 0.2.1's in Lee's room, the menu, the options, the hero's looks changed there.
- Linux AppImage: the same, and walking and striking as the hero of 2006. 0.1.2 and 0.2.1 updated to it from the public page and are that file afterwards; GitHub
  names the new version only some minutes after it is out.
- Android: signed with the same key, not on a device yet. macOS: built, not started.

## Released: 0.3.0, 2026-12-29

The looks of the hero, hurt and death effects and what came with them. No package of the four systems holds a piece of the ROM. The notes were corrected before publishing: they
still promised a look that had been taken out.

- Linux AppImage: tried on Fedora. Windows: tried under Wine.
- Android and macOS: built (Android signed with the same key), on no device before publishing.

## Released: 0.4.0, 2026-12-29

The menu, any number of saves, the bar with what is in hand, the bug report, the hero of cubes, and issues 0308 to 0310. The project check passed, the replay of the story
(of the state before the hero's round head) reached the end, no package holds a piece of the ROM, and the published files are the tried ones to the byte:

- Linux AppImage and Windows under Wine, as `Łukasz`: title, naming, the first fight, the scene with Willy, and a bug report written and saved with 12 seconds of
  picture and sound.
- Android: signed with the same key and installed over 0.1.2 on a phone; not opened there.
- macOS: opens on an M2 and ran 20 seconds hidden, without a ROM; no picture was seen.

## Released: 0.4.1, 2026-12-30

Issues 0303 and 0310 to 0313. The project check passed, and the published files are the tried ones to the byte.

- Linux AppImage, and Windows under Wine as `Łukasz` from a folder of that name: the game's own trial (`--self-trial`) passed in both, its picture looked at.
- Android: signed with the same key and installed over 0.4.0 on a phone; not opened there.
- macOS: built and its signature checked by the workflow; not started.

## Released: 0.5.0, 2026-12-30

The game renews itself (plan 0298). The project check passed after the last change of the game's code. Built from the tag, attested
by GitHub, signed here; what is published is what was tried, to the byte:

- Linux AppImage: the game's own trial, into the field, a report of a bug. Its picture looked at.
- Windows, under Wine as `Łukasz` and from a folder of that name: the same.
- Windows and macOS, hosted: five updates each, good and bad, with a stand-in game.
- Android: signed with the same key, not on a device yet.

## Released: 0.5.1, 2026-12-31

The bug report on a phone (issue 0314) and the music after Home (issue 0315). The project check passed on the released commit. Linux and Windows
(under Wine as `Łukasz`) tried themselves; five hosted updates each on Windows and macOS. After publishing, 0.5.0 renewed itself from the real page on Linux,
under Wine and on a virtual phone. Both repairs were seen on that virtual phone, not on a real one.

## Released: 0.6.0, 2026-12-31

Menus touched without the pad (plan 0317) and the game going on where Android ended it (plan 0316). The project check passed on the released commit; Linux,
Windows under Wine and the hosted updates as for 0.5.1. The signed APK went over 0.5.1 on a virtual phone and came back into the open menu after a kill.

## Setting a device up from the PC

"Agents should be able to remotely set up the games also on the phone without needing GUI" (the user).
The shared `android-port` does it for every game: `android_port.py set-up --serial DEVICE --package io.github.someoneisworking.ffa --apk APK
--file ffa.gb=ROM [--start]` (its `docs/remote-setup.md`). The game takes the ROM on its next start (`love/app/rom_setup.lua`). Version 0.1.0
looks for `files/ffa.gb` instead of `files/handed/ffa.gb`.

## Not done

- The Mac app is signed by nobody (no Apple account), so macOS asks before the first start.
- The phone's own gyro leads the camera like a controller's (`love/app/camera_lean.lua`, the options' "Camera leans"); a stand-in tests the
  four ways the screen can lie, no real phone has.

## Released: 0.6.2, 2026-12-31

0.6.1 (issue 0318, the bug report's buttons) was built and never published; 0.6.2 takes its place, with issues 0319, 0320 and 0321.

- The whole check passed. The Linux package and, under Wine, the Windows one played themselves; the hosted trials of updates passed on Windows and macOS.
- The signed Android package went over 0.6.0 on the virtual phone and kept the game file. The moment of play left in 0.6.0 is not taken up by another
  version, as designed: it opened at the title.
- What GitHub holds is what was signed. 0.6.0 then renewed itself to 0.6.2 from the real page, on Linux and under Wine.
- Not tried: macOS by hand, and the released package on a real phone. A build of the same code, numbered 0.6.1, is on the user's phone.

## Released: 0.6.3, 2026-12-31

With RecompLauncher's setup file (0323), the four buttons and the new look of the glass (0297), and issues 0319, 0322 and 0324.

- The whole check passed. The Linux package, the same started as RecompLauncher does, the Windows one under Wine and the Mac one on a real Mac, hidden, each
  played themselves; the signed Android package reached play and its bug report's form on the virtual phone.
- What GitHub holds is what was signed. 0.6.2 then renewed itself to 0.6.3 from the real page, on Linux and under Wine.
- Not tried: the hosted trials of updates, an update on macOS, and an install through RecompLauncher.
