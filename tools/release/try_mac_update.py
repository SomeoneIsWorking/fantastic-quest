#!/usr/bin/env python3
"""Does the Mac package renew itself? try_mac_update.py PACKAGE.zip SELF_UPDATE_CHECKOUT

Runs on a hosted Mac (.github/workflows/try-mac-update.yml), where no player's home is in the way and no ROM may be: the packaged app with
its engine and updater stays as built, and a game of a few lines takes the place of ours. It finds, fetches and starts the next version
from a server on the same computer; a wrongly signed one is refused, and one that ends at once is taken back.
"""

from __future__ import annotations

import shutil
import subprocess
import sys
import tempfile
import time
import zipfile
from pathlib import Path

from package import NAME, REPOSITORY, package_name

GAME = """
local log = assert(io.open(%r, "a"))
local function say(text) log:write(text, "\\n") log:flush() end
if %s then say(love.system.getUpdate().version .. " ends at once") os.exit(3) end
local pictures, last = 0, ""
function love.draw()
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


def make(built: Path, folder: Path, version: str, address: str, key: str, log: Path, ends: bool) -> Path:
    """The built package as another version, which reads its releases from this computer."""
    folder.mkdir()
    subprocess.run(["ditto", "-x", "-k", str(built), str(folder)], check=True)
    app = folder / f"{NAME}.app"
    resources = app / "Contents/Resources"
    kept = [line for line in (resources / "update.txt").read_text().splitlines() if line.split()[0] not in {"version", "key"}]
    (resources / "update.txt").write_text("\n".join([*kept, f"version {version}", f"key {key}", f"api {address}"]) + "\n")
    with zipfile.ZipFile(resources / "game.love", "w") as game:
        game.writestr("main.lua", GAME % (str(log), "true" if ends else "false"))
        game.writestr("conf.lua", 'function love.conf(t) t.identity = "mac-update-trial" end\n')
    subprocess.run(["codesign", "--force", "--deep", "--sign", "-", str(app)], check=True)
    package = folder / package_name("macos")
    subprocess.run(["ditto", "-c", "-k", "--norsrc", "--keepParent", str(app), str(package)], check=True)
    return package


def attempt(case: str, built: Path, wanted: str) -> bool:
    import local_release  # noqa: PLC0415

    with tempfile.TemporaryDirectory() as name:
        folder = Path(name).resolve()
        log = folder / "log"
        server = local_release.Server(REPOSITORY, "Something new.\n")
        key = local_release.Key(folder / "keys", "working")
        signer = local_release.Key(folder / "keys", "other") if case == "wrongly signed" else key
        new = make(built, folder / "new", "9.0.1", server.address, key.public, log, case == "ends at once")
        package = (new.name, new.read_bytes())
        server.publish(signer, NAME, "9.0.1", {"macos-arm64": package, "macos-x86_64": package})
        make(built, folder / "old", "9.0.0", server.address, key.public, log, ends=False)
        shutil.rmtree(folder / "new")
        app = folder / "old" / f"{NAME}.app"
        subprocess.run(["open", "-n", str(app)], check=True)
        until = time.monotonic() + 120
        while time.monotonic() < until and not (log.exists() and log.read_text().endswith("end\n")):
            time.sleep(1)
        time.sleep(3)
        told = log.read_text() if log.exists() else "nothing"
        lines = (app / "Contents/Resources/update.txt").read_text().splitlines()
        in_place = next(line.split()[1] for line in lines if line.startswith("version "))
        whole = subprocess.run(["codesign", "--verify", "--deep", "--strict", str(app)], check=False).returncode == 0
        good = in_place == wanted and whole and told.endswith("end\n")
        print(f"== {case}: {'good' if good else 'BAD'}; {in_place} is in place, {'whole' if whole else 'its signature is broken'}\n{told}", flush=True)
        return good


def main() -> int:
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    built = Path(sys.argv[1]).resolve()
    sys.path.insert(0, str(Path(sys.argv[2]).resolve() / "tools"))
    results = [attempt(case, built, wanted) for case, wanted in (("good", "9.0.1"), ("wrongly signed", "9.0.0"), ("ends at once", "9.0.0"))]
    return 0 if all(results) else 1


if __name__ == "__main__":
    raise SystemExit(main())
