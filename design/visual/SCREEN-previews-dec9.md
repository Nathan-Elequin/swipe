# SCREEN · Midjourney preview ideas (Dec 9, 2026) · build spec for the preview wiring pass

Branch `art/previews-dec9`, based on `playtest/latest` @ `2bc0d007`. This branch only **stages image files and this spec**. No scene or script has changed yet.
Nathan picked on Dec 9: "Wire all 15 previews into the game on a preview branch."
**Nothing here goes to `playtest/latest`.** The preview branch stays separate until Nathan says yes or no to each preview.

Source picks: Pixel's box `/workspace/mj-splash/ideas/picks/` (pick table in `/workspace/mj-splash/ideas/PLAN.md`). Every staged PNG is byte-identical to its pick.

## Rules for the wirer (hard)
- **The wheel never moves or resizes** on screen, including dungeon setup, first ready state, spinning, fighting and between fights. Parallax and weather move **background layers only**, never the wheel node or anything that holds it.
- **Don't change the wheel spin.** It stays the full 1.56 s cubic in-out spin with at least one visible full lap.
- **Never show the words "Tier", "ATK" or "Weak / Tough / Deadly"** anywhere, including dev overlays. Rarity words are Common / Uncommon / Rare for items and Minion / Elite / Boss for monsters, on copper / silver / gold rims.
- **No new player-facing copy.** The dev overlay labels previews **by file name only**. Spin owns player-facing words.
- The player-facing title is **"Spinheritance"** only. Never put "Swipe" or "boss-rush" in art or labels. The itch capsule and banner are art only; the logo is added separately.
- Draw everything with **Nearest** filtering. The project default is `textures/canvas_textures/default_texture_filter=0` (Nearest). Godot writes the `.import` files on first open; keep `mipmaps/generate=false` and `compress/mode=0`, same as `assets/ui/mj_v2/title/bg_title.png.import`.
- Every preview must be **reversible by its own flag**. With a flag OFF, that screen must look exactly like `playtest/latest`.

## Toggle mechanism (one place for all previews)

New file `res://scripts/dev/art_preview_flags.gd` (plain script, `class_name ArtPreviewFlags`, no autoload needed):

```gdscript
extends Object
class_name ArtPreviewFlags
## Dec 9 preview branch only. One bool per preview. All ON on art/previews-dec9.
## Master gate: previews only run in the editor or a dev/shot build, never in a player export.
const DEV_PREVIEW_BUILD := true   # set false before any merge to playtest/latest

const FLAGS := {
	"i01_parallax": true,
	"i02_boss_full": true,
	"i03_boss_callout": true,
	# i04 map: skipped, already shipped (see below)
	"i05_weather": true,
	"i06_rarity": true,
	"i07_sack": true,
	"i08_death": true,
	"i09_postcard": true,
	"i10_panel_9slice": true,
	"i11_pause_campfire": true,
	"i12_tunnel": true,
	"i13_itch_capsule": true,
	"i14_itch_banner": true,
	"i15_bestiary": true,
}

static func on(id: String) -> bool:
	if not DEV_PREVIEW_BUILD:
		return false
	if not (OS.has_feature("editor") or DevFlag.on()):
		return false
	return bool(FLAGS.get(id, false))
```

- Each swap reads `ArtPreviewFlags.on("<id>")` once when it builds its node, and picks the preview texture or the old one.
- Before any merge to `playtest/latest`, `DEV_PREVIEW_BUILD` must be `false` (or the flags Nathan rejected go to `false`). That makes the branch safe to compare.

## How Nathan reaches the Art Preview room (this branch only)

- **Hotkey F12** on the title screen (`scenes/ui/title_screen.tscn`, `scripts/ui/title_screen.gd::_unhandled_input`) opens the room. **Esc** or F12 again goes back to the title.
- **Don't use F9.** F9 already toggles the text audit in `scripts/main.gd` (authoring only). F12 is unused in the repo.
- Gate it with `ArtPreviewFlags.on(...)` style master gate (`DEV_PREVIEW_BUILD` and editor/dev build), so a player export never opens it.
- **No new title menu row** (a row would need player-facing words). Hotkey only.
- New scene `res://scenes/dev/art_preview_room.tscn` + `res://scripts/dev/art_preview_room.gd`.

