---
id: REQ-20261225-batch-a-combat-postcard
status: needs_fix
priority: high
branch: cursor/batch-a-combat-postcard-fb5d
created: 2026-12-25T21:00:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Brand New → Verdant Hollow combat
---

# Dec 25 Batch A — Combat + Victory Postcard

Cloud ship for the five Dec 25 visual audit combat/postcard bugs. Headless selftests pass; needs in-game shots on Cherry.

## What to verify

- Stacked Dungeon Deck shoe + crimson wax seal visible in combat top-right (not bare brick; not a single thin card).
- Pick-2 slabs fully inside 1680×1040 with no overlap of inspect plate / hearts; inspect auto-hides when Pick-2 opens.
- Combat log capsules show real item/monster sprites (Nearest), not generic document icons.
- Hornet Swarm reads clearly on the wheel and Verdant Hollow biome lineup (not a tiny muddy cluster).
- Victory postcard: no solid yellow empty tile under Items home; combat HUD does not peek above/around the card.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Verdant Hollow fight with deck remaining ≥5 | stacked shoe + crimson wax seal + count in top-right; inside viewport; no log overlap | 01-deck-shoe-combat.png |
| 02 | combat | Defeat a monster → Pick-2 with inspect previously open | inspect gone; both slabs fully on-screen with margins; no heart overlap | 02-pick2-clamped.png |
| 03 | combat | Use an item and take a monster swing | log capsules show item + monster sprites (Nearest), not document icons | 03-log-entity-sprites.png |
| 04 | combat | Wheel with Hornet Swarm seated | Hornet fills seat clearly at 1× | 04-hornet-wheel.png |
| 05 | combat | Verdant Hollow biome-enter splash with Hornet in lineup | Hornet readable in lineup | 05-hornet-biome-lineup.png |
| 06 | cabin/combat | Finish outing → victory postcard | Items home has real art or styled empty oak slot (no yellow void); HUD fully covered by dim | 06-victory-postcard.png |

## Pass criteria

- All rows at 1680×1040.
- Wheel position/size unchanged vs pre-Pick-2 / pre-deck layout.
- `RESULT.md` marks each id pass/fail.

## Outbox path

`playtest/repot/outbox/REQ-20261225-batch-a-combat-postcard/`
