---
id: REQ-20261224-wave2-batch-c2
status: open
branch: cursor/wave2-batch-c2-combat-ui-4f12
created: 2026-12-24
priority: high
created_by: pixel-cloud
viewport: 1680x1040
entry: Combat wheel via F5 playtest hub → Brand New → Adventure / Challenge into first biome
---

# Wave 2 Batch C-2 — combat UI / FX / sequencing verify

Cloud agent cannot F5. Local Cursor: claim, shoot, write outbox RESULT.

## What to verify

- Wave 1 Open Sans / Garamond reverted on combat inspect, keyword tips, keycaps, wheel numbers
- Nib talk: keyword icons + bold/underline item names; screen undims when dialogue closes
- No purple Imp/Gargoyle aim arrow (gold drawn arrow only; only while a living Imp exists)
- Item keyword tips dock left of the item; callouts raised (CALLOUT_LIFT 72); `?` on RULES_BTN_Y
- Reroll: smaller tutorial line, badge art everywhere, counter not on dungeon deck; deck plates match tier callouts; draft "2" above gold outline
- Net/Knife choice parchment near selected item; single key resolves
- Combat log autoscrolls; monsters/abilities use item-style capsules
- Hornet: one slash then both attacks; Collector: one slash then bag leaps
- Defeat → wheel/callout exit → Will sparkles/ticks → then spin/draft; Will threshold flip top-right
- Hold-Tab keeps monster inspect open until release
- Slash portraits tier-tinted (brown/blue/red); 2× after first seen in biome; no side ability glyph
- Beggar/Juggernaut/Oligarch callout suppressed during courier walk; ordered input buffer + pulse

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | hover an item with Defeat keyword | keyword tip left of item; callout raised | 01-item-keyword-left.png |
| 02 | fight | Imp alive targeting a seat | gold aim arrow only (no purple) | 02-imp-aim-gold.png |
| 03 | fight | open Log, use Net | parchment choice near Net; log capsules + scrolled to bottom | 03-net-choice-log.png |
| 04 | draft | pick-2 after defeat | draft number 2 above gold outline; Will sparkles already played | 04-draft-number-z.png |
| 05 | fight | hold Tab on wheel | monster inspect stays open while Tab held | 05-hold-tab.png |
| 06 | fight | Hornet Swarm attack | one slash portrait then both hits | 06-hornet-once.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261224-wave2-batch-c2/`
