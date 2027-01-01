---
id: REQ-20260101-soup-picker-enlarge
status: staged
fulfilled_by: cursor-cloud
fulfilled_at: 2027-01-01T21:55:00Z
machine: cloud-xvfb
tip_sha: b90d713ca8f893cdd0e082cb37562e1832674d5f
godot: soup_monster_card_shots.gd (opengl3 1680x1040)
---

# Result

Cloud staged shots only — leave inbox `open` for Cherry F5 / godot-mcp confirm.

| id | verdict | note |
|----|---------|------|
| 01 | staged-pass | 2-source Boss: options side-by-side under each source; no overlap; Ability unclipped; mid-band Delve→right (span 1416 from x=240); "Pick what the Boss becomes." |
| 02 | staged-pass | 1-source Elite 2 options; cards ≥500px wide; Ability unclipped; "Pick what the Elite becomes." |
| 03 | staged-pass | 1-source Elite 3 options in a row; no overlap; Ability unclipped |
| 04 | staged-pass | Fairweather Ability + Skeleton formula HP "?" on RestMount tiles |

## Asserts

- No two card rects intersect.
- Each card's Ability label content height sits inside its tile.
- Mid-band used (Boss 2-source span fills Delve clear → right margin).

## Blockers

None for staged capture. Local F5 still required before `done`.

## Shots

`playtest/repot/outbox/REQ-20260101-soup-picker-enlarge/shots/`
