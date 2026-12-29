---
id: 304
title: A bug report from inside the game, with a short recording
status: in-progress
created: 2026-12-29
---

# 0304: A bug report from inside the game, with a short recording

Asked for on 2026-12-29, for every one of the project family's games; this one is first.

- A key and a button open the form. The game stands still, and the report has the picture, the game's state and a text field, saved as the other ports
  save theirs (`bug-report/1`), so that the shared inbox tool reads it.
- The last 10 to 15 seconds are kept while playing. The form plays them back, and the player chooses whether they go with the report.
- It has to be cheap enough for a phone and a handheld, and leave no big files. No code under a copyleft licence is copied.
- The recorder itself belongs in the shared library, so that the other games take it from there.
- Reports, the recording included, are read back with the shared inbox tool.

## Built (2026-12-29)

- F8, or "Report a bug" on the menu's SYSTEM page, stops the game and opens the form (`love/app/bug_report.lua`, `love/render/bug_report.lua`): the
  last seconds play in a loop, with a title, a text field and a line that leaves the recording out. An option turns the keeping off altogether.
- `love/app/play_recorder.lua` keeps 12 seconds in memory: 288 rows, twelve pictures a second, and the game's sound; nothing is on the disk before a
  report is saved. The packing is Lucent's (`lucent/clip.h`), on a thread of the engine's (`love.video.newRecorder`).
- A report is `bug-reports/<id>/` in the game's save folder: `screen.png`, `recording.avi`, `state.save`, `README.md`, and `report.json` last. The inbox
  tool names the recording.
- `--self-trial` (plan 0197) starts a game, writes a report and checks the files. The script before it pressed keys and is gone; its first run gave 3.93 seconds at 512x288
  with sound. A leafy scene took 25 to 30 KB a picture, so the limit went from 3 to 5 MB and the quality from 60 to 50.

## Cost (2026-12-29)

User instructions of the whole program over 1200 frames of play (20 seconds, its start included), hidden, the same play with the recording on and off:

| | on | off |
|---|---|---|
| this PC, optimised engine | 33.2, 33.2 billion | 29.3, 28.6 billion |
| ROG Ally, the release's engine | 35.8, 34.9, 34.4 billion | 28.8, 29.2, 28.9 billion |

So 5 million a frame on the Ally, a fifth more. Packing one picture is 19 million, twelve times a second, on a thread of its own. (An engine built without optimisation
showed nearly twice the game's work; the local one is built with it now.) Not measured on a phone.

Tried in the released Linux and Windows files of 0.4.0: written, saved, and the game went on.

The form the other ports share plays a recording too and lets the player leave it out (bug-report `src/film.cpp`); each port still has to keep its last seconds and hand
them over.

## Open

- What it costs on a phone.
