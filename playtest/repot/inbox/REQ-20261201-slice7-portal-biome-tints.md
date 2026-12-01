---
id: REQ-20261201-slice7-portal-biome-tints
status: open
priority: high
tip_sha: e78c6af3
branch: cursor/portal-biome-tints-a83c
created: 2026-12-01T09:00:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Continue / Middle Progress with Verdant at 5/5 (Crystal portal not opened) → trophy hall → pull Verdant / Crystal / Ashen levers in turn
---

# Slice 7 — per-biome portal cutscene tints

Ashen Crypt and Cinder Forge reuse Crystal Cavern splash frames with a per-biome modulate (grey-violet ash / deep orange-red ember). Crystal stays untinted. Click-to-skip on the splash jumps wake/map and lands on reveal, then the house start picker. Pixel can later drop `portal_<slug>.png` and clear `use_crystal_tint` in `portal_visuals.gd` with no BoardSequences rewrite.

## What to verify

- Crystal lever: splash uses `portal_crystal.png` with no color cast.
- Ashen lever: splash shows Crystal art with a grey-violet ash tint (not the old placeholder-only ashen PNG as the live frame).
- Cinder lever: splash shows Crystal art with a deep orange-red ember tint.
- Each cutscene still plays splash → (wake + map unless skipped) → reveal → house picker.
- One click during splash skips straight to reveal, then lands in the house with an exit (picker).
- No screen without an exit after skip or Onward.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | hall→portal | Verdant 5/5, pull Verdant lever, hold on splash | Crystal splash, no tint cast | 01-crystal-splash.png |
| 02 | hall→portal | Crystal 5/5, pull Crystal lever, hold on splash | Ashen splash uses Crystal frame + grey-violet tint | 02-ashen-tinted-splash.png |
| 03 | hall→portal | Ashen 5/5, pull Ashen lever, hold on splash | Cinder splash uses Crystal frame + ember tint | 03-cinder-tinted-splash.png |
| 04 | house picker | From any lever, click-skip splash then Onward on reveal | Start picker open on the new biome | 04-skip-lands-picker.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Tint difference vs Crystal is readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261201-slice7-portal-biome-tints/`
