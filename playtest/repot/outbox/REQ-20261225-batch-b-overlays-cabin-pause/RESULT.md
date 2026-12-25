---
id: REQ-20261225-batch-b-overlays-cabin-pause
status: done
fulfilled_by: local-cursor
fulfilled_at: 2026-12-25T18:30:00-06:00
machine: Cherry
tip_sha: 2ec9a7c555e4e96aa1a1d7cd1c561217ed0ef56b
godot: F5 playtest, godot-mcp input
viewport: 1680x1040
---

# Result

Continue cabin. Radio opened Melodeon. Study door locked.

| id | verdict | note |
|----|---------|------|
| 01 | fail | Pause menu did not stay open; shot is cabin main (title reads Settings path not taken). |
| 02 | pass | Snatchwick Melodeon opaque; Gloria sharp; Fireside Crackle clear of volume 100; Done on-screen. |
| 03 | fail | How to play / Keywords not opened. |
| 04 | fail | Goal picker not opened (save present; New Game not used). |
| 05 | fail | Journal not opened. |
| 06 | fail | Journal not opened. |
| 07 | fail | Study locked; Will HUD strip `mouse_filter` ignore; folio never opened. |
| 08 | fail | Workshop / Co-Designer not reached (study locked). |

## Blockers

Study stays locked until a homecoming. Pause `open_menu` did not remain visible. Game exited while walking hall.

## Shots

`02-melodeon-fit.png`. `01-pause-menu-paused.png` is cabin, not pause.