### Art Preview room contents
A 1680x1040 room that pages through the **preview-room** previews (I06, I07, I09, I12, I13, I14, I15), one per page:
- Left / Right arrows (injected key events) or click on the left/right edge steps pages.
- Each page shows the art at 1:1 (or integer scale, Nearest) with **existing real sprites and the real wheel** for scale where it helps: e.g. the real `bg_wheel_b1` wheel backdrop behind, `boss_wheel.gd` wheel (static, **not spinning, not moved**), Sprout idle, one monster still from `dungeon_art.gd::monster_still()`.
- **Dev overlay** top-left, small, monospace: the preview id and the file path(s), e.g. `I09  res://assets/ui/mj_preview/postcard/postcard_rest.png`. File names only, no other words.
- Zero new mechanics: no saving, no rewards, no game state change.

The **swap** previews (I01, I02, I03, I05, I08, I10, I11) are judged on their real screens with their flags ON.

## Summary table

| # | Preview | Staged file(s) (under `assets/ui/mj_preview/`) | Size | Kind | Wiring target | Toggle id |
|---|---|---|---|---|---|---|
| I01 | Parallax, Verdant | `parallax/bg_parallax_verdant.png` (flat plate) + `parallax/parallax_l0_far.png`, `parallax_l1_mid.png`, `parallax_l2_near.png`, `parallax_l3_fore.png` | 1680x1040 each; layers RGBA | **(a) swap** | `scripts/dungeon_bg.gd` child `BiomeTint`, biome `b1` only | `i01_parallax` |
| I02 | Boss backdrop, full swap (Cinder lair) | `boss/bg_boss_full.png` | 1680x1040 | **(a) swap** | `scripts/dungeon_bg.gd` child `BiomeTint`, when the facing monster is Boss-rank in `b4` | `i02_boss_full` |
| I03 | Boss callout plate | `boss/boss_callout_plate.png` | 340x216 | **(a) swap** | behind the right-gutter portrait `combat_stage` (`scripts/combat_stage.gd`), built in `scripts/main.gd::_place_fight_art` | `i03_boss_callout` |
| I04 | Mountain map | **skipped** | – | – | Already shipped: `assets/ui/map/held/map_in_hands_living.png` on tip is byte-identical to `picks/I04d_map_goblin_hands.png`. No separate mountain-map pick exists. | – |
| I05 | Weather: ember drift (Cinder) | `weather/ember_tile_256.png` | 256x256 RGBA, seamless | **(a) swap/add** | new tiled layer inside `scripts/fx/biome_ambient.gd`, biome `b4` | `i05_weather` |
| I06 | Rarity burst, copper / silver / gold | `rarity/burst_copper.png`, `rarity/burst_silver.png`, `rarity/burst_gold.png` | 256x256 RGBA each | **(b) preview room** | Art Preview room page; candidate in-game spot listed below | `i06_rarity` |
| I07 | Sack interior | `sack/bg_sack_interior.png` | 1440x840 | **(b) preview room** (candidate swap listed) | Art Preview room page | `i07_sack` |
| I08 | Death screen spotlight (Ashen) | `death/bg_death.png` | 1680x1040 | **(a) swap** | `scripts/ui/defeat_spotlight.gd` `DefeatSpotlight/Root`, above `Blackout` and `Spotlight` | `i08_death` |
| I09 | Rest postcard | `postcard/postcard_rest.png` | 264x168 | **(b) preview room** | Art Preview room page | `i09_postcard` |
| I10 | Painted parchment 9-slice panel | `panel/panel_9slice.png` | 96x96, 9-slice margins 24/24/24/24 | **(a) swap** | sack peek panel in `scripts/cabin/sack_peek.gd` | `i10_panel_9slice` |
| I11 | Pause / settings campfire (pick v0) | `pause/bg_pause_campfire.png` | 1680x1040 | **(a) swap** | pause `scripts/settings_menu.gd` (behind `Veil`) and title settings `scripts/ui/title_screen.gd::_add_settings_screen()` `SettingsScreen/Backdrop` | `i11_pause_campfire` |
| I12 | Tunnel / floor-transition stairs | `tunnel/bg_tunnel_stairs.png` | 1680x1040 | **(b) preview room** | Art Preview room page | `i12_tunnel` |
| I13 | itch.io capsule | `itch/capsule.png` | 630x500 | **(b) preview room** (store art, not in game) | Art Preview room page | `i13_itch_capsule` |
| I14 | itch.io banner | `itch/banner.png` | 1920x600 | **(b) preview room** (store art, not in game) | Art Preview room page | `i14_itch_banner` |
| I15 | Bestiary page | `bestiary/bestiary_page.png` | 380x469 | **(b) preview room** | Art Preview room page | `i15_bestiary` |

