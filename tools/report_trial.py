#!/usr/bin/env python3
"""Tries the game's bug report in the hidden engine (tools/story/report_trial.lua): plays four seconds, writes a report and checks its files.

    python3 tools/report_trial.py OUT      the report and form.png, a picture of the form, go to the folder OUT

Needs LÖVE's fork with love.video.newRecorder; ffprobe, where there is one, reads the recording.
"""
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]
import bootstrap  # noqa: E402
from capture_scene import hidden_fork  # noqa: E402


def main() -> int:
    out = Path(sys.argv[1]).resolve()
    data = out / "data"
    data.mkdir(parents=True, exist_ok=True)
    env = os.environ | {"XDG_DATA_HOME": str(data), "FFA_TRIAL_ROM": str(bootstrap.discover_rom(None, ROOT)), "FFA_TRIAL_PICTURE": str(out / "form.png")}
    ran = subprocess.run([str(hidden_fork()), "--hidden", str(ROOT), "--report-trial"], env=env, capture_output=True, text=True, timeout=300)
    print((ran.stdout + ran.stderr).strip()[-2000:])
    reports = sorted(data.glob("**/bug-reports/*/report.json"))
    if ran.returncode or not reports:
        return 1
    folder = reports[-1].parent
    report = json.loads(reports[-1].read_text())
    assert report["format"] == "bug-report/1" and report["summary"].endswith("Günaydın!"), report
    for file in report["attachments"]:
        print(f"{file['file']}: {(folder / file['file']).stat().st_size // 1024} KiB, {file['label']}")
    if shutil.which("ffprobe"):
        subprocess.run(["ffprobe", "-v", "error", "-show_entries", "stream=codec_name,width,height,avg_frame_rate,duration,sample_rate", "-of", "compact",
                        str(folder / "recording.avi")], check=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
