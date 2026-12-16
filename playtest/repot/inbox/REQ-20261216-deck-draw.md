---
id: REQ-20261216-deck-draw
status: open
priority: high
branch: cursor/deck-draw-fx-d8ac
created: 2026-12-16T21:40:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New or Middle Progress → enter a dungeon → kill a monster so a mid-dungeon deck draw refills a seat and opens pick-two
---

# Dungeon-deck draw FX (approved mockup)

Mid-dungeon deck draws that seat a monster and open loot should play the approved card-flip sequence (lift → glide → flip/split → monster arc into the top seat → item backs into the pick-two panel → face-up). Master switch `DECK_DRAW_FX_ENABLED` in `scripts/fx/deck_draw_fx.gd` (default ON). With it OFF, the old slide + portrait callout returns.

Cloud fix note (2026-12-16): concurrent tweens no longer kill each other (`_spawn_tween`). Headless frame probes at 40/160/300/420/530/650/800/900/1050/1350 ms are in `design/audit-shots/deck-draw-fx/` (contact sheet included). Local F5 / godot-mcp shots still needed for the real dungeon path below.

## What to verify

- Fresh save, real player path only. godot-mcp injected input is fine; no dev hooks / Every Card / QA instant.
- One draw with the switch **on**: no portrait callout; card flips; monster lands in the open top seat; pick-two cards fly in and flip; wheel does not move or resize during the beat.
- One draw with the switch **off**: old `play_draw` slide + `ability_slash` portrait callout return.
- Optional: Reduce Motion on → short cross-fade version (~0.5 s).
- Opening deal (first six seats) should still look like today's deal, not this FX.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | dungeon | Switch ON. Fresh/mid run. Kill so a hole refills from the dungeon deck and pick-two opens. Capture mid-flip or land. | Card flip / monster arc / items into pick-two; no ability_slash portrait; wheel unmoved | 01-draw-fx-on.png |
| 02 | dungeon | Same path, switch OFF (`DECK_DRAW_FX_ENABLED := false` or ProjectSetting). Capture the old slide or portrait callout. | Old slide and/or portrait callout; pick-two as before | 02-draw-fx-off.png |
| 03 | dungeon | Optional short capture (mp4) of one ON draw if screenshots are unclear | Beat matches mockup timing feel (~1.35 s) | 03-draw-fx-on.mp4 |

## Pass criteria

- Rows shot at 1680×1040 (or note if viewport differs).
- ON shot shows the new flip path; OFF shot shows the old path.
- No "Tier" / Weak / Tough / Deadly on screen from this work.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261216-deck-draw/`
