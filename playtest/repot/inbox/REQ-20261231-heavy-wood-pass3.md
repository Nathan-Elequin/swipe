---
id: REQ-20261231-heavy-wood-pass3
status: open
priority: high
branch: cursor/heavy-wood-pass3-2430
base: playtest/latest
entry: F5 playtest hub → Middle Progress → enter a dungeon (watch nest) and clear it with 1 kill then with a multi-kill if you can
created: 2026-12-31
agent: cloud
viewport: 1680x1040
---

# Heavy wood Pass 3 (real-delve verify)

Cloud Pass 3 after Nathan's real-delve capture of #1083. Fixes: live wheel snapshot wedges (no procedural stripes), no ghosting before break, jagged shared break edges, opaque cracks on top, 1-kill blast split, death anims before collapse, hub drop under Sprout, Sprout from first fall frame, readable fall, clockwise seat pop with no early dump, dust behind wheel, clear dead panel.

Staged real-delve GIFs (≤3MB, wood-only pieces, no dark flash): `design/audit-shots/cursor/heavy_wood_pass3_dropin_staged.gif`, `heavy_wood_pass3_1kill_staged.gif`, `heavy_wood_pass3_3kill_staged.gif`.

Follow-up on #1084 review: `wood_chrome_suppress` draw flag; capture before vacate so pieces never show monsters; `wood_atlas_hold` skips cleared-wheel dim between death and shudder.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat nest | Enter next dungeon; mid-fall | Sprout in hub from first frame; readable fall | 01-nest-fall.png |
| 02 | combat nest | Land + seat pop | Dust behind rim; seats one-at-a-time clockwise | 02-nest-seats.png |
| 03 | clear 1-kill | Final single kill | Weighty blast wedge then rest; real wood texture | 03-collapse-1kill.png |
| 04 | clear multi | 2+ final kills | Death anims then collapse; hub drops under jump | 04-collapse-multi.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each `expect` readable without guessing.
- Do not mark `done` from cloud.

## Outbox path

`playtest/repot/outbox/REQ-20261231-heavy-wood-pass3/`
