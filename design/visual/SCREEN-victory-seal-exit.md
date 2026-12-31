# SCREEN — Victory seal wheel exit (concept D)

Design only. Nothing here is committed or wired. Viewport 1680x1040.

## What Nathan picked (3:30 PM CT, Dec 31)
Concept D, "Victory seal flip and slam", plus:
- The flipped side shows a large version of that dungeon's seal, so it reads as "you conquered this dungeon".
- Exactly 10 stone-relief outlines of the 10 monsters originally seeded into the dungeon run around the outer ring, like a constellation of victory.

## Revision 2 — Nathan's review
Nathan clarified that he meant the seals used on the title screen and on the map to represent each biome. He also asked to move the stone etchings inward onto a flat layer, clear of the raised lip. He likes the etchings themselves, so their 2px carve is unchanged.

## Biome emblem sources (revision 2)
The five campaign plates now reproduce the single biome symbols: Verdant two-leaf sprout, Crystal cluster, Ashen skull, Cinder flame, and Shadow crescent moon with star.

| Dungeon | Title screen cleared emblem (48x48) | Biome progress icon (36x36) |
|---|---|---|
| b1 Verdant Hollow | assets/ui/title/emblem/emblem_verdant_idle_f0..f4.png | assets/ui/title/progress/biome_verdant_hollow_{cleared,entered,gray}.png |
| b2 Crystal Cavern | assets/ui/title/emblem/emblem_crystal_idle_f0..f4.png | assets/ui/title/progress/biome_crystal_cavern_{cleared,entered,gray}.png |
| b3 Ashen Crypt | assets/ui/title/emblem/emblem_ashen_idle_f0..f4.png | assets/ui/title/progress/biome_ashen_crypt_{cleared,entered,gray}.png |
| b4 Cinder Forge | assets/ui/title/emblem/emblem_cinder_idle_f0..f4.png | assets/ui/title/progress/biome_cinder_forge_{cleared,entered,gray}.png |
| b5 Shadow Abyss | assets/ui/title/emblem/emblem_shadow_idle_f0..f4.png | assets/ui/title/progress/biome_shadow_abyss_{cleared,entered,gray}.png |

Where the code draws them:
- Title screen: `scripts/ui/title_screen.gd`, `_apply_window()` lines 1012, 1020, 1028 loads `assets/ui/title/progress/biome_%s_*.png`. When cleared, `_apply_cleared_emblem()` hides that static icon and `_build_emblem_sprite()` (line 1216) plays `assets/ui/title/emblem/emblem_%s_idle_f%d.png`.
- Progress tracker: `scripts/ui/run_progress_rail.gd` line 24, `BIOME_TEX`, draws the same progress icons in the Rest Area tracker and on Defeat. `scripts/playtest_goal_icon.gd` line 386 draws them in the goal ticker. The cleared progress icons contain the small round gold check.
- Held map: `scripts/cabin/held_map.gd` draws different art. `_add_badge()` line 747 draws `assets/ui/map/badges/badge_%s.png`; `WaxStamp._reload_tex()` line 2299 draws `assets/ui/map/stamps/stamp_%s_%s.png` on top of it. The held map does not draw the title screen's emblem or progress textures.

So the title screen and the in-run biome progress tracker use the same set of symbols in separate files. The parchment map uses its own wax badges and stamps. This revision follows the title/progress symbols.

Endless has no title emblem or progress icon; the title board has five biomes. Its visible unlocked map symbol is the lavender infinity sign in `assets/ui/map/stamps/stamp_endless_idle.png`, drawn over `assets/ui/map/badges/badge_endless.png` (which itself has a gold spiral underneath). The revised Endless plate uses the infinity sign.

No words on any seal. `POOL_SLUG` in `scripts/cabin/held_map.gd` line 75 maps b1..b5 + endless to verdant_hollow, crystal_cavern, ashen_crypt, cinder_forge, shadow_abyss, endless.

## Seeded monsters
- `data/campaign.json` `"deck": {"wheel": 6, "reserve": 4}` — campaign dungeons seed exactly 10.
- Outside campaign, `DELVE_DECK_N = 6`, so a non-campaign delve can hold 6 + 6 = 12. See open questions.
- `_upgrade_two_openers()` (main.gd ~11616) may swap up to two openers for higher-rank monsters before play. Snapshot AFTER that.
- `_outing_seed_dungeon()` (main.gd ~14278) runs when the dungeon becomes ready, but records only `_outing["seeded_bosses"]` (Boss-rank only), not all 10.
- `_seeded_id(m)` (main.gd ~14302) returns `seeded_as` if set, else `card_id`, so a transformed monster still counts as what it was dealt as.
- `delve_deck` can gain ejected monsters mid-fight, so the list must be snapshotted at dungeon start, not read at the end.

