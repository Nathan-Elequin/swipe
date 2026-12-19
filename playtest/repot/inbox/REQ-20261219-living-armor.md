---
id: REQ-20261219-living-armor
status: open
priority: normal
branch: cursor/living-armor-harmaments-4948
created: 2026-12-19T05:20:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Living Armor on the wheel
---

# Living Armor (Harmaments)

Pool 1 Minion with Pixel journal/facing/wheel idle (4 frames), Harmaments slash cut-in (5 frames), and ability SFX. Block gains overwrite every living unsilenced Living Armor's Attack.

## What to verify

- Wheel seat shows Living Armor idle loop; facing portrait matches.
- Gaining Block (Shield) sets Attack to that Block amount and plays slash cut-in + clank SFX.
- Off-face Living Armor seats also update Attack.
- Quiet Bell freezes the current Attack; further Block gains do not change it.
- Journal / inspect shows Harmaments copy (no player-facing "ATK").

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Living Armor facing, before Block | printed 3/3, idle readable (hollow collar + salute) | 01-living-armor-face.png |
| 02 | fight | after Shield (+4 Block) | Attack pip shows 4; slash/cut-in residue OK | 02-living-armor-after-block.png |
| 03 | fight | second Living Armor off-face also on wheel after Block | both seats show overwritten Attack | 03-living-armor-wheel.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261219-living-armor/`
