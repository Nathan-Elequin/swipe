---
id: REQ-20261226-solid-biome-progress-icons
status: open
priority: normal
branch: playtest/latest
created: 2026-12-26T03:15:00Z
created_by: pixel
viewport: 1680x1040
entry: F5 Title screen + Rest Area mid-run (Option B Cuphead run tracker)
---

# Solid Centered Biome Progress Icons (15 PNGs)

Replaced all 15 `assets/ui/title/progress/biome_{verdant_hollow,crystal_cavern,ashen_crypt,cinder_forge,shadow_abyss}_{gray,entered,cleared}.png` (36×36 RGBA 1× native pixel grid, binary alpha, `#100e0c` outline) with solid interior panels and centered, enlarged emblems (Cinderforge flame nudged +2px down to sit dead-center).

## What to verify

- Title screen biome progress row shows all 5 badges cleanly with no dark lower slot.
- Rest Area Option B Cuphead Run Tracker shows crisp 2× solid centered icons with clear gray/entered/cleared contrast.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | title | Title screen with progress strip visible | Solid centered biome icons, no lower dark slot | 01-title-biome-icons.png |
| 02 | rest | Mid-run Rest Area with Option B tracker | Crisp 2× solid centered icons along brass rail | 02-rest-tracker-icons.png |
