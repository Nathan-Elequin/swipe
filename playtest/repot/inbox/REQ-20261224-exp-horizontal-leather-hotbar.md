---
id: REQ-20261224-exp-horizontal-leather-hotbar
status: open
priority: normal
branch: exp/horizontal-leather-hotbar
created: 2026-12-24T20:55:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → enter a fight with a full (or nearly full) hotbar; hover one item; hold Shift on another
---

# Experimental horizontal recessed-leather 10-item hotbar

Cloud experiment branch for Nathan's 2026-12-24 Visual Picker hotbar notes: recessed leather belt tray, horizontal item cards (10 in one row), rarity via border metal only (no pips), idle face icons + Shift/hover Ability body inside each card. Wheel size/position must stay locked.

## What to verify

- Hotbar is a single horizontal row of up to 10 seats inside a warm dark leather tray with brass trim.
- Cards are wide-short (horizontal), not tall vertical plates.
- No rarity pips on cards (and no top-right pip row). Common/Uncommon/Rare read only from copper / silver / gold borders. No player-facing "Tier" word.
- Idle card shows item sprite + Crimson Pro title + the existing hotbar face icons.
- Hover or Shift shows the longer Ability / explainer body **inside** the card (grows downward) without clipping and without overlapping the dungeon wheel, dungeon deck, or screen bottom.
- Dungeon wheel position and size unchanged vs `playtest/latest` during ready / spinning / fighting.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Middle Progress fight; hotbar with ≥5 items | single-row leather belt; horizontal cards; wheel untouched above | 01-hotbar-idle-row.png |
| 02 | fight | hover one occupied seat | Ability/explainer text readable inside that card; no pip dots; border metal only | 02-hotbar-hover-detail.png |
| 03 | fight | hold Shift on a different seat | Shift detail body inside the card; still clear of wheel / deck / bottom | 03-hotbar-shift-detail.png |
| 04 | fight | fill toward 10 seats if possible (or note empties) | all 10 seats fit; empties use recessed pouch sockets; no overlap | 04-hotbar-ten-seats.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261224-exp-horizontal-leather-hotbar/`
