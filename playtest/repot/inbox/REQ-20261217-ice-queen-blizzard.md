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

Pool-2 Minion Ice Queen (HP 2 / Attack 5) with Pixel art (Gemini + Neon). On a real Spin onto her, Blizzard plays cast VFX toward the hand, then petrifies every Attack Item with an **icy** stone tint (Gargoyle/Basilisk stay grey).

## What to verify

- Spin onto Ice Queen with Longbow + Da Boot + Shield in hand: Longbow stones with icy tint; Boot and Shield stay free. Blizzard swirl travels from her toward the hand before beams.
- Bola with Ice Queen at high HP (damage telegraph): Bola stones icy. Bola with Ice Queen at 1 HP (Defeat/Silence telegraph): Bola stays free; other Attack Items still stone.
- Quiet Bell Silence on Ice Queen: Blizzard does not fire.
- Next Spin clears petrify (shatter). Move / Grappling Hook / Damsel walks onto her do not fire Blizzard; Flee auto-spin does.
- Inspect / call name show Blizzard and the locked Ability text (says Attack, never ATK). Seat/extra art is Ice Queen (not Gargoyle).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Face Ice Queen; hand has Longbow + Boot; Spin | Longbow icy-petrified; Boot free; blizzard + beam visible | 01-blizzard-attacks.png |
| 02 | fight | Face Ice Queen HP 1; Bola + Longbow; Spin | Bola free; Longbow icy-petrified | 02-bola-defeat-face.png |
| 03 | inspect | Inspect Ice Queen | Unique Ice Queen art, call Blizzard, Ability exact text | 03-inspect.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261217-ice-queen-blizzard/`
