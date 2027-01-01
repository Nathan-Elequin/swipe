---
id: REQ-20260101-soup-monster-cards
status: blocked
fulfilled_by: cloud-agent-xvfb
fulfilled_at: 2027-01-01T18:40:00Z
machine: cloud-vm
godot: xvfb + opengl3 (not Cherry F5)
---

# Result

Cloud xvfb proof only — local Cursor on Cherry should re-shoot F5 and mark done.

| id | verdict | note |
|----|---------|------|
| 01 | pass (xvfb) | RestMount tiles; Fairweather Ability; Skeleton Ability; heart/attack icons; tray clear |
| 02 | pass (xvfb) | Fairweather soup tile matches RestMount fly tip Ability |
| 03 | pass (xvfb) | Wheel-style hover Ability matches soup tile |

## Blockers

Needs Cherry F5 / godot-mcp confirmation per playtest-repot (cloud cannot F5).

## Shots

Under `shots/` from `scripts/dev/soup_monster_card_shots.gd`.
