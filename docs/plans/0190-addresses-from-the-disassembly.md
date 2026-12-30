---
id: 190
title: Read guest addresses from the disassembly's symbol file instead of writing them by hand
status: done
created: 2026-12-23
state_items: S005
---

## Request

On 2026-12-23 the user asked which ports have not split their reverse-engineering work into a decomp repository, and to get
that moving. For this port: fork the disassembly, move our notes and names there, pin the fork, and plan the generated addresses.

The first part is done: `third_party/FFA-Disassembly` is `SomeoneIsWorking/ffa-disassembly`, at upstream's `fadd270` plus our notes and one label.
It rebuilds the user's ROM byte for byte with rgbds 1.0.4. What concerns Adventures of Mana stays here (`docs/prior-art.md`, `docs/port-frontier.md`), because it is another game's data.

## Design

`scripts/build-rom.sh` already writes `rom.sym`, 10,795 symbols, and the C++ side already looks addresses up in it by name. The LÖVE side, which is the
product, still has them by hand. The game runs straight from its source tree and the player has no disassembly, so:

- `tools/guest_addresses.py` finds every `Guest.NAME` in the game's code, looks it up in `rom.sym`, and writes `love/assets/guest_addresses.lua`: bank,
  console address and file offset per name;
- the file is tracked, since it holds names and numbers only, and the project check regenerates it and refuses a difference;
- a name the symbol file lacks is refused by the tool, and by the game when it reads one the table lacks.

The reader of rgbds symbol files goes to the shared framework if a second Game Boy port wants it.

## Done (2026-12-30)

299 names replaced the literals in the ROM tables, the script opcode handlers, the music and sound tables, the monsters' action table and the save contract.
Every value the 26 modules hold was dumped before and after: all 4,586 are the same, and the save contract's report is byte for byte the same.

Left as numbers:

- the sound chip's registers (`$FF10` and up), which are the console's and no symbol of this game;
- the tests' own literals, which say what the names must resolve to;
- 18 literals in the C++ comparison tools of `src/app/`, which are the other side of comparisons nobody runs any more;
- the DX hack's own addresses in `src/app/native_*.cpp`, which no symbol file names.

A new address goes to the disassembly first, as a label or in its `docs/our-names.md`.
