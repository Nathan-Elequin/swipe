---
id: REQ-20261217-deck-draw-overhead-hang
status: open
priority: high
branch: cursor/deck-draw-overhead-hang-4510
tip_sha: 21e256aa
created: 2026-12-17T22:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue → mid-dungeon fight → Defeat a seat so the dungeon deck refills with pick-two loot
---

# Deck-draw overhead hang

Incoming monster during pick-two hangs above the empty top seat at 1.5× with a hole shadow, then falls on loot click.

## What to verify

- After the dungeon-deck flip + loot cards face up, the monster floats ~45px above the empty top seat at larger-than-seated size (not tiny over the draft cards).
- A soft ellipse shadow sits on the empty hole under it.
- Hovering the overhead monster shows the normal monster inspect plate (HP / Attack / ability).
- Clicking a loot card starts the fall immediately while the item still flies to the hand.
- Land keeps squash, dust, ring, thud SFX, plus a hub punch; then the monster seats and on-enter can fire.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Mid-dungeon hole fill, pick-two open, hang pose | Monster overhead above top empty seat at ~1.5× with hole shadow; draft cards on the right still readable | 01-hang-overhead.png |
| 02 | combat | Same beat, cursor over hanging monster | Inspect plate shows that monster's HP / Attack / ability | 02-hang-inspect.png |
| 03 | combat | Just after clicking a loot card (mid-fall or land) | Monster falling/landing into the seat; item may still be flying to hand | 03-fall-land.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261217-deck-draw-overhead-hang/`
