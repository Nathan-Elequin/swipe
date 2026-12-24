---
id: REQ-20261224-keyring-nib-walk-left
status: open
priority: high
branch: cursor/keyring-nib-walk-left-7e35
created: 2026-12-24T22:20:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress (or a save with hauls=0 / key_ring_seen=false) → finish one dungeon return so the key-ring cutscene plays in main
---

# Key-ring unlock walk faces LeftDoor

Cloud fix: after Nib grabs the key ring at the mantle (x≈204), he must walk **left** to `LeftDoor` (study / rest of house) and unlock there, then walk **right** back to 204. The right SideDoor (Trophy Hall) is already unlocked from the start — do not walk right to legacy x=340.

## What to verify

- After the key-ring panel, Nib faces left and walks toward the locked left door (study sign), not the right hall door.
- Unlock sparkle / side_door_unlock plays on **LeftDoor**.
- Key ring prop stays in Nib’s forward hand while he walks left and back.
- After the tour, Nib returns to his idle spot facing right again.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | main | mid keyring unlock (skip/abort panel if needed) | Nib standing at/near LeftDoor on the left; unlock FX on left door; not at right SideDoor | 01-nib-at-leftdoor.png |
| 02 | main | after unlock pans return / walk-back | Nib back near mantle (~204), idle, facing right; LeftDoor unlocked | 02-nib-back-idle.png |

## Pass criteria

- Both shots 1680×1040.
- 01 clearly shows left-side unlock walk (not right hall door).
- 02 shows return to idle at mantle.

## Outbox path

`playtest/repot/outbox/REQ-20261224-keyring-nib-walk-left/`
