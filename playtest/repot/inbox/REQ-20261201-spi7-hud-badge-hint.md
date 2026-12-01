---
id: REQ-20261201-spi7-hud-badge-hint
status: open
priority: normal
pr: 581
tip_sha: 8ecd42b9
branch: cursor/spi7-hud-badge-hint-a83c
created: 2026-12-01T17:50:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Continue → start a run → fight screen (wheel + hotbar)
---

# SPI-7 fight HUD — goal chip + F2 hint

Cloud ship of HUD layout only. Goal/playtest-type chip moves top-right; F2 note moves bottom-left so the slain trophy is free top-left. Cannot F5 here — Cherry shots needed.

## What to verify

- Top-left slain skull/counter is fully visible (no goal chip covering it).
- Playtest goal chip sits top-right, under the build-version SHA, clear of the Endless plaque/skull flag when Endless is on.
- Hint text “Right-click a Monster/Item, or press F2, to send a note.” sits bottom-left, above the hotbar, not overlapping a corner item or the hotbar cards.
- Hovering the goal chip still shows the biome progress ticker (opens left of the chip).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Brand New, pick a tier, enter Verdant fight with ≥1 slain | slain visible top-left; goal chip top-right; F2 hint bottom-left | 01-fight-hud.png |
| 02 | fight | hover the goal chip | ticker opens left of chip; no overlap with build stamp | 02-goal-hover.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261201-spi7-hud-badge-hint/`
