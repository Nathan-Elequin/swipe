---
id: REQ-20261224-combat-log-capsules
status: open
priority: high
branch: cursor/combat-log-capsules-9a52
created: 2026-12-25T01:10:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → start a fight (or Continue into a fight) → press Log [L] if the feed is hidden
---

# Combat Log Capsules — Option C Compact Feed + Click-to-Expand Detail

Nathan's locked Batch 5 Visual Picker redesign. Restyles the combat log as a compact translucent left-edge event feed with icon-first capsules (rank-tinted monsters, warm-gold items, Option B ability chips). Click any capsule or compact event row to expand the fuller Option A sentence/breakdown; click again to collapse. Newest entries auto-scroll to the bottom. Cloud agent cannot F5 — local Cursor shoots these on this PR branch.

## What to verify

- Log feed hugs the left/combat gutter (existing `[L]` / Log button show-hide still works). Panel is translucent dark, not a heavy opaque slab.
- **Monster capsules**: sprite + Crimson Pro Bold name; rim is copper-brown Minion / steel-blue Elite / glowing crimson Boss.
- **Ability chips** (when call name ≠ monster name): Option B tinted rounded chips with real per-ability colour (not flat parchment brown).
- **Item capsules**: warm gold rim + Crimson Pro Bold title + sprite.
- Default view is compact (detail kids collapsed). Click a capsule expands nested detail sentences; click again collapses.
- Top-level event rows show a subtle chevron; click expands wrapped detail text.
- Newest lines stay scrolled to the bottom during a busy resolve.
- Combat wheel position and size do not change when opening/closing the log or expanding rows.
- No player-facing word "Tier". Nunito for body/detail; Crimson Pro Bold only on monster/item titles.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Middle Progress fight; Log open; after a Spin with nested hits | Compact translucent feed; collapsed capsules with sprites + titles; wheel untouched | 01-log-compact.png |
| 02 | fight | From 01, click a monster capsule (Minion or Elite) | Capsule expands; nested Option A detail sentences readable; chevron open | 02-log-expanded-monster.png |
| 03 | fight | Fight with a Boss call (or stage Vampire); Log open | Boss capsule crimson glow rim; ability chip tinted; Crimson title | 03-log-boss-crimson.png |
| 04 | fight | Use an item (Shield / Sledgehammer); Log open | Warm gold item capsule + USED stamp when spent | 04-log-item-gold.png |
| 05 | fight | Expand then collapse a top-level event row | Chevron toggles; detail wraps then returns to compact one-line | 05-log-event-toggle.png |
| 06 | fight | Close Log with [L]; confirm wheel | Log hidden; wheel/hotbar same place and size as before | 06-log-closed-wheel.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Never show the word "Tier".

## Outbox path

`playtest/repot/outbox/REQ-20261224-combat-log-capsules/`
