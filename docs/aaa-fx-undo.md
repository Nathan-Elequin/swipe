# How to undo the AAA 2D dungeon FX

These effects are the approved-for-testing 2D "AAA look" mockup on the dungeon combat screen. They are self-contained and reversible.

## Option A — flip the master switch (keeps the code)

1. Open `scripts/fx/aaa_fx.gd`.
2. Set `const AAA_FX_ENABLED := false`.
3. Or set Project Setting `aaa_fx/enabled` to `false` (overrides the const when present).

With the switch off, `AaaFx.attach()` adds nothing. The dungeon screen renders exactly as before this change: no fog, dust, shafts, pools, bloom proxies, vignette, grade, wheel shadow, or rim light.

## Option B — revert the merge commit

1. Find the merge commit that landed this PR on `playtest/latest`.
2. `git revert -m 1 <merge_sha>` (or reset if the branch has not been shared further).
3. Push.

That removes every file this work added and restores every touched file.

## Files added

- `scripts/fx/aaa_fx.gd` — master switch + FX layer
- `scripts/dev/aaa_fx_selftest.gd` — headless selftest
- `shaders/aaa_vignette.gdshader`
- `shaders/aaa_grade.gdshader`
- `shaders/aaa_rim.gdshader`
- `shaders/aaa_rim_outline.gdshader`
- `assets/fx/aaa/*` — fog / dust / shaft / candle pool / rim halo PNGs (+ `.import`)
- `docs/aaa-fx-undo.md` — this file
- `playtest/repot/inbox/REQ-20261216-aaa-fx.md` — local screenshot request

## Existing files touched

- `scripts/main.gd` — one `AAA_FX.attach(...)` hook, wheel/combat_stage binds, resize forward
- `scripts/boss_wheel.gd` — optional rim bake on seat + hub sprites when the switch is on
- `scripts/combat_stage.gd` — outline material swaps to rim+outline when the switch is on

## Hard rules this work must not break

- Wheel position and size are unchanged.
- Wheel spin timing and `ANIM_TIME_SCALE` (0.675) are untouched.
- No `Engine.time_scale =` writes.
- No new or changed on-screen words.
- UI stays pixel-crisp (effects sit behind the wheel / under the UI).
