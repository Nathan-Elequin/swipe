# Oligarch Wealth Tax hatch — player-path shots (2026-12-31)

Real Godot OpenGL frames (`xvfb` + `--rendering-driver opengl3`), not flag diagrams.

## Why Blight Flight stays FREE

Blight Flight is Rare (tier 3) — the highest *clickable* rarity in this hand. Kiss of Death (Uncommon / tier 2), Spinning Top, and Tesla Coil sit under that bar, so Wealth Tax greys them. Grandpa's Lantern is Unique and stays clear either way.

## Frames

| Stem | Expect |
|------|--------|
| `oligarch-hatch-01-before-spin.png` | Mixed-rarity hotbar, phase ready — no Wealth Tax hatch |
| `oligarch-hatch-02-after-spin.png` | Oligarch facing; below-Rare seats hatched; Rare + Unique clear |
| `oligarch-hatch-03-cleared.png` | Oligarch silenced; tax hatch lifted |
| `*-hotbar-zoom.png` | 2× nearest crop of the hotbar from the same frame |

Mirrored under `/opt/cursor/artifacts/`.

## Capture

```bash
xvfb-run -a -s "-screen 0 1680x1040x24" godot --path . --rendering-driver opengl3 \
  -s res://scripts/dev/oligarch_hatch_flow_shots.gd
```

Logic assert (headless): `scripts/dev/oligarch_hatch_flow_selftest.gd` → `OLIGARCH_HATCH_FLOW_OK`.
