---
id: REQ-20261217-wand-of-nope
status: open
priority: normal
tip_sha: 9447528cb59a8e8bd59a72ec04d4c8242fef3daa
branch: cursor/wand-of-nope-7392
created: 2026-12-17T07:50:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue → start a fight in Ashen Crypt (or any dungeon with Neighbors)
---

# Wand of Nope — temporary Neighbor Silence

New Pool 3 Rare Utility: click a living Neighbor to Silence them until your next Spin, then Keep the Wand. Distinct temporary seat badge ("Nope'd"), not the permanent Quiet Bell Silenced look. Pixel art wired: wand face, 4-frame wag badge, wave→poof→wag resolve, clear-on-Spin.

## What to verify

- Neighbor pick highlight shows violet/purple intent (not only the usual green mark).
- After resolve: temporary badge on the target + call line reads "Nope'd" (not "Silenced").
- Facing monster is never pickable; permanently Silenced seats are refused.
- On Spin, badge poofs out before On-Spin; a Nope'd monster that becomes facing does fire.
- Wand returns to hand (Keep).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Use Wand of Nope, pending Neighbor pick with at least one valid Neighbor | violet/purple Neighbor aim highlight on valid seats; facing not marked | 01-nope-pick.png |
| 02 | fight | After marking a Neighbor | temporary Nope badge on that seat; call line "Nope'd"; Wand still in hand | 02-noped-badge.png |
| 03 | fight | Spin after a Nope | badge gone before/with Spin land; if that seat faces, ability can fire | 03-spin-clear.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261217-wand-of-nope/`
