---
id: REQ-20261217-lollipop-hotbar
status: open
priority: normal
branch: cursor/lollipop-item-e226
created: 2026-12-17T03:40:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → start a Verdant Hollow fight with Lollipop in hand (Roster cheat or draft)
---

# Lollipop hotbar digit

Pool 1 Common sets your HP to the lowest living Monster HP. Hotbar shows that absolute number (Miasma-style). Placeholder art until Pixel delivers.

## What to verify

- Hotbar face shows a heart + the live lowest Monster HP digit (refreshes when a Monster takes damage).
- Grey / empty digit when no living Monster is on the wheel.
- Optional: hub ghost hearts jump to the absolute target on hover.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Hold Lollipop; wheel has mixed HP Monsters | Heart glyph + lowest-HP digit on the card face | 01-lollipop-digit.png |
| 02 | fight | Same fight; Defeat the lowest-HP Monster | Digit updates to the new lowest | 02-lollipop-digit-refresh.png |

## Pass criteria

- Digits match the lowest living non-shrouded Monster HP.
- No player-facing "ATK" on the card.
- Placeholder "?" art is fine.

## Outbox path

`playtest/repot/outbox/REQ-20261217-lollipop-hotbar/`
