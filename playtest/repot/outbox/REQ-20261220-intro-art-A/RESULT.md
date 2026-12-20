---
id: REQ-20261220-intro-art-A
status: blocked
fulfilled_by: cursor-cloud
fulfilled_at: 2026-12-20T22:35:00Z
machine: cloud-xvfb
tip_sha: 2a5fb3c4
godot: xvfb-run Godot 4.7.2 llvmpipe (preview only — Cherry should re-shoot on F5)
---

# Result

Cloud preview shots under `shots/` for PR review. Inbox stays `open` until Cherry re-verifies on a real display / godot-mcp.

| id | verdict | note |
|----|---------|------|
| 01 | preview | Direction A loft; rain overlay off (window openings do not align); caption/Autoplay/Skip intact |
| 02 | preview | Direction A knock; Sprout+Nib baked; rain overlay off (art already has rain in openings) |
| 03 | preview | Direction A approach in frame; caption OK |
| 04 | preview | Direction A ambush; cast baked; no cs_sprites overlay |
| 05 | preview | Ambush under Yes/Skip; live path hides caption bar |
| 06 | preview | Live cabin_exterior; Sprout+Nib on doorstep (fixed_arrive placement); intro.p5_nib caption |
| 07 | preview | Full title at 0.5× nearest via host scale (stretch=false); centered in gold frame |

## Blockers

Cloud cannot F5 / godot-mcp. Re-shoot on Cherry and mark inbox `done`.

## Deviations noted in preview

- Panel 1 candle full-panel loop left off (old candle frames are pre-A art and would flash the old loft).
- Panel 1/2 rain overlays turned off — new Direction A windows do not match the old rain sprite (streaks sat on the wall). p2 still shows rain baked into the art openings.
- Arrive uses live exterior sprites (not framed intro_p5). Sprout idle is profile (same sheet as the mockup); Nib idle faces the viewer.
- Welcome title preview: full 1680×1040 title SubViewport blitted through a half-size nearest TextureRect (stretch SubViewportContainer was cropping/blanking the menu).
