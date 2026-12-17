---
id: REQ-20261217-ice-queen-blizzard
status: open
priority: normal
branch: cursor/ice-queen-blizzard-cc08
created: 2026-12-17T07:40:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue → Crystal Cavern (b2) fight with Ice Queen on the wheel
---

# Ice Queen Blizzard

Pool-2 Minion Ice Queen (HP 2 / Attack 5). On a real Spin onto her, Blizzard petrifies every Attack Item in hand (Gargoyle stone VFX per item). Placeholder art reuses Gargoyle sprite.

## What to verify

- Spin onto Ice Queen with Longbow + Da Boot + Shield in hand: Longbow stones; Boot and Shield stay free.
- Bola with Ice Queen at high HP (damage telegraph): Bola stones. Bola with Ice Queen at 1 HP (Defeat/Silence telegraph): Bola stays free; other Attack Items still stone.
- Quiet Bell Silence on Ice Queen: Blizzard does not fire.
- Next Spin clears petrify (Gargoyle shatter). Move / Grappling Hook / Damsel walks onto her do not fire Blizzard; Flee auto-spin does.
- Inspect / call name show Blizzard and the locked Ability text (says Attack, never ATK). Placeholder sprite matches Gargoyle until Pixel art lands.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Face Ice Queen; hand has Longbow + Boot; Spin | Longbow petrified; Boot free; beam/VFX visible | 01-blizzard-attacks.png |
| 02 | fight | Face Ice Queen HP 1; Bola + Longbow; Spin | Bola free; Longbow petrified | 02-bola-defeat-face.png |
| 03 | inspect | Inspect Ice Queen | Name Ice Queen, call Blizzard, Ability exact text | 03-inspect.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261217-ice-queen-blizzard/`
