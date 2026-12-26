---
id: REQ-20261225-batch-b-overlays-cabin-pause
status: needs_fix
priority: high
branch: cursor/batch-b-overlays-cabin-pause-da66
base: playtest/latest
created: 2026-12-25
agent: cloud
viewport: 1680x1040
entry: cabin main / Melodeon / Journal / Grandpa's Will / Co-Designer / Escape pause / Goal picker / Help keywords
---

# Dec 25 Batch B — Overlays, Cabin Rooms & Pause Menu Title

Cloud agent cannot F5. Local Cursor: shoot these on this PR branch at 1680×1040, write `playtest/repot/outbox/REQ-20261225-batch-b-overlays-cabin-pause/RESULT.md`.

## Screenshots required

| id | filename | setup | pass |
|----|----------|-------|------|
| 01 | `01-pause-menu-paused.png` | Escape in a run | Crest title reads **Paused**; Settings button still says Settings |
| 02 | `02-melodeon-fit.png` | Open Melodeon | Gloria sharp (not blocky); track title clear of volume `100`; whole panel + Done inside viewport |
| 03 | `03-help-keywords-close.png` | Pause → How to play → Keywords → Core | Close in footer; Spin row fully visible, not covered |
| 04 | `04-goal-picker-card3.png` | New Game / goal picker | Card 3 title clear of Shadow Abyss; prize/note does not cover goal copy |
| 05 | `05-journal-items-keywords.png` | Journal → Items | Keyword strip wraps/scrolls; nothing clipped after Keep |
| 06 | `06-journal-monsters-grid.png` | Journal → Monsters | Bottom portrait row fully inside panel (scroll OK); no edge slice |
| 07 | `07-will-ledger-folio.png` | Study → Grandpa's Will → open folio | Warm folio art; `0% · 0 points` clear of How it works; beaten line readable |
| 08 | `08-codesigner-shelves.png` | Workshop → Co-Designer room | Shelves show portraits/framed plaques, not letter tiles (N/A/S…) |

## Notes

- Headless selftests: `dec25_batch_b_overlays_selftest.gd`, plus carved pause / melodeon / will folio / codesigner / picker / journal / batch2 overlays.
- Do not expect Batch A combat chrome changes.
