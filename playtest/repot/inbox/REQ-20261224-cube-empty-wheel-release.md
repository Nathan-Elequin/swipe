---
id: REQ-20261224-cube-empty-wheel-release
status: open
priority: normal
tip_sha: 1006cfad1
branch: cursor/gelatinous-cube-empty-wheel-release-7293
created: 2026-12-24T21:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → any dungeon with Gelatinous Cube (or grant gelatinous_cube_curse via Roster/debug)
---

# Gelatinous Cube empty-wheel release

When the wheel empties while a Cube Curse is still in hand, the Cube returns to the wheel as the final opponent (Bag of Holding release feel: pulse + SFX + seat pulse), with `cube_entered` so it does not turn back into an item.

## What to verify

- Empty wheel + one `gelatinous_cube_curse` in hand → Cube seats on wheel with grown ATK/HP, phase ready, does not clear dungeon.
- Playing Enter on that seated Cube does **not** grant another hand item.
- Two Cube Curses → first release, defeat, second release, then clear.
- Loaded Bag + Cube Curse → Bag dumps first, then Cube.
- Delve empty wheel + empty delve deck behaves the same.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | dungeon | empty wheel, Cube Curse in hotbar (grown stats visible on card) | Cube seated on wheel after release pulse; hotbar curse gone; fight not cleared | 01-cube-release-seated.png |
| 02 | dungeon | after 01, face the released Cube | Inspect/face shows locked grown stats; no second curse item from Enter | 02-cube-stays-monster.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261224-cube-empty-wheel-release/`
