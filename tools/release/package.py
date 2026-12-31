#!/usr/bin/env python3
"""Makes the packages a player downloads: LÖVE built for one system with the game inside it.

    package.py game OUT.love              the game alone, without tests and tools
    package.py linux ENGINE OUT           ENGINE is LÖVE's AppDir; needs appimagetool on PATH
    package.py windows ENGINE OUT         ENGINE is LÖVE's unpacked Windows ZIP
    package.py macos ENGINE OUT           ENGINE holds love.app; runs on a Mac
    package.py android WRAPPER UPDATER    prepares a love-android checkout for its Gradle build; UPDATER is a checkout of self-update

The version comes from pyproject.toml. Nothing of the original game is in any of them: the player's ROM is asked for on the first
start. .github/workflows/release.yml builds the engines and calls this.
"""

from __future__ import annotations

import os
import plistlib
import re
import shutil
import subprocess
import sys
import tomllib
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ICONS = ROOT / "packaging" / "icons"
APP_ID = "io.github.SomeoneIsWorking.ffa"
ANDROID_ID = "io.github.someoneisworking.ffa"
#: What a player sees, and the same in the names of files.
NAME = "Fantastic Quest"
SLUG = "fantastic-quest"
#: How RecompLauncher sets the game up; it reads the one in the download.
LAUNCHER = ROOT / "recomplauncher.json"
#: AppImages up to 0.1.2 look for an update under this name (docs/plans/0286).
FORMER_SLUG = "ffa"
REPOSITORY = "SomeoneIsWorking/fantastic-quest"
PACKAGES = {"linux": "linux-x86_64.AppImage", "windows": "windows-x64.zip", "macos": "macos.zip", "android": "android.apk"}
#: The program inside a ZIP.
PROGRAMS = {"windows": f"{NAME}.exe", "macos": "love"}
#: The public keys of the ports, of which one has to have signed a release: the working one and the spare.
UPDATE_KEYS = ("RWS9IahuJdQqEJiAVfZfeBJ288p/2Kl+WLvYAkmyciH7UmO0+1jgGh+k", "RWRUMmTkVqeU/RO1kexGEzp9Y6kOMaMnF3NPM4CuSrw4d+wXVCQYAXEk")
#: What the game reads while it runs. Private caches (data/generated) and the tools are not among it.
GAME = ("main.lua", "conf.lua", "LICENSE", "love", "data/diorama", "data/palettes", "data/sounds", "packaging/icons/icon-256.png", "pyproject.toml")
#: What only the player may supply.
FORBIDDEN = {".gb", ".gbc", ".sgb", ".ips", ".bps", ".sav", ".srm", ".state", ".zip"}
TESTS = re.compile(r"(^|/)(selftest|\w+_selftests?)\.lua$|^love/oracle/")
STAMP = (1980, 1, 1, 0, 0, 0)

#: The pictures a game library shows, all drawn for this game, under the names they have in a package.
ART = {"art/cover.png": ROOT / "packaging/art/cover.png", "art/wide.png": ROOT / "packaging/art/wide.png", "art/logo.png": ICONS / "logo.png"}
#: Which game this is a version of, what tells it from the original, and its own pictures, for openSU.
LIBRARY = {"X-OpenSU-BoxArt": "gb/Final Fantasy Adventure (USA)", "X-OpenSU-Label": NAME, "X-OpenSU-Cover": "art/cover.png",
           "X-OpenSU-Wide": "art/wide.png", "X-OpenSU-Logo": "art/logo.png"}