### Runtime list (new)
Add `var victory_seed_ids: Array = []`, filled once at dungeon start, after `_upgrade_two_openers()`. `_outing_seed_dungeon()` is a suitable call site, but it returns early when no outing is open, so write the new snapshot before that early return or in a separate call from the same ready transition:
1. The 6 wheel seats, ordered clockwise from the top with `_order_seats_clockwise_from_top` (boss_wheel.gd ~1724), each as `_seeded_id(seat)`.
2. Then the `delve_deck` reserve entries in dealt order, each as its dealt id.
If the count is not 10, space however many there are evenly on the same ring.

## Geometry
- Wheel rect x=543 y=16, 594x594, radius 297, center (840, 313).
- Seal face: full disc, 594px on screen. Plate is 297x297 native, drawn at scale 2 (Nearest).
- Sprout draws on top at the center at `hub_sprout_draw_px()` = 137px, never scaled. The previous separate dark hub circle was removed because it cut through and obscured the large emblem. Sprout overlaps the middle of the emblem while standing there; the complete emblem shows when he jumps away.

All six plates share these layers:

| Layer | Native radius (px) | Screen radius (px) |
|---|---|---|
| Inner colored field holding the biome emblem | 0–85 | 0–170 |
| Thin dividing carved ring | 85–89 | 170–178 |
| Flat stone band for relief icons | 89–131 | 178–262 |
| Outer lip and gold rim | 131–148.5 | 262–297 |

The emblem extends no farther than about 162px screen radius, leaving it inside the colored field.

- Relief ring: radius **221** from center (previously 250), 10 icons, 36 degrees apart, first at 12 o'clock (-PI/2), clockwise in seed order. Angle of icon i = `-PI/2 + i * TAU / 10`.
- The ten mockup icons occupy screen radii 191.4–251.2. Clearance to the inner ring is at least 13.4px; clearance to the outer lip is at least 10.8px.
- Checking all 86 existing `*_wheel_base.png` sprites at all ten positions gives radii 191.1–251.4, still more than 10px from either edge. Even counting the first light 2 native pixels of the flat band (178–182) as part of the inner edge, inner clearance remains about 9px.
- Icons stay UPRIGHT, not rotated to the tangent. A rotated goblin or wolf is much harder to recognize.

## Assets
| Path | Size | Notes |
|---|---|---|
| assets/ui/wheel/victory_seal/seal_verdant_hollow.png | 297x297 | b1, two-leaf sprout |
| assets/ui/wheel/victory_seal/seal_crystal_cavern.png | 297x297 | b2, crystal cluster |
| assets/ui/wheel/victory_seal/seal_ashen_crypt.png | 297x297 | b3, skull |
| assets/ui/wheel/victory_seal/seal_cinder_forge.png | 297x297 | b4, flame |
| assets/ui/wheel/victory_seal/seal_shadow_abyss.png | 297x297 | b5, crescent moon and star |
| assets/ui/wheel/victory_seal/seal_endless.png | 297x297 | endless, lavender infinity sign |
| assets/ui/wheel/victory_seal/relief/relief_<monster_id>.png | 48x48 | baked per monster, transparent inside |
| assets/fx/wheel/dust_puff_0..5.png | existing | grind-away dust |

All textures: filter Nearest, no mipmaps, alpha 0/255 only. Plates drawn at scale 2; relief icons drawn at scale 1 (their 2px carve matches the 2x plate pixels).
Pick the plate by `POOL_SLUG[pool]`; fall back to seal_verdant_hollow.png if missing.

Plates: each emblem was redrawn with GenerateImage using the real title emblem and progress icon as live references. `tools/art/crypt_classic.py` grid detection and sampling, plus the snapx sequence (hard alpha, drop specks, nearest resize, palette snap to the original emblem colors), produced the pixel emblems. The inner field uses each progress icon's background color. The stone band and gold rim retain the previous generated seal's style; the stone band was widened inward so the icons fit. Final plates have binary alpha and a 1px #100e0c outer outline. Build script: `/workspace/victory-seal/v2/build.py`.

