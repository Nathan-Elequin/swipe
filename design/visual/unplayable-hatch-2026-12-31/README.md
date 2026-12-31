# Unplayable hatch (2026-12-31)

Staged visual for the shared gray hatch on every unplayable hotbar seat.

- `before_freeze_vs_wealthtax.png` — Nathan's real playthrough (Ice Queen Freeze vs Oligarch Wealth Tax).
- `after_staged_hotbar.png` — staged edit of that hotbar crop: the Wealth Tax hatch drawn onto Frozen seats, clipped to the same chrome plate (158×140) as Sling / Quiet Bell. Ice aura stays outside the hatch. Not a real playthrough.
- `before_after.png` — both stacked.

Code: `ItemCard._wants_unplayable_hatch()`, `_pin_hatch_to_plate()`, `_draw_hatch_line_clipped()`, canvas-item clip on `HatchDraw`. Selftest asserts the hatch global rect stays inside the card after layout.
