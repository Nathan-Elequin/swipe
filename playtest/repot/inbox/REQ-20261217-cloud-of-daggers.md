---
id: REQ-20261217-cloud-of-daggers
status: open
priority: normal
tip_sha: f055f75e
branch: cursor/cloud-of-daggers-c733
created: 2026-12-17T07:00:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Cloud of Daggers on the wheel (pool 3 / Ashen Crypt Elite)
---

# Cloud of Daggers (Winded)

New Elite monster: multi-swing like Hydra, +1 swing every Spin, dies when swings exactly equal HP. Nathan-approved v2 Gemini NB3 art wired (extra / facing / wheel / slash / windup / VFX / SFX); v1 hand-pixel replaced.

## What to verify

- Cloud of Daggers shows the v2 funnel+daggers sprite (full 64×64 density extra; not v1 hand-pixel or magenta placeholder).
- Call name reads Winded; Ability shows Additional Attack / Die language with no player-facing "ATK".
- After a Spin while he is alive: wind-up strip plays, then Hydra-style ×N pip / pop.
- Take with 2+ swings: portrait slash + dagger VFX per swing.
- Winded death (swings = HP): collapse VFX, then normal Defeat.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Stage or draft Cloud of Daggers; Spin once while he is on the wheel | Real art on seat; ×N pip/pop after wind-up | 01-winded-swings.png |
| 02 | fight | Face Cloud of Daggers with 2+ swings; open inspect / callout | Ability text exact; no "ATK"; call name Winded; funnel portrait | 02-winded-inspect.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261217-cloud-of-daggers/`
