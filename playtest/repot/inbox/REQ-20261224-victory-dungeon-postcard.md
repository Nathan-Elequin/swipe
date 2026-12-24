---
id: REQ-20261224-victory-dungeon-postcard
status: open
priority: high
branch: cursor/victory-dungeon-postcard-421a
base: playtest/latest
created: 2026-12-24T23:30:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → clear a dungeon / finish an outing so the Postcard opens (cabin Postcard tag, or auto after homecoming); also Endless clear Continue; Abyss victory code card if available
---

# Victory / Dungeon Clear — Dungeon Postcard (Visual Picker Option B pivoted)

Restyles Victory / Dungeon Clear & Homecoming Haul as a rich illustrated **Dungeon Postcard** at 1680×1040: large Haul Score seal at the top, cleared-dungeon biome backdrop, Sprout celebrating (uniform aspect, no horizontal squash), Boss trophies, brought-home items with Common copper / Uncommon silver / Rare gold borders. Action buttons (Copy / Save picture / Close; Endless Continue; Victory Code Keep playing / I'm done) stay on postcard chrome. Haul math, victory codes, unlocks, and saves unchanged.

## What to verify

- Postcard opens with a large top Haul Score (or Grandpa's Will) seal/badge readable from across the room.
- Biome splash fills the postcard scene; Sprout victory pose is square (no squash).
- Brought-home item sprites show rarity metal borders (copper / silver / gold); new finds get a gold pip.
- Boss trophies sit beside Sprout when bosses were beaten.
- No player-facing "Tier". Title uses Crimson Pro; body/UI Nunito.
- Endless clear title + Continue still centered; victory code card still sends/claims.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | cabin | Open Postcard after a home outing with items + a Boss | Large top score seal; biome backdrop; Sprout celebration; rarity-bordered items; Boss trophies; Copy/Save/Close clear | 01-postcard-home.png |
| 02 | cabin | Open Postcard after a loss outing | Left Behind section; score seal still prominent; no squash on Sprout | 02-postcard-lost.png |
| 03 | endless | Clear a floor in Endless; wait for Continue | Crimson title; Continue centered; tally still works | 03-endless-clear.png |

## Pass criteria

- All rows shot at 1680×1040.
- Score badge is the top centerpiece (much larger than the old 36 px line).
- Sprout aspect is uniform in every shot.
- No "Tier" in any shot.

## Outbox path

`playtest/repot/outbox/REQ-20261224-victory-dungeon-postcard/`
