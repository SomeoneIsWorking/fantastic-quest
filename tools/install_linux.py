#!/usr/bin/env python3
"""Install a released AppImage for the user who runs this, or bring an install up to date; saves and settings are not touched.

    python3 tools/install_linux.py fantastic-quest-0.4.0-x86_64.AppImage [--games FOLDER] [--start-from FOLDER]

It is one file without other parts of the project, so it also runs on another computer: ssh HOST python3 - APPIMAGE < tools/install_linux.py.
`--games` is where games lie on that computer, ~/Games if not said. `--start-from` is a save folder of the game (ROM, saves, settings), as
another computer or a copy run from its source has it; it is copied only where the installed game has none.
"""

from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

APP_ID = "io.github.SomeoneIsWorking.ffa"
FOLDER = "fantastic-quest"
PROGRAM = "Fantastic Quest.AppImage"


def running(program: Path) -> bool:
    """Whether a copy of it is open; its runtime keeps the program itself open."""
    for process in Path("/proc").glob("[0-9]*"):
        try:
            if os.readlink(process / "exe").removesuffix(" (deleted)") == str(program):
                return True
        except OSError:
            continue
    return False


def entry(program: Path, packed: str) -> str:
    """The package's own menu entry, started from where it now lies."""
    lines = [
        line
        for line in packed.splitlines()
        if not line.startswith(("Exec=", "TryExec=", "Path="))
    ]
    return (
        "\n".join(
            [
                *lines,
                f'Exec="{program}"',
                f"TryExec={program}",
                f"Path={program.parent}",
            ]
        )
        + "\n"
    )


def place(source: Path, target: Path, mode: int) -> None:
    """Whole or not at all, also over a file in use."""
    target.parent.mkdir(parents=True, exist_ok=True)
    draft = target.with_name(f".{target.name}.new")
    shutil.copyfile(source, draft)
    draft.chmod(mode)
    draft.replace(target)


def main() -> int:
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("appimage", type=Path)
    parser.add_argument("--games", type=Path, default=Path.home() / "Games")
    parser.add_argument("--start-from", type=Path)
    options = parser.parse_args()
    home = Path.home()
    data = Path(os.environ.get("XDG_DATA_HOME") or home / ".local/share")
    program = options.games / FOLDER / PROGRAM
    if running(program):
        print("the game is open; close it first", file=sys.stderr)
        return 1
    place(options.appimage, program, 0o755)
    with tempfile.TemporaryDirectory(dir=program.parent) as scratch:
        for part in (f"{APP_ID}.png", f"{APP_ID}.desktop", "art/*"):
            subprocess.run(
                [str(program), "--appimage-extract", part],
                cwd=scratch,
                check=True,
                stdout=subprocess.DEVNULL,
            )
        unpacked = Path(scratch) / "squashfs-root"
        place(
            unpacked / f"{APP_ID}.png",
            data / f"icons/hicolor/512x512/apps/{APP_ID}.png",
            0o644,
        )
        # The entry names its pictures from the program's folder.
        for picture in sorted((unpacked / "art").glob("*.png")):
            place(picture, program.parent / "art" / picture.name, 0o644)
        written = Path(scratch) / "entry"
        written.write_text(entry(program, (unpacked / f"{APP_ID}.desktop").read_text()))
        place(written, data / f"applications/{APP_ID}.desktop", 0o755)
        place(written, home / f"Desktop/{APP_ID}.desktop", 0o755)
    saves = (
        data / "ffa-love2d"
    )  # where LÖVE keeps the files of a game that is one with its program
    if options.start_from and not saves.exists():
        shutil.copytree(options.start_from, saves)
    rom = "there" if any((saves / "install").glob("*.bin")) else "missing"
    print(f"{program}: {program.stat().st_size} bytes; ROM {rom}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