DESKTOP = f"""[Desktop Entry]
Type=Application
Name={NAME}
Comment=Final Fantasy Adventure rebuilt in 3D; needs your own copy of the game
Exec={SLUG}
Icon={APP_ID}
Categories=Game;RolePlaying;
Terminal=false
""" + "".join(f"{key}={value}\n" for key, value in LIBRARY.items())
METAINFO = f"""<?xml version="1.0" encoding="UTF-8"?>
<component type="desktop-application">
  <id>{APP_ID}</id>
  <name>{NAME}</name>
  <summary>Final Fantasy Adventure rebuilt in 3D</summary>
  <metadata_license>CC0-1.0</metadata_license>
  <project_license>MIT</project_license>
  <developer id="io.github.SomeoneIsWorking"><name>SomeoneIsWorking</name></developer>
  <description><p>A remake of the Game Boy game Final Fantasy Adventure as a miniature diorama. It is in development, and it
  needs your own copy of the original game.</p></description>
  <launchable type="desktop-id">{APP_ID}.desktop</launchable>
  <url type="homepage">https://github.com/SomeoneIsWorking/fantastic-quest</url>
  <content_rating type="oars-1.1"/>
</component>
"""
APPRUN = """#!/bin/sh
here="$(dirname "$(readlink -f "$0")")"
export LD_LIBRARY_PATH="$here/lib/:$LD_LIBRARY_PATH"
export LUA_PATH="$here/share/luajit-2.1/?.lua;;"
exec "$here/bin/love" --fused "$here/game.love" "$@"
"""


def version() -> str:
    with (ROOT / "pyproject.toml").open("rb") as handle:
        return tomllib.load(handle)["project"]["version"]


def game_files() -> list[str]:
    """The tracked files of the game, so that nothing lying about in a checkout can ship."""
    listed = subprocess.run(["git", "-C", str(ROOT), "ls-files", "-z", *GAME], check=True, capture_output=True, text=True)
    names = sorted(name for name in listed.stdout.split("\0") if name and not TESTS.search(name))
    for entry in GAME:
        if not any(name == entry or name.startswith(entry + "/") for name in names):
            raise SystemExit(f"{entry} is not in the repository")
    if bad := [name for name in names if Path(name).suffix.lower() in FORBIDDEN]:
        raise SystemExit(f"these must never ship: {bad}")
    return names


def package_name(system: str) -> str:
    """The same in every release, since the game asks for its next version by this name."""
    return f"{SLUG}-{PACKAGES[system]}"


def describe_update(system: str, folder: Path) -> str:
    """Writes what the engine has to know to renew the game (src/modules/system/Update.h in our LÖVE)."""
    lines = [("product", NAME), ("repository", REPOSITORY), ("version", version()), ("asset", package_name(system)), *(("key", key) for key in UPDATE_KEYS)]
    if system in PROGRAMS:
        lines.append(("program", PROGRAMS[system]))
    text = "".join(f"{name} {value}\n" for name, value in lines)
    (folder / "update.txt").write_text(text)
    return text


def write_game(out: Path) -> Path:
    out.parent.mkdir(parents=True, exist_ok=True)
    names = game_files()
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
        for name in names:
            archive.writestr(zipfile.ZipInfo(name, STAMP), (ROOT / name).read_bytes(), zipfile.ZIP_DEFLATED)
    print(f"{out}: {len(names)} files, {out.stat().st_size} bytes")
    return out


def place_art(folder: Path) -> None:
    (folder / "art").mkdir()
    for name, picture in ART.items():
        shutil.copyfile(picture, folder / name)


