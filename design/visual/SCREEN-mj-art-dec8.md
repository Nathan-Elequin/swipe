# SCREEN · Midjourney main set (Dec 8, 2026) · build spec for the wiring pass

Branch `art/mj-main-set-dec8`, based on `playtest/latest` @ `fc2e4ab4`. This branch only **stages image files**. No scene or script has been changed yet.
Nathan approved on Dec 8: "It's fine, wire and publish/merge all art."

## Rules for the wirer (hard)
- **Never move or resize the wheel** on screen. Swapping a backdrop texture behind the wheel is fine; changing its position, size, scale or anchors is not.
- **Never change the wheel spin.** It stays the full 1.56 s cubic in-out spin with at least one visible full lap.
- **Never change any player-facing words.** Spin owns the copy. The held-map lettering and stamps in `map_in_hands_living.png` are pixel-identical to the old file.
- The player-facing title stays **"Spinheritance"**. Don't bake "Swipe" or "boss-rush" into any art.
- Never show the word "Tier". Rarity words are Common / Uncommon / Rare for items and Minion / Elite / Boss for monsters.
- **Cutscenes always use the real game sprites** (Nathan, Dec 8). The Midjourney character-painted cutscenes (J21–J25) were rejected and are **not** in this branch.
- Draw everything with Nearest filtering. The project default is `textures/canvas_textures/default_texture_filter=0` (Nearest), and every `.import` here has `mipmaps/generate=false` and `compress/mode=0`.

## File table

| # | Source pick | Repo path | Size | Status | Used by | Wiring needed |
|---|---|---|---|---|---|---|
| J01 | `J01_cs_p1_empty.png` | `assets/dungeon/home/cutscenes/intro_p1.png` | 1280x720 | replaced in place | `cutscene_player.gd` intro p1; `journal_overlay.gd` memory shot a | Add the sprite layer `cs_sprites_p1` (see Cutscenes). Candle frames: see the p1 candle issue. |
| J02 | `J02_cs_p2_empty.png` | `assets/dungeon/home/cutscenes/intro_p2.png` | 1280x720 | replaced in place | `cutscene_player.gd` intro p2; journal memory shot b | Add the sprite layer `cs_sprites_p2`. |
| J03 | `J03_cs_p4_empty.png` | `assets/dungeon/home/cutscenes/intro_p4.png` | 1280x720 | replaced in place | `cutscene_player.gd` intro p4; `road_frame.gd` approach | Add the sprite layer `cs_sprites_p4`. |
| J03 | `J03_cs_p4_empty.png` (same art) | `assets/dungeon/home/cutscenes/intro_ambush.png` | 1280x720 | replaced in place | `road_frame.gd` ambush | Add the sprite layer `cs_sprites_ambush` (Sprout + the trio of monsters). |
| J04 | `J04_cs_p5_empty.png` | `assets/dungeon/home/cutscenes/intro_p5.png` | 1280x720 | replaced in place | `cutscene_player.gd` intro p5 and the "arrive" splash | Add the sprite layer `cs_sprites_p5`. |
| J05 | `J05_rest.png` | `assets/dungeon/home/overlays/rope_exit_cavern_bg.png` | 1680x1040 | replaced in place | `rope_exit.gd` rest area between dungeons (`CavernBg`) | None. The hatch, gate frame, chains and satchel are separate sprites drawn on top. The new plate leaves the right-side gate zone as bare rock. |
| J06 | `J06_pack.png` | `assets/ui/mj_v2/backpack/backpack_plate.png` | 1200x880 | **new** | Carry-3 pick-3 overlay, `scripts/cabin/carry3_ui.gd` `_build_overlay()` | See Backpack. |
| J07 | `J07_title.png` | `assets/ui/mj_v2/title/bg_title.png` | 1680x1040 | **new** | `scripts/ui/title_screen.gd` `_add_backdrop()` (line ~219) | See Title. |
| J08 | `J08_lever_crystal.png` | `assets/ui/trophy_board/splash/portal_crystal.png` | 1680x832 | replaced in place | lever/portal splash, Crystal. `portal_visuals.gd` `CRYSTAL_ART` | None. |
| J09 | `J09_lever_ashen.png` | `assets/ui/trophy_board/splash/portal_ashen.png` | 1680x832 | replaced in place | lever splash, Ashen | **Turn off the Crystal tint.** See Levers. |
| J10 | `J10_lever_cinder.png` | `assets/ui/trophy_board/splash/portal_cinder.png` | 1680x832 | replaced in place | lever splash, Cinder | **Turn off the Crystal tint.** See Levers. |
| J11 | `J11_lever_endless.png` | `assets/ui/trophy_board/splash/portal_endless.png` | 1680x832 | replaced in place (the file already existed at the same size) | lever splash, Endless (`_portal_slug` returns "endless", no tint row) | None. |
| J12 | `J12_wheel_b1_verdant.png` | `assets/ui/biome_full/bg_wheel_b1.png` | 1680x1040 | replaced in place | `dungeon_bg.gd` wheel backdrop for b1 | None. Do not touch the wheel node. |
| J13 | `J13_wheel_b2_crystal.png` | `assets/ui/biome_full/bg_wheel_b2.png` | 1680x1040 | replaced in place | `dungeon_bg.gd` b2 | None. |
| J14 | `J14_wheel_b3_ashen.png` | `assets/ui/biome_full/bg_wheel_b3.png` | 1680x1040 | replaced in place | `dungeon_bg.gd` b3 | None. |
| J15 | `J15_wheel_b4_cinder.png` | `assets/ui/biome_full/bg_wheel_b4.png` | 1680x1040 | replaced in place | `dungeon_bg.gd` b4 | None. |
| J16 | `J16_splash_verdant.png` | `assets/ui/biome_splash/bg_verdant.png` | 1680x832 | replaced in place | `biome_splash.gd` Verdant entry splash; the commitment-picker card art and backdrop in `playtest_commitment_picker.gd`; **title screen, until it moves to J07** | Move the title off this file (see Title). |
| J17 | `J17_splash_crystal.png` | `assets/ui/biome_splash/bg_crystal.png` | 1680x832 | replaced in place | `biome_splash.gd`, picker cards | None. |
| J18 | `J18_splash_cinder.png` | `assets/ui/biome_splash/bg_cinder.png` | 1680x832 | replaced in place | `biome_splash.gd`, picker cards | None. |
| J19 | `J19_splash_shadow.png` | `assets/ui/biome_splash/bg_shadow.png` | 1680x832 | replaced in place | `biome_splash.gd`, picker cards | None. |
| I04d | `I04d_map_goblin_hands.png` | `assets/ui/map/held/map_in_hands_living.png` | 1680x1040 | replaced in place | `held_map.gd` `HELD_PLATE` | None. The hands are now Nib's goblin green. Lettering and stamps are pixel-identical. |
| – | cutouts from the old panels | `assets/ui/mj_v2/cutscene_sprites/cs_sprites_p1.png`, `_p2`, `_p4`, `_p5`, `_ambush` | 1280x720 RGBA | **new** | cutscene sprite layers | See Cutscenes. |

