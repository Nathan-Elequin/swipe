---
id: REQ-20261218-gelatinous-cube-hotbar-fix
status: open
priority: high
branch: cursor/gelatinous-cube-hotbar-fix-4837
created: 2026-12-18T19:55:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → dungeon with Gelatinous Cube (Pool 4 Boss) or force Cube curse into hand
---

# Gelatinous Cube — scaled 8/8 spawn + boss-melded hotbar card

Cloud ship: (1) Replacement Cube after devour keeps scaled ATK/HP through `_sync_wheel_stats` via `hp_locked` / `atk_locked` / `atk_innate`. (2) Hotbar Option A — live ATK/HP corner pips on the Cube sprite + clean `[skull] N` face, no dual-row overlap. (3) Boss-melded StyleBoxFlat plate (dark crimson/obsidian + gold Boss rim) instead of plain curse plum.

## What to verify

- Cube Curse hotbar card: gold Boss-weight border, dark crimson plate (not flat plum curse), green Cube sprite readable.
- Bottom-left of sprite: orange ATK burst with live number; bottom-right: red `heart_full` with live number; both update when Cube grows +1/+1.
- Bottom face band: only Defeat skull beside one bold number (HP / Defeat threshold) — no second ATK/HP row stacked on the skull.
- After growing to 8/8 and devouring a lower-HP facing enemy: that seat is a Gelatinous Cube showing **8 / 8** on the wheel (not catalog 5/5), and it stays 8/8 after a Spin / stat refresh.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | dungeon | Cube Curse in hotbar at 5/5 (or grown) | Boss-melded plate; corner ATK+HP pips; clean `[skull] N` — no overlapping dual face row | 01-cube-hotbar-boss-plate.png |
| 02 | dungeon | Use 3 other items so Cube is 8/8; hover/focus the card | Corner pips read 8 and 8; bottom shows skull + 8 | 02-cube-hotbar-8-8.png |
| 03 | dungeon | Play Cube vs facing HP &lt; 8; after replace + brief settle | Facing seat is Gelatinous Cube with ATK 8 and HP 8 on the wheel | 03-cube-wheel-8-8.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- 01/02 show corner pips + single skull number with no glyph overlap.
- 03 wheel Cube is visibly 8/8 (not 5/5).
- Plate reads as Boss-in-hand (gold rim / dark crimson), not ordinary cursed plum.

## Outbox path

`playtest/repot/outbox/REQ-20261218-gelatinous-cube-hotbar-fix/`
