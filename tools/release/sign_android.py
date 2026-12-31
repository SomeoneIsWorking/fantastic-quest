#!/usr/bin/env python3
"""Signs the APK that the release workflow built: sign_android.py [--own-device] UNSIGNED.apk OUT.apk

The key is this product's own and stays on this PC, in ~/.config/port-signing/android/ffa.json; it is made on the first call. An Android
phone takes an update only with the same key, so it is never made anew once a release is out.

For a release it signs only what GitHub says the release workflow built from the commit checked out here: signing changes the file, so
nothing can tell afterwards where it came from. `--own-device` signs a build made on this PC, for the user's own phone or tablet and never
for a release.
"""

from __future__ import annotations

import base64
import json
import os
import secrets
import subprocess
import sys
import tempfile
from pathlib import Path

KEY = Path("~/.config/port-signing/android/ffa.json").expanduser()
ALIAS = "ffa-release"
REPOSITORY = "SomeoneIsWorking/fantastic-quest"
WORKFLOW = f"{REPOSITORY}/.github/workflows/release.yml"


def build_tool(name: str) -> str:
    tools = sorted((Path(os.environ.get("ANDROID_HOME", "~/.local/share/android")).expanduser() / "build-tools").glob(f"*/{name}"))
    if not tools:
        raise SystemExit(f"{name} is not in ANDROID_HOME/build-tools")
    return str(tools[-1])


def make_key() -> None:
    password = secrets.token_urlsafe(32)
    with tempfile.TemporaryDirectory(dir=KEY.parent) as folder:
        store = Path(folder) / "ffa.jks"
        subprocess.run(["keytool", "-genkeypair", "-keystore", str(store), "-alias", ALIAS, "-keyalg", "RSA", "-keysize", "4096", "-validity", "10000",
                        "-dname", "CN=SomeoneIsWorking, OU=ffa", "-storepass:env", "FFA_KEY", "-keypass:env", "FFA_KEY"],
                       check=True, env=os.environ | {"FFA_KEY": password}, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        text = json.dumps({"keystore": base64.b64encode(store.read_bytes()).decode(), "alias": ALIAS, "password": password})
    with os.fdopen(os.open(KEY, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), "w") as handle:
        handle.write(text)


def check_origin(unsigned: Path) -> None:
    head = subprocess.run(["git", "-C", str(Path(__file__).resolve().parent), "rev-parse", "HEAD"], check=True, capture_output=True, text=True).stdout.strip()
    subprocess.run(["gh", "attestation", "verify", str(unsigned), "--repo", REPOSITORY, "--signer-workflow", WORKFLOW, "--source-digest", head],
                   check=True)


def main(unsigned: Path, out: Path, own_device: bool = False) -> None:
    if not own_device:
        check_origin(unsigned)
    if not KEY.exists():
        make_key()
        print("made this product's signing key")
    key = json.loads(KEY.read_text())
    with tempfile.TemporaryDirectory(dir=KEY.parent) as folder:
        store = Path(folder) / "ffa.jks"
        store.touch(mode=0o600)
        store.write_bytes(base64.b64decode(key["keystore"]))
        aligned = Path(folder) / "aligned.apk"
        subprocess.run([build_tool("zipalign"), "-P", "16", "-f", "4", str(unsigned), str(aligned)], check=True)
        subprocess.run([build_tool("apksigner"), "sign", "--ks", str(store), "--ks-key-alias", key["alias"], "--ks-pass", "env:FFA_KEY",
                        "--v4-signing-enabled", "false", "--out", str(out), str(aligned)], check=True, env=os.environ | {"FFA_KEY": key["password"]})
    subprocess.run([build_tool("apksigner"), "verify", "--print-certs", str(out)], check=True)


if __name__ == "__main__":
    names = [word for word in sys.argv[1:] if word != "--own-device"]
    if len(names) != 2:
        raise SystemExit(__doc__)
    main(Path(names[0]), Path(names[1]), own_device="--own-device" in sys.argv)
