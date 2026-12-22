---
id: REQ-20261222-cause9-text-legibility
status: open
priority: high
branch: cursor/cause9-text-legibility-c8bc
created: 2026-12-22T06:10:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Settings / Feedback / Middle Progress / Continue into cabin → hold Grandpa's Map; also Will reveal after a notch; itch/web loading page
---

# Cause 9 — Boost faint and tiny text game-wide

Shared `TextLegibility` floors + crisp ink applied to Settings/Feedback chips, hub secondary links, held-map notes, Will reveal rules tiles, and the web loading shell. Cloud cannot F5; local Cursor verifies in Godot.

## What to verify

- Title / hub: Start over, Replay tutorial, Credits, Middle Progress read as warm cream (not washed gray); Settings / Feedback row tags stay crisp.
- In-run Feedback FAB (bottom-right) and the F2 hint chip are larger and higher contrast.
- Held Grandpa's Map: lantern note + stamp tips + living-monster ability tag text are larger / darker (or warm light on dark tags); no clipping on parchment.
- Will reveal ("Something new in the mountain"): item/monster rules lines inside the dark tiles are ≥18px and crisp; tiles taller so text does not clip the rim.
- Web loading page: thicker progress bar, larger/crisper tagline + percent row (desktop + phone width).
- Optional: `godot --headless --path . --script res://scripts/dev/cause9_text_legibility_selftest.gd` → `CAUSE9_TEXT_LEGIBILITY_OK`.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | title hub | F5 → playtest hub with a save (Start over visible) | Start over / Middle Progress / Credits readable cream; Settings/Feedback tags crisp | 01-hub-links.png |
| 02 | cabin HUD | Continue into cabin | Feedback FAB + voice chip larger, high contrast bottom corner | 02-feedback-fab.png |
| 03 | held map | Open Grandpa's Map from cabin | Lantern note / biome sealed notes / hover tip crisp; ability tags readable | 03-held-map-notes.png |
| 04 | will reveal | Force or reach a Will notch reveal | Rules text inside tiles ≥ readable; no rim clip | 04-will-reveal-rules.png |
| 05 | web shell | Open `tools/web/loading_shell.html` in browser (or exported web) at phone width | Thick bar + crisp load-sub / load-num | 05-loading-shell.png |

## Pass criteria

- Shots at 1680×1040 (phone shot may note viewport).
- PASS = text is clearly larger/crisper than pre-Cause-9 washed gray; zero truncation / overlap with icons.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Do not mark this request `done` from cloud.

## Outbox path

`playtest/repot/outbox/REQ-20261222-cause9-text-legibility/`