Covered earlier in run 1, **left as is**: `cutscenes/intro_p3.png` plus its seal frames, `biome_splash/bg_ashen.png`, `trophy_board/splash/portal_shadow.png`, `biome_full/bg_wheel_b5.png`. Verdant has no lever plate today, and none was made.
Not in this branch (preview ideas, PGDA-6): parallax, boss backdrops, weather, rarity, sack, death, postcard, parchment 9-slice, pause campfire, floor stairs, store art, bestiary.

## Cutscenes (J01–J04): empty plates, with the real sprites on top

The old panels had Sprout, Nib and the ambush monsters painted in. The new panels are **empty sets**. The characters come back as full-panel transparent overlays cut from the **old** panels (the real sprites), placed at their old positions. Compositing `plate + overlay` reproduces pixel for pixel the sprite-composited previews shown to Nathan (0 differing pixels, checked for all 5).

| Overlay (1280x720 RGBA, draw at 0,0 on the panel) | Put over | Sprites inside (native 320x180 top-left, ×4 = panel px) |
|---|---|---|
| `assets/ui/mj_v2/cutscene_sprites/cs_sprites_p1.png` | `intro_p1.png` | Sprout (136,120) |
| `cs_sprites_p2.png` | `intro_p2.png` | Sprout (123,120), Nib (185,115) |
| `cs_sprites_p4.png` | `intro_p4.png` | Sprout (92,131), Nib (126,122) |
| `cs_sprites_ambush.png` | `intro_ambush.png` | Sprout + trio (86,112), 102x68 native |
| `cs_sprites_p5.png` | `intro_p5.png` | Sprout (122,120), Nib (164,123) |

