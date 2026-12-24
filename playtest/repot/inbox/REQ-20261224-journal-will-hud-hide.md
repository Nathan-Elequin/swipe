---
id: REQ-20261224-journal-will-hud-hide
status: open
priority: high
branch: cursor/journal-will-hud-tip-smoke-0b84
base: playtest/latest
created: 2026-12-24T11:00:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → cabin study → Grandpa's Journal cover / Grandpa's Will scroll
---

# Journal cover + Will scroll — force-hide corner HUD

Cloud fix after #892: What's new and Grandpa's Will strip still ghosted on Journal cover / Will scroll when overlays opened without `_open_*` (shot harness) or while `_will_busy` skipped the hide path. Now `_busy` / chrome sync / Will strip hide key off live overlay visibility every frame; harness `62_journal_cover` uses `_open_journal`.

## Screenshots required

| id | filename | setup | pass |
|----|----------|-------|------|
| 01 | `01-journal-cover-clean.png` | Study → open Grandpa's Journal (cover, before click) | No Will strip top-right; no "What's new" bottom-right |
| 02 | `02-journal-spread-clean.png` | Same, click cover open to spread | Same: no corner HUD bleed |
| 03 | `03-will-scroll-clean.png` | Study → open Grandpa's Will scroll | No ghosted Will strip; seal clear of signature |

## Notes

- Do not mark this request `done` from cloud.
- Selftest: `wave2_visual_layout_selftest.gd` → `WAVE2_VISUAL_LAYOUT_OK`.
