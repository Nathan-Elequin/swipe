---
id: REQ-20261217-goblin-queen
status: open
priority: normal
branch: cursor/goblin-queen-boss-98ab
tip_sha: b13cfe25
created: 2026-12-17T07:00:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → force-face Goblin Queen (Roster or debug) with Shield in hand and other monsters on the wheel
---

# Goblin Queen — Goblin Riot

Cloud ship: Pool 4 tier 3 Boss `goblin_queen` (14 HP / 2 Attack, call Goblin Riot). Placeholder art reuses Spider Queen sprite until Pixel delivers. Verify Use → clockwise Attacks on other monsters, lethal → Goblin transform (no Defeat), Silence off, Move no Riot.

## What to verify

- Facing or not: Use Shield with Goblin Queen on the wheel — she Attacks every other living monster clockwise from the seat next to her (quick sequential hits).
- A monster that would die from her hit becomes a Goblin in place (Boss included); seat count stays 6; no Defeat tally / Flee from that transform.
- A Goblin neighbor takes no Attack damage from the Riot.
- Quiet Bell on the Queen: Use an Item — no Riot.
- Move left/right does not trigger Riot.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | face Goblin Queen, inspect | name Goblin Queen; call Goblin Riot; Ability text; placeholder art readable | 01-inspect.png |
| 02 | combat | after Shield Use mid-sweep or just after | other seats damaged or Goblinized; Queen still present | 02-after-riot.png |
| 03 | combat | Quiet Bell Queen then Use | neighbors untouched by Riot | 03-silenced.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261217-goblin-queen/`