def linux(engine: Path, out: Path) -> None:
    app = out / "AppDir"
    shutil.copytree(engine, app, symlinks=True)
    for old in ("love.desktop", "love.svg", "love.png", "AppRun", "share/applications", "share/icons", "share/pixmaps", "share/mime"):
        path = app / old
        if path.is_dir():
            shutil.rmtree(path)
        else:
            path.unlink(missing_ok=True)
    write_game(app / "game.love")
    describe_update("linux", app / "bin")
    (app / "AppRun").write_text(APPRUN)
    (app / "AppRun").chmod(0o755)
    for place in (app, app / "usr/share/applications"):
        place.mkdir(parents=True, exist_ok=True)
        (place / f"{APP_ID}.desktop").write_text(DESKTOP)
    (app / "usr/share/metainfo").mkdir(parents=True)
    (app / f"usr/share/metainfo/{APP_ID}.metainfo.xml").write_text(METAINFO)
    shutil.copyfile(ICONS / "icon-512.png", app / f"{APP_ID}.png")
    place_art(app)
    shutil.copyfile(LAUNCHER, app / LAUNCHER.name)
    (app / ".DirIcon").symlink_to(f"{APP_ID}.png")
    package = out / package_name("linux")
    update = f"gh-releases-zsync|SomeoneIsWorking|fantastic-quest|latest|{SLUG}-*-x86_64.AppImage.zsync"
    subprocess.run(["appimagetool", "-u", update, str(app.resolve()), package.name], check=True, cwd=out,
                   env=os.environ | {"ARCH": "x86_64", "APPIMAGE_EXTRACT_AND_RUN": "1"})
    # A client refuses an update whose file is called otherwise than what it asked for; where that file lies may differ.
    control, former = Path(f"{package}.zsync").read_bytes(), f"{FORMER_SLUG}-{PACKAGES['linux']}"
    renamed = control.replace(f"Filename: {package.name}\n".encode(), f"Filename: {former}\n".encode(), 1)
    assert renamed != control, "the .zsync names no file"
    (out / f"{former}.zsync").write_bytes(renamed)
    shutil.rmtree(app)


