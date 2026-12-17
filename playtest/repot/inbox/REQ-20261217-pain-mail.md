---
id: REQ-20261217-pain-mail
status: open
priority: normal
branch: cursor/pain-mail-b3d9
tip_sha: 4e632bc6
created: 2026-12-17T04:00:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Brand New → draft Pain Mail (Pool 2) or Roster-grant → fight
---

# Pain Mail hotbar Block number

New Defense item Pain Mail: hotbar shows the live Block value (starts 4, drops by 1 each Keep use). Placeholder "?" art until Pixel wires `/cursor/stores/bot/pain-mail-art/`.

## What to verify

- Hotbar face shows current Block number (4 before first use; 3 after first Keep use).
- Ability text stays Nathan's locked line (no player-facing ATK).
- Placeholder art is the "?" stand-in (not another card's sprite).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Pain Mail in hand, unused | hotbar shows Block 4 on Pain Mail; "?" placeholder ok | 01-pain-mail-n4.png |
| 02 | fight | Use Pain Mail once (Keep) | hotbar shows Block 3; card still in hand spent/Kept | 02-pain-mail-n3.png |

## Pass criteria

- Numbers readable on the hotbar without guessing.
- Card is Pain Mail (name / Block pip), not a reused sprite from another item.

## Outbox path

`playtest/repot/outbox/REQ-20261217-pain-mail/`
