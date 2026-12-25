---
id: REQ-20261225-snowball-slow-roller
status: open
priority: normal
pr: 959
branch: cursor/snowball-pool2-e5f7
tip_sha: 6632a0fa9
created: 2026-12-25T07:45:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Snowball on the wheel (Crystal Cavern / Roster force if needed)
---

# Snowball Slow Roller art + Spin HP grow

Pool 2 Crystal Cavern Minion **Snowball** ships with Pixel's art pack (wheel idle/breathe, facing idle, slash Slow Roller cut-in, extra portrait) and Slow Roller: every real Spin while Snowball is alive anywhere raises current + max HP by the lowest living monster HP on the wheel (Snowball may count itself).

## What to verify

- Wheel / facing idle loop reads as Snowball (not a reused sprite).
- Slow Roller slash cut-in plays on a real Spin while Snowball is alive, including when the Spin lands on another monster.
- HP pip / max HP both rise by the lowest living HP; a second Spin stacks when Snowball is still lowest (1→2→4).
- Move onto Snowball does **not** Slow Roller.
- Quiet Bell / Silence after a grow keeps the raised HP and blocks further Slow Roller.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Face Snowball at 1 HP with higher-HP neighbors after a real Spin | Slow Roller slash portrait readable; HP shows grown (2/2) | 01-slow-roller-grown.png |
| 02 | fight | Same fight, wheel idle on Snowball | Wheel sprite is Snowball; copper Minion border | 02-wheel-idle.png |
| 03 | fight | Spin onto a neighbor while Snowball sits elsewhere at 1 HP | Snowball HP still grows (2/2) without facing him | 03-spin-elsewhere.png |
| 04 | fight | Move onto Snowball (do not Spin) | HP still 1/1 — no Slow Roller flash | 04-move-no-trigger.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261225-snowball-slow-roller/`
