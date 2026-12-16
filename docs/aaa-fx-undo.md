# How to undo the AAA 2D dungeon FX

These effects are the approved-for-testing 2D "AAA look" mockup on the dungeon combat screen. They are self-contained and reversible.

## Option A — flip the master switch (keeps the code)

1. Open `scripts/fx/aaa_fx.gd`.
2. Set `const AAA_FX_ENABLED := false`.
3. Or set Project Setting `aaa_fx/enabled` to `false` (overrides the const when present).

With the switch off, `AaaFx.attach()` adds nothing. The dungeon screen renders exactly as before this change: no fog, dust, shafts, pools, bloom proxies, vignette, grade, wheel shadow, or rim light.

## Option B — revert the merge commit (whole AAA FX feature)

1. Find the merge commit that landed PR #651 on `playtest/latest`.
2. `git revert -m 1 <merge_sha>` (or reset if the branch has not been shared further).
3. Push.

That removes every file the original FX work added and restores every touched file.

## Option C — revert only the black-box / wash fix

If the Compatibility black-rectangle + shaft/candle-wash fix needs to be undone while keeping the rest of the AAA FX layer:

1. Find the merge commit for the fix PR (branch `cursor/aaa-fx-black-box-fix-06a6`, title mentions AAA FX black box / wash).
2. `git revert -m 1 <that_merge_sha>` on `playtest/latest`, then push.
3. Or cherry-pick/revert only these paths from that PR:
   - `scripts/fx/aaa_fx.gd` (shadow MIX + white modulate; shafts/pools/bloom MIX + toned alphas)
   - `scripts/dev/aaa_fx_selftest.gd` (shadow-safe + no-ADD checks)
   - `scripts/dev/aaa_fx_render_verify.gd` (optional render diagnostic)
   - `playtest/repot/inbox/REQ-20261216-aaa-fx-fix.md`
   - `docs/aaa-fx-undo.md` (this section)
   - `design/audit-shots/aaa-fx-fix/*` (diagnostic plates)

That restores the pre-fix blend/modulate values (including the buggy MUL + near-black wheel shadow) without removing the FX feature itself.

## Files added (original FX)

- `scripts/fx/aaa_fx.gd` — master switch + FX layer
- `scripts/dev/aaa_fx_selftest.gd` — headless selftest
- `shaders/aaa_vignette.gdshader`
- `shaders/aaa_grade.gdshader`
- `shaders/aaa_rim.gdshader`
- `shaders/aaa_rim_outline.gdshader`
- `assets/fx/aaa/*` — fog / dust / shaft / candle pool / rim halo PNGs (+ `.import`)
- `docs/aaa-fx-undo.md` — this file
- `playtest/repot/inbox/REQ-20261216-aaa-fx.md` — local screenshot request (original)

## Files added / updated by the black-box fix

- `scripts/fx/aaa_fx.gd` — wheel shadow uses MIX + white modulate with alpha baked into the texture; shafts/candle pools/bloom use MIX (not ADD); pool/shaft scales corrected (PNGs were already 4× display-sized, extra ×4 made full-screen washes/slabs); grade shader uses `blend_mul`
- `scripts/dev/aaa_fx_selftest.gd` — asserts white modulate / no MUL+dark combo / transparent shadow edges / no ADD on shafts/pools
- `scripts/dev/aaa_fx_render_verify.gd` — xvfb/opengl3 plate renderer for shadow-only + FX on/off composites
- `playtest/repot/inbox/REQ-20261216-aaa-fx-fix.md` — real-player dungeon shots with FX on and off
- `design/audit-shots/aaa-fx-fix/*` — reference + rendered comparison plates

## Existing files touched (original FX)

- `scripts/main.gd` — one `AAA_FX.attach(...)` hook, wheel/combat_stage binds, resize forward
- `scripts/boss_wheel.gd` — optional rim bake on seat + hub sprites when the switch is on
- `scripts/combat_stage.gd` — outline material swaps to rim+outline when the switch is on

## Hard rules this work must not break

- Wheel position and size are unchanged.
- Wheel spin timing and `ANIM_TIME_SCALE` (0.675) are untouched.
- No `Engine.time_scale =` writes.
- No new or changed on-screen words.
- UI stays pixel-crisp (effects sit behind the wheel / under the UI).
