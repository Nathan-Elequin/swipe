---
id: REQ-20261216-aaa-fx-fix
status: open
priority: high
pr: 653
tip_sha: 16cec0c3
branch: cursor/aaa-fx-black-box-fix-06a6
created: 2026-12-16T19:50:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → fresh save / Brand New → enter a dungeon fight (wheel + hotbar + combat log visible)
---

# AAA FX black-box / wash fix

PR against `playtest/latest` that fixes the Compatibility black rectangle behind the wheel (`AaaWheelShadow` MUL + near-black modulate), tones light shafts to cool soft beams, and restrains the lower tan candle wash so the dungeon mood matches the approved mockup (`after.png`).

## What to verify

- FX ON: no solid black rectangle behind the wheel; no hard shadow edge; shafts are subtle cool blue-grey (not pale slabs); lower background keeps readable dungeon color (warm candle glow, not bright tan wash); UI stays pixel-crisp.
- FX OFF (`AAA_FX_ENABLED` / `aaa_fx/enabled=false`, then restart Play): matches pre-#651 dungeon look.
- Wheel position/size unchanged between ON and OFF.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | dungeon fight | Fresh save. godot-mcp injected input only (no dev hooks). Reach a normal dungeon fight with wheel, hotbar, and combat log. FX master switch ON (default). | Soft radial wheel backing only (no black box); subtle shafts; restrained candle glow; background readable; UI crisp | 01-fight-fx-on.png |
| 02 | dungeon fight | Same fight path as 01, but master switch OFF, then reload/restart Play so the layer is not attached. | No AAA FX nodes; pre-#651 look; wheel global rect matches shot 01 | 02-fight-fx-off.png |

## Pass criteria

- Both shots at 1680×1040.
- Shot 01 has no near-black rectangle behind/around the wheel and no hard edge at the shadow bounds.
- Shot 01 shafts and lower glow are closer to the mockup After than to Nathan's black-box playtest shot.
- Shot 02 is the clean FX-off baseline.
- Real-player path only: fresh save, godot-mcp injected input, no dev cheats/hooks.

## Outbox path

`playtest/repot/outbox/REQ-20261216-aaa-fx-fix/`
