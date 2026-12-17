---
id: REQ-20261217-scaredcrow
status: open
priority: normal
branch: cursor/scaredcrow-monster-485e
created: 2026-12-17T03:35:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → force-face Scaredcrow (Roster or debug) with Shield in hand
---

# Scaredcrow Use → Flee The Coop

Cloud ship: new Elite monster Scaredcrow (Pool 3). Placeholder magenta PNG until PixelLab art. Verify slash portrait, +2 Attack count-up, Flee spin, and inspect Flee keyword.

## What to verify

- Facing Scaredcrow, Use Shield: slash cut-in "Flee The Coop", Attack counts 4→6, then Flee (wheel auto-Spins). Scaredcrow stays on the wheel with HP.
- Inspect Ability shows Flee as a keyword with the Flee tooltip.
- Placeholder art is the magenta "?"-style stand-in (or magenta tile), not another card's sprite.
- Second Use while facing him again stacks Attack +2 more (to 8).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | face Scaredcrow, inspect | name Scaredcrow, call Flee The Coop, Ability has Flee link | 01-inspect.png |
| 02 | combat | after Shield Use mid-slash or post +2 | Attack shows 6 (or count-up), not defeated | 02-after-use.png |
| 03 | combat | after Flee resolves | not facing Scaredcrow; he remains on wheel | 03-after-flee.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261217-scaredcrow/`
