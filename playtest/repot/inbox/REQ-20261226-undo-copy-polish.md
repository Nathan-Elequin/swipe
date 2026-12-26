---
id: REQ-20261226-undo-copy-polish
status: open
priority: normal
branch: playtest/latest
created: 2026-12-26T02:15:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue → fight with Nebula in hand
---

# Undo lock + ATK/BLK/tier copy polish

Nathan's four locked rulings (2026-12-25): player-facing `tier`→`rarity`, legacy `ATK`/`Atk`/`BLK`→`Attack`/`Block` in catalog explainers/abilities, no Discard keyword tooltip, Undo locked during Nebula Swap.

## What to verify

- Nebula explainer / Swap keyword tip say "same rarity" (not "tier").
- Hotbar / inspect show Attack / Block instead of ATK / BLK / Atk on cleaned cards (Shield, Dagger, Iron Chain, etc.).
- During Nebula mid-Spin Swap pick: Undo is grey/disabled; Esc does not cancel the pick.
- Discard still has no keyword tooltip row.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Hand includes Nebula + another Common; Spin onto a living enemy so Nebula fires | Banner "Nebula — pick an Item to Swap"; Undo grey/disabled | 01-nebula-undo-locked.png |
| 02 | fight | Inspect Nebula (Shift if needed) | Explainer uses "same rarity" | 02-nebula-explainer-rarity.png |

## Pass criteria

- Both rows shot at 1680×1040.
- Undo visibly locked during the Nebula pick.
- No player-facing "tier" / "ATK" / "BLK" on the cleaned cards in those shots.

## Outbox path

`playtest/repot/outbox/REQ-20261226-undo-copy-polish/`
