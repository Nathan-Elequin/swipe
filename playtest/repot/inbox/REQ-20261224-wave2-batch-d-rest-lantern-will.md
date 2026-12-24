---
id: REQ-20261224-wave2-batch-d-rest-lantern-will
status: open
priority: high
branch: cursor/wave2-batch-d-rest-lantern-will-4757
created: 2026-12-24T08:40:00Z
created_by: cursor-cloud-batch-d
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → cabin → Rest Area after a clear (or continue a campaign run into Rest)
---

# Wave 2 Batch D — Rest Area, Delve Score, Lantern, Will

Rest Area polish (vitals on pot, biome Sprout, portal sign, hanging lantern, half-size floor loot + standard callouts, boss trophies, horizontal boss preview, enter anim), Dungeon Delve Score pylon, Grandpa's Lantern quest (mantel toggle + Verdant map lock + ceremony), and Grandpa's Will page-sequence unlock overhaul with progress foot.

## What to verify

- Soup pot shows HP/moves on the pot; no "N items bought" summary caption.
- Biome tracker has a mini side-profile Sprout run between panels.
- Portal has a biome name sign (no 5 gold lights); hanging lantern post between portal and Sprout (no new-item star).
- Floor loot ~64px; hover uses standard item callout above the item.
- Defeated boss trophies on the stone wall; hover uses monster callout capsule.
- Upcoming boss preview: boss left, ability right.
- Entering portal: Sprout runs right, then slight right-diagonal fade.
- Far-left pylon titled "Dungeon Delve Score" counts soup pips.
- Cabin: Lantern mantel toggles lit/dim; lit map forces Verdant Hollow with warn on other biomes.
- Will reveal: Items page → Monsters page → Locations celebration; progress foot shows unlock count / distance to next biome.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | rest | after a biome clear, before soup | vitals on pot; delve pylon visible left; half-size floor loot; biome sign on portal; hanging lantern if carrying | 01-rest-overview.png |
| 02 | rest | hover a floor item | standard item callout above that item | 02-floor-hover.png |
| 03 | rest | hover a defeated boss trophy (if any) | monster callout capsule | 03-trophy-hover.png |
| 04 | rest | enter portal | Sprout run-right then diagonal fade | 04-portal-enter.png |
| 05 | cabin main | Lantern on mantel after Shadow Abyss unlock ceremony | mantel lantern; hover on/off tip | 05-mantel-lantern.png |
| 06 | cabin map | lantern lit, open Grandpa's Map | Verdant start forced; lantern icon on route | 06-map-lantern.png |
| 07 | will | trigger a Will notch in Rest | Items page first, larger titles, progress foot | 07-will-items.png |
| 08 | will | advance to Locations on a gold notch | biome celebration page | 08-will-locations.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261224-wave2-batch-d-rest-lantern-will/`
