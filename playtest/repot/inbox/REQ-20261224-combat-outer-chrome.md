---
id: REQ-20261224-combat-outer-chrome
status: open
priority: high
pr: 947
tip_sha: 7604f794e
branch: cursor/combat-outer-chrome-75eb
created: 2026-12-25T03:50:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → start / Continue into a fight
---

# Combat Stage & HUD — Outer Chrome Option A (Carved Dark-Oak & Brass)

Nathan's locked outer-chrome-only pass. Corner utility buttons, slim top biome/dungeon strip, combat-log oak frame, and a soft torchlit edge vignette — matching Wave 2–5 dark-oak & brass furniture. Wheel position/size, hub hearts/Block/Attack, Undo/Take, move arrows, hotbar, right callout, and the 1.56s cubic spin are untouched. Cloud agent cannot F5 — local Cursor shoots these on this PR branch (or `playtest/latest` after merge).

## What to verify

- Corner buttons (`Hide log` / `Log`, Help `?`, `Copy my hand`, `Feedback`) use carved dark-oak fills, warm brass rims, cream Nunito text, crisp hover/pressed — not raw gray/cream boxes.
- Slim top biome / dungeon strip shows an existing biome name + `Dungeon {n}` (from `splash.chrome.dungeon`) — never invents copy, never shows "Tier".
- Strip sits under the top edge and never overlaps the wheel or hotbar (may sit in a side gutter when the wheel is centered).
- Combat Log rail has a matching dark-oak + brass frame; Batch 5 capsules + click-to-expand still work; log never overlaps the wheel.
- Soft warm edge vignette grounds the dungeon art without dimming the wheel / hub / hotbar.
- Opening/closing the log does not move or resize the wheel, hub hearts, Undo, or Take.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Middle Progress fight; Log open | Oak/brass log frame + corner Log/? ; strip visible; wheel untouched | 01-outer-chrome-log-open.png |
| 02 | fight | From 01, hover Log and Feedback | Brass bright rim + cream Nunito hover on both | 02-corner-hover.png |
| 03 | fight | Log closed with [L] | Strip + vignette still on; wheel/hotbar/Undo/Take same place | 03-log-closed-wheel.png |
| 04 | fight | Expand a combat-log capsule | Capsules still click-to-expand inside oak frame | 04-log-capsule-expand.png |
| 05 | fight | Wide shot of full 1680×1040 stage | Edge vignette readable; strip clear of wheel; no Tier | 05-full-stage.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Never show the word "Tier".
- Wheel rect unchanged vs pre-chrome baseline on this checkout.

## Outbox path

`playtest/repot/outbox/REQ-20261224-combat-outer-chrome/`