14 previews staged, 20 PNG files. I04 skipped (already shipped).

---

## (a) Swaps onto existing screens

### I01 · Parallax, Verdant Hollow
- **Files:** `parallax/parallax_l0_far.png` (far: canopy light, distant trees), `parallax_l1_mid.png` (mid trunks, hollow walls), `parallax_l2_near.png` (floor, roots), `parallax_l3_fore.png` (closest foreground ferns at the edges). All 1680x1040 RGBA, Nearest. `parallax/bg_parallax_verdant.png` is the flat source plate; stacking L0→L3 at zero offset reproduces it exactly (0 px diff). It is a fallback only.
- **Target:** `scripts/dungeon_bg.gd`, the child TextureRect named `BiomeTint` (created in `_ensure_biome_rect()`, texture chosen in `set_biome()` from `assets/ui/biome_full/bg_wheel_%s.png`). `dungeon_bg` is at z -8, behind the wheel (z 0).
- **Wiring:** when `ArtPreviewFlags.on("i01_parallax")` and `_biome_id == "b1"`, hide `BiomeTint` and show a `ParallaxLayers` Control (full rect, z -8) holding 4 TextureRects L0..L3 in that order, Nearest, MIX blend. Other biomes unchanged.
- **Motion:** slow horizontal drift of the **layers only**, far moves least: L0 ±2 px, L1 ±4 px, L2 ±8 px, L3 ±12 px, sine, ~20 s period. The splitter under-fills each layer by 12 px, so keep offsets ≤ 12 px or holes can show at the edges. Freeze the drift when reduce-motion is on. **Never move the wheel.**
- Don't change `_draw()` hall logic beyond skipping nothing new: `BiomeTint` already replaces the tiled hall when a full plate exists.

### I02 · Boss backdrop, full swap (Cinder lair)
- **File:** `boss/bg_boss_full.png`, 1680x1040, Nearest. Symmetrical forge-stone lair, dark calm middle for the Boss sprite.
- **Target:** same `BiomeTint` TextureRect in `scripts/dungeon_bg.gd`.
- **Wiring:** when `ArtPreviewFlags.on("i02_boss_full")`, current biome is `b4` (Cinder Forge) and the facing monster is Boss-rank (`main.gd::_tier_of(wheel[facing_index]) >= 3`, the same check used for `forge_boss_spin`), set `BiomeTint.texture` to the boss plate. Swap back to `bg_wheel_b4.png` when the facing monster is not Boss-rank. Crossfade 0.2 s is fine. **Texture only: don't move or resize the wheel or the backdrop rect.**
- If I01 is also on it doesn't clash: I01 is `b1`, I02 is `b4`.
- Internal code names like `_tier_of` are fine to call; never print the word to players.

### I03 · Boss callout plate (right gutter)
- **File:** `boss/boss_callout_plate.png`, 340x216, Nearest. Bottom 104 px is calm (the portrait overlaps the name card by `face_box.stage_sprite_foot_inset()` = 104).
- **Target:** the right-gutter fighting portrait `combat_stage` (`scripts/combat_stage.gd`, Control, `top_level`, z 15, children `_sprite` TextureRect and `Fx`). It is placed by `scripts/main.gd::_place_fight_art()`; portrait size is 340x216 (stack_w max(280, face_box min 340), sprite_h 216), right edge margin 12 → x = 1328.
- **Wiring:** add a TextureRect `CalloutPlate` as the **first child** of `combat_stage` (draws behind `_sprite` and `Fx`), full rect of `combat_stage`, Nearest, stretch SCALE. Show it only when `ArtPreviewFlags.on("i03_boss_callout")` and the facing monster is Boss-rank. **Don't change `combat_stage`'s size or position**; the plate follows it.
- Boss monsters in other biomes will also get this Cinder-styled plate; that's fine for a preview.

### I05 · Weather: ember drift (Cinder)
- **File:** `weather/ember_tile_256.png`, 256x256 RGBA, seamless (offset-blended), luminance-keyed alpha. Sparse small embers.
- **Target:** `scripts/fx/biome_ambient.gd` (Node2D sibling of `dungeon_bg` under main). Existing slots: haze z -7, shaft -6, far spores -5, accent -4, near bands 9; wheel is 0.
- **Wiring:** when `ArtPreviewFlags.on("i05_weather")` and biome `b4`, add a child `EmberDrift` TextureRect/Sprite2D at absolute z -5, covering 1680x1040 plus one tile of overscan. Godot 4: set `texture_repeat = TEXTURE_REPEAT_ENABLED` and draw a region larger than the tile, then scroll by moving the node (or region offset) up and slightly sideways, ~6–10 px/s. Wrap with `fmod` by 256 so it loops seamlessly. Keep the existing Cinder particles. Freeze when reduce-motion is on. **Never touch the wheel.**

