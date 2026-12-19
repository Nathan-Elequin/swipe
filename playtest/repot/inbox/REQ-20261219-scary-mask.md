---
id: REQ-20261219-scary-mask
status: open
priority: normal
tip_sha: pending-commit
branch: cursor/scary-mask-item-ef71
created: 2026-12-19T04:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → any fight with Scary Mask in hand
---

# Scary Mask item art + hotbar glyphs

Cloud ship of Pool 3 Utility item **Scary Mask** (`scary_mask`) with Pixel's icon, 6-frame use FX, and use SFX. Local Cursor: verify in-fight hotbar glyphs and activation look.

## What to verify

- Hotbar card shows the new tribal wooden mask sprite (not a placeholder reuse).
- Outside lethal Take: glyphs are Flee + Keep (retain), no −1 HP.
- Facing lethal Take (`_incoming_hit() >= hp`, Block counts): glyphs are Flee + −1 HP + Keep; toggling Block should flip the −1 live.
- Using the card plays the 6-frame warding FX on the card and the wooden-rattle / spirit-ward SFX, then Flees and Keeps the card.
- Solo living monster: still playable; Flees back onto them (pays −1 HP if they were lethal).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat hotbar | fight with Scary Mask, Block high enough that Take is safe | mask sprite + Flee + Keep glyphs only | 01-nonlethal-glyphs.png |
| 02 | combat hotbar | same fight, drop Block / raise facing Attack so Take is lethal | Flee + −1 HP + Keep glyphs | 02-lethal-glyphs.png |
| 03 | combat use | play Scary Mask once (any lethal or non-lethal) | use FX readable on/near the card; card still in hand after Flee | 03-use-fx-keep.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261219-scary-mask/`
