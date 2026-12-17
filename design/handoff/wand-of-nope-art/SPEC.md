# Wand of Nope (`wand_of_nope`) — draft art, badge, VFX, SFX

Draft only, for Mint and Nathan to review. Nothing is wired: the game repo was not edited, nothing was committed, and no PR was opened.
Repo refs were read (read-only) from `/workspace/mj-splash/ideas/_repo` at `ceb7769c` (Dec 16, 2026, 2:10 PM CT).

Card: Rare (gold border `#e8c36a`) Utility item, Pool 3 Ashen Crypt. Utility card fill `#4a3d14` (from `scripts/ux_style.gd`).
Text (Spin owns final words): "Temporarily Silence the ability of a Neighboring Monster until your next Spin, then Keep this." No new player-facing words are baked into any sprite.

## Pipeline (Nathan's hard rule: no hand pixels)

- Generator: `tools/art/nb3.py` (`gemini-nano-banana-3`, `$GEMINI_API_KEY`) with live `--ref` sprites. Prompts: `gen/p_*.txt`. Raw renders: `gen/gen_*.png`. Logs: `gen/log_*.txt`. Runner: `src/gen.sh`.
- Post-process: `new8_art/snapx.py` (item) and `src/strip_snap.py` (badge + VFX strips). Both call `tools/art/crypt_classic.py`: grid detect, cell sample, hard alpha, speck drop, palette snap, `#100e0c` outline (and rim light on the item). `src/strip_snap.py` is the multi-frame version of `ice-queen-art/src/vfx_snap.py`.
- No frame was drawn or edited pixel by pixel. The contact sheet and GIF only lay out frames and add review labels.
- **NB3 calls: 10, all returned an image, no 429s. Real cost from usageMetadata: $0.55** (about $0.055 a call). That includes 2 extra item rolls and 1 superseded clear roll (`gen/gen_clear_v1.png`).

| Refs sent | Used for |
|---|---|
| `assets/dungeon/items/lantern.png`, `napalm.png`, `polymorph.png` (live Rare/gold Pool 3), `grimoire.png`, `boot.png` | Item card face |
| the new item snap, `assets/ui/keyword/kw_marked.png`, `assets/ui/anim/poison_badge_drip_f0.png` | Seat badge |
| the new item snap | Wand wave, big wag |
| `anchor-art` cashout frame, `kw_marked.png` | Poof |
| `badges/nope_badge_f0.png` + `vfx/poof/nope_poof_f2.png` | Clear poof-out |

## Files

All PNGs are RGBA with alpha 0 or 255 only, Nearest filter, no anti-aliasing.

| File | Size | Frames | Notes |
|---|---|---|---|
| `items/wand_of_nope.png` | 64x64 | 1 | Card face. 16-cell grid at 4x with a 1-block `#100e0c` outline, like every `assets/dungeon/items/*.png`. Future path `assets/dungeon/items/wand_of_nope.png`; add `"wand_of_nope"` to `ITEM_PNG` in `scripts/dungeon_art.gd`. |
| `items/wand_of_nope_hand.png` | 64x64 | 1 | Hand/hotbar icon. **The repo has no separate hand icon size**: `item_card.gd` reuses the one `ITEM_PNG` and draws it at `IDLE_ICON` = 58 px on the 172x148 idle card. So this is the same art as the card face; wiring only needs `wand_of_nope.png`. |
| `items/src_wand_of_nope_16.png` | 16x16 | 1 | 1x source of the item. |
| `items/alt/wand_of_nope_alt_c.png` | 64x64 | 1 | Alternate roll C: whiter glove, lighter wand. Primary is roll D (cream glove matches the big wag glove). |
| `badges/nope_badge_f0..f3.png` | 32x32 | 4 | Seat badge wag loop. 16-cell grid at 2x, drawn 1:1 at 32 px: the same footprint as the live poison badge (`_draw_poison_badge`: 32 px big / 28 px small, from the 8x8 `poison_badge_drip`). Suggest the same anchor as poison (top-right of the seat); if a seat has both, offset Nope to the left of the drip. |
| `badges/nope_badge_card_f0..f3.png` | 48x48 | 4 | Same badge at 3x for tooltips/cards (keyword `_card` size). |
| `vfx/wave/wand_wave_f0..f3.png` | 32x32 | 4 | Wand wave: back, upright, forward with a white/cyan swoosh + gold sparkles, settle. Bottom of the wand stays roughly in place. |
| `vfx/poof/nope_poof_f0..f4.png` | 32x32 | 5 | Comedic white poof on the target: small puff, burst with gold sparkles, full cloud, breakup, wisps. |
| `vfx/wag/nope_wag_f0..f5.png` | 48x48 | 6 | Big glove over the monster: upright, left, right, left, upright (same size/position), then f5 dissolve. |
| `vfx/clear/nope_clear_f0..f3.png` | 32x32 | 4 | Clear-on-Spin poof-out of the badge. |
| `sfx/wand_of_nope_*.wav` | — | — | 4 SFX, see below. |
| `contact_sheet.png` | 1680x2346 | — | Review sheet. |
| `wand_of_nope_preview.gif` | 640x360 | 36 | About 5.4 s loop. |

