---
id: REQ-20261224-wave2-priority1-picks
status: open
priority: high
branch: cursor/wave2-priority1-picks-917a
created: 2026-12-24T09:30:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: cabin main (fireplace) via F5 playtest hub → Continue / Middle Progress
---

# Wave 2 Priority 1 visual picks

Fonts Pair 2 (Grenze + Crimson Pro), item callout Option B ribbon plaque, keyword Option A icon+colour, cabin front-room sizing (+50% Nib, rocker, lap cat, hearth rug overlay).

## What to verify

- Cabin front room: Nib ~50% larger (feet ~y=815), seated rocker bigger with wearables still on, lap cat scaled with Sprout, hearth rug larger under the chair without a seam on the floor.
- Hover an item (e.g. Sledgehammer): Option B callout — dark purple panel, rarity metal border, top-centered Grenze name, solid rarity ribbon plaque top-right (COMMON/UNCOMMON/RARE, never "Tier"), helper pill with icon+live helper copy, Crimson Pro explainer below.
- Dialogue / combat log / callout body: keywords show outlined icon + bold coloured word (Kept gold, HP red, Attack orange, Block blue, Spin cyan, Defeat purple); item names bold+underlined warm gold.
- UI titles / primary buttons read as Grenze; body copy as Crimson Pro. No EB Garamond / Open Sans as the active pair.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | main | spawn at fireplace, idle | Nib larger (~312px), feet near y=815; hearth rug ~294×109 under chair; no painted rug double | 01-cabin-nib-rug.png |
| 02 | main | sit / rock in chair with wearables | Sprout rocker ~2.3×; helm/goggles/rope/lap cat scale cleanly; cat bottom-centre on lap | 02-cabin-rock-wearables.png |
| 03 | dungeon | hover Sledgehammer (or any Rare) on hotbar | Option B callout: Grenze name, gold RARE ribbon plaque, helper pill, Crimson Pro body | 03-item-callout-b.png |
| 04 | dungeon or cabin talk | line with Attack/Block/HP/Spin/Defeat/Kept + an item name | outlined keyword icons + colours; item name bold+underline gold | 04-keyword-option-a.png |
| 05 | title / hub | Brand New / Continue buttons | Grenze on primary buttons / titles; Crimson Pro on body helpers | 05-font-pair2.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Never show the word "Tier" on the rarity ribbon.

## Outbox path

`playtest/repot/outbox/REQ-20261224-wave2-priority1-picks/`
