# Grandpa's Map idle-open web lag (2026-12-01)

Follow-up to #587 (open spike). Symptom on itch `b4a1247b`: Zen "This page is slowing down" / fans while the held map sits open.

## Ranked per-frame costs (idle, map open)

1. **Cabin backdrop under the scrim** (`scripts/home_cabin.gd` `_process` → `_tick_glows` / `_tick_cat`; `AnimatedSprite2D` fire / lantern / smoke; room firefly / nib; hotspot `_pulse` tweens in `room_main.gd` / halls). Still processed while the map covers the screen.
2. **Fog drift × locked biomes** (`held_map.gd` `_add_fog_unknown` → `Fog_*` TextureRect + `loop_tw` set_loops position tween). Four locked biomes = four looping tweens every frame.
3. **Living walkers** (`MapMonster_*`): facing `AnimatedSprite2D` idle strip + looping `_patrol` tween + bob `_process` (up to lane budget 10).
4. **Stamp glow loops** (`Glow_*` TextureRect + `loop_tw` alpha/frame callbacks) on unlocked known stamps.
5. **Hands** (`Hands` Control) — already `set_process(false)` after #587; not a sustained idle cost.
6. **Viewport / stretch** — `project.godot` `canvas_items` + `keep`; no MSAA/HDR2D change. Skipped `Engine.max_fps` / `low_processor_usage_mode` (global side effects).

## Cuts (web only)

| Cost | Web | Desktop |
|------|-----|---------|
| Fog drift | no `loop_tw` | unchanged |
| Stamp glow loop | static first frame | unchanged |
| Walker bob `_process` | off | on |
| Walker facing strip | paused on first frame | playing |
| Walker patrol tween | not started | looping |
| Cabin ambience | `set_map_backdrop_frozen(true)` from `main.gd` open/peek; thaw on close/start | no-op |

Force flag for headless: `opts.web_idle_budget` / `OS.has_feature("web")`.

## Selftest

`scripts/dev/held_map_web_budget_selftest.gd` → `HELD_MAP_WEB_BUDGET_OK` asserts desktop fog loops ≥ 4, web idle loops/bob/body/patrol = 0, lane cap + facing cache still hold.
