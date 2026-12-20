---
id: REQ-20261220-intro-art-A
status: blocked
fulfilled_by: cursor-cloud
fulfilled_at: 2026-12-20T21:55:00Z
machine: cloud-xvfb
tip_sha: 8b30f88d
godot: xvfb-run Godot 4.7.2 llvmpipe (preview only — Cherry should re-shoot on F5)
---

# Result

Cloud preview shots under `shots/` for PR review. Inbox stays `open` until Cherry re-verifies on a real display / godot-mcp.

| id | verdict | note |
|----|---------|------|
| 01 | preview | Direction A loft in frame; single Sprout; rain; caption/Autoplay/Skip intact |
| 02 | preview | Direction A knock; Sprout+Nib baked; Nib bust on line; rain_full on |
| 03 | preview | Direction A approach in frame; caption OK |
| 04 | preview | Direction A ambush; cast baked; no cs_sprites overlay |
| 05 | preview | Ambush under Yes/Skip; live path hides caption bar |
| 06 | preview | Full-screen cabin_exterior + closed door/glows + Sprout/Nib; intro.p5_nib caption; no Autoplay |
| 07 | preview | Title preview 0.5× nearest, centered in gold frame |

## Blockers

Cloud cannot F5 / godot-mcp. Re-shoot on Cherry and mark inbox `done`.

## Deviations noted in preview

- Panel 1 candle full-panel loop left off (old candle frames are pre-A art and would flash the old loft).
- Panel 1/2 rain overlays kept (`rain_window` / `rain_full`).
- Arrive uses live exterior sprites (not framed intro_p5).
