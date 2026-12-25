---
id: REQ-20261224-carved-pause-menu
status: done
fulfilled_by: local-cursor
fulfilled_at: 2026-12-25T12:30:00-06:00
machine: Cherry
tip_sha: 4f36a18b
godot: F5 playtest
viewport: 1680x1040
---

# Result

Continue from the playtest hub landed in an in-progress Verdant Hollow fight. Pause was opened with Esc / ui_cancel (godot-mcp input only).

| id | verdict | note |
|----|---------|------|
| 01 | fail | In-run stack is Resume / How to play / Settings / Give up / Quit on carved oak, but the crest title reads **Settings**, not **Paused**. |
| 02 | pass | Give-up confirm: crest **Give up**, ember **Give up** vs parchment **Keep going** (Spin copy, not Yes/No). |
| 03 | fail | Cabin fireplace pause never reached; Continue restored a mid-dungeon fight. |
| 04 | pass | Settings page in the same carved inset: Sound / Video / Play data / Key Bindings / Back. |

## Blockers

03 needs hub → cabin fireplace (no mid-run Continue). 01 crest title is **Settings** on this tip.

## Shots

`01-pause-in-run.png`, `02-give-up-confirm.png`, `03-pause-cabin.png`, `04-pause-settings.png` under `shots/`.
