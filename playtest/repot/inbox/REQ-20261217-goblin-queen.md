---
id: REQ-20261217-goblin-queen
status: open
priority: normal
branch: cursor/goblin-queen-boss-98ab
tip_sha: 0d0ccd17900c287370ca4e08be0ada41be94e22c
created: 2026-12-17T07:00:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → force-face Goblin Queen (Roster or debug) with Shield in hand and other monsters on the wheel
---

# Goblin Queen — Goblin Riot + unique art

Cloud ship: Pool 4 tier 3 Boss `goblin_queen` (14 HP / 2 Attack, call Goblin Riot). Riot is 2× faster. After a Use she Attacks clockwise others, then herself, then you. Lethal hits become Goblins. If she leaves mid-sequence (often her self-hit), you are skipped. Full Block on her player Attack beats her (not a Goblin).

## What to verify

- Use a counted Item with 0 Block: riot pose (faster), clockwise glaive, then her own seat, then she Attacks you.
- A monster that would die from her hit becomes a Goblin in place; seat count stays 6; no Defeat tally from that transform.
- If she would Defeat herself, she becomes a Goblin and you are not Attacked.
- Shield / enough Block: she still sweeps the wheel, then her Attack on you is fully blocked and she is beaten (leaves, not a Goblin).
- Quiet Bell on the Queen: Use an Item — no Riot.
- Move left/right does not trigger Riot.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | face Goblin Queen, inspect | name Goblin Queen; call Goblin Riot; unique 64 art (crown + glaive) | 01-inspect.png |
| 02 | combat | after Shield Use mid-sweep or just after | other seats damaged or Goblinized; Queen still present | 02-after-riot.png |
| 03 | combat | Quiet Bell Queen then Use | neighbors untouched by Riot | 03-silenced.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261217-goblin-queen/`
