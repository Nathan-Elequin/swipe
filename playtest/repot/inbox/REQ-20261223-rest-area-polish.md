---
id: REQ-20261223-rest-area-polish
status: open
priority: normal
branch: cursor/rest-area-polish-450c
created: 2026-12-23T19:20:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue → clear a dungeon into the Rest Area (or Developer tools into rope exit)
---

# Rest Area polish — floor spill, Nib, Video reset

Cloud ship: three post-Wave-1 polish fixes. Local Cursor should verify on Cherry with godot-mcp shots.

## What to verify

- With 6–10 items on the Rest Area floor, no spill cell / icon overlaps the portal gate frame.
- While Nib speaks top-left in the Rest Area, there is no second Nib standing on the floor by the pot.
- Video Settings → Reset to Defaults turns Fullscreen back to off and updates the button label.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | rest | Rest Area with ≥6 floor items (haul / developer seed) | Items in one or two rows below the portal foot; none covering the gate posts/arch | 01-rest-floor-spill.png |
| 02 | rest | First-visit or any Rest Area Nib line open | Nib bust only in the top-left talk bar; no floor Nib by the pot | 02-rest-nib-dialog-only.png |
| 03 | settings | Pause → Video → turn Fullscreen on (if available) → Reset to Defaults | Fullscreen row reads off / windowed default | 03-video-reset-fullscreen.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261223-rest-area-polish/`
