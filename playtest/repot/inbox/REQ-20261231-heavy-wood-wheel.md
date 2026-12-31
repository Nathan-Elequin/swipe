---
id: REQ-20261231-heavy-wood-wheel
status: open
priority: high
branch: cursor/heavy-wood-pass2-2430
base: playtest/latest
entry: F5 playtest hub → Middle Progress → enter a dungeon (watch nest) and clear it with 1 kill then with a multi-kill if you can
created: 2026-12-31
agent: cloud
viewport: 1680x1040
---

# Heavy wood nest + collapse (Pass 2)

Cloud ship Pass 2: textured UV wedges, Pixel dust/splinters (`assets/fx/wheel/`), thicker cracks, stronger nest squash/shake, no Sprout shrink/flash, no one-frame wheel blank, collapse starts right after last defeat (no hole-collapse dead air), Spin hidden at clear, clockwise seat pops with no go-dark refill. Wheel size lock and 1.56s spin kept. Hub Sprout stays at `hub_sprout_draw_px()`.

Windowed capture GIFs (staged): `design/audit-shots/cursor/heavy_wood_nest.gif`, `heavy_wood_collapse_1kill.gif`, `heavy_wood_collapse_3kill.gif`.

## What to verify

- Nest: Sprout rides the hub from the first fall frame; land squash reads (~0.90 tall / 1.08 wide) with 3px shake; Pixel dust puffs + splinters on the rim; seats pop clockwise one at a time (not all at once, no dark-then-refill). After 0.72s the wheel sits on the fight size.
- Clear: thick jagged cracks + puff per crack; UV-mapped wood wedges fall (not flat polygons); 1-kill blasts hard then the rest crumble; multi chains with pitch step-up. Hub/Sprout stay at gameplay size the whole parade (no vanish, no gold flash shrink). Spin is gone at clear start.
- Wheel global rect / radius match at nest end, first ready, mid-fight, and right before clear.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat nest | Enter next dungeon; catch mid-fall or land squash | Heavy fall/squash; wheel size matches fight size after settle | 01-nest-land.png |
| 02 | combat ready | First ready after nest; note wheel size | Same rect/radius as shot 01 after settle | 02-ready-size.png |
| 03 | clear 1-kill | Clear a dungeon leaving one final kill | Weighty first crack, then empty wedges fall; hub Sprout size unchanged | 03-collapse-1kill.png |
| 04 | clear multi | Clear with 2+ final kills (AoE / chain) if available | Chain cracks then follow-through empties; no portraits on wedges | 04-collapse-multi.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Do not mark this request `done` from cloud.

## Outbox path

`playtest/repot/outbox/REQ-20261231-heavy-wood-wheel/`

## Selftest

`godot --headless --path . --script res://scripts/dev/heavy_wood_wheel_selftest.gd` → `HEAVY_WOOD_WHEEL_OK`.

Staged strips (not a playthrough):
- `design/audit-shots/cursor/heavy_wood_nest_strip.png`
- `design/audit-shots/cursor/heavy_wood_collapse_1kill_strip.png`
- `design/audit-shots/cursor/heavy_wood_collapse_3kill_strip.png`
