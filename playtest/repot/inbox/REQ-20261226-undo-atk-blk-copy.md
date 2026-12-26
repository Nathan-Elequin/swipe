---
id: REQ-20261226-undo-atk-blk-copy
status: open
priority: normal
branch: cursor/undo-atk-blk-audits-fa0f
created: 2026-12-26T02:00:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → mid-fight inspect Shield / Dagger / Magnet; Undo mid-item
---

# Undo snapshot completeness + ATK/BLK copy (Audits #3 & #4)

Cloud logic/UI ship. Local F5 should confirm inspect equations and combat log say Attack/Block (not ATK/BLK), and Undo restores fight-mutable mid-card state cleanly.

## What to verify

- Inspect Shift equation for Shield / Breastplate reads Block (not BLK); Dagger Neighbor Attack (not Neighbor ATK); Magnet Highest/Lowest Attack.
- Combat log lines use Attack / Block tags (not ATK / BLK).
- Mid-fight Undo after seeding Bookworm discards / Sandbag streak / Echo snap restores those values; no stuck moment callout / shadow FX.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | hover Shield with Shift | equation shows Block 4 (no BLK) | 01-shield-block-equation.png |
| 02 | fight | hover Dagger with Shift | equation shows Neighbor Attack (no ATK) | 02-dagger-neighbor-attack.png |
| 03 | fight | combat log after a Block gain | log tag/body say Block not BLK | 03-combat-log-block.png |

## Pass criteria

- All shots at 1680×1040.
- No literal ATK / BLK chips in the three shots.

## Outbox path

`playtest/repot/outbox/REQ-20261226-undo-atk-blk-copy/`
