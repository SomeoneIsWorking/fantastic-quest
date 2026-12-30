#!/usr/bin/env python3
"""Does the package of this system renew itself? try_update.py PACKAGE.zip SELF_UPDATE_CHECKOUT

Runs on a hosted Mac and a hosted Windows (.github/workflows/try-update.yml), where no player's home is in the way and no ROM may be: the
package's engine and updater stay as built, and a game of a few lines takes the place of ours. It finds, fetches and starts the next version
from a server on the same computer. One that is wrongly signed, altered or breaks off is refused, and one that ends at once is taken back.
"""

from __future__ import annotations

import io
import shutil
import subprocess
import sys
import tempfile
import time
import zipfile
from pathlib import Path

from package import NAME, REPOSITORY, package_name

GAME = """
local function say(text)
    local log = assert(love.filesystem.openNativeFile("%s", "a"))
    log:write(text .. "\\n")
    log:close()
end
if %s then say(love.system.getUpdate().version .. " ends at once") os.exit(3) end
local pictures, last = 0, ""
function love.update()
    pictures = pictures + 1
    if pictures < 50 then return end
    if pictures == 50 then love.system.confirmStarted() end
    local state = love.system.getUpdate()
    local now = state.version .. " " .. state.step .. (state.returned_from and " back from " .. state.returned_from or "") .. (state.refusal or "")
    if now ~= last then say(now .. (state.error and ": " .. state.error or "")) last = now end
    if state.returned_from or state.step == "current" or state.step == "failed" or state.refusal then say("end") love.event.quit(0)
    elseif state.step == "idle" then love.system.checkForUpdate(love.filesystem.getSaveDirectory(), false)
    elseif state.step == "available" then love.system.prepareUpdate()
    elseif state.step == "ready" then love.system.restartForUpdate() love.event.quit(0) end
end
"""


MAC = sys.platform == "darwin"
SYSTEM, PLATFORMS = ("macos", ("macos-arm64", "macos-x86_64")) if MAC else ("windows", ("windows-x86_64",))
CASES = {"good": "9.0.1", "wrongly signed": "9.0.0", "altered": "9.0.0", "breaks off": "9.0.0", "ends at once": "9.0.0"}


def program(folder: Path) -> Path:
    return folder / (f"{NAME}.app" if MAC else f"{NAME}/{NAME}.exe")


def told_to_updater(folder: Path) -> Path:
    return program(folder) / "Contents/Resources/update.txt" if MAC else folder / NAME / "update.txt"


def stand_in(log: Path, ends: bool) -> bytes:
    content = io.BytesIO()
    with zipfile.ZipFile(content, "w") as game:
        game.writestr("main.lua", GAME % (log.as_posix(), "true" if ends else "false"))
        # A hosted Windows has no graphics a game could use.
        modules = "" if MAC else "t.modules.window, t.modules.graphics = false, false"
        game.writestr("conf.lua", f'function love.conf(t) t.identity = "update-trial" {modules} end\n')
    return content.getvalue()


def make(built: Path, folder: Path, version: str, address: str, key: str, log: Path, ends: bool) -> Path:
    """The built package as another version, which reads its releases from this computer."""
    folder.mkdir()
    package = folder / package_name(SYSTEM)
    if MAC:
        subprocess.run(["ditto", "-x", "-k", str(built), str(folder)], check=True)
        (program(folder) / "Contents/Resources/game.love").write_bytes(stand_in(log, ends))
    else:
        with zipfile.ZipFile(built) as archive:
            archive.extractall(folder)
        whole = program(folder).read_bytes()
        with zipfile.ZipFile(io.BytesIO(whole)) as game:
            engine = whole[: min(entry.header_offset for entry in game.infolist())]
        program(folder).write_bytes(engine + stand_in(log, ends))
    told = told_to_updater(folder)
    kept = [line for line in told.read_text().splitlines() if line.split()[0] not in {"version", "key"}]
    told.write_text("\n".join([*kept, f"version {version}", f"key {key}", f"api {address}"]) + "\n")
    if MAC:
        subprocess.run(["codesign", "--force", "--deep", "--sign", "-", str(program(folder))], check=True)
        subprocess.run(["ditto", "-c", "-k", "--norsrc", "--keepParent", str(program(folder)), str(package)], check=True)
    else:
        with zipfile.ZipFile(package, "w", zipfile.ZIP_DEFLATED) as archive:
            for path in sorted((folder / NAME).iterdir()):
                archive.write(path, f"{NAME}/{path.name}")
    return package


def attempt(case: str, built: Path, wanted: str) -> bool:
    import local_release  # noqa: PLC0415

    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as name:
        folder = Path(name).resolve() / "Łukasz"
        folder.mkdir()
        log = folder / "log"
        server = local_release.Server(REPOSITORY, "Something new.\n")
        key = local_release.Key(Path(name) / "keys", "working")
        signer = local_release.Key(Path(name) / "keys", "other") if case == "wrongly signed" else key
        new = make(built, folder / "new", "9.0.1", server.address, key.public, log, case == "ends at once")
        package = (new.name, new.read_bytes())
        server.publish(signer, NAME, "9.0.1", dict.fromkeys(PLATFORMS, package))
        if case == "altered":
            server.files[new.name] = package[1][:-5000] + bytes(5000)
        if case == "breaks off":
            server.broken = new.name
        make(built, folder / "old", "9.0.0", server.address, key.public, log, ends=False)
        shutil.rmtree(folder / "new")
        app = program(folder / "old")
        if MAC:
            subprocess.run(["open", "-n", str(app)], check=True)
        else:
            subprocess.Popen([str(app)])  # noqa: S603
        until = time.monotonic() + 120
        while time.monotonic() < until and not (log.exists() and log.read_text().endswith("end\n")):
            time.sleep(1)
        time.sleep(3)
        told = log.read_text() if log.exists() else "it said nothing\n"
        lines = told_to_updater(folder / "old").read_text().splitlines()
        in_place = next(line.split()[1] for line in lines if line.startswith("version "))
        whole = not MAC or subprocess.run(["codesign", "--verify", "--deep", "--strict", str(app)], check=False).returncode == 0
        good = in_place == wanted and whole and told.endswith("end\n")
        print(f"== {case}: {'good' if good else 'BAD'}; {in_place} is in place, {'whole' if whole else 'its signature is broken'}\n{told}", flush=True)
        return good


def main() -> int:
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    built = Path(sys.argv[1]).resolve()
    sys.path.insert(0, str(Path(sys.argv[2]).resolve() / "tools"))
    results = [attempt(case, built, wanted) for case, wanted in CASES.items()]
    return 0 if all(results) else 1


if __name__ == "__main__":
    raise SystemExit(main())
