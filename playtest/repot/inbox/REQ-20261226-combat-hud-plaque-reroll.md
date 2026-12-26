---
id: REQ-20261226-combat-hud-plaque-reroll
status: open
priority: high
branch: cursor/combat-hud-plaque-reroll-36a2
created: 2026-12-26T02:20:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → Endless or Challenge fight (combat screen with Pick-2)
---

# Combat HUD plaque / Hide log / deck reroll / Pick-2 nameplate

Cloud agent cannot F5 — local Cursor shoots these on this PR branch.

## What to verify

- Endless floor wooden plaque (top-right) shows the floor number and `best n` centered *inside* the wood, clear of the build stamp; coin/trophy icon aligned with the plaque. Not renamed to "Dungeon Delve Score".
- `Hide log [L]` and `?` sit fully below the green Playtest Goal ring (no Rect2 overlap) and above the combat log panel.
- No blue circular-arrow reroll `1` counter beside the Dungeon Deck shoe in combat. Draft Pick-2 still shows its own Reroll control.
- During Pick-2, every living wheel seat (including 12 o'clock) shows nameplate + HP heart + Attack badge.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Endless floor 1, log open, goal ring on | Floor `1` + `best 1` centered in plaque; Hide log/? clear of goal ring; no blue deck-side reroll | 01-endless-plaque-hide-log.png |
| 02 | combat | After a kill with Pick-2 open, 6 living seats if possible (or 5+arriver) | 12 o'clock seat has nameplate + HP + Attack like the others | 02-pick2-12oclock-chrome.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261226-combat-hud-plaque-reroll/`
