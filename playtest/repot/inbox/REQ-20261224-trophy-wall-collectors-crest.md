---
id: REQ-20261224-trophy-wall-collectors-crest
status: open
priority: high
branch: cursor/trophy-wall-collectors-crest-f3b9
tip_sha: 824203a5a
created: 2026-12-24T23:50:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: cabin hall via F5 playtest hub → Middle Progress → walk right into Trophy Hall
---

# Trophy Wall — Option A mounts + Option C Collector's Crest

Nathan's locked Visual Picker redesign for the Trophy Hall wall. Mounted rarity-grouped shelves plus a clickable Collector's Crest, with boss mounts (skull defeat counters + unencountered silhouettes). Presentation only — banked/map/lever math and knapsack→slot fly-in stay the same. Never show the banned rank label; use Common / Uncommon / Rare and Commons / Uncommons / Rares.

## What to verify

- Each biome face shows copper / silver / gold rarity rails with Commons / Uncommons / Rares labels (no banned rank word).
- Top-left Collector's Crest is clickable; shows home / total; hover tip uses `board.rank.count`.
- Crest click opens Grandpa's Journal.
- Boss mount strip under the oak face lists that biome's bosses.
- Unencountered bosses use the generic plate silhouette (not unique boss art).
- Encountered bosses show art + skull icon + defeat count from `monster_record.beaten` (0 when missing).
- Knapsack→slot flying item animation still lands smoothly on rarity mounts.
- Item parchment tag (if shown) uses Crimson Pro for the title and Option B keyword chips on ability text.
- Nunito on UI labels; no player-facing banned rank word.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | hall | Middle Progress; hall face Verdant | Crest top-left with count; rarity rails labelled; boss strip visible under oak | 01-verdant-crest-rails-bosses.png |
| 02 | hall | Same save; hover Collector's Crest | Tip shows "N of M brought home" | 02-crest-hover-tip.png |
| 03 | hall | Save that has never met Dragon (or Brand New → unlock hall) | Dragon mount is dark generic plate silhouette; no spoiler art | 03-unencountered-boss-silhouette.png |
| 04 | hall | Save with dragon beaten ≥1 (or Middle Progress if record has it) | Dragon art colour; skull + defeat number under mount | 04-boss-defeat-counter.png |
| 05 | hall | After a homecoming with a new item still in satchel, or trigger place fly | Item flies knapsack→slot and lands with light/claim as before | 05-knapsack-fly-preserved.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Never show the banned rank label on chrome.

## Outbox path

`playtest/repot/outbox/REQ-20261224-trophy-wall-collectors-crest/`
