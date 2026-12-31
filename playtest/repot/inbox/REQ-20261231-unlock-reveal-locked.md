---
id: REQ-20261231-unlock-reveal-locked
status: open
priority: high
branch: cursor/unlock-reveal-locked-design-ffd9
created: 2026-12-31T23:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New → finish/skip tutorial → post-tutorial unlock (17 items + 14 monsters); also Middle Progress → rest Will notch; cabin lever portal for biome
---

# Unlock Reveal — restore locked Heirloom Trunk + Spotlight Stage

Cloud agent restored Nathan's Dec 24 locked two-panel New Unlocks design (Items = Option A trunk, Monsters = Option C looming spotlight) via shared `scripts/ui/unlock_reveal_view.gd`. Staged headless shots are under outbox; local Cursor should verify with godot-mcp on a fresh save through the real player path.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | unlock | post-tutorial Pool 1 first page | warm cabin trunk left, spotlight stage right, ~3 large cards/side, Onward clear of panels | 01_pool1_first_page.png |
| 02 | unlock | post-tutorial last page | remaining unlocks reachable; no clipping of names/abilities | 02_pool1_last_page.png |
| 03 | unlock | Will notch mid-animation | Will bar filling; items rising from trunk / monsters emerging | 03_will_mid.png |
| 04 | unlock | Will notch settled | both panels readable; hover popup on one card (no white sheet) | 04_will_settled_hover.png |
| 05 | unlock | items-only notch | trunk theme only; stage hidden | 05_items_only.png |
| 06 | unlock | monsters-only notch | spotlight stage only; no trunk on right | 06_monsters_only.png |
| 07 | unlock | biome portal | Portal Ignition + Stirring Next unchanged | 07_biome_portal.png |

## Pass criteria

- 1680×1040 shots
- No flat clipped grid; large cards; Common/Uncommon/Rare and Minion/Elite/Boss (never Tier)
- Monster panel has no trunk; dismiss button does not overlap cards

## Outbox path

`playtest/repot/outbox/REQ-20261231-unlock-reveal-locked/`
