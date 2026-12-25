---
id: REQ-20261225-pincushion-stick-up
status: open
priority: normal
branch: cursor/pincushion-pool3-7d00
created: 2026-12-25T06:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Pincushion on the wheel (Ashen Crypt / Roster force if needed)
---

# Pincushion Stick Up art + Spin HP grow

Pool 3 Ashen Crypt Minion **Pincushion** ships with Pixel's art pack (wheel idle/breathe, facing idle, slash Stick Up cut-in, extra portrait) and Stick Up: real Spin onto him raises current + max HP by your strongest Attack Item.

## What to verify

- Wheel / facing idle loop reads as the crimson velvet pincushion duelist with sewing-pin rapier (not Needleback).
- Stick Up slash cut-in plays on a real Spin that lands on him when you hold an Attack Item.
- HP pip / max HP both rise by the strongest Attack Item; a second Spin stacks.
- Move onto him does **not** Stick Up.
- Quiet Bell / Silence after a grow keeps the raised HP and blocks further Stick Up.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Face Pincushion with Longbow in hand after a real Spin | Stick Up slash portrait readable; HP shows grown (e.g. 9/9 from 4 + 5) | 01-stick-up-grown.png |
| 02 | fight | Same fight, wheel idle on Pincushion | Wheel sprite is the crimson cushion duelist; copper Minion border | 02-wheel-idle.png |
| 03 | fight | Move onto Pincushion (do not Spin) with Longbow in hand | HP still 4/4 — no Stick Up flash | 03-move-no-trigger.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261225-pincushion-stick-up/`
