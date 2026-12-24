---
id: REQ-20261224-hotbar-hover-icons
status: open
priority: high
branch: cursor/hotbar-hover-icons-1312
created: 2026-12-24T20:20:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → start a fight; hover Medallion on hotbar; open a draft that offers Helmet / Throwing Knife; check Shuriken hotbar text
---

# Hotbar hover callout + Attack/Block keyword icons + Shuriken arrows

Cloud ship fixing three live F5 bugs: collapsed item hover callout, wrong Attack/Block keyword chips on draft cards, and tofu boxes for ←/→ on Shuriken after the Nunito font swap.

## What to verify

- Hover Medallion (or Helmet): the dark callout plaque fully wraps title, helper pill ("Block N"), body text, and COMMON ribbon — no text spilling over the hotbar card underneath.
- On a draft offer showing Helmet / Throwing Knife: inline Attack chip uses the orange spiky starburst; Block chip uses the silver diamond shield (same family as wheel / Take / hotbar pips).
- Shuriken hotbar / ability line shows a readable direction (`Move →` / `Move ←` or `Move Left` / `Move Right`) — zero white tofu boxes.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Middle Progress fight; hover Medallion on hotbar | callout plaque ≥ ~110px tall; title+helper+body inside the box; COMMON ribbon top-right inside | 01-medallion-hover.png |
| 02 | draft | draft offer with Helmet and/or Throwing Knife | Attack = orange starburst chip; Block = silver shield chip | 02-draft-attack-block.png |
| 03 | fight | Shuriken on hotbar (or showcase) | direction readable; no ▯ tofu | 03-shuriken-arrows.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261224-hotbar-hover-icons/`
