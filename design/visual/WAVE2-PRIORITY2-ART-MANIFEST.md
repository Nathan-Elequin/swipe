# Wave 2 Priority 2 — Art Staging & Wiring Guide

Staged art only. Branch `art/wave2-priority2-assets`, based on `origin/playtest/latest` @ `bb13df42`.
Art was made against `2a5a0ac5`. Since then the only asset change touching this batch is the new single-frame
`assets/dungeon/anim/player/sprout_side_f0.png` (see Side-Profile Sprout below).

94 game PNGs: Batch 2A 49, Batch 2B 17, Batch 2C 28. No contact sheets, GIFs or scripts are in the repo.
All sprites: Nearest filter, binary alpha 0/255 on transparent art. No player-facing art contains "Tier", "Swipe" or "boss-rush".

## Batch 2A (49)

### Nib redesign (matches Wave 1.5 bluish cutscene Nib)
- `assets/dungeon/home/nib/nib_bust_f0.png`, `nib_bust_f1.png`, `nib_bust_f2.png`, `nib_bust_blink.png` — 128x128 (64x64 native @2x).
- Full body 96x128 (48x64 native @2x): `nib_idle_f0..f1`, `nib_talk_f0..f2`, `nib_psst_f0..f1`, `nib_point`, `nib_walk_f0..f3`, `nib_gasp`, `nib_watch`, `nib_react_f0..f3`, `nib_cheer_f0..f4`, `nib_shrug_f0..f4`.
- `nib_idle_hover.png`, `nib_idle_press.png` — 104x136.
- `assets/dungeon/extra/nib.png` — 64x112.
- Same names and sizes as live, so these are drop-in replacements. Keep live fps.
- **B3 squish fix:** the squished tutorial dialogue portrait (shot 009) comes from the tall 64x112 `extra/nib.png` being drawn into a mismatched rect. Use the square `nib/nib_bust_f0.png` (optionally animate f0..f2 + blink) with `TextureRect.STRETCH_KEEP_ASPECT_CENTERED`, or keep aspect on `extra/nib.png`.

### Walk-home ambush plate
- `assets/dungeon/home/cutscenes/intro_ambush.png` — 1280x720 (320x180 @4x). Adds the bluish Nib holding the lantern beside Sprout. Verdict: use new.

### Side-Profile Sprout (faces right; `flip_h` for left)
- `assets/dungeon/anim/player/sprout_side_idle_f0..f3.png` — 64x64, ~4-6 fps loop. "Wipe your feet" cutscene and biome entry splash.
- `assets/dungeon/anim/player/sprout_side_run_f0..f3.png` — 64x64, ~8-10 fps loop. Rest Area mini tracker and portal run-in.
- Note: Wave 2 Batch C added a hook `SPROUT_SIDE_PATH := "res://assets/dungeon/anim/player/sprout_side_f0.png"` in `scripts/ui/biome_splash.gd`. That file is a separate single frame and was left untouched. Point the splash at `sprout_side_idle_f0..f3` when wiring.

### Cabin rocking chair
- `assets/dungeon/home/hero_rock_f0..f3.png` — 128x128 (64x64 @2x).
- Live playback order in `home_cabin.gd`: `f1, f2, f3, f0` @ 4 fps. f0 back-tilt, f1 neutral, f2 forward-tilt, f3 neutral return.
- Updated `ROCK_WEAR_DELTA` (relative to f1):
```gdscript
const ROCK_WEAR_DELTA := {
	0: Vector2(-7, 0),
	1: Vector2(0, 0),
	2: Vector2(9, 3),
	3: Vector2(0, 0),
}
```
- Anchors on f1 (128x128, top-left origin): helm/cap `Vector2(58, 12)`, goggles `Vector2(70, 32)`, rope `Vector2(66, 66)`, cat `Vector2(80, 78)`.
- Face centre per frame: f0 (56, 35), f1 (63, 35), f2 (72, 38), f3 (63, 35). Wearables stay on.

### Lantern quest splash
- `assets/dungeon/home/cutscenes/lantern_quest_nib.png` — 1280x720, new file. Forced Nib lantern-quest intro on the first cabin visit after Shadow Abyss unlocks.

## Batch 2B (17)

