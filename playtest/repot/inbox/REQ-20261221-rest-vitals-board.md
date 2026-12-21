---
id: REQ-20261221-rest-vitals-board
status: open
priority: high
branch: cursor/rest-vitals-board-d035
created: 2026-12-21T08:00:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: rest room after clearing a dungeon (F5 playtest hub → Continue / Middle Progress → clear into rest)
---

# Rest room vitals board restyle (mock A)

Cloud wired the approved look-only restyle of the rest-room **"Comes down with you"** board (`scripts/cabin/soup_pot.gd` panel VITALS). Flat dark box → hanging `rope_sign_9.png` sign; lime rounded highlights → `soup_pool.png`; boots at 2× (48 px); empty boots → `token_move_empty.png`; real `soup_drop.png` droplet. No copy, numbers, mechanics, board position, or top-up timing changes. Staged headless renders under `/opt/cursor/artifacts/rest-vitals-*.png` are **not** a real playthrough.

## What to verify

- Board is a hanging wooden sign (cream paper, plank frame) matching the room's other signs — not a flat dark HUD box.
- Title "Comes down with you" is dark ink with no outline.
- Filled hearts / boots sit on pixel-art soup bowls (`soup_pool.png`), not lime rounded rectangles.
- Boots read at the same pixel scale as hearts (2× / 48 px).
- Empty boots are outline silhouettes (`token_move_empty.png`), not near-black tints.
- More than 6 Moves still shows one boot + dark-ink `xN` count.
- Top-up timing and vitals numbers are unchanged; never shows "ATK".

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | rest | after walk-in top-up (3 HP, 2 Moves) | wooden sign board, soup pools under filled slots, 2× boots, empty outline boots | 01-rest-vitals-after-topup.png |
| 02 | rest | 9 Moves (one foot + count) | same sign style; one boot + dark-ink x9 | 02-rest-vitals-many-moves.png |

## Pass criteria

- All rows shot at 1680×1040 via godot-mcp (real player path).
- Matches mock A (`mock_vitals_a.png`) intent.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261221-rest-vitals-board/`

## Cloud note

Staged headless shots are not a substitute for this inbox. Local Cherry fulfills with godot-mcp.
