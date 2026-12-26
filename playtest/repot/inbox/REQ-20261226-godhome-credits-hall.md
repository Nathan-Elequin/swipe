---
id: REQ-20261226-godhome-credits-hall
status: open
priority: high
branch: cursor/godhome-credits-hall-293a
base: playtest/latest
tip_sha: bc1eb4870
created: 2026-12-26T04:30:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → Title Credits → Designed with Friends; also cabin workshop CodesignerDoor / Designed with cabinet
---

# Godhome Co-Designer Credits Hall (Hybrid B + C)

Cloud ship of Nathan's locked Godhome-inspired Co-Designer Credits Hall: Option B candlelit crypt look + Option C grand-risers amphitheater layout. Cloud agent cannot F5 — local Cursor shoots these on Cherry after syncing this branch.

## What to verify

- Real-player path from **Title → Credits → Designed with Friends** opens the hall at 1680×1040.
- Cabin path still works: workshop **CodesignerDoor** / **Designed with** cabinet opens the same hall; **&lt; Back** returns cleanly.
- Atmosphere reads as candlelit dark-slate crypt with arched alcoves, flickering wall torches, oak+brass header crest **"Designed with Friends"**, wing banners **ITEMS** (left) and **MONSTERS** (right).
- Pedestal layout: two staggered stone-plinth rows per wing (8+8). Sprout stands in the center aisle near the engraved wheel crest.
- **Fungal Colony** stands full-color on a Monsters-wing plinth with placard **by Logan**. Empty plinths show dim **Future Co-Designer** (no broken hover).
- Hovering Fungal Colony shows a warm golden spotlight plus a full rules card (name, Spore Outbreak, ability from catalog, Attack/HP, designed-with attribution) clamped inside 1680×1040 with zero clipping.
- No player-facing "Tier", "Swipe", "boss-rush", or "ATK" abbreviation on the hall / hover card.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | title | F5 hub → Title → Credits | Credits parchment shows **Designed with Friends** button beside Close | 01-title-credits-friends-button.png |
| 02 | codesigner | Click Designed with Friends | Full hall: ITEMS left / MONSTERS right, torches, Sprout center, Fungal Colony + by Logan | 02-godhome-hall-overview.png |
| 03 | codesigner | Hover Fungal Colony plinth | Golden spotlight + rules card (Fungal Colony / Spore Outbreak / ability / Attack+HP / Logan) fully on-screen | 03-godhome-hover-fungal-card.png |
| 04 | codesigner | Note empty plinths | Dim Future Co-Designer placards; no inspect popup on empty hover | 04-godhome-empty-future-plinths.png |
| 05 | workshop | Middle Progress → workshop → CodesignerDoor → Back | Cabin enter/exit still works; returns to workshop | 05-cabin-codesigner-back.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- Hover card never clips the 1680×1040 edges.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261226-godhome-credits-hall/`
