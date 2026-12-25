---
id: REQ-20261224-illuminated-parchment-map
status: open
priority: high
branch: cursor/illuminated-parchment-map-4830
created: 2026-12-25T00:15:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Continue / Middle Progress → cabin fireplace → open Grandpa's Map (wall map or Space)
---

# Grandpa's Map — Illuminated Parchment Chart (Option A)

Nathan's locked Visual Picker Batch 4 redesign. Warm aged parchment folio with gilt border / compass / cartographic flourishes, clear inked lantern route, glowing lantern nodes for unlocked / active / cleared stops, Crimson Pro biome & boss titles, Nunito route / chrome / hover body, and parchment boss hover ability capsules with Option B tinted keyword chips. Navigation, unlock states, lantern progression, and player-facing copy unchanged.

## What to verify

- Held map at 1680×1040 reads as an illuminated parchment chart (gilt folio rim + compass), not a plain bare plate.
- Lantern route ink is clearly drawn; lantern-stop glows mark unlocked / active / cleared biomes.
- Hovering a living Deadly still shows the ability capsule; it is warm parchment + gilt with Option B keyword chips (icon + bold coloured word) and Crimson Pro boss name.
- Stamp click / Space close / M read-only / lantern trail lit-vs-dim still work.
- No player-facing "Tier".

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | cabin map | Fresh / early save, open Grandpa's Map | Gilt folio rim + compass; Verdant launchable; fog on later biomes; clear route ink | 01-map-fresh-folio.png |
| 02 | cabin map | Same open, hover Goblin (or other b1 Deadly) | Parchment ability capsule; Crimson Pro name; Option B keyword chips readable | 02-map-boss-hover-capsule.png |
| 03 | cabin map | Mid progress (portals through Ashen), open map | Active / cleared / unlocked lantern-stop glows; known stamps; living walkers | 03-map-mid-stops.png |
| 04 | cabin map | Lantern owned + ceremony seen, lit in loadout | Warm lantern trail beads + route icon + lit note (Nunito) | 04-map-lantern-lit.png |
| 05 | cabin map | Same, Lantern left home | Dim trail; note changes; route icon hidden | 05-map-lantern-dim.png |

## Pass criteria

- All rows shot at 1680×1040 from this branch tip.
- Folio / compass / route / capsule readable without guessing.
- Capsule still clears the wax seal hit target.
- No "Tier" in any shot.

## Outbox path

`playtest/repot/outbox/REQ-20261224-illuminated-parchment-map/`
