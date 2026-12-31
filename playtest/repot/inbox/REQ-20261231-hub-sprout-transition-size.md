---
id: REQ-20261231-hub-sprout-transition-size
status: open
priority: high
branch: cursor/hub-sprout-transition-size-e428
base: playtest/latest
entry: F5 playtest hub → Middle Progress → clear a dungeon (watch fold) and enter the next (watch nest drop-in)
created: 2026-12-31
agent: cloud
viewport: 1680x1040
---

# Hub Sprout size through nest + clear fold

Cloud fix: dungeon-clear parade overlay still used the old hub scale `1.5` (96px) after gameplay hub Sprout moved to ~137px (`HUB_SPROUT_SCALE` 2.145). Overlay now matches `boss_wheel.hub_sprout_draw_px()` and pins to `hub_sprout_rect_local()` so Sprout does not shrink for the fold / proud hold. Nest drop-in already drew via the hub path; confirm it stays the same size. Wheel resting rect and 1.56s spin untouched. Staged strip in the PR is not a real playthrough.

## What to verify

- During clear fold / proud hold, hub Sprout stays the same on-screen size as during a normal fight.
- During nest drop-in for the next dungeon, hub Sprout stays that same size (no pop to a smaller sprite).
- Wheel size, hub ring, and Spin timing feel unchanged.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat wheel | Mid-fight, ready / fighting, hub Sprout idle | Gameplay reference size (~137px box), centered | 01-hub-gameplay.png |
| 02 | clear resolve | Freeze / catch fold mid (~t 0.5–1.1) or proud hold | Overlay Sprout same size as shot 01, not the old 96px | 02-clear-fold.png |
| 03 | nest drop-in | Next dungeon wheel dropping from top | Sprout same size as shot 01 while the wheel settles | 03-nest-drop.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Do not mark this request `done` from cloud.

## Outbox path

`playtest/repot/outbox/REQ-20261231-hub-sprout-transition-size/`

## Selftest

`godot --headless --path . --script res://scripts/dev/hub_sprout_transition_size_selftest.gd` → `HUB_SPROUT_TRANSITION_SIZE_OK`.

Staged strip (not a playthrough): `design/audit-shots/cursor/hub_sprout_transition_size_strip.png`
