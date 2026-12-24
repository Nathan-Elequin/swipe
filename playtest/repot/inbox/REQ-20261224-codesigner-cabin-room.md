---
id: REQ-20261224-codesigner-cabin-room
status: open
priority: high
branch: cursor/codesigner-cabin-room-0ad3
base: playtest/latest
tip_sha: 40825dbb2
pr: 927
created: 2026-12-24T23:45:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → cabin → unlock workshop (or Middle Progress with house open) → workshop CodesignerDoor / Designed with cabinet
---

# Co-Designer Credits — Dedicated Cabin Room (Visual Picker)

Cloud ship of Nathan's locked Dec 24 Visual Picker redesign: Co-Designer Credits as a dedicated cabin room with diegetic designer-name plaques and full hover inspect. Cloud agent cannot F5 — local Cursor shoots these on this PR branch.

## What to verify

- Workshop has a doorway (`CodesignerDoor`) into the Co-Designer Credits room; the Designed with cabinet still enters the same room.
- Room backdrop reads as warm cabin wood shelves / alcoves / pedestals at 1680×1040.
- Every live catalog `designed_with` card appears on a shelf; the in-world plaque shows the designer name (e.g. `Logan`), not only the card name.
- Hovering a display or plaque shows full card inspect: Crimson Pro title, Common/Uncommon/Rare or Minion/Elite/Boss badge (never "Tier"), Option B tinted keyword chips, ability, and co-designer attribution.
- Back door returns cleanly to the workshop; Patents Pending and title-screen Credits still open their parchment cards.
- Key-ring unlock sequence and Nib Trophy Hall gating are unchanged.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | workshop | Middle Progress → walk to workshop | CodesignerDoor + Designed with cabinet visible; hover tag "Designed with friends" | 01-workshop-codesigner-door.png |
| 02 | codesigner | Click CodesignerDoor | Full room: wood shelves, Spinheritance header, at least Fungal Colony pedestal with plaque "Logan" | 02-codesigner-room-shelves.png |
| 03 | codesigner | Hover Fungal Colony / Logan plaque | Inspect panel: Fungal Colony title (Crimson), Elite badge, keyword chips, ability, "designed with Logan" | 03-codesigner-hover-fungal.png |
| 04 | workshop | Click Back on codesigner room | Returns to workshop; cabin chrome intact | 04-codesigner-back-to-workshop.png |
| 05 | workshop | Click Patents Pending | Still opens art/sound Credits parchment (not the co-designer room) | 05-patents-credits-still-parchment.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- No player-facing "Tier"; rank words are Common/Uncommon/Rare or Minion/Elite/Boss.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261224-codesigner-cabin-room/`
