---
id: REQ-20261224-token-curse-rest-soup
status: open
priority: high
branch: cursor/token-curse-rest-soup-a432
created: 2026-12-24T21:20:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → clear a delve into the Rest Area with tokens/curses in hand (or Developer tools to seed Marble / Exhaustion / Cube Curse)
---

# Token & curse Rest Area duds + soup +0

Every token and curse rides into the Rest Area as a separate dud category (slate/plum tile, dashed border, bleh badge), tosses into the soup for a literal muted `+0` with a deflating-bag SFX, and never shows the uncollected gold star or enters home collection / postcard brought-home counts.

## What to verify

- After a dungeon clear, Marble / Shrapnel bows / Shards / Bounty / Fairy in a Bottle / Spider Egg / Toll / Exhaustion / Gelatinous Cube curse are on the Rest Area floor (not dropped before Rest).
- Dud tiles read as a separate category (dark muted slate/plum, dashed border, corner bleh badge) and sit after real loot; no gold `new_star` on any of them.
- Hotbar cards for those same ids show dud styling + bleh badge.
- Soup toss for a dud plays `cabin.soup_dud` and floats muted `+0` (pip total unchanged); regular items still gold `+N` + `cabin.item_pop`.
- Grandpa's Lantern and Bag of Holding (even bagged) are not duds.
- Climbing home early with Exhaustion / tokens does not add them to the home collection or postcard brought-home count.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | rest | clear with Marble + Exhaustion + Shield in hand | floor shows Shield as normal loot; Marble + Exhaustion as dud tiles (slate, bleh badge); no gold stars on duds | 01-rest-dud-floor.png |
| 02 | rest | same hand, open soup toss | dud lands with muted +0 float (not gold +N) | 02-soup-dud-plus-zero.png |
| 03 | combat hotbar | hold Shrapnel Crossbow + Toll | both cards show dud/bleh badge; no new_star | 03-hotbar-dud-badge.png |

## Pass criteria

- All rows shot at 1680×1040.
- Dud category readable without guessing; +0 contrast vs gold +N clear.
- No token/curse shows `new_star.png`.
