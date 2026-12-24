# Game fonts (OFL)

Wave 2 Priority 1 (Nathan swap): **Nunito** sans for all UI / dialogue / HUD.
**Crimson Pro Bold** only on key item and monster titles (`GameFonts.card_title()`).

| Role | Face | Licence |
|---|---|---|
| Body / UI / buttons / HUD | Nunito Regular / SemiBold / Bold / ExtraBold | SIL OFL 1.1 |
| Item & monster titles only | Crimson Pro Bold | SIL OFL 1.1 |

Nunito files live at `assets/ui/fonts/Nunito-*.ttf`. Crimson Pro lives under `crimson_pro/` with its `OFL.txt`.

`GameFonts` attaches `arrow_glyphs.fnt` (and `ThemeDB.fallback_font`) on every face’s `Font.fallbacks` so gameplay arrows ← → ↔ never tofu after the Nunito swap.

Legacy folders (`grenze/`, `eb_garamond/`, `open_sans/`, and unused Crimson weights) stay in tree for old refs but are not the active UI pair.