Wiring:
- `cutscene_player.gd`: the panel is `_panel_a` (TextureRect, 1280x720, at `KIT.pt(50,40)`, stretch KEEP). `_panel_b` is the crossfade duplicate (z 2, `_fx` rain layer z 3). Add the overlay as a **child** of both `_panel_a` and `_panel_b` at (0,0), same size, Nearest, and switch its texture with the panel. As a child it follows the push_in / pan_x motion and the fades. Overlays are only for intro p1/p2/p4/p5 and arrive (p5). Ending and keyring panels are unchanged.
- `road_frame.gd`: the same for `_panel` on approach (p4) and ambush.
- `journal_overlay.gd` memory shots (`intro_p1`, `intro_p2` thumbnails): these thumbnails will show the empty attic. If you want the characters there too, draw the matching overlay on top of the photo at the same scale.
- **Don't** bake the characters into the plate files and **don't** use J21–J25.

### ⚠️ p1 candle flicker (needs a fix)
p1 loops `"anim": "cutscenes/intro_p1_candle"`. That loads `intro_p1_candle_f0..f3.png` and **swaps the whole panel texture** (`_tick_panel_anim`). Those 4 frames are full copies of the **old** p1. Left alone, p1 will flash back to the old attic every frame. Two ways out:
1. Rebuild the 4 frames: copy the new `intro_p1.png` and paste only the candle pixels from the old frames. The old candle flame is at panel px (100,520)–(140,556). The catch: the new p1 has only a small brown candle stub on the floor at far left, with no flame, so the old flame won't line up on it.
2. Remove `"anim"` from the p1 spec so p1 is a still panel (the rain and drip FX stay).
Recommended: 2 for now (no new art needed), and Pixel paints a small flame loop for the new stub later if Nathan wants it.

### p1 window rain
p1 uses `fx: "rain_window"`, which moves the full-panel rain frames to native (210,30). The new p1 window is smaller and sits further right than the old one, so check in QA that the rain still reads as "rain in the window". The p2 full rain is fine.

## Levers (J08–J11)
`scripts/cabin/portal_visuals.gd`: Ashen and Cinder rows have `"use_crystal_tint": true`, so `resolve()` returns the **Crystal** plate with a tint and ignores `portal_ashen.png` / `portal_cinder.png`.
- Set `use_crystal_tint` to `false` for `ashen` and `cinder` (and set their tint to white) so each uses its own new plate.
- `scripts/dev/portal_biome_tints_selftest.gd` currently asserts `ashen.use_tint`, `ashen.crystal_frame`, `cinder.use_tint`, `cinder.crystal_frame` and the tint colours. Update those asserts to expect the own-art path and a white tint.
- Crystal and Endless need no code change. Shadow is the run-1 art and stays.

## Title (J07)
Today `title_screen.gd` draws `biome_splash/bg_verdant.png` (1680x832) stretched to the full 1680x1040 in two places: `_add_backdrop()` (the title) and `_add_settings_screen()`.
- Point the title `_add_backdrop()` at `res://assets/ui/mj_v2/title/bg_title.png` (1680x1040, no stretch).
- The settings screen behind the pause board: the ideas preview I11 (pause campfire) is the candidate there. Leave it until Nathan picks. It will show the new Verdant splash if untouched.
- The layout is unchanged: board panel left, wordmark, menu rows right, Nib in front. Don't move any title UI.

## Backpack (J06)
The Carry-3 pick-3 panel is `PANEL := Rect2(240, 80, 1200, 880)` in `scripts/cabin/carry3_ui.gd`, a 9-slice `carry3/overlay_panel_9.png` that is **opaque** (dark fill, gold edge).
- Add a TextureRect with `backpack_plate.png` (1200x880, 1:1, Nearest) at the PANEL rect.
- It has to draw **above** the opaque 9-slice, otherwise it is hidden. Hide the 9-slice or put the plate over it. Put it above the scrim (z 50) and below the title/hint/keeping labels (z 65), the pool and bag zone (z 60) and Delve (z 70).
- Keep the satchel overlay, slots, items and buttons as they are. The plate is an empty rucksack interior with a leather rim. Don't change any copy.

## Rest area, wheel backdrops, splash backgrounds, held map
Drop-in swaps at the same path and size. No code changes.

## QA
Only a real playthrough counts (REAL-PLAYER QA): fresh save, real player path, input through godot-mcp only. Check: intro p1–p5 and the ambush (characters present, no old-attic flash on p1), rest area, Carry-3 pick-3, title, lever splashes for Crystal/Ashen/Cinder/Endless, the wheel backdrop in b1–b4 (wheel unmoved), biome entry splashes, and the held map.
