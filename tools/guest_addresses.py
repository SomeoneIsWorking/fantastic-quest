#!/usr/bin/env python3
"""Where the original keeps what the game reads, by the disassembly's names.

    guest_addresses.py            # writes love/assets/guest_addresses.lua
    guest_addresses.py --check    # refuses a file that is not what this would write

The game's code says `Guest.npcDataTable.offset`; this finds every such name under love/ and looks it
up in the symbol file scripts/build-rom.sh makes. The result is tracked: a player has no disassembly.
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SYMBOLS = ROOT / "third_party/FFA-Disassembly/rom.sym"
OUTPUT = ROOT / "love/assets/guest_addresses.lua"
USE = re.compile(r'\bGuest(?:\.([A-Za-z_]\w*)|\["([^"]+)"\])')
SYMBOL = re.compile(r"([0-9a-f]+):([0-9a-f]{4}) (\S+)")
BANK_BYTES = 0x4000
HEAD = """\
-- Written by tools/guest_addresses.py from the disassembly's symbol file; not edited by hand.
-- ROM names carry a file offset, names in the console's memory do not.
local function rom(bank, address, offset)
    return { bank = bank, address = address, offset = offset }
end
local function ram(address) return { address = address } end

return setmetatable({
"""
TAIL = """\
}, { __index = function(_, name)
    error("no address for " .. tostring(name) .. "; run tools/guest_addresses.py", 2)
end })
"""


def names_used() -> dict[str, Path]:
    used: dict[str, Path] = {}
    for path in sorted((ROOT / "love").rglob("*.lua")):
        if path != OUTPUT:
            for plain, dotted in USE.findall(path.read_text(encoding="utf-8")):
                used.setdefault(plain or dotted, path)
    return used


def read_symbols(text: str) -> dict[str, tuple[int, int]]:
    return {
        match[3]: (int(match[1], 16), int(match[2], 16))
        for match in map(SYMBOL.match, text.splitlines())
        if match
    }


def entry(name: str, bank: int, address: int) -> str:
    key = name if re.fullmatch(r"[A-Za-z_]\w*", name) else f'["{name}"]'
    if address >= 2 * BANK_BYTES:
        return f"    {key} = ram(0x{address:04X}),\n"
    offset = address if address < BANK_BYTES else (bank - 1) * BANK_BYTES + address
    return f"    {key} = rom(0x{bank:02X}, 0x{address:04X}, 0x{offset:05X}),\n"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--check", action="store_true")
    check = parser.parse_args().check
    used = names_used()
    if not SYMBOLS.is_file() and check:
        print("guest addresses: not compared, scripts/build-rom.sh has not been run here")
        return 0
    if not SYMBOLS.is_file():
        print(f"no {SYMBOLS.relative_to(ROOT)}: run scripts/build-rom.sh", file=sys.stderr)
        return 1
    symbols = read_symbols(SYMBOLS.read_text(encoding="utf-8"))
    unknown = [f"{path.relative_to(ROOT)}: {name}" for name, path in used.items() if name not in symbols]
    if unknown:
        print("not in the symbol file:", *unknown, sep="\n  ", file=sys.stderr)
        return 1
    text = HEAD + "".join(entry(name, *symbols[name]) for name in sorted(used)) + TAIL
    if check:
        if not OUTPUT.is_file() or OUTPUT.read_text(encoding="utf-8") != text:
            print("love/assets/guest_addresses.lua is old: run tools/guest_addresses.py", file=sys.stderr)
            return 1
    else:
        OUTPUT.write_text(text, encoding="utf-8")
    print(f"guest addresses: {len(used)} names")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
