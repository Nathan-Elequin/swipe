---
id: REQ-20261225-portal-signs-option-a
status: open
priority: high
branch: cursor/portal-signs-option-a-7f15
tip_sha: d45645e92
created: 2026-12-26T01:40:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Continue / Middle Progress → clear a dungeon into Rest Area with next biome Crystal Cavern (b2) and portal awake
---

# Option A hanging Portal Signs

Nathan's approved Option A: carved dark-oak hanging signs on two forged-iron ceiling chains, with a clear visible gap above the wooden doorframe lintel.

## What to verify

- Crystal Cavern hanging sign (`rest_portal_sign_crystal.png`, 376×140) sits at top-left ~(1184, 243).
- Two iron chain strips run from the ceiling (`y = 0`) down into the sign's top rings (no gap at ceiling or rings).
- Clear gap (~12 px) between the sign bottom (`y ≈ 383`) and the wooden lintel outline (`y ≈ 395`) — sign must not touch or overlap the doorframe.
- Sign art is Nearest-filtered pixel art (no blur).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | rest area | portal awake, next biome Crystal Cavern | hanging crystal sign + full ceiling chains + lintel gap | 01-crystal-hanging-sign.png |

## Pass criteria

- Shot at 1680×1040.
- Chains readable from ceiling into the sign rings.
- Gap above the doorframe lintel is clearly visible (sign not sitting on the wood).
- RESULT.md marks id 01 pass/fail.

## Outbox path

`playtest/repot/outbox/REQ-20261225-portal-signs-option-a/`
