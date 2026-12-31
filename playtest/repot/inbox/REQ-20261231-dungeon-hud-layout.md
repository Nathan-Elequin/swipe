---
id: REQ-20261231-dungeon-hud-layout
status: open
priority: high
branch: cursor/dungeon-hud-layout-191b
created: 2026-12-31T11:15:00-06:00
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue into Verdant Hollow fight (or qa_staging_fight)
---

# Dungeon HUD layout — Copy debug log, Moves pip, biome strip

Three dungeon-fight chrome tweaks from Nathan (11:04 AM CT Dec 31). Cloud agent cannot F5; local Cherry should shoot these on the PR branch tip.

## What to verify

- **Copy debug log** sits stacked above **Copy my hand** (same right column as Feedback), and does **not** cover any hotbar slot at 1680×1040 (or letterboxed 16:9).
- **Moves** circle: must be visible left of the wheel with Moves left (stage with Moves = 4, also check 10). Movement keyword pip is ~1.8× larger; number is slightly upper-left of center; pip is slightly lower-right; both stay inside the gold circle; count still ticks / pops as before.
- **Verdant Hollow · Dungeon 1** (biome strip) sits just right of the playtest moon / goal ring with a small gap (~10px), not centered far right, and still fits a long area name without covering the moon or the wheel.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Verdant Hollow dungeon fight, hotbar filled, moon visible, Moves = 4 (Moves circle must show) | Full fight HUD: strip next to moon; Moves circle with 4 + enlarged boot; Copy debug above Copy my hand, clear of hotbar | 01-fight-full.png |
| 02 | fight | same; crop Moves circle via count_global_rect (not a card star) | 2× nearest crop of Moves circle — number UL, pip LR, both inside circle | 02-moves-circle-2x.png |
| 05 | fight | same fight with Moves = 10 | Full fight HUD with two-digit Moves still inside the circle | 05-fight-full-moves-10.png |
| 06 | fight | Moves = 10 crop | 2× crop of Moves circle showing "10" | 06-moves-circle-10-2x.png |
| 03 | fight | same; bottom-right crop | Copy debug log / Copy my hand / Feedback clear of hotbar right edge | 03-copy-debug-vs-hotbar.png |
| 04 | fight | same; top-left crop | Moon ring + biome strip with visible gap, strip not overlapping moon | 04-moon-and-title.png |

## Pass criteria

- All rows at 1680×1040 (or note viewport).
- No overlap of Copy debug log with hotbar slots.
- Moves pip reads larger than pre-change; pair balanced on diagonal.
- Biome strip left of previous center, beside moon with a clear gap.

## Outbox path

`playtest/repot/outbox/REQ-20261231-dungeon-hud-layout/`
