---
id: REQ-20261201-slice5-portal-end-reveal
status: open
priority: high
tip_sha: d2c7b457
branch: cursor/portal-end-reveal-a83c
created: 2026-12-01T08:40:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Continue / Middle Progress with a save that has Verdant cabinet at 5/5 and Crystal portal not yet opened → trophy hall → pull Verdant lever
---

# Slice 5 — portal end reveal + start picker land

Portal sequence after the short map beat shows the existing unlock reveal for the new biome (name, loot/foes, live 0/5 cabinet counter, grandfather reminder). Sequence always ends in the house with the interactive start picker focused on the new biome — never on a shortcut/tutorial dead end.

## What to verify

- Map beat still plays before the reveal.
- Reveal shows biome name, loot + foes for the new pool, a `0/5` (or live count) counter, and a cabinet/next-biome reminder line.
- After Onward, player is in the house with the start picker open and the new biome stamp highlighted/selected (launchable).
- Skipping mid-sequence / Onward still lands home with an exit (picker or hall), never a screen with no exit.
- Cinder Forge lever (4th): Abyss reveal reminder mentions five from Cinder Forge opening the Abyss (no lantern).
- Full board on the pulled face does not dump into old shortcut/tutorial chrome.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | hall→portal | Verdant 5/5, pull Verdant lever, wait through splash/map to reveal | Reveal title = Crystal Cavern (or new biome name); `0/5` visible; reminder about five uniques / next biome | 01-crystal-reveal.png |
| 02 | house picker | From 01, press Onward | Interactive start picker open; Crystal stamp focused/selected and launchable | 02-start-picker-crystal.png |
| 03 | hall→portal | Cinder board ready, pull Cinder lever to Abyss reveal | Reminder mentions Cinder Forge opening the Abyss; no lantern prop | 03-abyss-cinder-reminder.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261201-slice5-portal-end-reveal/`
