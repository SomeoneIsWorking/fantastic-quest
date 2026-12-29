# Fantastic Quest (ffa)

The product is called Fantastic Quest wherever a player sees a name; ffa stays the name in code, ids and the save folder (docs/plans/0286).

`docs/orientation.md` describes how the code is wired: the data flow, where each thing lives, the
coordinate and atlas conventions, the fixtures, and the traps. Read it instead of re-deriving the
layout from `main.cpp`, and keep it current when a seam moves.

## Guest execution

FFA does not use a dynarec: the embedded SameBoy core is the maintained interpreter behind the C++
development oracle and diagnostic tools. There is no offline guest-code translator, generated guest
corpus, or static guest execution product. The interpreter is a development oracle, not the native
gameplay implementation.

## Native remake owners

- `game/native_simulation` is the one authority for FFA-faithful gameplay state and fixed-step
  rules; `world/authored_world_geometry` owns checked-in hand-authored terrain, floors, and climbs;
  `app/native_game_session` composes them with input, rendering, and saves.
- FFA and AoM executables are oracles only and never run in the shipping native session. The FFA
  ROM is presentation data (room/player art), never a source of 3D geometry; it may be opened during
  native initialization/provisioning to decode those assets. Gameplay state and the authored world
  use no AoM or DX inputs.
- Rendering peers: `app/window` (OS window/events), `render/camera_rig` (game state to pose),
  `render/camera_view` (pose to one shared basis), `app/rom_room_scene` (a static room's FFA art),
  `app/native_authored_world` (native terrain/scene assembly), `app/connected_world` (bounded
  map-space streaming set), `render/lighting` (the one light direction/projection),
  `render/shadow_map` (its depth pass), `render/diorama` (GPU resources and passes). Camera policy,
  world assembly, lighting policy, and UI state stay out of the GPU renderer and the entry point.

## LÖVE host

The maintained LÖVE fork is the only native product host; its built executable is used for launch,
headless tests, and capture, and no other LÖVE build serves as a test engine. Root `main.lua` is the
thin entry point; `love/app.lua` composes lifecycle and fixed-step scheduling, `love/input.lua` owns
OS key translation, `love/game` owns ported deterministic rules, `love/world` owns the shared
authored terrain source, and `love/render` owns the 3D static scene, depth-tested opaque FFA sprite
geometry, shared projection, and UI adapters. Each ported rule is compared against the C++/SameBoy
oracle before it is treated as faithful.

## How the game should play

Directions from the user's own play, which hold for later work too. The 3D world is a picture of FFA's flat one and never changes its
rules:

- Height decides nothing in a fight: whoever is beside the hero in FFA's picture can be hit, up or down a ledge.
- Flying enemies pass over trees, rock and water.
- The hero is never drawn inside a wall, behind what he stands before, or aside from where he walks.
- The camera follows the walk and nothing else: it neither jumps between screens nor goes with the sword's flight at full Will.
- Story text can be hurried, and every menu says which key does what in words a new player knows.
- An item is used from the list or put on a key; a shop tells what a thing does and how it compares with what is worn.
- Where this version differs from FFA by choice, the options offer FFA's way as well.
- Menus use FFA's own pictures.

What the user reports is written into `docs/issues/` in other words, with its date, and pushed before work on it starts.

## Ground truth and checks

- The disassembly is the address ground truth. `scripts/build-rom.sh` must print `byte-identical`
  before any address, symbol or offset is trusted; `gate 2 SKIPPED` is not a pass. Re-run it when
  the submodule pin moves.
- `render_room` (`tools/extract/`) verifies extraction only and is not the game view;
  `scripts/check-extract.sh` compares it pixel for pixel against SameBoy's own picture.
- The player supplies the ROM (and `ffa-dx.ips`) at runtime via `FFA_ROM`, `.env`, `--rom`, the
  first-launch picker or a drop-in. `data/generated/` is a gitignored private cache.
- Lucent debug channels: `boot`, `cpu`, `ppu`, `extract`, `render`, `audio`
  (`FFA_LUCENT_DEBUG=boot,cpu,render` or `all`).

## Build and test

A test names a fault a player would notice. It never repeats what the code says: how many lines a menu has, their order or wording, the value of a
constant. One that breaks on a wanted change is rewritten to check what happens, or deleted; its number is not just raised.
No test or script walks a level: who needs to walk one plays the hidden game live through its control channel (`tools/live_play.py`). The one exception is
whether the game can still be finished (`tools/play_story.lua`): it is no part of any check, and is run on demand after a drastic change that could break it.
No test, check or tool sends input that can reach another program: no virtual pad, no uinput, no events to the desktop, no `adb input`.
A press inside the game's own process is allowed where the press is what is tested; elsewhere call what the button would call
(`TitleScreen:choose`, `MessageController:go_on`). No test only walks menus.

```sh
CXX=clang++ cmake -S . -B build -G Ninja
CCACHE_DIR=build/ccache cmake --build build
ctest --test-dir build -E tidy && ./build/ffa --selftest   # focused tests (<1s)
ctest --test-dir build                                      # includes clang-tidy (~45s)
uv run --frozen python scripts/verify.py                    # full verifier, configure to tidy
```

Requires C++23 (Clang 20+), clang-format, clang-tidy, SDL3 3.4+, CMake 3.24+.
