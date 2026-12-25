---
id: REQ-20261225-dec24-visual-audit-batch3
status: done
fulfilled_by: local-cursor
fulfilled_at: 2026-12-25T07:30:00-06:00
machine: Cherry
tip_sha: b7b33f71
godot: F5 playtest, godot-mcp Viewport.push_input + injected keys only
viewport: 1680x1040
---

# Result

Fresh save: New Game → skip tutorial. No `_dev_*` / Grant / DevChrome.

| id | verdict | note |
|----|---------|------|
| 01 | pass | Items Common/Uncommon/Rare and Monsters Minion/Elite/Boss rows look separated; Onward fully on-screen. |
| 02 | fail | After Onward, cabin intro played. No Portal Ignition / Stirring Next. |
| 03 | pass | Full biter line inside the caption; no bottom clip. |
| 04 | fail | Workshop locked on a fresh skip-tutorial cabin. |
| 05 | fail | Journal not opened on this path. |
| 06 | fail | Journal not opened on this path. |

## Blockers

Biome ignition, Co-Designer, and Journal need a cabin with those rooms/unlocks, or a longer real outing.

## Shots

`01-unlock-rows-no-overlap.png`, `03-opening-cutscene-biter.png` under `shots/` and `playtest/audit-2026-12-25/`.
