---
id: REQ-20261225-dec24-visual-audit-batch4
status: done
fulfilled_by: local-cursor
fulfilled_at: 2026-12-25T07:30:00-06:00
machine: Cherry
tip_sha: b7b33f71
godot: F5 playtest, godot-mcp Viewport.push_input + injected keys only
viewport: 1680x1040
---

# Result

Fresh save for combat/splash/defeat. Trophy hall was shot on the prior Continue session before Wipe it (still real player input, not a debug jump).

| id | verdict | note |
|----|---------|------|
| 01 | fail | Will Ledger not opened (study locked; HUD strip not clickable). |
| 02 | fail | Pick-2 never offered Net. |
| 03 | pass | Skull chip 3/35 under the crest; Will HUD not top-right (purple pip was top-left). |
| 04 | fail | Died in dungeon 1; Rest never reached. |
| 05 | pass | Verdant Hollow plaques opaque, high contrast, top-left. |
| 06 | fail | Died; no victory postcard. |
| 07 | pass | Fight log top-left, Vampire last-hit stamp top-right, inside 1680×1040. Label reads "ht log" at this crop. |

## Blockers

Net, Rest, postcard, and Ledger need a longer outing (clear a dungeon, homecoming, Net in a draft).

## Shots

`03-trophy-wall.png`, `05-biome-splash-plaque.png`, `07-defeat-scorecard.png` under `shots/` and `playtest/audit-2026-12-25/`.
