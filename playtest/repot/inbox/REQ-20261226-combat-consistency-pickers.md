---
id: REQ-20261226-combat-consistency-pickers
status: open
priority: normal
branch: cursor/combat-consistency-audits-aec2
created: 2026-12-26T01:20:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → fight with Homunculus / Wastebasket / mid-Spin Nebula
---

# Combat consistency — Homunculus pick banner + softlock parity

Cloud logic ship for Audits #1/#2/#5/#6. Local F5 should confirm Homunculus pick UI matches Wastebasket telegraph and mid-resolution picks never softlock.

## What to verify

- Homunculus open pick shows a hub cue ("Pick 1–3 items to fuse… Continue to confirm") and Take/Continue label.
- Keyboard seat keys still work while Homunculus pick is open (same as Wastebasket).
- Mid-Spin / mid-resolve Homunculus or Wastebasket clicks are not swallowed by item-hold.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | open Homunculus pick with 2+ legal donors | hub cue visible; Continue on Take; legal seats bright | 01-homunculus-pick-cue.png |
| 02 | fight | open Wastebasket pick | same telegraph shape as Homunculus (parity) | 02-wastebasket-pick-cue.png |

## Pass criteria

- Both shots at 1680×1040.
- Hub cue readable; Homunculus and Wastebasket pick UX match in shape.

## Outbox path

`playtest/repot/outbox/REQ-20261226-combat-consistency-pickers/`