## Badge: temporary, not Silenced

- **Nope (temporary):** white glove + pale cyan `#90e0ee` dash ticks, always wagging (4-frame loop at about 160 ms a frame), and it poofs out on the next Spin.
- **Permanent Silence (existing):** Bola's violet slashed bell (`/workspace/bola-art/icon_silence.png`) and the grey "Silenced" call label (`boss_wheel.gd`, `status.silenced`). Both stay still.
- **Marked (existing):** green corner brackets drawn by code (`_draw_hunter_mark`). **Poison:** the green 8x8 drip.
- The NB3 render had a small cyan return arrow in the corner, but at 16 cells it breaks down into a few cyan pixels. The temporary read comes from the motion: the wag, the ticks, and the poof-out. If Nathan wants a harder "back next Spin" cue, the next pass can be a 24-cell badge (needs a non-poison footprint) or a separate tiny return-arrow chip.
- Badge palette: `#100e0c #726d66 #afa9a0 #e5e1da #eeebe4 #f8f8f8` + cyan `#90e0ee`. There's no violet, so it can't be mistaken for Silence.

## Item palette

Outline `#100e0c`; wand `#363639` with grey shine `#a19a8d`/`#b5b3b1`; glove ramp `#afa695 #cbc1ad #d3cbba #f4edd8 #faf7ef #fbf8f2` (cream-white plastic glove, lit from the upper left).
VFX palette: white `#f6f6f2`, light grey `#d4d6dc`, cool grey `#9aa0ac`, slate `#5c6270`, gold sparkle `#f5d76e`, cyan `#8fe8f4`, outline `#100e0c`.

## Suggested timing (on Use, target = the chosen Neighbor)

| Beat | Frames | Timing | Scale on screen |
|---|---|---|---|
| Wand wave on the card/hand | wave f0-f3 | 80 ms each (0.32 s) | 3x-4x (like `assets/dungeon/vfx/*` at 4x) |
| Poof on the target | poof f0-f4 | 80 ms each (0.40 s), starts on wave f2 | 4x-5x, centered on the seat |
| Big wag lingers | wag f0,1,2,3,2,1,4 | 140/150/150/150/150/150/110 ms (about 1.0 s) | 3x, above the seat |
| Dissolve to badge | wag f5 | 110 ms | 3x, then the badge appears |
| Badge loop | badge f0-f3 | 160 ms each, looping until the next Spin | 1:1 (32 px) |
| Clear on next Spin | clear f0-f3 | 90 ms each (0.36 s), at the badge spot | 1:1 or 2x |

Nothing here moves or resizes the wheel; all of it is overlay only.

## SFX (16-bit 44.1 kHz mono WAV, synthesized locally in Python, `src/sfx.py`)

| File | Length | Peak | RMS | Character | Cue |
|---|---|---|---|---|---|
| `wand_of_nope_swish.wav` | 0.34 s | -10.0 dBFS | -26.0 dB | Rising band-noise whoosh + small bright ting | wave f0 |
| `wand_of_nope_poof.wav` | 0.46 s | -10.0 dBFS | -27.6 dB | Soft low thump, airy noise burst, cartoon pop | poof f0 |
| `wand_of_nope_wag.wav` | 0.52 s | -10.1 dBFS | -26.8 dB | Three toy-woodblock ticks, high-low-high ("nuh-uh-uh") | wag f1 |
| `wand_of_nope_clear.wav` | 0.40 s | -10.0 dBFS | -23.8 dB | Soft airy swell (un-poof) + 2-note falling chime | clear f0 |

Loudness refs from earlier packs: `item_use_quiet_bell` peak -11.9, `item_use_shuriken` -10.9, `status_silence` -4.4. The repo ships Ogg, so convert on wiring: `ffmpeg -i in.wav -c:a libvorbis -q:a 5 out.ogg`. Not ear-checked yet.

## Caveats

- The mock cards, hotbar card, Marked brackets and "Silenced" label on the sheet are layout approximations, not engine output.
- The GIF's review labels (for example "poof on the Neighbor") are notes for review, not game copy.
- Wave frames are bbox-stable but the pivot isn't pixel-exact; the engine can pin the wand base when it plays them.
