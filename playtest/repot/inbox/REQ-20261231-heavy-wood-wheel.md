---
id: REQ-20261231-heavy-wood-wheel
status: open
priority: high
branch: cursor/heavy-wood-wheel-2430
base: playtest/latest
entry: F5 playtest hub → Middle Progress → enter a dungeon (watch nest) and clear it with 1 kill then with a multi-kill if you can
created: 2026-12-31
agent: cloud
viewport: 1680x1040
---

# Heavy wood nest + collapse

Cloud ship: dungeon-start nest is a 1.20s heavy wood fall/squash with dust and clockwise seat pops; dungeon-clear fold is replaced by a ≤2.2s empty-wedge wood collapse (final-resolution kills crack first in kill order; earlier empties follow). Wheel size is locked to one gameplay rect from nest land through fights and clear (setup no longer uses the larger draft band). Hub Sprout stays at `hub_sprout_draw_px()`. Staged strips in the PR are not a real playthrough.

## What to verify

- Nest: empty wheel falls from above, lands with squash, dust along the bottom rim; seats pop in clockwise (not all at once). After 0.72s the wheel sits on the fight size — no later resize.
- Clear: shudder + cracks, then empty wood wedges tip out and fall (no monster portraits). Single last kill feels weightier; 3+ final kills chain-crack. Hub/Sprout stay put at gameplay size. Endless still collapses in place and stops before crouch.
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
