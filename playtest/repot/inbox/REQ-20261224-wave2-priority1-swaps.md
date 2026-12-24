---
id: REQ-20261224-wave2-priority1-swaps
status: open
priority: high
branch: cursor/wave2-priority1-swaps-12f5
created: 2026-12-24T19:15:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: cabin main (fireplace) via F5 playtest hub → Continue / Middle Progress
---

# Wave 2 Priority 1 Nathan swaps

Nathan's Wave 2 Priority 1 feedback on top of #891 / #897: keep Option B callout but shrink/contain the ribbon; Trophy-Hall Nib height + fix Sprout aspect + cat face overlap; Nunito sans UI with serif only on item/monster titles; keyword Option B chips (preserve #897 path-leak fix).

## What to verify

- Item callout Option B: solid rarity ribbon is ~half size and fully inside the callout box (top-right inset; never protrudes past top/right). Never overlaps the item name. Never shows "Tier".
- Cabin front room: Nib matches Trophy-Hall height (~156 px content / scale 1.5). Seated Sprout keeps natural aspect (no horizontal squash), ~140 px tall. Lap cat sits low on the lap — face fully visible. Hearth rug still ×1.3.
- Fonts: Nunito everywhere for UI/dialogue/HUD/buttons. Crimson Pro Bold only on item and monster name titles (callout, wheel nameplate, journal entry names).
- Keywords: Option B tinted bgcolor chips (icon + bold coloured word). Item names bold warm gold with no underline. No `res://` / `kw_*.png` paths in player-facing text after paint / double paint.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | main | spawn at fireplace, idle | Nib ~ Trophy-Hall height (scale 1.5); feet near y=815; hearth rug ×1.3 still present | 01-cabin-nib-156.png |
| 02 | main | rock in chair with wearables | Sprout aspect correct (not squashed); cat low on lap, face clear | 02-cabin-sprout-cat.png |
| 03 | dungeon | hover Sledgehammer (or any Rare) | Compact RARE ribbon fully inside callout; serif item name; Nunito body | 03-item-callout-ribbon.png |
| 04 | dungeon or cabin talk | line with Attack/Block/HP/Spin/Defeat/Kept + an item name | bgcolor keyword chips; item name bold gold, no underline | 04-keyword-chips-b.png |
| 05 | title / hub + wheel | Brand New buttons + any wheel monster nameplate | Nunito on buttons/UI; serif only on monster/item titles | 05-fonts-nunito-serif-titles.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Never show the word "Tier" on the rarity ribbon.
- Keyword BBCode never leaks `res://` paths (PR #897 still holds).

## Outbox path

`playtest/repot/outbox/REQ-20261224-wave2-priority1-swaps/`
