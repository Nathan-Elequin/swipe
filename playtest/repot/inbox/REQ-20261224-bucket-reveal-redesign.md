---
id: REQ-20261224-bucket-reveal-redesign
status: open
priority: high
branch: cursor/bucket-reveal-redesign-c068
created: 2026-12-24T18:45:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New (or skip tutorial path) → finish tutorial → post-tutorial unlock screen (bucket_reveal)
---

# Bucket reveal Wave 1+2 redesign

Post-tutorial unlock screen (`scripts/bucket_reveal.gd`) redesigned: one dramatic headline, large Items/Monsters headers, draft-styled item cards with rarity, distinct monster plaques with HP/Attack + idle motion.

## What to verify

- Headline reads **The dungeon grows more dangerous.** — no old "New items and monsters…" title, no "Hover a shadow…" subtitle.
- **Items** and **Monsters** headers are large and clearly anchor each half (gold underline).
- Left: item tiles look like compact draft cards (rarity rim + card-color fill, name on card).
- Right: monster plaques are taller/distinct, show heart HP + attack burst numbers, subtle idle motion.
- Hover still opens the in-game ability callout; Onward / Space dismisses cleanly.
- No overlap/clipping of headline, headers, tiles, or Onward at 1680×1040 (also spot-check 1280×720 if easy).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | unlock | after tutorial, pool 1 reveal fully popped | headline + large Items/Monsters; item cards vs taller monster plaques with stats | 01-reveal-full.png |
| 02 | unlock | hover one item | draft-like item card highlighted; ability callout clean (no res://) | 02-item-hover.png |
| 03 | unlock | hover one monster (Dragon or Vampire if present) | crimson/tall plaque, HP+ATK visible, ability callout | 03-monster-hover.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261224-bucket-reveal-redesign/`