### I08 · Death screen spotlight (Ashen)
- **File:** `death/bg_death.png`, 1680x1040, Nearest. Painted spotlight cone and cracked stone floor, small urn at the right edge.
- **Target:** `scripts/ui/defeat_spotlight.gd` (CanvasLayer `DefeatSpotlight`, layer 95). `_build()` makes `Root` (Control full rect) → `Blackout` (black ColorRect) → `Spotlight` (ColorRect with `shaders/defeat_spotlight.gdshader`, the procedural warm cone) → `SproutShadow` → `Sprout` → quote → buttons.
- **Wiring:** when `ArtPreviewFlags.on("i08_death")`, add TextureRect `PreviewBgDeath` to `Root` right after `Spotlight` (so above `Blackout` and `Spotlight`, below `SproutShadow`/`Sprout`), full rect, Nearest. Hide `Spotlight` while the preview plate is shown so the painted cone isn't doubled; keep `Blackout` as the base for the 0.30 s cone drop, and fade `PreviewBgDeath` in with the same 0.30 s SINE OUT tween.
- Layout fits: Sprout 140x140 at y 0.68·H sits in the painted pool; quote 640x180 at y 0.22·H sits in the cone; buttons at y 0.86·H sit on the lit floor. **Don't move or retime** Sprout, quote, seal or buttons. No copy changes.

### I10 · Painted parchment 9-slice panel
- **File:** `panel/panel_9slice.png`, 96x96 (native 24x24 ×4), opaque RGB, Nearest. Border from the edge inward: 4 px near-black, 12 px walnut, 4 px near-black, then cream paper. Brass studs only in the corners. **9-slice margins 24 / 24 / 24 / 24** (same as today).
- **Target:** the live user of `panel/parchment_panel_9.png` is the sack peek panel: `scripts/cabin/sack_peek.gd` line ~39, `KIT.ui_nine("panel/parchment_panel_9.png", 24, 24, 24, 24)`, rect (440,136,800,768) from `design/visual/layouts/rope-exit-sack-peek.layout.json`. `scripts/cabin/map_overlay.gd` line ~316 also uses it but is the archived route sheet.
- **Wiring:** in `sack_peek.gd`, when `ArtPreviewFlags.on("i10_panel_9slice")`, set `panel.texture = load("res://assets/ui/mj_preview/panel/panel_9slice.png")`, keep margins 24. `themes/swipe_theme.tres` has no StyleBoxes, so there is nothing to change there. **Don't overwrite** `assets/ui/panel/parchment_panel_9.png`.
- If I07 sack is later swapped in too, I10's panel would be hidden by it; judge them separately.

### I11 · Pause / settings campfire (pick v0)
- **File:** `pause/bg_pause_campfire.png`, 1680x1040, Nearest. Campfire bottom-left, lit cabin right, calm dark centre.
- **Targets:**
  1. In-run / cabin pause: `scripts/settings_menu.gd` (ColorRect, z 120, child of main). Children: `Veil` (`KIT.veil()` = `ui/overlay_vignette.png`, ~72 % dark) then `_board` (`overlays/pause_board.png`, 800x720 at (440,160)).
  2. Title settings screen: `scripts/ui/title_screen.gd::_add_settings_screen()`, node `SettingsScreen/Backdrop` (today `assets/ui/biome_splash/bg_verdant.png` stretched), then a 62 % dark ColorRect, then `Board` 800x720 at (440,60).
- **Wiring:** when `ArtPreviewFlags.on("i11_pause_campfire")`:
  - pause: add TextureRect `PreviewPauseBg` as the **first child** of `settings_menu` (behind `Veil`), full rect, Nearest.
  - title settings: point `SettingsScreen/Backdrop` at `res://assets/ui/mj_preview/pause/bg_pause_campfire.png` (1680x1040, no stretch needed).
- The veils stay as they are; the fire and cabin edges still read through them. Don't move the boards.

---

## (b) Preview-room pages (no existing screen, or swap would clash)

