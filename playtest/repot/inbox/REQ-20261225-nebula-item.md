---
id: REQ-20261225-nebula-item
status: needs_fix
priority: normal
branch: playtest/latest
created: 2026-12-25T23:45:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → dungeon fight with Nebula in hand
---

# Nebula item art + hotbar countdown

Cloud ship: new Pool 4 Rare Utility item **Nebula** (`nebula`) with Pixel-approved art and live `[2]`→`[1]` Spin countdown on the hotbar.

## What to verify

- Nebula art reads as a nebula / cosmic cloud object (not a duplicate of another item).
- Unplayable face shows the live countdown number (like Hex).
- After one Spin fire, the printed ability / face shows `[1]` / `1`.
- After two fires, Nebula Discards itself (no 0-charge card left).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Nebula in hand at dungeon start (countdown 2) | Nebula sprite + face shows 2; card reads Unplayable | 01-nebula-hotbar-2.png |
| 02 | fight | After one real Spin that fired Nebula | Face / ability countdown shows 1; enemy Silenced badge if facing had an ability | 02-nebula-after-spin-1.png |

## Pass criteria

- Shots at 1680×1040 (or note viewport).
- Art and countdown readable without guessing.
- `RESULT.md` marks each id pass/fail.

## Outbox path

`playtest/repot/outbox/REQ-20261225-nebula-item/`
