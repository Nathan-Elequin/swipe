---
id: REQ-20261224-new-unlocks-biome-ignition
status: open
priority: high
branch: cursor/new-unlocks-biome-ignition-87b1
tip_sha: 3bffcee3b
created: 2026-12-24T23:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → rest room Will unlock (or Brand New → finish tutorial → post-tutorial unlock; cabin lever portal for biome ignition)
---

# New Unlocks — Heirloom Trunk / Spotlight Stage / Portal Ignition

Nathan's locked Visual Picker redesign for Will / bucket unlock reveals and biome portal unlocks. Presentation only — unlock math and saves unchanged.

## What to verify

### New Unlocks — Items & Monsters (2-panel)

- One unlocks page shows **Items** (left) and **Monsters** (right) together — not sequential pages.
- Items sit in an open **Heirloom Trunk** panel (cabin warmth, trunk art accent): Crimson Pro Bold titles, Common / Uncommon / Rare rarity borders + badges (never "Tier"), Option B keyword chips + ability summary.
- Monsters sit on a **Looming Spotlight Stage**: Minion / Elite / Boss badge, animated idle where available, Crimson Pro Bold name, ability header/call + keyword chips + body, HP/Attack chips.
- Clean at 1680×1040 for items-only, monsters-only, or both.

### New Unlocks — Biomes (Portal Ignition)

- Gold Will notch / portal unlock uses widescreen **Portal Ignition Cinemascope** (letterbox + biome-tinted glow/embers + portal art).
- Bottom strip reads **Stirring Next** with silhouettes of upcoming unlock-track threats.
- Hint makes clear these are mountain-wide (global Will / later pools) — do **not** claim they only appear in the newly opened biome.

### Chrome

- Nunito on body/UI; Crimson Pro Bold only on item/monster titles and key section titles.
- No player-facing word "Tier". Title "Spinheritance" elsewhere unchanged.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | unlock | Will notch with items + monsters fully revealed | 2-panel Trunk + Spotlight; rarity badges; keyword chips readable | 01-unlocks-2panel.png |
| 02 | unlock | hover / focus one item relic | Common/Uncommon/Rare rim + ability chips; Crimson title | 02-item-trunk.png |
| 03 | unlock | hover / focus one monster plaque | Minion/Elite/Boss badge; spotlight stage; ability breakdown | 03-monster-spotlight.png |
| 04 | unlock | gold biome notch (Crystal / Cinder) | Portal Ignition cinemascope + Stirring Next strip | 04-biome-ignition.png |
| 05 | unlock | Stirring Next chips visible | Silhouettes + "Stirring Next"; no false biome-only claim | 05-stirring-next.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261224-new-unlocks-biome-ignition/`
