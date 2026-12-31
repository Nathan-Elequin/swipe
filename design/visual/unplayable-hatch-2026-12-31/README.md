# Unplayable hatch (2026-12-31)

Staged visual for the shared gray hatch on every unplayable hotbar seat.

- `before_freeze_vs_wealthtax.png` — Nathan's real playthrough (Ice Queen Freeze vs Oligarch Wealth Tax).
- `after_staged_hotbar.png` — staged edit of that hotbar crop: the same Wealth Tax hatch drawn onto the Frozen seats. Not a real playthrough.
- `before_after.png` — both stacked.

Code: `ItemCard._wants_unplayable_hatch()` plus `main` wiring `_item_look.unplayable` into `set_condition_unplayable` for Frozen too.
Selftest: `scripts/dev/unplayable_hatch_selftest.gd`.
