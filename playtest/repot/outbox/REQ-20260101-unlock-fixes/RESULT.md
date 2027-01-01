---
id: REQ-20260101-unlock-fixes
status: open
fulfilled_by: cloud-agent-preview
fulfilled_at: 2027-01-01T18:46:00Z
machine: cloud
tip_sha: 36916a59
godot: xvfb unlock_fix_shots.gd (not F5 / not godot-mcp)
---

# Result

Cloud preview shots only — local Cursor on Cherry should re-verify with godot-mcp / F5 and mark done.

| id | verdict | note |
|----|---------|------|
| 01 | preview | after_will_settled.png — colored stretches + studs; "2 more unlocks until Crystal Cavern" / Unlock 1 of 77; real `_will_show_notch` path |
| 02 | preview | after_will_mid_flip.png — bar already painted mid-flip |
| 03 | preview | after_pool1_settled.png — item chips with dark-panel outline |

## Blockers

Cloud cannot F5 or godot-mcp. Inbox stays open for local fulfill.

## Shots

Under `shots/` from `scripts/dev/unlock_fix_shots.gd`.
