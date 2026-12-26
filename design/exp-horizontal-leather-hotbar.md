# Experiment: Horizontal Recessed-Leather Hotbar

> **Reverted 2026-12-26.** Nathan played it and did not like the single row: "I don't like
> the single row item bar, so I want to revert to the two row item bar." The game is back on
> two rows of five (`scripts/dev/two_row_hotbar_selftest.gd`). The rest of this page is history.
> One thing the sample got wrong: the shorter bar did let the wheel grow (594 → 789 px wide
> at 1680×1040), so going back to two rows returns the wheel to its earlier size.

Branch: `exp/horizontal-leather-hotbar` (from `playtest/latest`)  
Date: 2026-12-24  
Source: Nathan's Visual Picker Batch 2 notes (Hotbar & Item Cards)

## What this sample does

- One row of **10** wide-short item cards in a **recessed leather belt** tray (warm dark StyleBoxFlat + brass rim).
- **Rarity = border metal only** (copper / silver / gold). Rank pips hidden on hotbar seats. No player-facing "Tier".
- **Idle:** sprite + Crimson Pro title + existing hotbar face icons (`item_face.gd`).
- **Hover or E (Explain):** longer Ability / explainer body **inside** the card (grows downward to `CARD_H_DETAIL`). Face icons hide while detail is up.
- **Keys:** seats are `1`–`10` along the belt (no Shift bottom row on this branch — that was the old 2×5 layout).
- **Hard wheel lock:** this branch does not move or resize the dungeon wheel. The shorter single-row hotbar only frees vertical space under it.

## How to try it

1. Check out `exp/horizontal-leather-hotbar` (or say **load it** on Cherry).
2. F5 → Middle Progress → fight.
3. Hover a hotbar seat; hold Shift on another.
4. Confirm 10 seats fit at 1680×1040 with no wheel / deck overlap.

## Selftest

```bash
godot --headless --path . --script res://scripts/dev/horizontal_leather_hotbar_selftest.gd
```

Expect `HORIZONTAL_LEATHER_HOTBAR_OK`.

## Repot

`playtest/repot/inbox/REQ-20261224-exp-horizontal-leather-hotbar.md` — local Cherry shots when ready.

## Not in this sample

- Combat HUD chrome redesign
- Changing face glyph recipes
- Merging to `playtest/latest` / `main` (draft PR only)
