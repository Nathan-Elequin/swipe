---
id: REQ-20261226-cube-seat-loot
status: open
priority: high
tip_sha: 924bb94ce
branch: cursor/gelatinous-cube-seat-loot-9019
created: 2026-12-26T01:50:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → dungeon with Gelatinous Cube in the deck or on the wheel
---

# Gelatinous Cube replacement seating + pick-2 loot

When Gelatinous Cube jumps from the wheel into the hotbar, the vacated seat must refill from the dungeon deck with the normal seating sequence (On-Seat anim/SFX + pick-2 loot), so the player is not shortchanged an item.

## What to verify

- Seating Gelatinous Cube still grants its normal seating loot / Enter→Curse item path.
- After Cube leaps into the hotbar, the next deck monster seats in that slot with seating anim/SFX.
- That replacement triggers pick-2 loot (same as any other hole fill).
- Empty dungeon deck: Cube still becomes a Curse item; no softlock / stuck hole.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | dungeon | Gelatinous Cube seated, Enter fires | Cube slash/leap into hotbar as Curse item; seat vacated | 01-cube-leap-hotbar.png |
| 02 | dungeon | right after 01 with cards left in dungeon deck | Replacement monster seated; pick-2 loot panel open for that seating | 02-replace-pick2.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261226-cube-seat-loot/`
