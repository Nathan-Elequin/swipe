---
id: REQ-20261209-art-previews
status: done
fulfilled_by: local-cursor
fulfilled_at: 2026-12-09T17:58:00-06:00
machine: Cherry
tip_sha: e3d62926
godot: F5 playtest, Godot MCP websocket 6550 (execute_input_sequence + Viewport.push_input via exec_run). Cursor godot-mcp namespace was not wired this session.
---

# Result

Checkout `art/previews-dec9` @ `e3d62926` (on-screen BuildStamp `e3d62926*`). Viewport **1680×1040**. Input: Godot editor MCP on `127.0.0.1:6550` only — `execute_input_sequence` keys (F12, Right, Esc, Space) and `exec_run` `Viewport.push_input` mouse. No computer-use, no OS mouse, no `_dev_*` / Grant / DevChrome / jump-to-screen. Allowed hotkey: **F12** Art Preview room on the title. Fresh save: wiped existing save, **New Game**, commitment picker (first visible Pick was the right-hand card; run still entered **Verdant Hollow** via map START HERE).

| id | verdict | note |
|----|---------|------|
| 01 | pass | Spinheritance title; Art Preview closed. (Wiped save later showed New Game.) |
| 02 | pass | I06: copper/silver/gold bursts, boot/shield/knife sprites, static wheel for scale, path overlay. |
| 03 | pass | I07: sack interior plate with 10 real item icons in two rows. Title trophy-board gold edge leaks on the left. |
| 04 | pass | I09: postcard 1:1 and ×2 on rope-exit cavern. |
| 05 | pass | I12: full-screen stairs; Sprout idle on a lower step. |
| 06 | pass | I13: capsule 1:1 and ×2, no logo type. Playtest moon badge sits on the ×2 plate. |
| 07 | pass | I14: banner fitted across 1680. |
| 08 | pass | I15: centred bestiary page with a goblin still in the hollow. |
| 09 | pass | Esc closed the room; title menu returned. |
| 10 | pass | Verdant ready/fight: layered forest parallax; wheel centered in the usual nest (Spin hub, Take/Safe, hotbar). No move/resize vs locked combat nest. |
| 11 | fail | Cinder Boss-rank not reachable on this Brand New save. Held map still clouds Cinder Forge / later pieces. Did not use a jump-to-screen. |
| 12 | fail | Pause **Give up** skipped DefeatSpotlight and went to walk-home / trophy room. Painted death plate not shown on that path. |
| 13 | fail | Sack peek not reached. Pause **Peek** is hidden in-run; rope-exit never opened (Give up left the dungeon). |
| 14 | pass | Esc pause: campfire behind the veil; settings board unmoved. Editor chrome (Play Latest / Roster / Script) visible at the bottom as usual in F5. |
| 15 | pass | Title Settings: campfire Backdrop, board unmoved. |

## Blockers

- **11** needs a save that can face a Cinder Boss-rank monster (Brand New map still missing those pieces).
- **12** needs a real in-fight death (HP to 0), not Give up.
- **13** needs rope-exit (or a visible Peek control) after a real run.

## Wheel nest

Shot 10: wheel is viewport-centered over Verdant parallax; Take/Safe sit under it; hotbar below. Shot 11 missing, so no Cinder-vs-Verdant rect compare. Nothing in 10 suggests the nest moved or resized.

## Looks wrong (also in chat)

1. I07 left edge: living-title trophy frame shows through the sack page.
2. Playtest moon / SHA badge overlays I13’s ×2 capsule and every preview page.
3. Give up does not exercise the I08 death plate.
4. Cinder swap unverified on a fresh Brand New path.

## Shots

Required PNGs under `shots/` (plus scratch `_*.png` of the player path). Input helper: `_mcp_drive.py`.
