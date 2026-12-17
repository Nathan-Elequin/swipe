---
id: REQ-20261217-bola-silence
status: open
priority: normal
branch: cursor/bola-silence-keyword-f8ba
created: 2026-12-17T02:50:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Bola in hand (cheat / draft / staging)
---

# Bola + Silence keyword tip

Cloud ship: new item Bola (pool 3 utility) and shared Silence keyword tip for Bola + Quiet Bell. Pixel final art is wired (bola item, Silence C chip, bola_spin / bola_tangle, throw + hit SFX).

## What to verify

- Hotbar Bola face shows Damage `4` when the facing enemy would survive.
- Face swaps to Silence (slashed-bell icon / purple tint) when 4 Damage would Defeat the facing enemy.
- Face shows grey no-effect (same Silence icon, grey) when already Silenced (or Quiet Bell would refuse) and the hit would be lethal.
- Silence hit plays bola_tangle FX (no damage number / hit burst); non-lethal hit keeps the normal hit burst + damage number.
- Using Bola on a lethal face Silences them with HP unchanged; Bodyguard neighbor is not hit.
- Inspect / Ability: `Silence` chips and the tip reads "Loses its unique ability for the rest of this Dungeon." Quiet Bell explainer `Silence` uses the same tip.
- Undo after a Silence use restores ability + HP and returns Bola to hand.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Face a 3 HP Bandit with Bola; Bodyguard neighbor | Hotbar shows Silence telegraph (not Damage 4) | 01-bola-silence-telegraph.png |
| 02 | combat | After using Bola on that Bandit | Bandit Silenced, HP still 3; Bodyguard untouched | 02-bola-silenced-face.png |
| 03 | combat | Face 10 HP Ogre with Bola | Hotbar shows Damage 4 | 03-bola-damage-telegraph.png |
| 04 | inspect | Hover Quiet Bell or Bola Silence chip | Tip body matches keyword-defs silence | 04-silence-keyword-tip.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261217-bola-silence/`