def windows(engine: Path, out: Path) -> None:
    folder = next(path.parent for path in engine.rglob("love.exe"))
    game = write_game(out / "game.love")
    package = out / package_name("windows")
    with zipfile.ZipFile(package, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
        # LÖVE plays the game that is attached to its own program.
        archive.writestr(zipfile.ZipInfo(f"{NAME}/{NAME}.exe", STAMP), (folder / "love.exe").read_bytes() + game.read_bytes(), zipfile.ZIP_DEFLATED)
        for library in sorted(folder.glob("*.dll")):
            archive.write(library, f"{NAME}/{library.name}")
        archive.write(folder / "license.txt", f"{NAME}/LICENSE-LOVE.txt")
        archive.write(ROOT / "LICENSE", f"{NAME}/LICENSE.txt")
        archive.write(LAUNCHER, f"{NAME}/{LAUNCHER.name}")
        archive.writestr(zipfile.ZipInfo(f"{NAME}/update.txt", STAMP), describe_update("windows", out))
    (out / "update.txt").unlink()
    game.unlink()


def macos(engine: Path, out: Path) -> None:
    out.mkdir(parents=True, exist_ok=True)
    folder = out / "zip"
    folder.mkdir()
    shutil.copyfile(LAUNCHER, folder / LAUNCHER.name)
    app = folder / f"{NAME}.app"
    subprocess.run(["ditto", str(engine / "love.app"), str(app)], check=True)
    plist = app / "Contents" / "Info.plist"
    info = plistlib.loads(plist.read_bytes())
    # The icon LÖVE names in its asset catalogue, and its claim on every .love file, are not this app's.
    for key in ("CFBundleDocumentTypes", "UTExportedTypeDeclarations", "CFBundleIconName", "CFBundleSignature"):
        info.pop(key, None)
    info |= {"CFBundleIdentifier": APP_ID, "CFBundleName": NAME, "CFBundleDisplayName": NAME, "CFBundleIconFile": f"{SLUG}.icns",
             "CFBundleShortVersionString": version(), "CFBundleVersion": version(), "NSHumanReadableCopyright": "MIT; LÖVE under the zlib licence"} | LIBRARY
    plist.write_bytes(plistlib.dumps(info))
    resources = app / "Contents" / "Resources"
    write_game(resources / "game.love")
    describe_update("macos", resources)
    place_art(resources)
    icons = out / f"{SLUG}.iconset"
    icons.mkdir()
    for size in (16, 32, 128, 256, 512):
        for scale in (1, 2):
            name = icons / f"icon_{size}x{size}{'@2x' if scale == 2 else ''}.png"
            subprocess.run(["sips", "-z", str(size * scale), str(size * scale), str(ICONS / "icon-1024.png"), "--out", str(name)],
                           check=True, stdout=subprocess.DEVNULL)
    subprocess.run(["iconutil", "-c", "icns", str(icons), "-o", str(resources / f"{SLUG}.icns")], check=True)
    shutil.rmtree(icons)
    subprocess.run(["codesign", "--force", "--deep", "--sign", "-", str(app)], check=True)
    subprocess.run(["codesign", "--verify", "--deep", "--strict", str(app)], check=True)
    package = out / package_name("macos")
    subprocess.run(["ditto", "-c", "-k", "--norsrc", str(folder), str(package)], check=True)
    shutil.rmtree(folder)


# SDL's half of a phone's keyboard: the keyboard edits a copy of the text and SDL types the difference into the game. As SDL has it, some ways of
# erasing reach the game and not the copy, or the copy and not the game, so the keyboard finds erased words still there and types them back
# (issue 0322). Here whatever changes the copy goes to the game, erasing always goes through the copy, and the keyboard is told where it stands.
SDL_KEYBOARD = "app/src/main/cpp/megasource/libs/SDL3/android-project/app/src/main/java/org/libsdl/app/SDLInputConnection.java"
KEYBOARD_START = """        mEditText = new EditText(SDL.getContext());
        mTargetView = targetView;
        mEditText.addTextChangedListener(new android.text.TextWatcher() {
            @Override public void beforeTextChanged(CharSequence text, int start, int count, int after) {}
            @Override public void onTextChanged(CharSequence text, int start, int before, int count) {}
            @Override public void afterTextChanged(Editable text) { updateText(); }
        });
    }

    private final View mTargetView;
    private int mBatches = 0;

    @Override
    public boolean beginBatchEdit() {
        mBatches++;
        return true;
    }

    @Override
    public boolean endBatchEdit() {
        if (mBatches > 0 && --mBatches == 0) {
            tellSelection();
        }
        return mBatches > 0;
    }

    @Override
    public boolean setSelection(int start, int end) {
        boolean done = super.setSelection(start, end);
        if (mBatches == 0) {
            tellSelection();
        }
        return done;
    }

    private void tellSelection() {
        final Editable content = getEditable();
        final Object keyboard = SDL.getContext().getSystemService(Context.INPUT_METHOD_SERVICE);
        if (content != null && keyboard != null) {
            ((android.view.inputmethod.InputMethodManager) keyboard).updateSelection(mTargetView,
                android.text.Selection.getSelectionStart(content), android.text.Selection.getSelectionEnd(content),
                getComposingSpanStart(content), getComposingSpanEnd(content));
        }
    }
"""
KEYBOARD_KEY = """    public boolean sendKeyEvent(KeyEvent event) {
        if (event.getKeyCode() == KeyEvent.KEYCODE_DEL) {
            if (event.getAction() == KeyEvent.ACTION_DOWN) {
                finishComposingText();
                final Editable content = getEditable();
                int at = android.text.Selection.getSelectionStart(content);
                deleteSurroundingText(at > 1 ? Character.charCount(Character.codePointBefore(content, at)) : 1, 0);
            }
            return true;
        }
"""
KEYBOARD_ERASING = """    @Override
    public boolean deleteSurroundingText(int beforeLength, int afterLength) {
        final Editable content = getEditable();
        int known = android.text.Selection.getSelectionStart(content);
        int composing = getComposingSpanStart(content);
        if (composing >= 0) {
            known = Math.min(known, composing);
        }
        boolean done = super.deleteSurroundingText(beforeLength, afterLength);
        // What was written before this keyboard came is not in its copy, but in the game.
        for (int more = beforeLength - Math.max(known, 0); more > 0; more--) {
            nativeGenerateScancodeForUnichar('\\b');
        }
        return done;
    }

"""


def mend_keyboard(source: Path) -> None:
    text = source.read_text()
    for old, new in ((r"        mEditText = new EditText\(SDL\.getContext\(\)\);\n    \}\n", KEYBOARD_START),
                     (r"    public boolean sendKeyEvent\(KeyEvent event\) \{\n", KEYBOARD_KEY),
                     (r"    @Override\n    public boolean deleteSurroundingText\(.*?(?=    protected void updateText)", KEYBOARD_ERASING)):
        text, count = re.subn(old, lambda _, new=new: new, text, flags=re.S)
        assert count == 1, "SDL's keyboard is another"
    source.write_text(text)


def android(wrapper: Path, updater: Path) -> None:
    code = sum(int(part) * weight for part, weight in zip(version().split("."), (10000, 100, 1), strict=True))
    settings = {"app.name": NAME, "app.application_id": ANDROID_ID, "app.orientation": "sensorLandscape",
                "app.version_code": str(code), "app.version_name": version()}
    properties = wrapper / "gradle.properties"
    text = properties.read_text()
    for key, value in settings.items():
        text, count = re.subn(rf"(?m)^{re.escape(key)}=.*$", f"{key}={value}", text)
        assert count == 1, key
    properties.write_text(text)
    manifest = wrapper / "app/src/main/AndroidManifest.xml"
    text = manifest.read_text()
    # The game listens to nothing.
    text, count = re.subn(r'\s*<uses-permission android:name="android.permission.RECORD_AUDIO" />', "", text)
    assert count == 1
    # What the updater asks for besides the internet, and what hears the system's answer (its android/AndroidManifest.xml).
    ours = (updater / "android/AndroidManifest.xml").read_text()
    receiver = re.search(r"<receiver [^>]*/>", ours)
    assert receiver and "REQUEST_INSTALL_PACKAGES" in ours and "android.permission.INTERNET" in text, "the updater's manifest is another"
    text, count = re.subn(r"(\s*)<application", r'\1<uses-permission android:name="android.permission.REQUEST_INSTALL_PACKAGES" />\1<application', text, count=1)
    assert count == 1
    text, count = re.subn(r"\s*</application>", lambda end: f"\n        {receiver.group(0)}{end.group(0)}", text)
    assert count == 1
    shutil.copytree(updater / "android/java", wrapper / "app/src/main/java", dirs_exist_ok=True)
    text, count = re.subn(r'\s*<activity\s+android:name="\.IntentReceiverActivity".*?</activity>', "", text, flags=re.S)
    assert count == 1
    manifest.write_text(text)
    drawables = wrapper / "app/src/main/res"
    for old in drawables.glob("drawable-*dpi/love.png"):
        shutil.copyfile(ICONS / "icon-256.png", old)
    layers = drawables / "drawable-xxxhdpi"
    for layer in ("foreground", "background"):
        shutil.copyfile(ICONS / f"android-{layer}.png", layers / f"icon_{layer}.png")
    adaptive = drawables / "drawable-anydpi-v26"
    adaptive.mkdir(exist_ok=True)
    (adaptive / "love.xml").write_text('<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@drawable/icon_background" />\n'
        '    <foreground android:drawable="@drawable/icon_foreground" />\n</adaptive-icon>\n')
    write_game(wrapper / "app/src/embed/assets/game.love")
    mend_keyboard(wrapper / SDL_KEYBOARD)
    describe_update("android", wrapper / "app/src/embed/assets")


def main(arguments: list[str]) -> None:
    kind, *paths = arguments or ["", ""]
    makers = {"game": write_game, "linux": linux, "windows": windows, "macos": macos, "android": android}
    if kind not in makers:
        raise SystemExit(__doc__)
    if kind in ("linux", "windows", "macos"):
        Path(paths[1]).mkdir(parents=True, exist_ok=True)
    makers[kind](*(Path(path).resolve() for path in paths))


if __name__ == "__main__":
    main(sys.argv[1:])
