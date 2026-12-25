---
id: REQ-20261225-crystal-warden
status: open
priority: normal
branch: cursor/crystal-warden-4ea5
created: 2026-12-25T07:49:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Crystal Warden on the wheel
---

# Crystal Warden (Pool 4 Elite)

Pixel art pack + Rock of Ages Freeze / Frozen→Medium Shard wiring on `cursor/crystal-warden-4ea5`.

## What to verify

- Crystal Warden wheel / facing / slash art loads (no missing texture).
- On Spin while alive: one non-Frozen Item becomes Frozen (icy stone look + hatch).
- While Crystal Warden is alive and not Silenced: Frozen Items show "Click → Medium Shard" hint and convert on click (including Frozen Curses).
- Silence / death turns the aura off.
- Player-facing copy uses Freeze / Frozen (not Petrify) and Attack (not ATK).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Face Crystal Warden with 2+ Items; Spin once | One Item Frozen (icy stone); CW portrait/slash readable | 01-cw-freeze.png |
| 02 | combat | Click that Frozen Item while CW alive | Seat becomes Medium Shard; Frozen cleared | 02-cw-shard-claim.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261225-crystal-warden/`