Mockup: `/workspace/victory-seal/mockup_victory_seal_verdant.png`, composited on the clean 1680x1040 capture `/workspace/wheel-anim/p2real/collapse_1kill/f0001.jpg`, which has no choice tray open.

## Relief method (recommended: pre-baked PNGs)
Script: /workspace/victory-seal/bake_relief.py (derives from the real sprites; not hand-drawn art).
```
python3 bake_relief.py <repo> assets/ui/wheel/victory_seal/relief <monster_id...> --thick
```
- Source: assets/dungeon/anim/wheel/<id>_wheel_base.png (falls back to wheel_idle_f0, wheel_breathe_f0, extra/<id>.png).
- Opaque cards (Mimic) treat near-black pixels as background.
- Crop to content, area-coverage shrink to fit 44px, keep cells >= 40% covered, center in 48x48.
- Outline only, interior transparent:
  - edge pixels with an outside neighbor on top or left: shadow #14110E, plus one more pixel inside = 2px cut
  - edge pixels with an outside neighbor on bottom or right: highlight #F0E4C6, plus one more pixel inside
  - other edge pixels: #3A3128
- Why baked over a shader: exact, reviewable pixels per monster; no per-frame shader cost; easy to check on a contact sheet; rerun when a sprite changes. A canvas_item shader doing the same edge test is possible but harder to keep pixel-exact at scale.
- Bake every monster id that can be seeded, once, and commit the PNGs.

## Motion (about 2.2s)
| Time | Beat |
|---|---|
| 0.00–0.10 | Last kill lands. Wheel stays fixed; nothing moves or resizes before this. |
| 0.10–0.25 | Outer disc flips: scale.x 1 -> 0 (Tween, TRANS_SINE, EASE_IN). Sprout stays upright and full size, drawn on top. |
| 0.25–0.40 | Seal side opens: swap to the seal plate at scale.x 0, scale.x 0 -> 1 (EASE_OUT). Small stone thud on landing. |
| 0.40–0.94 | 10 relief icons appear one by one clockwise from 12 o'clock, 0.06s apart; each gets a faint gold glint (modulate toward #FFD678, ~0.12s, fading back). |
| 0.94–1.54 | Hold 0.6s, all 10 carved. |
| 1.54–2.20 | Seal grinds/slams down off the bottom (position.y only, on the seal layer), dust puffs, small shake. Sprout stays at the hub: proud pose (victory frame 2), then the existing crouch and jump home. |

Sprout proud/crouch/jump then continues with the existing clear_parade post timings (POST_CROUCH 0.35 ... POST_DONE 1.70) and Rope Exit. Sprout never shrinks. The wheel rect never changes except on a real window resize.

## SFX (crunchy stone, nothing bouncy)
- Flip edge-on: anchor_petrify_crack.ogg, quiet, pitch 0.9.
- Seal lands: big_boulder_impact.ogg, pitch ~0.95.
- Each relief icon: anchor_petrify_crack.ogg at low volume, pitch rising slightly per icon (optional; skip if it gets busy).
- Grind away: item_use_stone_wall.ogg or big_boulder_impact.ogg pitched down.
- No pop sounds.

## Hooks
- scripts/cabin/clear_parade.gd: `run()` currently does Heavy wood collapse -> proud hold -> jump -> wipe -> Rope Exit. Replace the collapse beat with the flip + seal reveal + hold + grind-away; keep `_pose()` proud/crouch/jump after it. Add the seal layer as a child above the wheel and below the hub Sprout.
- scripts/boss_wheel.gd: add `show_victory_seal(plate: Texture2D, seed_ids: Array)` and `hide_victory_seal()`; reuse the atlas capture approach of `capture_live_wood_atlas()` for the front face during the flip. Keep the wood collapse code until Nathan signs off on the new exit.
- main.gd: snapshot `victory_seed_ids` at dungeon start.

## Open questions
1. The parchment map itself draws different wax badges and stamps from the title screen and progress tracker. This revision uses the title/progress symbols; confirm this matches what Nathan meant.
2. Non-campaign delves can seed 12 (6 + 6). Space 12 on the ring, or only show this exit in campaign?
3. The mockup's reserve four (Hornet Swarm, Living Armor, Eel, Mimic) are a plausible Verdant set, not captured from a real run.

Nathan approved the appearance of the relief etchings in revision 1; keep the 2px carve.
