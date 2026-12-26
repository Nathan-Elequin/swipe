---
id: REQ-20261226-combat-art-ui-hotbar
status: open
priority: high
branch: cursor/combat-art-ui-hotbar-14fd
created: 2026-12-26T02:30:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue → enter a fight; clear into Pick-2; press Log [L] if the feed is hidden
---

# Combat art-UI — horizontal leather hotbar + Pick-2 / Log / Deck / Safe

Nathan-approved Pixel Batch items (2026-12-25): bring in the recessed-leather 10-item hotbar, restore Pick-2 Option A relic slabs, Combat Log Option C compact feed, Dungeon Deck shoe proportions, and Safe label contrast. Wheel layout locked. Never show "Tier". Block items keep ice-blue. Cloud agent cannot F5 — Cherry shoots these on this PR branch.

## What to verify

- **Hotbar**: one horizontal row of 10 wide-short (`156×88`) cards in the recessed leather/brass belt; rarity = border metal only (no RankPips, no "Tier"); Block cards stay ice-blue; hover / E shows ability inside the card; keys 1–10 work; zero overlap with wheel / deck / log.
- **Pick-2 Option A**: two floating side-by-side relic slabs with large framed art, rarity ribbon (`Common` / `Uncommon` / `Rare`), full ability text (no `(BLK 7)` / `(Right Neighbor Attack)` shorthand), clear **Pick** button on each, Reroll intact; **no stray gold star** outside the outer frame; clear of wheel / log / hotbar / deck.
- **Combat Log Option C**: compact icon-first capsule feed by default; click expands / collapses; no missing-glyph tofu boxes; monster sprite + name capsules; suppress `"Items used this fight: 0."` / `"Your Block is 0."` in compact; no right-edge clipping; translucent dark oak backdrop.
- **Dungeon Deck shoe**: thicker stacked silhouette; crimson wax seal stamped on the side/corner (not perched on the top edge); clear of wheel / Endless plaque / Pick-2.
- **Safe**: bottom stone arc `Safe` label reads crisply beside the Shield badge (high contrast).
- Wheel position and size never change during ready / spinning / fighting / Pick-2 / between fights.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Middle Progress fight | One-row leather hotbar of 10; ice-blue Block if present; wheel untouched | 01-leather-hotbar.png |
| 02 | combat pick-2 | Clear into Pick-2 | Two relic slabs with large art, rarity ribbon, Pick buttons; no stray star; clear of wheel/log/hotbar/deck | 02-pick2-relic-slabs.png |
| 03 | combat log | Fight with Log open; after a Spin | Compact capsules; sprites; no tofu; no zero-status noise; no right clip | 03-log-compact.png |
| 04 | combat | Deck remaining ≥3; idle Safe | Thicker shoe + side/corner wax seal; Safe crisp on stone arc | 04-deck-shoe-safe.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each `expect` readable in the PNG without guessing.
- Wheel rect unchanged vs pre-pick / pre-log still.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Never show the word "Tier".

## Outbox path

`playtest/repot/outbox/REQ-20261226-combat-art-ui-hotbar/`