### I06 · Rarity burst (copper / silver / gold)
- **Files:** `rarity/burst_copper.png`, `rarity/burst_silver.png`, `rarity/burst_gold.png`, 256x256 RGBA, Nearest. Luminance-keyed alpha, corners transparent.
- **Mapping:** copper = Common item / Minion monster, silver = Uncommon / Elite, gold = Rare / Boss. The burst is a glow behind the rim, not a frame.
- **Room page:** three bursts in a row, centred at x 420 / 840 / 1260, y 520, each behind one real item or monster sprite (e.g. a real item icon from `tex_by_item`, and a monster still from `dungeon_art.gd::monster_still()`), drawn with ADD or MIX blend. Optional slow pulse (alpha 0.7↔1.0, 1.5 s).
- **Candidate in-game spot (not wired on this pass):** behind the reveal plate in `scripts/draft_gate.gd` (`_draw_plate` / `_draw_plate_rim`) or behind wheel seats in `scripts/boss_wheel.gd`. Needs Nathan's yes first.

### I07 · Sack interior
- **File:** `sack/bg_sack_interior.png`, 1440x840, Nearest. Stitched sack rim and drawstring, like the old `assets/dungeon/home/overlays/sack_peek_bg.png` (also 1440x840, placed at (120,100)).
- **Room page:** plate at (120,100), with the 10 real sack slot positions from `design/cabin-overhaul/SCREEN-sack-peek.md` (bag-local native [[78,70] … [254,118]], ×4) filled with real item icons, for scale.
- **Why not a swap yet:** today's sack peek (`scripts/cabin/sack_peek.gd`) uses the cream parchment 9-slice panel (440,136,800,768) with **dark ink** labels (#3a2414). The sack interior is near-black, so the title, count and hint would be unreadable without a label colour change. Flag to Spin/Nathan before any swap.

### I09 · Rest postcard
- **File:** `postcard/postcard_rest.png`, 264x168, Nearest. Cabin on a plank path at night, wooden postcard border top and bottom. No postcard feature exists in the repo.
- **Room page:** show at 1:1 and at ×2 (528x336) on the real rope-exit rest cavern (`assets/dungeon/home/overlays/rope_exit_cavern_bg.png`) for scale.

### I12 · Tunnel / floor-transition stairs
- **File:** `tunnel/bg_tunnel_stairs.png`, 1680x1040, Nearest. Stone stairs up into a dark arch, torches both sides.
- **Room page:** full-screen 1:1, with Sprout idle at the foot of the stairs for scale.
- No floor-transition screen exists today (the delve from the rope exit goes straight on, with only the iris-ring fade overlay in `main.gd::_play_iris_wipe_overlay`). Don't add a new transition beat.

### I13 · itch.io capsule · I14 · itch.io banner
- **Files:** `itch/capsule.png` 630x500, `itch/banner.png` 1920x600, Nearest. Art only; no logo baked in. Logo added separately, and it must read **"Spinheritance"**.
- **Room page:** capsule at 1:1 and ×2; banner fitted to width (1680x525, keep aspect). These are store images, not game screens.

### I15 · Bestiary page
- **File:** `bestiary/bestiary_page.png`, 380x469 portrait, Nearest. Parchment page with a mossy hollow vignette at the top as the portrait spot, empty lower page.
- **Room page:** page centred, with one real monster still (`dungeon_art.gd::monster_still()`) inside the hollow (the hollow's brown oval is roughly x 140–255, y 125–205 in page px; the mossy vignette around it spans about x 70–305, y 70–235).
- The existing journal (`scripts/cabin/journal_overlay.gd`) is a 1520x960 landscape spread (`overlays/journal_spread.png`) with a 256x256 portrait well on the left page, so this portrait page doesn't drop in as a swap.

---

## QA
Only a real playthrough counts (REAL-PLAYER QA): fresh save, real player path, input through godot-mcp only (injected mouse/key events), no dev hooks or jump-to-screen shortcuts. On `art/previews-dec9` check:
- F12 on the title opens the Art Preview room; Left/Right steps through I06, I07, I09, I12, I13, I14, I15; Esc returns to the title.
- Verdant (b1) wheel backdrop parallax drift, wheel unmoved.
- Cinder (b4) Boss fight: boss lair backdrop behind the wheel, callout plate behind the right-gutter portrait.
- Cinder ember drift over the backdrop.
- Defeat spotlight with the painted backdrop, timing unchanged.
- Sack peek with the painted 9-slice panel.
- Pause (in run) and title Settings with the campfire backdrop.
- Each flag OFF restores the `playtest/latest` look.
