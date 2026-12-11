---
id: REQ-20261210-icon-audit
status: open
priority: high
branch: cursor/stat-read-face-glyphs-4de0
created: 2026-12-10T16:00:00-06:00
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New (fresh save). Real-player path only — godot-mcp injected input. No dev hooks, no Autopilot, no shot harness.
---

# Icon audit hotbar faces (wired glyphs)

Nathan approved the whole icon-audit set. Cloud wired draft pips/face glyphs into hotbar/offer ItemFace recipes. Local must prove the real player path.

Follow-up (Dec 10 Spin relay): drop word cells Across / Move / Eject / Fill on Pocketwatch, Tesla Coil, Grappling Hook, Catapult, and Bag of Marbles — icons only (`across` / `move_rand` / `eject` / `fill`). Static before/after sheet: `design/visual/icon-audit/word_cells_after.png`.

Follow-up (Dec 11 Nathan call): when an item **reads** a monster stat, the face arrow tip is that stat's pip (burst / heart / shield), not the red target ring. Red rings stay for ACT-on-neighbor items. Static before/after: `design/visual/icon-audit/stat_read_after.png`.

## What to verify

- Hotbar faces use the new shared vocab (move_rand, target_either, take-hit C, when_hurt, when_move_left, die/random, outlined poison/ban/copy, you-mark).
- Take-damage is OPTION C only (burst inside target corners) — Signpost, Fangs, Spider Egg. No tan 1px self frame.
- Swift Sneaks reads as random move (die between arrows) + 2, not left+right cream arrows.
- Lucky Nickel title shows **Lucky Nickel** (not `{lucky} Nickel`). Die between the two Block outcomes, not slash.
- Toll shows a you-mark so it no longer matches Hex.
- Spiked Flail / Grief Jar use when_hurt (no clipped bleed sliver).
- Plate width: glyphs stay inside the card; prefer ~43px when rows are ≤3 cells.
- Wheel layout unchanged. Pack screen untouched.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight hotbar | Fresh save → enter a fight → grant/hold **Swift Sneaks** on the hotbar | Face is `move_rand` + `2` (not west/east cream arrows) | 01-swift-sneaks.png |
| 02 | fight hotbar | Same run; hotbar holds **Poison Flask** | `target_either` + green outlined poison + number | 02-poison-flask.png |
| 03 | fight hotbar | Hotbar holds **Captain's Wheel** (shardplate) | `when_move_left` + shield number | 03-captains-wheel.png |
| 04 | fight hotbar | Hotbar holds **Lucky Nickel** | Title = Lucky Nickel; die between shield 2 and shield 6 + heart −2 | 04-lucky-nickel.png |
| 05 | fight hotbar | Hotbar holds **Signpost** | 3 cells: shield 7, target_either, take-hit C | 05-signpost.png |
| 06 | fight hotbar | Hotbar holds **Fangs** | take-hit C (not framed burst) + skull + heart | 06-fangs.png |
| 07 | fight hotbar | Hotbar holds **Spiked Flail** | when_hurt ring + impact number; no bleed sliver | 07-spiked-flail.png |
| 08 | fight hotbar | Hotbar holds **Toll** and **Hex** (or sequential shots) | Toll has you-mark + skull; Hex is skull only — they must not match | 08-toll-hex.png |
| 09 | draft offer | Fresh draft / offer panel showing any newly-glyphed item | Offer face uses same new glyph keys at 48px | 09-draft-offer.png |
| 10 | fight hotbar | Hotbar holds **Pocketwatch** | Face is `across` glyph only — no word cell "Across" | 10-pocketwatch-across.png |
| 11 | fight hotbar | Hotbar holds **Tesla Coil** | Face is skull + `across` — no word cell "Across" | 11-tesla-across.png |
| 12 | fight hotbar | Hotbar holds **Grappling Hook** | Face is `move_rand` + draw — no word cell "Move" | 12-grappling-hook.png |
| 13 | fight hotbar | Hotbar holds **Catapult** | Face is `eject` + draw — no word cell "Eject" | 13-catapult-eject.png |
| 14 | fight hotbar | Hotbar holds **Bag of Marbles** | Face is `fill` glyph only — no word cell "Fill" | 14-bag-of-marbles.png |
| 15 | static sheet | Cloud render `design/visual/icon-audit/word_cells_after.png` | Before/after of the five faces; after band has no Across/Move/Eject/Fill text | 15-word-cells-after.png |
| 16 | fight hotbar | Hotbar holds **Right Bracer** | Face is shield + `read_atk_right` (cream arrow + attack burst tip) — not red target ring | 16-right-bracer-read-atk.png |
| 17 | fight hotbar | Hotbar holds **Left Bracer** | Face is shield + `read_atk_left` — not red target ring | 17-left-bracer-read-atk.png |
| 18 | fight hotbar | Hotbar holds **Helmet** | Face is shield + `read_hp_either` (HP tip) | 18-helmet-read-hp.png |
| 19 | fight hotbar | Hotbar holds **Grimoire** | Face is impact + `read_atk_either` | 19-grimoire-read-atk.png |
| 20 | fight hotbar | Hotbar holds **Buckler** (double_buckler) | Face is shield + `read_atk_either` | 20-buckler-read-atk.png |
| 21 | fight hotbar | Hotbar holds **Miasma** | Face is poison drop + `read_hp_either` | 21-miasma-read-hp.png |
| 22 | static sheet | Cloud render `design/visual/icon-audit/stat_read_after.png` | Before/after of the six stat-read faces; after tips are burst/heart, not red rings | 22-stat-read-after.png |

## Pass criteria

- All rows shot at 1680×1040 from a fresh save.
- Input only via godot-mcp (no keyboard macros that skip the player path).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261210-icon-audit/`
