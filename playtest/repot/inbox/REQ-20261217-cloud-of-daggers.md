---
id: REQ-20261217-cloud-of-daggers
status: open
priority: normal
tip_sha: 252f7ce2
branch: cursor/cloud-of-daggers-c733
created: 2026-12-17T07:00:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Cloud of Daggers on the wheel (pool 3 / Ashen Crypt Elite)
---

# Cloud of Daggers (Winded)

New Elite monster: multi-swing like Hydra, +1 swing every Spin, dies when swings exactly equal HP. Placeholder art until Pixel delivers.

## What to verify

- Cloud of Daggers appears on the wheel with placeholder art (loud stand-in tile is OK).
- Call name reads Winded; Ability shows Additional Attack / Die language with no player-facing "ATK".
- After a Spin while he is alive, Hydra-style ×N pip / pop shows the new swing count.
- Take while facing him with 2+ swings hits that many times at Attack 2 (Block per swing).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Stage or draft Cloud of Daggers; Spin once while he is on the wheel (facing or neighbor) | ×N swing pop or double/×N pip visible; portrait/placeholder readable | 01-winded-swings.png |
| 02 | fight | Face Cloud of Daggers with 2+ swings; open inspect / callout | Ability text exact; no "ATK"; call name Winded | 02-winded-inspect.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261217-cloud-of-daggers/`
