---
id: REQ-20261218-draft-card-overlap
status: open
priority: high
branch: cursor/draft-card-desc-overlap-5604
tip_sha: c47eebfc
created: 2026-12-18T22:10:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → mid-dungeon pick-two draft; then rest-zone soup pot pick ("Something useful was stuck to the bottom. Take one.")
---

# Draft + soup item card — one description, no overlap

Cloud ship: draft / soup showcase item cards were stacking Ability and the hover Shift equation as two overlapping text blocks (Ball & Chain, Ale Flagon). Fix keeps a single Ability line (with keyword icons), never injects a second description on hover, and grows the plate for long Ability text.

## What to verify

- Main pick-two draft: each item card shows **one** description block only (Ability with inline keyword icons). No second prose block under it.
- Rest-zone soup pick: same — one description, no stacked explainer.
- Hover on a draft/soup card: lift/highlight + glossary tip OK; icons stay; **no** second text block appears on the card.
- Long-text items (Ball & Chain, Ale Flagon, and any dense Ability) fit inside the gold rim at 1680×1040 — no clip, no collision between title / face / Ability.
- No player-facing `Tier` / `Weak` / `Tough` / `Deadly` / `Swipe` on these plates.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat draft | Mid-dungeon pick-two offering Ball & Chain (unhovered) | One Ability line only; no second block; text inside rim | 01-draft-ballchain-idle.png |
| 02 | combat draft | Same offer, hover Ball & Chain | Still one description; hover lift OK; no equation stack | 02-draft-ballchain-hover.png |
| 03 | combat draft | Pick-two offering Ale Flagon (unhovered + hovered if needed) | One heal/draw Ability line; no duplicate explainer | 03-draft-aleflagon.png |
| 04 | rest soup | Soup pot bonus item pick with a long Ability card | Same single-description rule in the soup overlay | 04-soup-pick-longtext.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261218-draft-card-overlap/`
