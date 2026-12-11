---
id: REQ-20261211-anim-r2-home
status: done
fulfilled_by: local-cursor
fulfilled_at: 2026-12-11T11:40:00-06:00
machine: Cherry
tip_sha: e55765ce
godot: F5 playtest, Godot MCP websocket 127.0.0.1:6550 (execute_input_sequence + Viewport.push_input via exec_run). Cursor godot-mcp namespace was not wired this session.
viewport: 1680x1040
---

# Result

Checkout `playtest/latest` @ `e55765ce` (requested `fca405d2` plus two later preload/UID commits already on the branch). Input: editor MCP only. No computer-use, `_dev_*`, Grant, DevChrome, or jump-to-screen. Entry: F5 → Skip intro → Middle Progress. Two parse fixes were required before Main `_ready` would run (`tutorial_guide.gd` `Rect2.offset`, `held_map.gd` fog typed as `Control`).

Headless `anim_r2_home_selftest.gd`: **FAIL** (2 of 97). `breath_null_when_reduce` **ok**. Failures: `overlay_open_pause_process` (`Tween.get_pause_mode` missing on 4.7.2) and `no_time_scale_assign` matching `Engine.time_scale` in the selftest file itself.

| id | verdict | note |
|----|---------|------|
| 01 | fail | First readable hub frame was the post-Skip iris (`01-title-alive.png`). Logo breath / Nib lantern / window twinkle not readable in that PNG. |
| 02 | pass | Fireplace, live fire, Nib on the cushion, **Study** hover tag on the left door (`02-cabin-main.png`). |
| 03 | fail | Trophy hall plaque reads Verdant Hollow, cat is in the corner, but the **board face is solid black** — no slots, gild, lever, or Nib-watch frame (`03-hall-trophy.png`). |
| 04 | fail | Journal overlay never opened. Shelf clicks opened the held map instead. `04-journal-open.png` is cabin with no book. |
| 05 | fail | Did not reach pack or challenge draft. Held map did open (`04c-held-map.png`). `05-pack-or-draft.png` is a later black/iris frame. |

## Blockers

- Trophy board draws empty black in hall (R2-A gild/claim/lever cannot be judged).
- Journal hotspot not reached on this path.
- Title juice not caught after the intro iris.
- `anim_r2_home_selftest.gd` still exits 1.

## Shots

Required names under `shots/`. Extra: `02b-back-main.png`, `03b-slot-click.png`, `04c-held-map.png`.
