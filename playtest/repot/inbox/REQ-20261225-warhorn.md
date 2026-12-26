---
id: REQ-20261225-warhorn
status: needs_fix
priority: normal
tip_sha: caa4744c
branch: playtest/latest
created: 2026-12-25T23:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Warhorn in hand
---

# Warhorn pick + sticky Attack + Block

Cloud ship of Pool 2 Uncommon Defense item **Warhorn** (`warhorn`): pick any living wheel Monster → permanent +3 Attack for the rest of the dungeon, then Block equal to the lowest living Attack (after the buff). Pixel art pack wired verbatim.

## What to verify

- Hotbar shows Warhorn art (war horn / brass horn sprite) and Defense/Block face glyphs (target + +3 + shield).
- Ability / Shift: “Choose any Monster to gain +3 Attack. Then Block equal to the lowest Attack Monster.” / explainer about rest-of-dungeon buff then Block = lowest Attack.
- Click opens wheel picker; facing is allowed; cancel leaves the card unspent.
- After pick: chosen Monster Attack +3 sticky; hub Block rises by the post-buff lowest living Attack.
- Undo restores Attack and Block.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Warhorn in hand, living wheel | card art readable; Block-family face glyphs | 01-hand.png |
| 02 | fight | after picking a living Monster | chosen seat Attack +3; Block gained | 02-after-pick.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261225-warhorn/`
