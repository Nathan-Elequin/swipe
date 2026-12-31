# Oligarch Wealth Tax hatch — player-path shots (2026-12-31)

Real Godot OpenGL frames (`xvfb` + `--rendering-driver opengl3`). Reference look: `design/visual/unplayable-hatch-2026-12-31/after_staged_hotbar.png` (#1078).

## Root cause (strokes missing)

`Geometry2D.clip_polyline_with_polygon` (from #1079) returned empty for every off-plate diagonal, so only the gray wash painted. Fix: `drawer.draw_line` again (#1078), clip with `canvas_item_set_clip` + parent `clip_contents`. Chrome `z_index` stays above the title/icon column.

## Why Blight Flight stays FREE

Blight Flight is Rare (tier 3) — the highest clickable rarity in this hand. Kiss of Death / Spinning Top / Tesla Coil sit under that bar. Grandpa's Lantern is Unique and stays clear.

## Frames

| Stem | Expect |
|------|--------|
| `oligarch-hatch-01-before-spin.png` | Mixed hand, no Wealth Tax hatch |
| `oligarch-hatch-02-after-spin.png` | Below-Rare seats show 8px diagonal hatch; Rare + Unique clear |
| `oligarch-hatch-02-signpost-3x.png` | 3× nearest crop — lines plainly visible |
| `oligarch-hatch-02-kiss_of_death-3x.png` | 3× nearest crop — lines plainly visible |
| `oligarch-hatch-03-cleared.png` | Oligarch silenced; tax hatch lifted |

## Capture

```bash
xvfb-run -a -s "-screen 0 1680x1040x24" godot --path . --rendering-driver opengl3 \
  -s res://scripts/dev/oligarch_hatch_flow_shots.gd
```

Asserts stroke-pixel counts on locked plates (≥80) and ~0 on free Rare.
