---
id: REQ-20261217-pain-mail
status: open
priority: normal
branch: cursor/pain-mail-b3d9
tip_sha: e6975fee
created: 2026-12-17T04:00:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Brand New → draft Pain Mail (Pool 2) or Roster-grant → fight
---

# Pain Mail final art + hotbar Block number

Defense item Pain Mail with Pixel’s final barbed-wire icon. Hotbar face shows the live Block value under the sprite (starts 4, drops by 1 each Keep use). Wear VFX on Use; shed VFX + discard SFX on Discard.

## What to verify

- Hotbar sprite is the Pain Mail barbed-wire hauberk (not Breastplate, not "?").
- Face row under the sprite shows current Block number (4 before first use; 3 after first Keep use), same pattern as Shield / Anchor.
- Ability text stays Nathan's locked line (no player-facing ATK).
- Use plays wear tick VFX (~0.4s) as the number drops; Discard (HP loss or Block→0) plays shed burst.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Pain Mail in hand, unused | hotbar shows barbed-wire icon + Block 4 under sprite | 01-pain-mail-n4.png |
| 02 | fight | Use Pain Mail once (Keep) | hotbar shows Block 3; card still in hand spent/Kept | 02-pain-mail-n3.png |

## Pass criteria

- Numbers readable on the hotbar without guessing.
- Card art is Pain Mail’s own sprite, not a reused Breastplate / placeholder.

## Outbox path

`playtest/repot/outbox/REQ-20261217-pain-mail/`
