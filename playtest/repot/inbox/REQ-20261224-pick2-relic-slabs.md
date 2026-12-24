---
id: REQ-20261224-pick2-relic-slabs
status: open
priority: high
branch: cursor/pick2-relic-slabs-74aa
created: 2026-12-24T23:30:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue → fight until Pick-2 loot opens (or Brand New Challenge opening picks)
---

# Pick-2 floating relic slabs (Visual Picker Option A)

Restyle the Pick-2 draft choices as compact floating side-by-side relic slabs. Shared rarity framing (Common copper / Uncommon silver / Rare gold). Crimson Pro Bold item titles; Nunito body. Hotbar icon row under the title; full Shift explainer underneath with Option B keyword chips. Never cover the hotbar, combat wheel, or dungeon deck. Never move or resize the wheel when the draft opens or closes. Never show the word "Tier".

## What to verify

- Two compact relic slabs float side-by-side; the dungeon board stays clearly visible behind them.
- Wheel size and position do not jump when the pick opens or when you take a card.
- Slabs never overlap the hotbar, the combat wheel, or the dungeon deck badge.
- Both cards share the same rarity metal (copper / silver / gold) — never mixed rarities in one pick.
- Under each title: the same compact hotbar icon row the item shows on the hotbar (non-Shift).
- Under the icons: full Shift explanation text with tinted keyword chips; readable with no clipping past the gold rim.
- Item titles read as Crimson Pro Bold; body / buttons stay Nunito.
- Mouse hover + click still pick; keyboard draft shortcuts still work.
- No player-facing word "Tier" on the pick.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | dungeon pick-2 | Middle Progress → clear into a pick-2 (or Challenge opening pick) | Two floating slabs clear of wheel / deck / hotbar; shared metal rim | 01-pick2-relic-pair.png |
| 02 | dungeon pick-2 | Hover left slab | Hotbar icons under title; Shift explainer + keyword chips readable; hover lift crisp | 02-pick2-hover-left.png |
| 03 | dungeon pick-2 | Hover right slab / compare rarity | Same rarity framing on both; board still visible; no Tier word | 03-pick2-shared-rarity.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each `expect` readable in the PNG without guessing.
- Wheel rect unchanged vs pre-pick still (or note if nest tween only).
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261224-pick2-relic-slabs/`