### Grandpa's Lantern
| File | Size | Status |
|---|---|---|
| `assets/dungeon/items/tithe_lantern.png` | 64x64 | replaces live |
| `assets/dungeon/items/tithe_lantern_f0.png`, `tithe_lantern_f1.png` | 64x64 | new, ~320 ms flicker loop |
| `assets/ui/hud/tithe_lantern_hotbar.png` | 48x48 | new |
| `assets/ui/cabin/tithe_lantern_mantel.png`, `tithe_lantern_mantel_flicker.png` | 48x48 | new; replaces `tithe_lantern_mantel_placeholder.png` in `tithe_mantel.gd` |
| `assets/dungeon/rest/tithe_lantern_post.png`, `tithe_lantern_post_flicker.png` | 64x128 | new folder; Rest Area post between portal and Sprout, lantern hangs and swings (F5), no "new item" star |

### Grandpa's Map
- `assets/ui/map/held/map_in_hands_v4b.png` — 1680x1040. Darker ink on the handwritten notes, parchment unchanged. Drop-in for `held_map.gd`.

### Items
- `assets/dungeon/items/venom_veins.png` — 64x64 (16x16 @4x), redrawn to live item density.
- `assets/dungeon/items/flare_gun.png` — 64x64 (16x16 @4x), new. `scripts/dungeon_art.gd:273` still maps `"flare_gun"` to `ball_and_chain.png`; repoint it. Leave `ball_and_chain.png` on disk.

### Melodeon
- `assets/dungeon/home/overlays/radio_close.png` — 1200x800 (300x200 @4x). "The Snatchwick Melodeon" plate is painted into the top arch.
- **Dial layout mismatch:** the art has 3 intact dials in slots 1-3 and 2 empty gaps in slots 4-5 (left to right). `radio_overlay.gd` expects intact slots `KNOB_SLOT_INDICES = [0, 1, 3]` with gaps `[2, 4]`.
- Measured dial centres on the new art (native 300x200): ~(57, 153), ~(101, 153), ~(148, 153). Empty gaps ~(190, 153), ~(235, 153).
- Old `data/cabin-layout.json` `extra.radio_knobs`: [48,150], [96,150], [144,150], [192,150], [240,150].
- Wiring must pick one: remap knobs to the first three slots and move their centres, or ask for the art to be redone with the gap in slot 3. Hide the separate `TitlePlateHook` label if it duplicates the painted title.

### Goal picker Lich background
- `assets/ui/biome_splash/bg_shadow.png` — 1680x832. Shadow Abyss cathedral, brighter centre backlight.

### Will scroll
- `assets/dungeon/home/cutscenes/intro_p3.png` — 1280x720. Scribble writing on the body lines; header and signature line stay clear for live text.

### Trophy wall rarity signs
- `assets/ui/trophy_board/placard_commons.png` (wood), `placard_uncommons.png` (silver), `placard_rares.png` (gold) — 352x120, blank; the game letters Commons / Uncommons / Rares on top.
- `trophy_board.gd` `_apply_placard_tex` looks for `placard_rank1` / `placard_rank2` / `placard_rank3`. Map rank1 -> commons, rank2 -> uncommons, rank3 -> rares.

## Batch 2C (28)

### Rest Area portals — 256x448 (64x112 native @4x), opaque, 6 frames, 7 fps (`ALIVE_FILL_FPS`)
- `assets/dungeon/home/overlays/rest_portal_fill_crystal_f0..f5.png` — b2 Crystal Cavern (replaces live)
- `assets/dungeon/home/overlays/rest_portal_fill_ashen_f0..f5.png` — b3 Ashen Crypt
- `assets/dungeon/home/overlays/rest_portal_fill_cinder_f0..f5.png` — b4 Cinderforge
- `assets/dungeon/home/overlays/rest_portal_fill_shadow_f0..f5.png` — b5 Shadow Abyss
- Drawn in `GATE_APERTURE = Rect2(1244, 443, 256, 448)`, behind GateFrame. `gate_portal.gd` should pick the set from `_biome_id`.

### Mounted biome signs — 384x112 (96x28 native @4x), transparent, biome name painted in
- `assets/dungeon/home/overlays/rest_portal_sign_crystal.png`, `rest_portal_sign_ashen.png`, `rest_portal_sign_cinder.png`, `rest_portal_sign_shadow.png`
- Placement `Rect2(1180, 304, 384, 112)`, aligned with `GATE_PLATE = Rect2(1180, 379, 384, 512)`, z 2.
- Remove the five gold arch lights (`_build_arch_lights` in `rope_exit.gd`) and show the sign for the next biome. No extra text label needed.
