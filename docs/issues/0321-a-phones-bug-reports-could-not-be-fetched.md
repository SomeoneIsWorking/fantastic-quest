---
id: 321
title: A bug report saved on a phone could not be fetched from it
status: resolved
symptom: A saved report lies in the app's private folder, which neither a file manager nor adb may read
state_items: S012
created: 2026-12-31
updated: 2026-12-31
---

Reports are copied to the app's folder on the shared storage (`Android/data/<app>/files/bug-reports`), after each save and, for older ones, at
the start (`love/app/report_shelf.lua`). `adb pull` fetches them there. The user's report of issue 0319 came this way.
