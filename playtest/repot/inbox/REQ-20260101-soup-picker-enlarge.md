---
id: REQ-20260101-soup-picker-enlarge
status: open
priority: high
branch: cursor/soup-picker-enlarge-11f4
created: 2027-01-01T21:00:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: rest room soup pot → monster change picker (downgrade trees)
---

# Soup picker enlarge + drop prompt

Nathan (2027-01-01): RestMount soup downgrade cards are too small — use the open middle. Spin directive: "Pick what the {rank} becomes." (Boss/Elite). Drop "had some soup and feels funny" completely. Keep the line clear of the enlarged cards.

## What to verify

- Monster cards are clearly larger than the pre-change RestMount soup tiles and use the open middle of the rest room.
- Prompt reads "Pick what the Boss becomes." / "Pick what the Elite becomes." — no "feels funny" / "had some soup".
- Cards stay clear of: the prompt line, biome strip, Grandpa's Will, Waiting bosses, Dungeon Delve Score, soup pot, Sprout, You're holding tray, Feedback.
- Cards may sit over wall / ladder / picture frame / portal art.
- 2-source Boss trees and 1-source Elite (with up to 3 options) do not overlap each other.
- Ability text stays readable inside each card; pixel art stays Nearest/crisp.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | rest soup | 2-source Boss downgrade (Death Bell + Vampire style) | options side-by-side per source; no overlap; full mid-band; "Pick what the Boss becomes." | 01_staged_boss_two_sources.png |
| 02 | rest soup | 1-source Elite with 2 options (row → 2× when space allows) | large cards (2× / ≥500px); clear of prompt | 02_staged_elite_one_source.png |
| 03 | rest soup | 1-source Elite with 3 options | row or 2+1 grid; no overlap; Ability fully visible | 03_staged_elite_three_options.png |
| 04 | rest soup | Fairweather + Skeleton under one Elite | Ability text (not reminder); formula HP "?" on Skeleton | 04_staged_fairweather_skeleton_ability.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each expect readable in the PNG without guessing.
- Cloud xvfb staged shots may land under `playtest/repot/outbox/REQ-20260101-soup-picker-enlarge/shots/`; Cherry F5 confirms in-game.

## Outbox path

`playtest/repot/outbox/REQ-20260101-soup-picker-enlarge/`
