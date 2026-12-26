---
id: REQ-20261225-croc-duster
status: needs_fix
priority: normal
tip_sha: 3d7ffef
branch: playtest/latest
created: 2026-12-25T21:20:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Croc Duster in hand
---

# Croc Duster Move Poison passive

Cloud ship of Pool 3 Uncommon Utility item **Croc Duster** (`croc_duster`): unplayable; each Move step Poisons 2 on the living Enemy left behind. Pixel art pack wired verbatim.

## What to verify

- Hotbar shows Croc Duster art (crocodile duster / feathered brush sprite) and Unplayable look.
- Ability / Shift text: “Unplayable. When you Move, Poison 2 to the Enemy you left behind.” / “Each step away: Poison 2”.
- Arrow Move applies Poison 2 badge on the seat you left; card stays in hand.
- Frozen copy does not fire; two live copies stack to Poison 4.
- Spin / Flee do not apply Croc Duster Poison.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Croc Duster in hand, face a living Enemy | card art readable; Unplayable hotbar look | 01-hand.png |
| 02 | fight | after one Arrow Move away from a living Enemy | left-behind seat shows Poison +2 badge | 02-after-move-poison.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261225-croc-duster/`
