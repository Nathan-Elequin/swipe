# Dungeon anim assets (`assets/dungeon/anim/`)

Import: Filter Nearest, mipmaps off, Lossless (`compress/mode=0`).

## Final PixelLab art (pass 5)

These files were already on `main` from run4. Pass 5 wires them. Do **not** overwrite with placeholders.

| File | Native | Frames | Notes |
|---|---|---|---|
| `sai_single.png` | 24×24 | 1 | Sai state 2 |
| `sai_pair.png` | 24×24 | 1 | Sai state 4, crossed pair |
| `sai_split_f0.png` … `sai_split_f7.png` | 24×24 | 8 | Twirl-split; merge = reversed |
| `marble_idle_f0.png` … `marble_idle_f3.png` | 24×24 | 4 | Slow two-tone swirl |
| `marble_swirl_f0.png` … `marble_swirl_f5.png` | 24×24 | 6 | Use swirl |
| `marble_red.png`, `marble_blue.png` | 24×24 | 1 each | Attack / Block settle |
| `marble_cat_idle_f0.png` … `marble_cat_idle_f3.png` | 24×24 | 4 | Magicat cat's-eye idle |

## Grappling Hook (pass 4) — final PixelLab art

Overwrite landed at the same paths as the old placeholders.

| File | Native | Frames | Notes |
|---|---|---|---|
| `hook_throw_f0.png` … `f5.png` | 24×24 | 6 | Hook head throw |
| `hook_taut.png` | 24×24 | 1 | Caught / taut |
| `rope_tile.png` | 4×8 | 1 | Line2D tile |

## Anim overhaul VFX strips (PR-S) — `assets/dungeon/vfx/`

Hand-pixeled (Python PIL) at 32×32 native, alpha 0/255, Nearest, Lossless. Auto-discovered by `DungeonArt.fx_frames(stem)` through `FX_FRAME_DIRS` (hit / block / take); no registry edit needed. **Not wired to any call site yet** — a later PR must reference the stems.

| Stem | Dir | Frames | Notes |
|---|---|---|---|
| `hit_flash` | `vfx/hit/` | 4 | White/gold starburst → ring → sparks; plays on 2-frame hit-stop |
| `card_land` | `vfx/hit/` | 4 | Sandstone dust puffs from bottom-center |
| `block_forge` | `vfx/block/` | 5 | Ice-blue steel rivet sparks, white-cyan core (Block motif) |
| `shield_shatter` | `vfx/block/` | 6 | Ice-blue steel shield cracks, shards tumble + dither out |
| `hp_shatter` | `vfx/take/` | 6 | Crimson heart cracks, shards burst + dither out |
