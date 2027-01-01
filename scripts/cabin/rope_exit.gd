extends Control
## Campaign rest screen between dungeons (Push deeper or climb home). Child of Main, z 80.

signal climb
signal deeper
signal peek
## Campaign: hover/focus Push while this biome's cabinet is under quota.
signal push_blocked
## Campaign: player accepted Nib's "take me home" on the Push interrupt.
signal push_home
## Player clicked the map pinned on the cavern wall.
signal map_pressed

const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const RANK_COLORS := preload("res://scripts/ui/rank_colors.gd")
const GATE_PORTAL_SCR := preload("res://scripts/cabin/gate_portal.gd")
const SOUP_POT := preload("res://scripts/cabin/soup_pot.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const BIOME_CHAIN := preload("res://scripts/ui/biome_chain.gd")
const DELVE_PYLON := preload("res://scripts/ui/delve_score_pylon.gd")
const DEFEATED_TROPHIES := preload("res://scripts/ui/defeated_boss_trophies.gd")
const COPY := preload("res://scripts/player_copy.gd")
const BIOME_COLORS := preload("res://scripts/ui/biome_colors.gd")
const BossWheel := preload("res://scripts/boss_wheel.gd")
## Nib's bar in this room: top left, above the soup pot, clear of the way out and the items.
## Nib appears only in that talk bar (bust) — no second floor sprite in the Rest Area.
const TALK := Rect2(28, 204, 680, 244)
## What each line of Nib's points at.
const POINT_AT := {
	"nib.rest.2": "vitals",
	"nib.coach.big_choice": "ladder",
	"nib.coach.big_choice.2": "gate",
	"nib.portal.cold": "gate",
	"nib.lesson.soup_pot": "pot",
	"nib.lesson.soup_pot.3": "pot",
	"nib.lesson.extract_haul": "haul",
	"nib.lesson.extract_haul_will": "haul",
}
## Grandpa's map pinned on the wall between the ladder and the portal.
const MAP_PINNED := Rect2(944, 372, 200, 150)
const PX := 4.0
const LAYOUT_PATH := "res://design/visual/layouts/rope-exit.layout.json"
## Match gameplay hub draw scale (64 × HUB_SPROUT_SCALE ≈ 137px). Old 2.0 (128px)
## made the clear-parade → Rope Exit handoff shrink Sprout after #1081.
const SPROUT_SCALE := BossWheel.HUB_SPROUT_SCALE
## Idle spot was KIT.pt(188, 208) at scale 2.0 (top-left; centered=false).
## Growing to 2.145 adds 64*(2.145-2.0)=9.28px down/right — nudge so feet stay put.
const SPROUT_GROW := 64.0 * (SPROUT_SCALE - 2.0)
const SPROUT_X := 188.0 - SPROUT_GROW * 0.5
const SPROUT_Y := 208.0 - SPROUT_GROW
const SPROUT_IDLE_FPS := 5.0
const SPROUT_IDLE: Array[String] = [
	"res://assets/dungeon/anim/player/sprout_idle_f0.png",
	"res://assets/dungeon/anim/player/sprout_idle_f1.png",
	"res://assets/dungeon/anim/player/sprout_idle_f2.png",
	"res://assets/dungeon/anim/player/sprout_idle_f3.png",
]

var cabin
var extra: Dictionary = {}
var _cleared: int = 0
var _lay: Dictionary = {}
var _ladder: AnimatedSprite2D
var _ladder_hover: TextureRect
var _hole: TextureRect
var _hole_glow: AnimatedSprite2D
var _hero: AnimatedSprite2D
var _headline: FitLabelBox
var _sub: FitLabelBox
var _title_band: ColorRect
## Emergency Exit board — hidden at rest; shown on ladder hover/focus only.
var _sign: NinePatchRect
## Soup-pot joke board — hidden at rest; shown on pot hover/focus only.
var _soup_sign: NinePatchRect
## False in Endless (no ladder home). Gates whether the exit sign may reveal.
var _exit_sign_armed: bool = true
var _peek_btn: FitButton
var _hatch_hit: Control
var _gate_hit: Control
## Diegetic Climb/Delve hover parchment (Spin-locked rope.home* / rope.next*).
var _hover_tip: FitLabelBox
var _hover_tip_hit: Control
var _campaign_mode: bool = false
var _can_push: bool = true
var _push_interrupt: bool = false
var _interrupt_fired: bool = false
var _interrupt_open: bool = false
var _chip_biome: FitLabelBox
var _chip_count: FitLabelBox
var _chip_biome_name: String = ""
var _chip_n: int = 0
## Grandpa's Will stands in the cabinet counter's corner while it is on.
var _chip_hidden: bool = false
## The area below, for Nib's line at a shut door.
var _next_area: String = ""
## What the tag on a shut arch says opens it.
var _shut_key: String = "rope.shut.sub"
var _chip_quota: int = 5
var _push_block_key: String = "nib.push_block.1"
var _chip_show_proj: bool = false
var _next_name: String = ""
## What climbing home now would add ("3 new finds. That lights the ... lever.").
## Made by scripts/lever_progress.gd in main; shown under the Head home hover.
var _haul_line: String = ""
## First-time Will points still available if this haul climbs home unused (Will on).
var _will_haul_pts: int = 0
var _nib: Sprite2D
var _dialog
var _busy: bool = false
var _chrome: Array = []
var _loot_host: Control
var _loot_count: int = 0
## Bottoms of the haul icons, in this control's space. Arrows use these while the extract lesson is up.
var _loot_tips: Array[Vector2] = []
var _haul_pointers: HaulPointers
## Same, for the finds wearing a star only.
var _new_tips: Array[Vector2] = []
var _chain
## Crypt Classic: cozy hole/torch stay hidden. Rope ladder is the diegetic Climb
## (Nathan lock 2026-11-03) — centered on the skylight shaft. Hatch plate stays
## on disk but hidden so the open shaft + ladder read clean.
var _legacy_decor_visible: bool = false
var _gate_frame: TextureRect
var _gate_chains: TextureRect
var _gate_open: TextureRect
var _gate_portal ## scripts/cabin/gate_portal.gd — spiral behind GateFrame
var _hatch: TextureRect
## Fullscreen ColorRect for Climb leave wipe (moves UP over the cavern).
var _climb_wipe: ColorRect
var _ladder_rest: Vector2 = Vector2.ZERO
var _climb_hot_tw: Tween
var _gate_shake_tw: Tween
## Chip next biome id (b1–b5). Empty → sealed portal.
var _next_biome_id: String = ""
## Portal awake (lever pulled) vs dead stone arch.
var _portal_alive: bool = false
## Placed uniques on this biome's board (0..5). Arch lights.
var _arch_lights_lit: int = 0
var _arch_lights: Array = []
var _biome_sign: Control = null
var _delve_pylon = null
var _defeated_trophies = null
var _lantern_post: Control = null
var _lantern_swing: TextureRect = null
var _lantern_swing_t: float = 0.0
var _lantern_post_tex_a: Texture2D = null
var _lantern_post_tex_b: Texture2D = null
var _lantern_flicker_on: bool = false
var _lantern_flicker_busy: bool = false
## Slice 8: warmth stage 1..5 = belly the carried (unbroken) Lantern is resting in.
var _lantern_warmth: int = 1
var _lantern_halo: Control = null
const LANTERN_WARMTH := preload("res://scripts/cabin/lantern_warmth.gd")
## Floor-loot hover → Main standard item callout (not cabin journal).
signal floor_item_hovered(card_id: String, uid: int, host: Control)
signal floor_item_unhovered
var _floor_satchel: Control = null
var _loot_grid: Control = null
## Grandpa's map pinned on the wall (campaign only).
var _map_pinned: TextureRect = null
var _map_hit: Control = null
## Bartleby's soup pot (scripts/cabin/soup_pot.gd). Main drives it.
var soup
## Endless has no way home: no ladder, no climbing.
var _endless: bool = false
## Set by main: true while the pot is cooking. A click must never reach Climb / Delve / map.
var input_blocker: Callable = Callable()
## Imported for a follow-up socket-fill puzzle; not shown in v1.
var _socket_filled_tex: Texture2D
## Dynamic wall tallies (TALLY-SPEC.md). Driven by lifetime clears, not per-run.
var _tally_host: Control
var _tally_bartleby: TextureRect
## -1 = read cabin.lifetime_dungeons_cleared. >=0 forces a display count (shots / QA).
var _tally_debug: int = -1
## Native wall rect (92,82,56,44) → 4× (368,328,224,176).
const TALLY_ORIGIN := Vector2(368, 328)
const TALLY_SIZE := Vector2(224, 176)
const TALLY_MAX := 50
## Nathan's locked call (TBL-1): the chalk tally marks stay off the Rest Area wall. The
## space they had is where the HP / Moves board hangs now (soup_pot.VITALS). The drawing
## code stays for the day he wants them back; flip this and they return.
const TALLY_ON := false
## Option A (2026-11-03): measured plant from Nathan F5 + Pixel annot.
## Hatch plate coords kept for shaft center math; art hidden when ladder shows.
## Gate posts on floor (bottom ≈ 891).
const HATCH_PLATE := Rect2(693, -40, 256, 256)
## Tip rope_ladder_f* is already 160×904 screen px (rope, not chrome). Center on
## hatch/skylight x = 693+128 = 821 → left 741. Tuck top into the shaft opening.
const LADDER_PLATE := Rect2(741, -40, 160, 904)
const GATE_PLATE := Rect2(1180, 379, 384, 512)
## Measured from rope_exit_gate_frame.png (384×512): posts opaque, aperture 64..319 × 64..511.
const GATE_APERTURE := Rect2(1244, 443, 256, 448)
## Soft floor contact under the arch onto the cavern floor (below plant bottom ≈ 891).
const GATE_FLOOR_SHADOW := Rect2(1252, 868, 240, 56)
## Open satchel by the dead portal (left of arch feet). Prefer satchel_open art (256×168).
const SATCHEL_FLOOR := Rect2(980, 780, 256, 168)
## Lantern post between portal and Sprout — Wave 2 Priority 2 painted post (64×128).
const LANTERN_POST := Rect2(980, 720, 64, 128)
const TITHE_POST_TEX := "res://assets/dungeon/rest/tithe_lantern_post.png"
const TITHE_POST_FLICKER := "res://assets/dungeon/rest/tithe_lantern_post_flicker.png"
const TITHE_POST_FLICKER_S := 0.32
const LANTERN_SWING := Rect2(1032, 560, 80, 96)
## Biome name sign hung from the ceiling on forged-iron chains (Option A).
## 376×140 carved dark-oak hanging signs; bottom at y=383 leaves ~12px gap
## above the wooden lintel outline at y=395 (never touches the doorframe).
const BIOME_SIGN := Rect2(1184, 243, 376, 140)
## Gate lintel outline (wood doorframe top) — used for gap assertions.
const GATE_LINTEL_Y := 395.0
## Chain strips: screen centers 1230 / 1510 → local x 34 / 314 inside BiomeSign.
## From ceiling (screen y=0 → local -243) down into the sign's top rings (local y=36).
const CHAIN_LEFT := Rect2(34, -243, 24, 279)
const CHAIN_RIGHT := Rect2(314, -243, 24, 279)
const CHAIN_STRIP := "overlays/portal_sign_chain_strip_320.png"
## Spill grid sits on the floor plane in front of the satchel (screen space).
## ≤5 items: Wave 1 double-size row under the portal foot. >5 items: shrink so both
## rows clear GATE_PLATE (never overlap the portal footprint).
const SATCHEL_GRID_ORIGIN := Vector2(1184, 892) ## center of the only row
## Wave 2 Batch D: floor items ~half of Wave 1 double-size (128 → 64).
const SATCHEL_CELL := 72.0
const SATCHEL_GRID_GAP := 8.0
const SATCHEL_GRID_COLS := 5
const SATCHEL_ITEM := 64.0
## Bottom of the gate frame / portal plant. Spill AABBs must stay at or below this.
const PORTAL_FOOT_Y := GATE_PLATE.position.y + GATE_PLATE.size.y
## Keep the multi-row spill block on-screen above the cavern floor edge.
const SPILL_FLOOR_BOTTOM := 1032.0
## Climb hit: the full ladder column.
const LADDER_HIT := Rect2(721, 0, 200, 920)
const EXIT_SIGN := Rect2(920, 204, 232, 140)
## Hangs between the HP / Moves board above it and the pot below it.
const SOUP_SIGN := Rect2(328, 384, 408, 212)
const HOT_MOD := Color(1.12, 1.1, 0.95, 1.0)
const HOT_IDLE := Color(1, 1, 1, 1)
const LADDER_IDLE_FPS := 1000.0 / 220.0
const LADDER_HOT_FPS := 1000.0 / 110.0
const WIPE_COLOR := Color("080605")
const UNIQUE_STAR := Vector2(28, 28)
const MODEL := preload("res://scripts/cabin/trophy_board_model.gd")


func setup(p_cabin, p_extra: Dictionary) -> void:
	cabin = p_cabin
	extra = p_extra
	_lay = KIT.load_layout(LAYOUT_PATH)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 80
	visible = false
	name = "RopeExit"
	## Rest-room signs / chrome — ModalDim drops alpha while a modal is open.
	add_to_group("modal_dim_bg")
	var bg := TextureRect.new()
	bg.name = "CavernBg"
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	# Crypt Classic cavern plate is exact 1680×1040. Fall back to legacy cozy BG if missing.
	bg.texture = KIT.load_tex("overlays/rope_exit_cavern_bg.png")
	if bg.texture == null:
		bg.texture = KIT.load_tex("overlays/rope_exit_bg.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_build_cavern_props()
	_build_tally_wall()
	var torch := KIT.anim_sprite(
		["overlays/torch_flame_f0.png", "overlays/torch_flame_f1.png", "overlays/torch_flame_f2.png"],
		"t", 1000.0 / 120.0, true, Vector2(384, 92)
	)
	torch.visible = _legacy_decor_visible
	add_child(torch)
	if _legacy_decor_visible and torch.sprite_frames:
		torch.play("t")
	# Tip rope_ladder_f* already reads as rope (160×904). Plant in screen space
	# centered on the Crypt Classic skylight — do not use cozy native×4 origin.
	var ladder_r := _layout_rect("Ladder", LADDER_PLATE)
	_ladder = AnimatedSprite2D.new()
	_ladder.name = "RopeLadder"
	_ladder.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ladder.centered = false
	_ladder.position = ladder_r.position
	_ladder.z_index = 3
	_ladder.sprite_frames = KIT.frames(
		["overlays/rope_ladder_f0.png", "overlays/rope_ladder_f1.png", "overlays/rope_ladder_f2.png", "overlays/rope_ladder_f1.png"],
		"l",
		LADDER_IDLE_FPS,
		true
	)
	_ladder_rest = ladder_r.position
	_ladder.visible = true
	add_child(_ladder)
	if _ladder.sprite_frames and _ladder.sprite_frames.get_frame_count("l") > 0:
		_ladder.play("l")
	_ladder_hover = TextureRect.new()
	_ladder_hover.name = "RopeLadderHover"
	_ladder_hover.texture = KIT.load_tex("overlays/rope_ladder_hover.png")
	_ladder_hover.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ladder_hover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ladder_hover.stretch_mode = TextureRect.STRETCH_SCALE
	_ladder_hover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ladder_hover.position = ladder_r.position
	_ladder_hover.size = ladder_r.size
	_ladder_hover.z_index = 3
	_ladder_hover.visible = false
	add_child(_ladder_hover)
	_build_climb_wipe()
	_hole = KIT.tex_rect("overlays/deeper_hole_idle.png", Vector2(250, 214), Vector2(96, 40), 3)
	_hole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hole.visible = _legacy_decor_visible
	add_child(_hole)
	_hole_glow = KIT.anim_sprite(
		["overlays/deeper_hole_glow_f0.png", "overlays/deeper_hole_glow_f1.png"],
		"g", 1000.0 / 500.0, true, Vector2(250, 214)
	)
	_hole_glow.z_index = 2
	_hole_glow.visible = false
	add_child(_hole_glow)
	if _legacy_decor_visible and _hole_glow.sprite_frames and _hole_glow.sprite_frames.get_frame_count("g") > 0:
		_hole_glow.visible = true
		_hole_glow.play("g")
	_hero = _make_sprout()
	add_child(_hero)
	_nib = Sprite2D.new()
	_nib.name = "PushNib"
	_nib.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_nib.centered = false
	_nib.position = KIT.pt(282, 168)
	_nib.texture = KIT.load_tex("nib/nib_gasp.png")
	_nib.z_index = 6
	_nib.visible = false
	_nib.modulate.a = 0.0
	add_child(_nib)
	_loot_host = Control.new()
	_loot_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loot_host.z_index = 12
	add_child(_loot_host)
	_build_chrome()
	_build_hover_tip()
	_build_hotspots()
	_build_pinned_map()
	soup = SOUP_POT.new()
	add_child(soup)
	soup.setup(self, cabin)
	_dialog = preload("res://scripts/cabin/cabin_dialog.gd").new()
	_dialog.setup(cabin)
	_dialog.process_mode = Node.PROCESS_MODE_ALWAYS
	_dialog.z_index = 90
	add_child(_dialog)
	_dialog.set_corner_dock(TALK)
	_chain = BIOME_CHAIN.new()
	_chain.z_index = 12
	add_child(_chain)
	_delve_pylon = DELVE_PYLON.new()
	add_child(_delve_pylon)
	_delve_pylon.ticked.connect(func(_n: int) -> void:
		KIT.cue(cabin.sfx if cabin else null, &"ui.slider_tick")
	)
	_delve_pylon.landed.connect(func(_n: int) -> void:
		KIT.cue(cabin.sfx if cabin else null, &"cabin.shelf_chime")
	)
	## Bosses still waiting below: the game's usual monster pop-up, like the trophies.
	if soup.get("_bosses") != null and soup._bosses.has_signal("monster_hovered"):
		soup._bosses.monster_hovered.connect(_on_waiting_boss_hovered)
		soup._bosses.monster_unhovered.connect(_on_defeated_boss_unhovered)
	_defeated_trophies = DEFEATED_TROPHIES.new()
	_defeated_trophies.monster_hovered.connect(_on_defeated_boss_hovered)
	_defeated_trophies.monster_unhovered.connect(_on_defeated_boss_unhovered)
	add_child(_defeated_trophies)
	_build_lantern_post()
	_haul_pointers = HaulPointers.new()
	_haul_pointers.name = "HaulPointers"
	add_child(_haul_pointers)


## Layer order (bottom → top under chrome): cavern BG, hatch (hidden shaft cap),
## portal stack, GateFrame (posts/lintel clip the swirl), tallies, rope ladder.
## Painterly chains / gate_open clash with Crypt Classic — keep files, hide.
func _build_cavern_props() -> void:
	var hatch_rect := _layout_rect("Hatch", HATCH_PLATE)
	var gate_rect := _layout_rect("GateFrame", GATE_PLATE)
	var aperture := _layout_rect("GateAperture", GATE_APERTURE)
	var floor_shadow := _layout_rect("GateFloorShadow", GATE_FLOOR_SHADOW)
	# Hatch PNG kept for shaft math / later reuse; hidden so the rope ladder
	# reads as Climb through the open skylight (Climb C lock 2026-11-03).
	_hatch = _plate_rect(
		"overlays/rope_exit_hatch.png",
		hatch_rect,
		1,
		"HomeHatch"
	)
	_hatch.visible = false
	add_child(_hatch)
	# Portal BEFORE GateFrame so wood posts/lintel draw on top and clip the spiral.
	_gate_portal = GATE_PORTAL_SCR.new()
	_gate_portal.name = "GatePortal"
	_gate_portal.z_index = 0
	add_child(_gate_portal)
	_gate_portal.configure(aperture, floor_shadow)
	_gate_portal.set_next_biome("")
	if _gate_portal.has_method("set_alive"):
		_gate_portal.set_alive(false)
	# Gate frame PNG is 384×512; posts floor-planted (option A — was mid-air at y 180).
	# z=1 (above portal z=0) so the arch alpha-masks void + particles.
	_gate_frame = _plate_rect(
		"overlays/rope_exit_gate_frame.png",
		gate_rect,
		1,
		"GateFrame"
	)
	add_child(_gate_frame)
	_build_arch_lights(gate_rect)
	_gate_open = _plate_rect(
		"overlays/rope_exit_gate_open.png",
		gate_rect,
		1,
		"GateOpen"
	)
	_gate_open.visible = false
	add_child(_gate_open)
	_gate_chains = _plate_rect(
		"overlays/rope_exit_chains.png",
		Rect2(gate_rect.position.x + 36.0, gate_rect.position.y + 72.0, gate_rect.size.x - 72.0, gate_rect.size.x - 72.0),
		2,
		"GateChains"
	)
	# Painterly chains stay on disk for a later redraw; hide for Crypt Classic v1.
	_gate_chains.visible = false
	add_child(_gate_chains)
	_socket_filled_tex = KIT.load_tex("overlays/rope_exit_socket_filled.png")
	_apply_gate_locked(true)


func _layout_rect(el_id: String, fallback: Rect2) -> Rect2:
	var el: Dictionary = KIT.layout_el(_lay, el_id)
	var r: Rect2 = KIT.rect_px(el.get("rect", []))
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return fallback
	return r


func _plate_rect(rel: String, r: Rect2, z: int, node_name: String) -> TextureRect:
	var tr := TextureRect.new()
	tr.name = node_name
	tr.texture = KIT.load_tex(rel)
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.position = r.position
	tr.size = r.size
	tr.z_index = z
	return tr


func _process(delta: float) -> void:
	if _lantern_post == null or not _lantern_post.visible or _lantern_swing == null:
		return
	if JuiceUi.reduce_motion_enabled(self):
		_lantern_swing.rotation = 0.0
		return
	_lantern_swing_t += delta
	## Gentle hang swing (~±4°).
	_lantern_swing.rotation_degrees = sin(_lantern_swing_t * 1.6) * 4.0


func _build_lantern_post() -> void:
	## Wave 2 Priority 2: painted post+lantern (no ColorRect pole, no new-item star).
	_lantern_post = Control.new()
	_lantern_post.name = "LanternPost"
	_lantern_post.position = LANTERN_POST.position
	_lantern_post.size = LANTERN_POST.size
	## Hoverable so Rest Area can teach break-for-3 vs carry-to-Bellyvault.
	_lantern_post.mouse_filter = Control.MOUSE_FILTER_STOP
	_lantern_post.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_lantern_post.z_index = 3
	_lantern_post.visible = false
	_lantern_post.mouse_entered.connect(_on_lantern_post_hover)
	_lantern_post.mouse_exited.connect(_on_lantern_post_unhover)
	add_child(_lantern_post)
	_lantern_swing = TextureRect.new()
	_lantern_swing.name = "SwingingLantern"
	_lantern_swing.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_lantern_swing.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lantern_swing.stretch_mode = TextureRect.STRETCH_KEEP
	_lantern_swing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lantern_swing.position = Vector2.ZERO
	_lantern_swing.size = LANTERN_POST.size
	_lantern_swing.pivot_offset = Vector2(LANTERN_POST.size.x * 0.5, 8.0)
	if ResourceLoader.exists(TITHE_POST_TEX):
		_lantern_post_tex_a = load(TITHE_POST_TEX) as Texture2D
	if ResourceLoader.exists(TITHE_POST_FLICKER):
		_lantern_post_tex_b = load(TITHE_POST_FLICKER) as Texture2D
	if _lantern_post_tex_a == null and ResourceLoader.exists("res://assets/dungeon/items/tithe_lantern.png"):
		_lantern_post_tex_a = load("res://assets/dungeon/items/tithe_lantern.png") as Texture2D
	_lantern_swing.texture = _lantern_post_tex_a
	_lantern_post.add_child(_lantern_swing)
	_lantern_halo = Control.new()
	_lantern_halo.name = "LanternWarmthHalo"
	_lantern_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lantern_halo.position = Vector2.ZERO
	_lantern_halo.size = LANTERN_POST.size
	_lantern_halo.visible = false
	_lantern_halo.draw.connect(_draw_lantern_halo)
	_lantern_post.add_child(_lantern_halo)
	_lantern_post.move_child(_lantern_halo, _lantern_swing.get_index())


func _on_lantern_post_hover() -> void:
	if _lantern_post == null or not _lantern_post.visible:
		return
	var line: String = KIT.copy_text("cabin.tithe.post")
	if line.strip_edges() == "":
		line = "Grandpa's Lantern. Break for 3 Defeats now, or keep it unlit to the Shadow Abyss for Grandpa's Bellyvault."
	_show_exit_tip_plain(line, _lantern_post)


func _on_lantern_post_unhover() -> void:
	_hide_exit_tip()


## Belly reached with the Lantern still in hand: the rest after clearing belly N is N/5.
func lantern_warmth_stage() -> int:
	return _lantern_warmth


func _apply_lantern_warmth() -> void:
	_lantern_warmth = LANTERN_WARMTH.clamp_stage(_cleared)
	if _lantern_post_tex_a != null:
		_lantern_swing.texture = LANTERN_WARMTH.warm_texture(_lantern_post_tex_a, _lantern_warmth)
	if _lantern_halo != null:
		_lantern_halo.visible = _lantern_warmth >= 2
		_lantern_halo.queue_redraw()


func _draw_lantern_halo() -> void:
	if _lantern_halo == null or not _lantern_halo.visible:
		return
	var col: Color = LANTERN_WARMTH.halo_color(_lantern_warmth)
	## Flame sits in the glass of the hanging lantern, lower half of the post art.
	var c := Vector2(LANTERN_POST.size.x * 0.56, LANTERN_POST.size.y * 0.56)
	var strength: float = float(_lantern_warmth - 1) / 4.0
	for i in 3:
		var rr: float = 16.0 + 7.0 * float(i)
		_lantern_halo.draw_circle(c, rr, Color(col.r, col.g, col.b, (0.18 - 0.05 * float(i)) * (0.5 + strength)))


func _set_lantern_post_visible(on: bool) -> void:
	if _lantern_post:
		_lantern_post.visible = on
	if on and _lantern_swing != null:
		_apply_lantern_warmth()
	_lantern_swing_t = 0.0
	if on and _lantern_post_tex_a != null and _lantern_post_tex_b != null:
		_start_lantern_post_flicker()
	else:
		_lantern_flicker_busy = false


func _start_lantern_post_flicker() -> void:
	if _lantern_flicker_busy:
		return
	_lantern_flicker_busy = true
	_tick_lantern_post_flicker()


func _tick_lantern_post_flicker() -> void:
	if not _lantern_flicker_busy or _lantern_swing == null or not is_instance_valid(_lantern_swing):
		_lantern_flicker_busy = false
		return
	if _lantern_post == null or not _lantern_post.visible:
		_lantern_flicker_busy = false
		return
	_lantern_flicker_on = not _lantern_flicker_on
	_lantern_swing.texture = LANTERN_WARMTH.warm_texture(_lantern_post_tex_b if _lantern_flicker_on and _lantern_post_tex_b != null else _lantern_post_tex_a, _lantern_warmth)
	if not is_inside_tree():
		_lantern_flicker_busy = false
		return
	var tree := get_tree()
	if tree == null:
		_lantern_flicker_busy = false
		return
	var t := tree.create_timer(TITHE_POST_FLICKER_S, true, true, true)
	t.timeout.connect(_tick_lantern_post_flicker, CONNECT_ONE_SHOT)


func set_delve_score(n: int, animate: bool = true) -> void:
	if _delve_pylon != null and _delve_pylon.has_method("set_score"):
		_delve_pylon.set_score(n, animate)


func delve_score() -> int:
	if _delve_pylon != null and _delve_pylon.has_method("score"):
		return int(_delve_pylon.score())
	return 0


## Wave 3 Batch 4: the pot was clicked (or a blocked portal poured the haul in). The
## score on the wall now owes `n`, but holds its old number until sparks from the soup
## feed it and the pot lets it go.
func arm_delve_jackpot(n: int) -> void:
	if _delve_pylon != null:
		_delve_pylon.arm(n)


## A spark from the soup landed on the score: roll up by `k`.
func feed_delve_score(k: int) -> void:
	if _delve_pylon != null:
		_delve_pylon.feed(k)


## The pot is done sending: roll the rest of the way (instant = show it at once).
func settle_delve_score(instant: bool = false) -> void:
	if _delve_pylon != null:
		_delve_pylon.settle(instant)


## How much this cook adds to the score on the wall (0 when nothing is waiting).
func delve_score_owed() -> int:
	return int(_delve_pylon.owed()) if _delve_pylon != null else 0


## Where sparks fly to: the middle of the score's two numbers.
func delve_score_point() -> Vector2:
	return _delve_pylon.window_center() if _delve_pylon != null else Vector2(108, 520)


func _on_waiting_boss_hovered(row: Dictionary, host: Control) -> void:
	var host_main = get_parent()
	if host_main != null and host_main.has_method("_on_rest_waiting_boss_hovered"):
		host_main._on_rest_waiting_boss_hovered(row, host)


func set_defeated_boss_trophies(rows: Array) -> void:
	if _defeated_trophies != null and _defeated_trophies.has_method("show_trophies"):
		_defeated_trophies.show_trophies(rows)


func _on_defeated_boss_hovered(row: Dictionary, host: Control) -> void:
	## Bubble to Main for the standard monster callout capsule.
	var host_main = get_parent()
	if host_main != null and host_main.has_method("_on_rest_defeated_boss_hovered"):
		host_main._on_rest_defeated_boss_hovered(row, host)


func _on_defeated_boss_unhovered() -> void:
	var host_main = get_parent()
	if host_main != null and host_main.has_method("_on_rest_defeated_boss_unhovered"):
		host_main._on_rest_defeated_boss_unhovered()


func _build_climb_wipe() -> void:
	_climb_wipe = ColorRect.new()
	_climb_wipe.name = "ClimbWipe"
	_climb_wipe.color = WIPE_COLOR
	_climb_wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_climb_wipe.z_index = 100
	_climb_wipe.visible = false
	_climb_wipe.process_mode = Node.PROCESS_MODE_ALWAYS
	_climb_wipe.position = Vector2(0, KIT.ROOM_H)
	_climb_wipe.size = Vector2(KIT.ROOM_W, KIT.ROOM_H)
	add_child(_climb_wipe)


func _reset_climb_wipe() -> void:
	if _climb_wipe == null:
		return
	_climb_wipe.visible = false
	_climb_wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_climb_wipe.modulate = Color(1, 1, 1, 1)
	_climb_wipe.position = Vector2(0, KIT.ROOM_H)
	_climb_wipe.size = Vector2(KIT.ROOM_W, KIT.ROOM_H)


## Visual-only for now. No unlock flag / socket gameplay in this PR.
## Crypt Classic: frame alone; chains / open plate stay hidden even when "locked".
func _apply_gate_locked(_locked: bool) -> void:
	if _gate_frame:
		_gate_frame.visible = true
	if _gate_chains:
		_gate_chains.visible = false
	if _gate_open:
		_gate_open.visible = false


## Wave 2 Batch D: gold lintel lights removed; biome sign mounts on the portal instead.
func _build_arch_lights(gate_rect: Rect2) -> void:
	_arch_lights.clear()
	_arch_lights_lit = 0
	_build_biome_sign(gate_rect)


func _set_arch_lights(_lit: int) -> void:
	## Kept as a no-op for older callers / selftests that still poke lights_lit.
	_arch_lights_lit = 0
	for node in _arch_lights:
		if node != null and is_instance_valid(node):
			node.visible = false


func _build_biome_sign(_gate_rect: Rect2) -> void:
	if _biome_sign != null and is_instance_valid(_biome_sign):
		_biome_sign.queue_free()
	## Option A: carved hanging signs + full-height ceiling chains; no text label.
	_biome_sign = Control.new()
	_biome_sign.name = "BiomeSign"
	_biome_sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_biome_sign.z_index = 2
	_biome_sign.position = BIOME_SIGN.position
	_biome_sign.size = BIOME_SIGN.size
	_biome_sign.clip_contents = false
	add_child(_biome_sign)
	## Chains behind SignArt (added first so they draw under the board).
	_biome_sign.add_child(_make_sign_chain("ChainLeft", CHAIN_LEFT))
	_biome_sign.add_child(_make_sign_chain("ChainRight", CHAIN_RIGHT))
	var art := TextureRect.new()
	art.name = "SignArt"
	art.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.visible = false
	_biome_sign.add_child(art)
	_biome_sign.visible = false


func _make_sign_chain(node_name: String, r: Rect2) -> TextureRect:
	var chain := TextureRect.new()
	chain.name = node_name
	chain.texture = KIT.load_tex(CHAIN_STRIP)
	chain.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	chain.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chain.stretch_mode = TextureRect.STRETCH_SCALE
	chain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chain.position = r.position
	chain.size = r.size
	return chain


func set_biome_sign(_area_name: String, biome_id: String = "") -> void:
	if _biome_sign == null:
		return
	var art: TextureRect = _biome_sign.get_node_or_null("SignArt") as TextureRect
	var slug: String = str({
		"b1": "verdant",
		"b2": "crystal",
		"b3": "ashen",
		"b4": "cinder",
		"b5": "shadow",
	}.get(biome_id, ""))
	var tex: Texture2D = null
	if slug != "":
		tex = KIT.load_tex("overlays/rest_portal_sign_%s.png" % slug)
	if art != null and tex != null:
		art.texture = tex
		art.visible = true
		## Chains are children of _biome_sign — hide/show with the parent.
		_biome_sign.visible = true
	else:
		if art:
			art.visible = false
		## Painted name is in the PNG; no text fallback when art is missing.
		_biome_sign.visible = false


## Option A: soft biome-wax wash on the wood GateFrame when the portal is awake.
## Look only — never changes GateHit / soup / climb selection.
func _gate_idle_modulate() -> Color:
	var awake: bool = _campaign_mode and _portal_alive and _next_biome_id != ""
	if not awake or not BIOME_COLORS.has_id(_next_biome_id):
		return HOT_IDLE
	var wax: Color = BIOME_COLORS.of_id(_next_biome_id)
	## Mild wash so the Crypt Classic wood still reads; wax peeks at the edges.
	return Color(
		lerpf(1.0, wax.r, 0.18),
		lerpf(1.0, wax.g, 0.18),
		lerpf(1.0, wax.b, 0.18),
		1.0
	)


func _apply_gate_storybook_tint() -> void:
	if _gate_frame == null or not is_instance_valid(_gate_frame):
		return
	_gate_frame.modulate = _gate_idle_modulate()


func _build_tally_wall() -> void:
	_tally_host = Control.new()
	_tally_host.name = "TallyWall"
	_tally_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tally_host.position = TALLY_ORIGIN
	_tally_host.size = TALLY_SIZE
	_tally_host.z_index = 2
	add_child(_tally_host)
	_tally_bartleby = TextureRect.new()
	_tally_bartleby.name = "BartlebyChalk"
	_tally_bartleby.texture = KIT.load_tex("overlays/tally/tally_bartleby_chalk_4x.png")
	if _tally_bartleby.texture == null:
		_tally_bartleby.texture = KIT.load_tex("overlays/tally/tally_bartleby_chalk.png")
	_tally_bartleby.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tally_bartleby.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tally_bartleby.stretch_mode = TextureRect.STRETCH_SCALE
	_tally_bartleby.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tally_bartleby.position = Vector2.ZERO
	_tally_bartleby.size = TALLY_SIZE
	_tally_bartleby.visible = false
	_tally_host.add_child(_tally_bartleby)
	_refresh_tallies()


## Lifetime clears drive the wall. Clamp 0..50; at >=50 show Bartleby chalk instead of strokes.
func _tally_count() -> int:
	if _tally_debug >= 0:
		return clampi(_tally_debug, 0, TALLY_MAX)
	var life := 0
	if cabin != null:
		life = int(cabin.lifetime_dungeons_cleared)
	return clampi(life, 0, TALLY_MAX)


## Shot / QA: force a display count without mutating the save. Pass -1 to clear.
func set_tally_debug(count: int) -> void:
	_tally_debug = count
	_refresh_tallies()


func _refresh_tallies() -> void:
	if _tally_host == null:
		return
	_tally_host.visible = TALLY_ON
	if not TALLY_ON:
		for c in _tally_host.get_children():
			if c != _tally_bartleby:
				_tally_host.remove_child(c)
				c.free()
		if _tally_bartleby:
			_tally_bartleby.visible = false
		return
	for c in _tally_host.get_children():
		if c == _tally_bartleby:
			continue
		_tally_host.remove_child(c)
		c.free()
	var count: int = _tally_count()
	if count >= TALLY_MAX:
		if _tally_bartleby:
			_tally_bartleby.visible = true
		return
	if _tally_bartleby:
		_tally_bartleby.visible = false
	if count <= 0:
		return
	var full_groups: int = int(count / 5)
	var rem: int = count % 5
	var group5: Texture2D = KIT.load_tex("overlays/tally/tally_group5.png")
	var sheet: Texture2D = KIT.load_tex("overlays/tally/tally_sheet.png")
	for g in range(full_groups):
		_add_tally_group(g, group5, null, 5)
	if rem > 0 and sheet != null:
		_add_tally_group(full_groups, null, sheet, rem)


func _add_tally_group(g: int, group5: Texture2D, sheet: Texture2D, marks: int) -> void:
	# Spec: ox = 1 + (g % 5) * 11, oy = 4 + (g / 5) * 22 — native px inside the rect.
	var ox: float = 1.0 + float(g % 5) * 11.0
	var oy: float = 4.0 + float(int(g / 5)) * 22.0
	var tr := TextureRect.new()
	tr.name = "TallyG%d" % g
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.position = Vector2(ox, oy) * PX
	tr.size = Vector2(10, 12) * PX
	if marks >= 5 and group5 != null:
		tr.texture = group5
	elif sheet != null and marks >= 1 and marks <= 4:
		var at := AtlasTexture.new()
		at.atlas = sheet
		# tally_sheet.png: 5 frames of 10×12 laid out horizontally; frame n-1 for n marks.
		at.region = Rect2(float(marks - 1) * 10.0, 0.0, 10.0, 12.0)
		tr.texture = at
	else:
		return
	_tally_host.add_child(tr)


## When true, the next open_exit skips the 0.3s alpha tween (dungeon-clear wipe swap).
var open_instant: bool = false


func open_exit(cleared: int, loot: Array = []) -> void:
	_cleared = cleared
	_busy = false
	_interrupt_fired = false
	_interrupt_open = false
	_loot_count = loot.size()
	# apply_exit_mode always follows from Main. Clear campaign chip state so
	# set_chrome_visible cannot flash a prior run's chips (or raw templates).
	_campaign_mode = false
	_chip_biome_name = ""
	_chip_n = 0
	_chip_show_proj = false
	_next_name = ""
	_next_biome_id = ""
	if _gate_portal and _gate_portal.has_method("set_next_biome"):
		_gate_portal.set_next_biome("")
	_reset_hero_pose()
	_apply_banner()
	_apply_sub_line()
	set_chrome_visible(true)
	if _peek_btn:
		_peek_btn.visible = false
	_show_loot(loot)
	_refresh_tallies()
	_hide_nib()
	var instant := open_instant
	open_instant = false
	if visible:
		if instant:
			modulate.a = 1.0
		return
	visible = true
	if instant:
		## Zero-latency swap under the black wipe (dungeon-clear resolve).
		modulate.a = 1.0
	else:
		modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 1.0, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	KIT.cue(cabin.sfx if cabin else null, &"amb.rope_creak")


func _make_sprout() -> AnimatedSprite2D:
	var sp := AnimatedSprite2D.new()
	sp.name = "Hero"
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.centered = false
	sp.position = KIT.pt(SPROUT_X, SPROUT_Y)
	sp.scale = Vector2(SPROUT_SCALE, SPROUT_SCALE)
	sp.z_index = 4
	var sf := SpriteFrames.new()
	sf.add_animation("idle")
	sf.set_animation_loop("idle", true)
	sf.set_animation_speed("idle", SPROUT_IDLE_FPS)
	for path in SPROUT_IDLE:
		if ResourceLoader.exists(path):
			var tex: Texture2D = load(path)
			if tex:
				sf.add_frame("idle", tex)
	sp.sprite_frames = sf
	_play_sprout_idle(sp)
	return sp


func _play_sprout_idle(sp: AnimatedSprite2D = null) -> void:
	var hero: AnimatedSprite2D = sp if sp != null else _hero
	if hero == null or hero.sprite_frames == null:
		return
	if hero.sprite_frames.get_frame_count("idle") <= 0:
		return
	if hero.sprite_frames.get_animation_speed("idle") != SPROUT_IDLE_FPS:
		hero.sprite_frames.set_animation_speed("idle", SPROUT_IDLE_FPS)
	if not hero.is_playing() or hero.animation != "idle":
		hero.play("idle")


func _play_sprout_run() -> void:
	var sf: SpriteFrames = _hero.sprite_frames
	if not sf.has_animation("run"):
		sf.add_animation("run")
		sf.set_animation_loop("run", true)
		sf.set_animation_speed("run", 9.0)
		var used_side := false
		for i in 4:
			var side := "res://assets/dungeon/anim/player/sprout_side_run_f%d.png" % i
			if ResourceLoader.exists(side):
				var tex: Texture2D = load(side)
				if tex:
					sf.add_frame("run", tex)
					used_side = true
		if not used_side:
			for i in 4:
				var path := "res://assets/dungeon/anim/player/sprout_run_f%d.png" % i
				if ResourceLoader.exists(path):
					sf.add_frame("run", load(path))
	if sf.get_frame_count("run") > 0:
		## Side-run faces right toward the portal.
		_hero.flip_h = false
		_hero.play("run")


func set_hero_hidden(hidden: bool) -> void:
	## Call AFTER open_exit — open_exit/_reset_hero_pose restores the idle loop and pose.
	if _hero:
		_hero.visible = not hidden


func hero_land_global() -> Vector2:
	## Top-left of the Rope Exit hero (centered=false). Overlay lands here.
	if _hero == null:
		return Vector2.ZERO
	return _hero.get_global_transform_with_canvas().origin


func _reset_hero_pose() -> void:
	if _hero:
		_hero.position = KIT.pt(SPROUT_X, SPROUT_Y)
		_hero.scale = Vector2(SPROUT_SCALE, SPROUT_SCALE)
		_hero.modulate = Color(1, 1, 1, 1)
		_play_sprout_idle()
		_hero.visible = true
	if _ladder:
		_ladder.position = _ladder_rest
		_ladder.modulate = HOT_IDLE
		if _ladder.sprite_frames:
			_ladder.sprite_frames.set_animation_speed("l", LADDER_IDLE_FPS)
			if not _ladder.is_playing():
				_ladder.play("l")
	if _ladder_hover:
		_ladder_hover.visible = false
		_ladder_hover.position = _ladder_rest
		_ladder_hover.modulate = HOT_IDLE
	_kill_climb_hot_tw()
	_reset_climb_wipe()
	if _hatch:
		_hatch.modulate = HOT_IDLE
		_hatch.visible = false
	if _gate_frame:
		_gate_frame.modulate = _gate_idle_modulate()
	if _gate_portal and _gate_portal.has_method("set_hot"):
		_gate_portal.set_hot(false)


func _apply_banner() -> void:
	if _headline == null:
		return
	_headline.set_copy("rope.cleared", {"n": _cleared})
	_sync_head()


## The way down is drawn (BiomeChain) wherever there is one. The words are for the rest:
## Endless, and a run with no campaign.
func _sync_head() -> void:
	var drawn: bool = _chain != null and not _chain.stops.is_empty()
	for n in [_title_band, _headline]:
		if n != null:
			n.visible = not drawn
	if _sub != null:
		## Campaign draws BiomeChain on top of this band — never leave the loot tip
		## under the bar (it used to bleed through the semi-opaque panel).
		_sub.visible = (not _campaign_mode) and (not drawn)


func _apply_sub_line() -> void:
	if _sub == null:
		return
	_sub.set_copy("rope.loot_tip")


func _rank_key(tier: int) -> String:
	var t: int = clampi(tier, 1, 3)
	if t >= 3:
		return "rank.deadly"
	if t == 2:
		return "rank.tough"
	return "rank.weak"


func _rank_color(tier: int) -> Color:
	return RANK_COLORS.metal(clampi(tier, 1, 3))


func hide_exit() -> void:
	visible = false
	position = Vector2.ZERO
	if soup:
		soup.cancel()
	_hide_exit_tip()
	_reveal_exit_sign(false)
	_reveal_soup_sign(false)
	_clear_loot()
	_hide_nib()
	_kill_climb_hot_tw()
	_reset_climb_wipe()
	_interrupt_open = false
	if _dialog and _dialog.has_method("dismiss"):
		_dialog.dismiss()
	if cabin and cabin.sfx and cabin.sfx.has_method("loop_stop"):
		cabin.sfx.loop_stop(&"amb.rope_creak", 0.3)


func _clear_loot() -> void:
	_loot_tips.clear()
	_new_tips.clear()
	_hide_haul_pointers()
	_floor_satchel = null
	_loot_grid = null
	if _loot_host == null:
		return
	for c in _loot_host.get_children():
		c.queue_free()


func _show_loot(loot: Array) -> void:
	## Open satchel by the dead portal; carried items spill onto the floor grid.
	## Grandpa's Lantern hangs on the post — never a floor cell / new-item star.
	_clear_loot()
	if _loot_host == null:
		return
	var rows: Array = []
	var has_lantern := false
	for row in loot:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var cid := str(row.get("id", ""))
		if cid == "tithe_lantern":
			has_lantern = true
			continue
		if row.get("tex", null) == null and cid == "":
			continue
		rows.append(row)
	_loot_count = rows.size()
	_build_open_satchel()
	_build_satchel_floor_grid(rows)
	_set_lantern_post_visible(has_lantern)


func _build_open_satchel() -> void:
	_floor_satchel = Control.new()
	_floor_satchel.name = "FloorSatchel"
	_floor_satchel.position = SATCHEL_FLOOR.position
	_floor_satchel.size = SATCHEL_FLOOR.size
	_floor_satchel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floor_satchel.z_index = 5
	_loot_host.add_child(_floor_satchel)
	var bag := TextureRect.new()
	bag.name = "Bag"
	bag.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bag.stretch_mode = TextureRect.STRETCH_SCALE
	bag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bag.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	## Prefer Pixel's open satchel; fall back to closed floor satchel.
	var bag_tex: Texture2D = KIT.ui_tex("rope_exit/satchel_open")
	if bag_tex == null:
		bag_tex = KIT.load_tex("overlays/satchel_floor.png")
	if bag_tex != null:
		bag.texture = bag_tex
	else:
		bag.modulate = Color("5c3a22")
	_floor_satchel.add_child(bag)


## Origin / cell / gap / item size for the floor spill. >5 items shrink so both
## rows clear the portal foot while staying on-screen and clickable.
func _spill_layout_for(n: int) -> Dictionary:
	if n <= SATCHEL_GRID_COLS:
		return {
			"origin": SATCHEL_GRID_ORIGIN,
			"cell": SATCHEL_CELL,
			"gap": SATCHEL_GRID_GAP,
			"item": SATCHEL_ITEM,
			"cols": SATCHEL_GRID_COLS,
		}
	var rows_n := int(ceil(float(n) / float(SATCHEL_GRID_COLS)))
	rows_n = maxi(2, rows_n)
	var gap := SATCHEL_GRID_GAP
	var avail_h: float = SPILL_FLOOR_BOTTOM - PORTAL_FOOT_Y
	var cell: float = floor((avail_h - gap * float(rows_n - 1)) / float(rows_n))
	## Snap to 4 px for nearest look; keep a readable floor tile.
	cell = floor(cell / 4.0) * 4.0
	if cell < 48.0:
		cell = 48.0
	## Fit the icon inside the cell so it cannot overhang into GATE_PLATE.
	var item: float = maxf(40.0, cell - 8.0)
	if item > cell:
		item = cell
	var block_h: float = float(rows_n) * cell + gap * float(rows_n - 1)
	var origin_y: float = SPILL_FLOOR_BOTTOM - block_h
	if origin_y < PORTAL_FOOT_Y:
		origin_y = PORTAL_FOOT_Y
	return {
		"origin": Vector2(SATCHEL_GRID_ORIGIN.x, origin_y),
		"cell": cell,
		"gap": gap,
		"item": item,
		"cols": SATCHEL_GRID_COLS,
	}


## Screen-space AABB of a spill cell including its icon (for overlap tests).
func spill_cell_bounds(cell: Control) -> Rect2:
	if cell == null or not is_instance_valid(cell):
		return Rect2()
	var r := Rect2(cell.position, cell.size)
	var icon: Control = cell.get_node_or_null("Icon") as Control
	if icon != null:
		r = r.merge(Rect2(cell.position + icon.position, icon.size))
	var star: Control = cell.get_node_or_null("NewStar") as Control
	if star != null:
		r = r.merge(Rect2(cell.position + star.position, star.size))
	return r


func _build_satchel_floor_grid(rows: Array) -> void:
	_loot_grid = Control.new()
	_loot_grid.name = "SatchelFloorGrid"
	_loot_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loot_grid.z_index = 12
	_loot_host.add_child(_loot_grid)
	var n: int = rows.size()
	var lay: Dictionary = _spill_layout_for(n)
	var cell_px: float = float(lay["cell"])
	var gap_px: float = float(lay["gap"])
	var item_px: float = float(lay["item"])
	var origin: Vector2 = lay["origin"] as Vector2
	var cols: int = int(lay["cols"])
	var positions: Array = MODEL.satchel_grid_positions(n, cell_px, cols, gap_px)
	var cell_tex: Texture2D = KIT.ui_tex("rope_exit/floor_grid_cell")
	var bleh: Texture2D = KIT.ui_tex("hud/dud_bleh")
	for i in n:
		var row: Dictionary = rows[i]
		var dud: bool = bool(row.get("is_dud", false))
		var local: Vector2 = positions[i] if i < positions.size() else Vector2.ZERO
		var cell := Control.new()
		cell.name = "Spill_%d" % i
		cell.position = origin + local
		cell.size = Vector2(cell_px, cell_px)
		cell.mouse_filter = Control.MOUSE_FILTER_STOP
		cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		cell.set_meta("is_dud", dud)
		if dud:
			## Dark muted slate/plum tile + dashed border — separate dud category.
			var dud_pad := Panel.new()
			dud_pad.name = "DudPad"
			dud_pad.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
			dud_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color("2a2430")
			sb.border_color = Color(0, 0, 0, 0)
			sb.set_border_width_all(0)
			sb.set_corner_radius_all(6)
			sb.draw_center = true
			dud_pad.add_theme_stylebox_override("panel", sb)
			cell.add_child(dud_pad)
			var dash := _DudDashBorder.new()
			dash.name = "DudDash"
			dash.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
			dash.mouse_filter = Control.MOUSE_FILTER_IGNORE
			dash.z_index = 1
			cell.add_child(dash)
		elif cell_tex != null:
			var pad := TextureRect.new()
			pad.name = "CellPad"
			pad.texture = cell_tex
			pad.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			pad.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pad.stretch_mode = TextureRect.STRETCH_SCALE
			pad.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
			pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cell.add_child(pad)
		## Item sits inside the tile (bottom-aligned). No overhang above the cell into the portal.
		var spr := TextureRect.new()
		spr.name = "Icon"
		spr.texture = row.get("tex", null)
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var icon_y: float = maxf(0.0, cell_px - item_px - 4.0)
		spr.position = Vector2((cell_px - item_px) * 0.5, icon_y)
		spr.size = Vector2(item_px, item_px)
		spr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if dud:
			spr.modulate = Color(0.78, 0.74, 0.82, 1.0)
		cell.add_child(spr)
		if dud:
			_add_dud_bleh(cell, bleh, Vector2(4.0, 4.0))
		## Tokens/curses never get is_new from main; keep this guard anyway.
		if bool(row.get("is_new", false)) and not dud:
			var star_at := Vector2(cell_px - UNIQUE_STAR.x + 8.0, -20.0)
			## Keep the star from climbing into the portal when the cell is already at the foot.
			if cell.position.y + star_at.y < PORTAL_FOOT_Y:
				star_at.y = PORTAL_FOOT_Y - cell.position.y
			_add_gold_star(cell, star_at)
			_new_tips.append(cell.position + Vector2(cell_px * 0.5, star_at.y))
		## Grandpa's Will first-time value tag (+N Will home) on unpaid finds.
		var will_pts: int = int(row.get("will_pts", 0))
		var will_mode: String = str(row.get("will_mode", ""))
		if will_pts > 0 and not dud:
			_add_will_tag(cell, will_pts, will_mode, cell_px)
		cell.set_meta("uid", int(row.get("uid", -1)))
		cell.set_meta("will_pts", will_pts)
		cell.set_meta("will_mode", will_mode)
		var cid := str(row.get("id", ""))
		var tip_name := str(row.get("name", cid))
		cell.mouse_entered.connect(_on_loot_icon_hover.bind(cid, tip_name, cell))
		cell.mouse_exited.connect(_on_loot_icon_unhover)
		_loot_grid.add_child(cell)
		_loot_tips.append(cell.position + Vector2(cell_px * 0.5, -20.0))


func _add_dud_bleh(parent: Control, bleh: Texture2D, at: Vector2) -> void:
	var badge := TextureRect.new()
	badge.name = "DudBleh"
	badge.texture = bleh
	badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.position = at
	badge.size = Vector2(18, 18)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.z_index = 3
	if badge.texture == null:
		var lab := Label.new()
		lab.name = "DudBleh"
		lab.text = ":("
		lab.add_theme_font_size_override("font_size", 12)
		lab.add_theme_color_override("font_color", Color("9aa0a8"))
		lab.position = at
		lab.size = Vector2(20, 16)
		lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lab.z_index = 3
		parent.add_child(lab)
		return
	parent.add_child(badge)


## Compact +N Will badge inside the cell — Rest Area only, Will-on unpaid finds.
## Kept short so tags never spill into neighboring cells (any haul size).
func _add_will_tag(parent: Control, pts: int, mode: String, cell_px: float) -> void:
	if pts <= 0 or parent == null:
		return
	var lab := Label.new()
	lab.name = "WillTag"
	## Badge is only the number; hover shows the full Will home / soup line.
	var key := "rest.will.tag_half" if mode == "half" else "rest.will.tag"
	lab.text = KIT.fill_text(key, {"n": pts})
	if lab.text.strip_edges() == "" or lab.text.find("{n}") >= 0 or lab.text.length() > 6:
		lab.text = "+%d" % pts
	lab.add_theme_font_size_override("font_size", 11)
	lab.add_theme_color_override("font_color", Color("ffd84a"))
	lab.add_theme_color_override("font_outline_color", Color("1c120c"))
	lab.add_theme_constant_override("outline_size", 3)
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.clip_text = true
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lab.z_index = 3
	## Sit on the tile floor, inside the cell width — never below/beside neighbors.
	var tag_h: float = 16.0
	lab.position = Vector2(1.0, maxf(0.0, cell_px - tag_h - 1.0))
	lab.size = Vector2(maxf(12.0, cell_px - 2.0), tag_h)
	parent.add_child(lab)


func _add_gold_star(parent: Control, at: Vector2) -> void:
	var star := TextureRect.new()
	star.name = "NewStar"
	## Prefer hud/new_star (28×28); fall back to unique_star.
	var star_tex: Texture2D = KIT.ui_tex("hud/new_star")
	if star_tex == null:
		star_tex = KIT.ui_tex("trophy_board/unique_star")
	star.texture = star_tex
	star.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	star.stretch_mode = TextureRect.STRETCH_SCALE
	star.position = at
	star.size = UNIQUE_STAR
	star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	star.z_index = 2
	if star.texture == null:
		## Fallback only if art missing — never show Tier/ATK.
		var lab := Label.new()
		lab.name = "NewStar"
		lab.text = "*"
		lab.add_theme_font_size_override("font_size", 18)
		lab.add_theme_color_override("font_color", Color("ffd84a"))
		lab.position = at
		lab.size = Vector2(16, 16)
		lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lab.z_index = 2
		parent.add_child(lab)
		return
	parent.add_child(star)


func _on_loot_icon_hover(card_id: String, tip_name: String, cell: Control) -> void:
	## Wave 2 Batch D: standard in-game item callout above the cell (not journal).
	var uid: int = int(cell.get_meta("uid", -1)) if cell != null else -1
	if card_id != "":
		floor_item_hovered.emit(card_id, uid, cell)
		return
	if tip_name != "":
		_show_exit_tip_plain(tip_name, cell)


func _on_loot_icon_unhover() -> void:
	floor_item_unhovered.emit()
	_hide_exit_tip()


func _show_exit_tip_plain(plain: String, hit: Control) -> void:
	if _hover_tip == null or hit == null:
		return
	_tip_look(false)
	_hover_tip.set_plain(plain)
	_hover_tip_hit = hit
	_place_hover_tip(hit)
	_hover_tip.visible = true


func set_chrome_visible(on: bool) -> void:
	for n in _chrome:
		if n:
			n.visible = on
	# Campaign chips are NOT in _chrome — set_chrome_visible used to force them
	# on with the raw `{biome}` / `{n}` templates from construction. Only show
	# after _refresh_chips fills the vars (sack peek close calls this too).
	if _chain:
		_chain.visible = on and not _chain.stops.is_empty()
	if on:
		_sync_head()
		_refresh_chips()
	else:
		if _chip_biome:
			_chip_biome.visible = false
		if _chip_count:
			_chip_count.visible = false


func _on_climb() -> void:
	if _interrupt_open or _busy or _endless:
		return
	## Everything went in the pot and the pot paid for it: no turning back now.
	## Blocked-portal auto-soup is the exception — those leftovers still come home.
	if _soup_blocks_climb():
		KIT.cue(cabin.sfx if cabin else null, &"cabin.locked")
		return
	_do_climb()


func _soup_blocks_climb() -> bool:
	var host = get_parent()
	if host == null:
		return false
	if host.has_method("soup_blocks_climb"):
		return bool(host.soup_blocks_climb())
	return host.has_method("soup_done") and bool(host.soup_done())


## Pot already cooked this rest (normal soup or blocked-portal auto-soup).
func _soup_fed() -> bool:
	var host = get_parent()
	return host != null and host.has_method("soup_done") and bool(host.soup_done())


## Busy with a walk, a climb or a line of Nib's.
func is_busy() -> bool:
	return _busy or _interrupt_open


## Nib is talking in this room.
func lesson_open() -> bool:
	## Still fading counts: a line started now would be hidden by the last one closing.
	return _dialog != null and _dialog.visible


func item_tex(it: Dictionary) -> Texture2D:
	var host = get_parent()
	if host != null and host.has_method("_item_icon_tex"):
		return host._item_icon_tex(it, str(it.get("card_id", "")))
	return null


func _on_deeper() -> void:
	if _interrupt_open or _busy:
		return
	if _campaign_mode and not _can_push:
		## Shut arch: fizzle + shake, then Nib says what opens it.
		_fizzle_dead_portal()
		var main_scene = get_parent()
		if main_scene != null and main_scene.has_method("will_dead_portal"):
			main_scene.will_dead_portal()
		return
	## Everything goes in the soup pot before anyone walks through.
	var host = get_parent()
	if host != null and host.has_method("soup_on_portal_click") and not bool(host.soup_on_portal_click()):
		return
	_do_deeper()


## --- Pinned map ------------------------------------------------------------

func _build_pinned_map() -> void:
	var r := _layout_rect("MapPinned", MAP_PINNED)
	_map_pinned = TextureRect.new()
	_map_pinned.name = "MapPinned"
	_map_pinned.texture = KIT.ui_tex("map/map_close_v2.png")
	_map_pinned.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_map_pinned.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_pinned.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_map_pinned.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_pinned.position = r.position
	_map_pinned.size = r.size
	_map_pinned.pivot_offset = r.size * 0.5
	_map_pinned.rotation = deg_to_rad(-3.0)
	_map_pinned.z_index = 2
	_map_pinned.visible = false
	add_child(_map_pinned)
	## Brass pin so it reads as hung on the wall, not floating UI.
	var pin := ColorRect.new()
	pin.name = "Pin"
	pin.color = Color("c9a227")
	pin.size = Vector2(10, 10)
	pin.position = Vector2(r.size.x * 0.5 - 5.0, 2.0)
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_pinned.add_child(pin)
	_map_hit = _make_hit("MapHit", r, 4, _set_map_hot, _on_map_click)
	_map_hit.visible = false


func _set_pinned_map_visible(on: bool) -> void:
	if _map_pinned:
		_map_pinned.visible = on
	if _map_hit:
		_map_hit.visible = on


func _set_map_hot(on: bool, hit: Control = null) -> void:
	if _map_pinned:
		_map_pinned.modulate = HOT_MOD if on else HOT_IDLE
		_map_pinned.scale = Vector2.ONE * (1.04 if on else 1.0)
	if on:
		KIT.cue(cabin.sfx if cabin else null, &"cabin.hover")
		_show_exit_tip("rope.map", "rope.map.sub", {}, hit)
	elif hit == null or hit == _hover_tip_hit:
		_hide_exit_tip()


func _on_map_click() -> void:
	if _input_blocked():
		return
	KIT.cue(cabin.sfx if cabin else null, &"cabin.map_pin")
	map_pressed.emit()


## Current floor haul cells for these item uids (cells are rebuilt on every room refresh).
func _haul_cells_for(uids: Array) -> Array:
	var out: Array = []
	if _loot_grid == null or not is_instance_valid(_loot_grid):
		return out
	for c in _loot_grid.get_children():
		if c is Control and not c.is_queued_for_deletion() and uids.has(int(c.get_meta("uid", -1))):
			out.append(c)
	return out


func _input_blocked() -> bool:
	return input_blocker.is_valid() and bool(input_blocker.call())


func _build_chrome() -> void:
	var band_el: Dictionary = KIT.layout_el(_lay, "TitleBand")
	_title_band = ColorRect.new()
	var band_col := KIT.SCRIM
	band_col.a = 0.6
	_title_band.color = band_col
	_title_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	KIT.apply_rect(_title_band, KIT.rect_px(band_el.get("rect", [0, 32, 1680, 128])), int(band_el.get("z", 5)))
	add_child(_title_band)
	_chrome.append(_title_band)
	var head_el: Dictionary = KIT.layout_el(_lay, "Headline")
	var ht: Dictionary = head_el.get("text", {})
	_headline = KIT.fit_label(
		"rope.cleared",
		KIT.rect_px(head_el.get("rect", [240, 44, 1200, 56])),
		int(ht.get("font_max", 48)),
		int(ht.get("font_min", 28)),
		int(ht.get("max_lines", 2)),
		KIT.TITLE_CREAM,
		HORIZONTAL_ALIGNMENT_CENTER,
		VERTICAL_ALIGNMENT_CENTER,
		int(head_el.get("z", 10))
	)
	add_child(_headline)
	_chrome.append(_headline)
	var sub_el: Dictionary = KIT.layout_el(_lay, "Sub")
	var st: Dictionary = sub_el.get("text", {})
	_sub = KIT.fit_label(
		"rope.sub",
		KIT.rect_px(sub_el.get("rect", [240, 104, 1200, 40])),
		int(st.get("font_max", 32)),
		int(st.get("font_min", 20)),
		int(st.get("max_lines", 2)),
		Color("e2d0b0"),
		HORIZONTAL_ALIGNMENT_CENTER,
		VERTICAL_ALIGNMENT_CENTER,
		int(sub_el.get("z", 10))
	)
	add_child(_sub)
	_chrome.append(_sub)
	# Empty copy key at build — do not bake `{biome}` / `{n}` templates into the
	# label. Visibility + filled set_copy live only in _refresh_chips (not _chrome).
	_chip_biome = KIT.fit_label(
		"",
		Rect2(1200, 40, 420, 32),
		22,
		14,
		1,
		Color("e2d0b0"),
		HORIZONTAL_ALIGNMENT_RIGHT,
		VERTICAL_ALIGNMENT_CENTER,
		12
	)
	_chip_biome.visible = false
	add_child(_chip_biome)
	_chip_count = KIT.fit_label(
		"",
		Rect2(1200, 72, 420, 36),
		28,
		18,
		1,
		Color("ffd84a"),
		HORIZONTAL_ALIGNMENT_RIGHT,
		VERTICAL_ALIGNMENT_CENTER,
		12
	)
	_chip_count.visible = false
	add_child(_chip_count)
	## Thin-out lock (2026-12-22): wall joke / exit plaques stay off until the matching
	## prop is hovered or focused. They are not in `_chrome`, so set_chrome_visible
	## cannot flash them back on. Boss preview remains the one permanent wall board.
	_sign = _hang_sign("rope.sign", EXIT_SIGN, 26)
	_soup_sign = _hang_sign("soup.sign", SOUP_SIGN, 24)
	## The sign now hangs lower (the Hearts and Moves board took its old wall), down where
	## the spoon sticks out of the pot: it hangs in front of the pot so no word is covered.
	_soup_sign.z_index = 16
	(_soup_sign.get_meta("lab") as CanvasItem).z_index = 16
	# Option A: Climb/Delve chrome planks removed. Hotspots on ladder + gate drive exits.
	_peek_btn = null


## A wooden sign with one line of copy. Returns the board (starts hidden).
func _hang_sign(key: String, r: Rect2, font_px: int) -> NinePatchRect:
	var board: NinePatchRect = KIT.ui_nine("rope/rope_sign_9.png", 24, 24, 24, 28)
	KIT.apply_rect(board, r, 5)
	board.visible = false
	add_child(board)
	var lab: FitLabelBox = KIT.fit_label(
		key, Rect2(r.position + Vector2(20, 18), r.size - Vector2(40, 40)), font_px, 20, 5,
		KIT.INK, HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER, 10
	)
	lab.visible = false
	add_child(lab)
	board.set_meta("lab", lab)
	return board


## Endless clears the arm so the exit plaque never reveals. Campaign arms it for hover.
func _set_exit_sign_visible(on: bool) -> void:
	_exit_sign_armed = on
	if not on:
		_reveal_exit_sign(false)


## Show / hide Grandpa's Emergency Exit plaque (ladder hover/focus).
func _reveal_exit_sign(on: bool) -> void:
	if _sign == null:
		return
	var show := on and _exit_sign_armed
	_sign.visible = show
	var lab: Control = _sign.get_meta("lab") as Control
	if lab:
		lab.visible = show


## Show / hide the soup-pot joke plaque (pot hover/focus). Called from soup_pot.
## `line` says how the pot stands right now, so there is one board to read and not three.
func _reveal_soup_sign(on: bool, line: String = "") -> void:
	if _soup_sign == null:
		return
	if on:
		var words: FitLabelBox = _soup_sign.get_meta("lab") as FitLabelBox
		if words:
			words.set_plain(KIT.copy_text("soup.sign") + ("" if line == "" else "\n" + KIT.copy_text(line)))
	_soup_sign.visible = on
	var lab: Control = _soup_sign.get_meta("lab") as Control
	if lab:
		lab.visible = on


## Wall plaques currently visible (for thin-out selftests). Excludes the room header.
func permanent_wall_boards_visible() -> Array:
	var out: Array = []
	if _sign != null and _sign.visible:
		out.append("exit_sign")
	if _soup_sign != null and _soup_sign.visible:
		out.append("soup_sign")
	if soup != null:
		var vitals_on := false
		if soup.get("_vitals") != null and bool(soup._vitals.visible):
			vitals_on = true
		if vitals_on:
			out.append("vitals")
		if soup.get("_bosses") != null and bool(soup._bosses.visible):
			out.append("bosses")
	return out


const TIP_FONT := 24


func _build_hover_tip() -> void:
	# Same parchment look as cabin hover tags / map tip. Title + body as two lines.
	## TextLegibility floors: tip body stays at least FLOOR_BODY; title at FLOOR_MAP_TIP.
	const LEG := preload("res://scripts/ui/text_legibility.gd")
	_hover_tip = KIT.fit_label(
		"",
		Rect2(0, 0, 360, 72),
		maxi(24, LEG.FLOOR_MAP_TIP),
		maxi(18, LEG.FLOOR_BODY),
		5,
		LEG.DARK_INK,
		HORIZONTAL_ALIGNMENT_CENTER,
		VERTICAL_ALIGNMENT_CENTER,
		40
	)
	_hover_tip.grow_tall = true
	_hover_tip.show_frame = true
	_hover_tip.frame_texture = KIT.load_tex("ui/tooltip_parchment_9.png")
	_hover_tip.patch_margin_left = 32
	_hover_tip.patch_margin_right = 32
	_hover_tip.patch_margin_top = 16
	_hover_tip.patch_margin_bottom = 16
	_hover_tip.padding = 8
	_hover_tip.grow_to_text = true
	_hover_tip.max_width = 480
	_hover_tip.visible = false
	_hover_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hover_tip)


func _show_exit_tip(title_key: String, body_key: String, vars: Dictionary, hit: Control) -> void:
	if _hover_tip == null or hit == null:
		return
	var title: String = KIT.fill_text(title_key, vars) if vars.size() > 0 else KIT.copy_text(title_key)
	var body: String = KIT.fill_text(body_key, vars) if vars.size() > 0 else KIT.copy_text(body_key)
	if title == "" and body == "":
		return
	var plain: String = title if body == "" else ("%s\n%s" % [title, body] if title != "" else body)
	_tip_look(hit == _gate_hit)
	_hover_tip.set_plain(plain)
	_hover_tip_hit = hit
	_place_hover_tip(hit)
	_hover_tip.visible = true


## The portal's tag is small and see-through: the swirl behind it is the thing to look at.
func _tip_look(small: bool) -> void:
	_hover_tip.max_font_size = 20 if small else TIP_FONT
	_hover_tip.min_font_size = 16 if small else 18
	_hover_tip.max_width = 236.0 if small else 480.0
	_hover_tip.patch_margin_left = 16 if small else 32
	_hover_tip.patch_margin_right = 16 if small else 32
	_hover_tip.patch_margin_top = 12 if small else 16
	_hover_tip.patch_margin_bottom = 12 if small else 16
	_hover_tip.self_modulate.a = 0.72 if small else 1.0


func _place_hover_tip(hit: Control) -> void:
	if _hover_tip == null or hit == null:
		return
	if _hover_tip.has_method("fit"):
		_hover_tip.fit()
	var g: Rect2 = hit.get_global_rect()
	var tip_sz: Vector2 = _hover_tip.size
	if tip_sz.x <= 1.0 or tip_sz.y <= 1.0:
		tip_sz = Vector2(360, 72)
	if hit == _gate_hit:
		## Low in the opening, under the glow and clear of the Bosses' names.
		var hole := _layout_rect("GateAperture", GATE_APERTURE)
		_hover_tip.global_position = Vector2(hole.get_center().x - tip_sz.x * 0.5, hole.position.y + 28.0).round()
		return
	var x: float = g.position.x + g.size.x * 0.5 - tip_sz.x * 0.5
	x = clampf(x, 8.0, 1680.0 - tip_sz.x - 8.0)
	var above_y: float = g.position.y - tip_sz.y - 8.0
	var y: float = above_y
	if above_y < 8.0:
		## The ladder fills the room top to bottom: stand beside it.
		x = minf(g.end.x + 8.0, 1680.0 - tip_sz.x - 8.0)
		y = clampf(g.get_center().y, 8.0, 1040.0 - tip_sz.y - 8.0)
	## Never cover the Bosses' names: hang inside the portal instead.
	if soup != null and soup._bosses != null and soup._bosses.visible:
		var names := Rect2(soup._bosses.global_position, soup._bosses._panel.size)
		if names.intersects(Rect2(Vector2(x, y), tip_sz)):
			y = maxf(names.end.y + 8.0, g.position.y + 72.0)
	_hover_tip.global_position = Vector2(x, y)


func _hide_exit_tip() -> void:
	_hover_tip_hit = null
	if _hover_tip:
		_hover_tip.visible = false


func _build_hotspots() -> void:
	# Climb = rope ladder (skylight shaft). Delve = floor gate.
	_hatch_hit = _make_hit(
		"LadderHit",
		_layout_rect("Ladder.Hit", LADDER_HIT),
		int(KIT.layout_el(_lay, "Ladder.Hit").get("z", 2)),
		_set_climb_hot,
		_on_climb
	)
	_gate_hit = _make_hit(
		"GateHit",
		_layout_rect("Gate.Hit", GATE_PLATE),
		int(KIT.layout_el(_lay, "Gate.Hit").get("z", 2)),
		_set_delve_hot,
		_on_deeper
	)


func _make_hit(node_name: String, r: Rect2, z: int, hover: Callable, action: Callable) -> Control:
	var hit := Control.new()
	hit.name = node_name
	KIT.apply_rect(hit, r, z)
	hit.mouse_filter = Control.MOUSE_FILTER_STOP
	hit.focus_mode = Control.FOCUS_ALL
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hit.mouse_entered.connect(func() -> void:
		hover.call(true, hit)
	)
	hit.mouse_exited.connect(func() -> void:
		## Keep tip/sign up when the pointer leaves but keyboard focus stays here.
		if not hit.has_focus():
			hover.call(false, hit)
	)
	hit.focus_entered.connect(func() -> void:
		hover.call(true, hit)
	)
	hit.focus_exited.connect(func() -> void:
		## Keep tip/sign up when focus leaves but the pointer is still over the hit.
		if not hit.get_global_rect().has_point(hit.get_global_mouse_position()):
			hover.call(false, hit)
	)
	hit.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and not _busy and not _interrupt_open:
			if _input_blocked():
				return
			_hide_exit_tip()
			_reveal_exit_sign(false)
			action.call()
	)
	add_child(hit)
	return hit


## campaign chips + banner. push_interrupt: Nib on gate hover when this cabinet is under quota.
## chip: {biome, n, quota, projected, show_proj, next, next_id, show_next}.
## next_id (b1–b5) drives the GatePortal spiral; empty → dim sealed.
## can_push: whether deeper is allowed.
## endless: no ladder home, the portal is the only door.
## In-run extract lesson (Spin). Blocks Leave advance until dismissed.
func say_lesson(keys: Array, vars: Dictionary = {}) -> void:
	if _dialog == null or keys.is_empty():
		return
	_hide_exit_tip()
	_dialog.say(keys, [], vars)
	## Gone however it went: read to the end, or cut off by giving up the run. `finished`
	## never comes in the second case, and whoever waits here would wait for good.
	var line := ""
	while is_inside_tree() and lesson_open():
		if _dialog.line_key() != line:
			line = _dialog.line_key()
			_point_for(line)
		await get_tree().process_frame
	_hide_haul_pointers()


## Arrows down onto whatever this line is about.
func _point_for(line: String) -> void:
	var tips: Array = []
	match str(POINT_AT.get(line, "")):
		"haul":
			tips = _new_tips if not _new_tips.is_empty() else _loot_tips
		"pot":
			tips = [Vector2(532, 560)]
		"vitals":
			## From below: the board hangs on top of the soup pot.
			if soup != null:
				_haul_pointers.show_at([Vector2(soup.VITALS.get_center().x, soup.VITALS.end.y + 28.0)], true)
				return
		"ladder":
			tips = [Vector2(LADDER_PLATE.get_center().x, 520)]
		"gate":
			tips = [Vector2(GATE_APERTURE.get_center().x, 560)]
	if _haul_pointers:
		_haul_pointers.show_at(tips)


func _hide_haul_pointers() -> void:
	if _haul_pointers:
		_haul_pointers.hide_pointers()


func apply_exit_mode(campaign: bool, can_push: bool, push_interrupt: bool = false, chip: Dictionary = {}, endless: bool = false) -> void:
	_campaign_mode = campaign
	_endless = endless
	if _ladder:
		_ladder.visible = not endless
	_set_exit_sign_visible(not endless)
	_can_push = (not campaign) or can_push
	## Nib never blocks progress. Keep the flag for tests, but do not fire a blocking interrupt.
	_push_interrupt = false
	_interrupt_fired = false
	## Endless has no cabinet to fill: just say which dungeon was cleared.
	_chip_biome_name = "" if endless else str(chip.get("biome", ""))
	_chip_n = int(chip.get("n", 0))
	_chip_hidden = bool(chip.get("hidden", false))
	_next_area = str(chip.get("next_area", ""))
	_chip_quota = int(chip.get("quota", 5))
	_push_block_key = str(chip.get("push_block_key", ""))
	if _push_block_key == "":
		## Will-on chip already cleared haul_line; never fall back to lever copy.
		if _chip_hidden:
			_push_block_key = "nib.push_block.will" if _chip_n >= _chip_quota else "nib.push_block.1"
		else:
			_push_block_key = "nib.push_block.lever" if _chip_n >= _chip_quota else "nib.push_block.1"
	_chip_show_proj = bool(chip.get("show_proj", false))
	_next_name = str(chip.get("next", ""))
	_next_biome_id = str(chip.get("next_id", "")).strip_edges()
	_haul_line = "" if endless else str(chip.get("haul_line", ""))
	_will_haul_pts = int(chip.get("will_haul_pts", 0))
	_portal_alive = bool(chip.get("portal_alive", _can_push))
	_set_arch_lights(0)
	set_biome_sign(_next_name if _portal_alive else "", _next_biome_id if _portal_alive else "")
	if _gate_portal:
		if _gate_portal.has_method("set_next_biome"):
			# Palette for alive swirl; dead portal still learns the next id for later.
			_gate_portal.set_next_biome(_next_biome_id if campaign else "")
		if _gate_portal.has_method("set_alive"):
			_gate_portal.set_alive(campaign and _portal_alive and _next_biome_id != "")
	## Option A: soft biome-wax wash on the wood gate when the portal is awake.
	_apply_gate_storybook_tint()
	if _chain:
		_chain.show_chain(chip.get("chain", []) if campaign and not endless else [])
	_shut_key = str(chip.get("shut_key", "rope.shut.sub"))
	_apply_banner()
	_apply_sub_line()
	## Pinned map only means something in the campaign (it shows the next bosses).
	_set_pinned_map_visible(campaign)
	# Climb/Delve planks gone — diegetic ladder + gate hotspots always drive both doors.
	if _gate_hit:
		_gate_hit.visible = true
	if _hatch_hit:
		_hatch_hit.visible = not endless
	if _hole:
		_hole.visible = _legacy_decor_visible
	if _hole_glow:
		_hole_glow.visible = _legacy_decor_visible and _hole_glow.sprite_frames != null and _hole_glow.sprite_frames.get_frame_count("g") > 0
	_refresh_chips()
	## Silence unused push_interrupt so callers stay compatible.
	if push_interrupt:
		pass


## Fill campaign chip / next-carry copy with vars, then show. Never show raw `{biome}` / `{n}`.
func _refresh_chips() -> void:
	var show_chip := _campaign_mode and _chip_biome_name != "" and not _chip_hidden
	if _chip_biome:
		if show_chip:
			_chip_biome.set_copy("rope.campaign.chip_biome", {"biome": _chip_biome_name})
		_chip_biome.visible = show_chip
	if _chip_count:
		if show_chip:
			if _chip_show_proj:
				_chip_count.set_copy("extract.case_proj", {"n": _chip_n})
			else:
				_chip_count.set_copy("rope.campaign.chip_count", {"n": _chip_n})
		_chip_count.visible = show_chip


func _set_climb_hot(on: bool, hit: Control = null) -> void:
	if _interrupt_open:
		return
	if _ladder and _ladder.sprite_frames:
		_ladder.sprite_frames.set_animation_speed("l", LADDER_HOT_FPS if on else LADDER_IDLE_FPS)
		_ladder.modulate = HOT_MOD if on else HOT_IDLE
	if _ladder_hover:
		_ladder_hover.visible = on
		_ladder_hover.modulate = HOT_MOD if on else HOT_IDLE
	_set_ladder_sway(on)
	## Emergency Exit plaque rides the ladder hover/focus — off when the pointer leaves.
	_reveal_exit_sign(on)
	if on:
		KIT.cue(cabin.sfx if cabin else null, &"cabin.hover")
		KIT.cue(cabin.sfx if cabin else null, &"amb.rope_creak")
		if _soup_blocks_climb():
			_show_exit_tip("rope.home", "rope.home.too_late", {}, hit)
		elif _will_haul_pts > 0:
			var will_line: String = KIT.fill_text("rest.will.haul", {"n": _will_haul_pts})
			if will_line.strip_edges() == "" or will_line.find("{n}") >= 0:
				will_line = "Climb home: +%d Will from new unused finds. Soup / go deeper: those points stay behind." % _will_haul_pts
			_show_exit_tip_plain("%s\n%s\n%s" % [KIT.copy_text("rope.home"), KIT.copy_text("rope.home.sub"), will_line], hit)
		elif _haul_line != "":
			_show_exit_tip_plain("%s\n%s\n%s" % [KIT.copy_text("rope.home"), KIT.copy_text("rope.home.sub"), _haul_line], hit)
		else:
			_show_exit_tip("rope.home", "rope.home.sub", {}, hit)
	elif hit == null or hit == _hover_tip_hit:
		_hide_exit_tip()


func _kill_climb_hot_tw() -> void:
	if _climb_hot_tw and _climb_hot_tw.is_valid():
		_climb_hot_tw.kill()
	_climb_hot_tw = null


func _set_ladder_sway(on: bool) -> void:
	_kill_climb_hot_tw()
	if _ladder == null:
		return
	_ladder.position = _ladder_rest
	if _ladder_hover:
		_ladder_hover.position = _ladder_rest
	if not on:
		return
	# Slight idle sway while hovered — reads as rope, not a rigid prop.
	_climb_hot_tw = create_tween()
	_climb_hot_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_climb_hot_tw.set_loops()
	_climb_hot_tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_climb_hot_tw.tween_property(_ladder, "position:x", _ladder_rest.x + 3.0, 0.18)
	if _ladder_hover:
		_climb_hot_tw.parallel().tween_property(_ladder_hover, "position:x", _ladder_rest.x + 3.0, 0.18)
	_climb_hot_tw.tween_property(_ladder, "position:x", _ladder_rest.x - 3.0, 0.36)
	if _ladder_hover:
		_climb_hot_tw.parallel().tween_property(_ladder_hover, "position:x", _ladder_rest.x - 3.0, 0.36)
	_climb_hot_tw.tween_property(_ladder, "position:x", _ladder_rest.x, 0.18)
	if _ladder_hover:
		_climb_hot_tw.parallel().tween_property(_ladder_hover, "position:x", _ladder_rest.x, 0.18)


func _set_delve_hot(on: bool, hit: Control = null) -> void:
	if _interrupt_open:
		return
	if _legacy_decor_visible:
		_hole.texture = KIT.load_tex("overlays/deeper_hole_hover.png" if on else "overlays/deeper_hole_idle.png")
		if _hole_glow:
			_hole_glow.visible = not on and _hole_glow.sprite_frames != null and _hole_glow.sprite_frames.get_frame_count("g") > 0
			if _hole_glow.visible and not _hole_glow.is_playing():
				_hole_glow.play("g")
	if _gate_frame:
		_gate_frame.modulate = HOT_MOD if on else _gate_idle_modulate()
	## Only heat the swirl when the portal is alive.
	if _gate_portal and _gate_portal.has_method("set_hot") and _portal_alive:
		_gate_portal.set_hot(on)
	if on:
		KIT.cue(cabin.sfx if cabin else null, &"cabin.hover")
		if _portal_alive:
			# Spin-locked Delve strings. {n} = next dungeon = cleared + 1.
			if _will_haul_pts > 0:
				var soup_line: String = KIT.fill_text("rest.will.soup", {"n": _will_haul_pts})
				if soup_line.strip_edges() == "" or soup_line.find("{n}") >= 0:
					soup_line = "Soup / go deeper: unused finds that still pay Will (+%d total) will not count until you climb home instead." % _will_haul_pts
				var next_body: String = KIT.fill_text("rope.next.fed" if _soup_fed() else "rope.next.sub", {"n": _cleared + 1})
				_show_exit_tip_plain("%s\n%s\n%s" % [KIT.copy_text("rope.next"), next_body, soup_line], hit)
			else:
				_show_exit_tip("rope.next", "rope.next.fed" if _soup_fed() else "rope.next.sub", {"n": _cleared + 1}, hit)
		else:
			_show_exit_tip("rope.shut", _shut_key, {"area": _next_area if _next_area != "" else KIT.copy_text("rope.shut.below")}, hit)
	elif hit == null or hit == _hover_tip_hit:
		_hide_exit_tip()


## Dead portal click: dull fizzle + short arch shake. No text. Never blocks.
func _fizzle_dead_portal() -> void:
	var sfx = cabin.sfx if cabin else null
	if sfx != null and sfx.has_method("play_event"):
		## portal.fizzle falls back to cabin.locked sample when mapped.
		if _has_sfx_cue(sfx, "portal.fizzle"):
			sfx.play_event(&"portal.fizzle")
		else:
			sfx.play_event(&"cabin.locked")
	else:
		KIT.cue(sfx, &"cabin.locked")
	_shake_gate(0.2)
	## Observability for selftests.
	set_meta("last_portal_fizzle", true)


func _has_sfx_cue(sfx, id: String) -> bool:
	if sfx == null:
		return false
	if sfx.has_method("has_cue"):
		return bool(sfx.has_cue(StringName(id)))
	var map = sfx.get("_cues") if sfx.get("_cues") != null else null
	if typeof(map) == TYPE_DICTIONARY:
		return (map as Dictionary).has(id)
	return true


func _shake_gate(seconds: float) -> void:
	if _gate_frame == null:
		return
	var reduce := false
	if cabin != null and "reduce_motion" in cabin:
		reduce = bool(cabin.get("reduce_motion"))
	if reduce:
		## Static highlight instead of shake.
		_gate_frame.modulate = Color(0.85, 0.88, 0.95, 1.0)
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_interval(seconds / maxf(0.001, Engine.time_scale))
		tw.tween_callback(func() -> void:
			if is_instance_valid(_gate_frame):
				_gate_frame.modulate = _gate_idle_modulate()
		)
		return
	if _gate_shake_tw != null and _gate_shake_tw.is_valid():
		_gate_shake_tw.kill()
	var origin: Vector2 = _gate_frame.position
	_gate_shake_tw = create_tween()
	_gate_shake_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	var steps := 4
	var step_s := seconds / float(steps)
	for i in steps:
		var amp: float = 4.0 if i % 2 == 0 else -4.0
		_gate_shake_tw.tween_property(_gate_frame, "position:x", origin.x + amp, step_s / maxf(0.001, Engine.time_scale))
	_gate_shake_tw.tween_property(_gate_frame, "position", origin, 0.01)


func _try_push_interrupt() -> void:
	## Retired: Nib never blocks the portal. Kept as a no-op for older callers/tests.
	return


func _show_nib_interrupt() -> void:
	if _nib:
		_nib.visible = true
		_nib.texture = KIT.load_tex("nib/nib_gasp.png")
		_nib.modulate.a = 0.0
		_nib.position = KIT.pt(282, 188)
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(_nib, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_nib, "position:y", KIT.pt(282, 168).y, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func() -> void:
			if _nib:
				_nib.texture = KIT.load_tex("nib/nib_point.png")
		)
	KIT.cue(cabin.sfx if cabin else null, &"speech.nib_gasp")
	if _headline:
		_headline.set_copy("extract.push_block.title")
	if _dialog == null:
		push_home.emit()
		return
	var vars := {
		"biome": _chip_biome_name,
		"n": _chip_n,
		"area": _next_area,
	}
	## Package D: at 5 lights with the lever still unpulled, use the lever line.
	_dialog.say([_push_block_key], ["nib.push_block.yes"], vars)
	var ch: int = await _dialog.finished
	if ch == 0 or ch == -1:
		# Only CTA is Yes; treat empty choice close the same.
		if _nib:
			_nib.texture = KIT.load_tex("nib/nib_talk_f0.png")
		push_home.emit()


func _hide_nib() -> void:
	if _nib:
		_nib.visible = false
		_nib.modulate.a = 0.0


func _do_climb() -> void:
	## Climb C lock (2026-11-03): ladder jiggle → Sprout dissolve → wipe UP.
	## No hero_climb_f0/f1 up-shaft loop.
	_busy = true
	_hide_exit_tip()
	_kill_climb_hot_tw()
	KIT.cue(cabin.sfx if cabin else null, &"cabin.click")
	if _ladder_hover:
		_ladder_hover.visible = false
	if _ladder:
		_ladder.modulate = HOT_IDLE
		_ladder.position = _ladder_rest
		if _ladder.sprite_frames:
			_ladder.sprite_frames.set_animation_speed("l", LADDER_IDLE_FPS)
	# Hero already stands under the shaft (SPROUT_X/Y = old 188,208 feet). Keep the idle loop.
	if _hero:
		_play_sprout_idle()
	# 1) Short ladder jiggle (rope shake).
	KIT.cue(cabin.sfx if cabin else null, &"amb.rope_creak")
	if _ladder:
		var jig := create_tween()
		jig.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		var rest_x: float = _ladder_rest.x
		jig.tween_property(_ladder, "position:x", rest_x + 8.0, 0.05)
		jig.tween_property(_ladder, "position:x", rest_x - 8.0, 0.05)
		jig.tween_property(_ladder, "position:x", rest_x + 6.0, 0.05)
		jig.tween_property(_ladder, "position:x", rest_x - 6.0, 0.05)
		jig.tween_property(_ladder, "position:x", rest_x, 0.05)
		await jig.finished
	# 2) Dissolve Sprout in place (no climb frames).
	KIT.cue(cabin.sfx if cabin else null, &"cabin.rope_climb")
	if _hero:
		var fade := create_tween()
		fade.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		fade.tween_property(_hero, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		await fade.finished
	# 3) Quick vertical wipe UP, then leave.
	# Keep the wipe covering until Main swaps in its own full black cover.
	# hide_exit() here used to drop the wipe for a few frames and flash HUD /
	# Developer Test / dungeon under the transition.
	if _climb_wipe:
		_climb_wipe.visible = true
		_climb_wipe.mouse_filter = Control.MOUSE_FILTER_STOP
		_climb_wipe.modulate = Color(1, 1, 1, 1)
		_climb_wipe.size = Vector2(KIT.ROOM_W, KIT.ROOM_H)
		_climb_wipe.position = Vector2(0, KIT.ROOM_H)
		var wipe := create_tween()
		wipe.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		wipe.tween_property(_climb_wipe, "position:y", 0.0, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		await wipe.finished
	climb.emit()
	## Main hides the exit under its own cover. If nobody handled climb, drop us.
	if visible:
		hide_exit()


func _do_deeper() -> void:
	if _campaign_mode and not _can_push:
		return
	_busy = true
	_hide_exit_tip()
	KIT.cue(cabin.sfx if cabin else null, &"cabin.click")
	## Wave 2 Batch D: side-profile run right, then only slightly back on a right diagonal while fading.
	var hole := _layout_rect("GateAperture", GATE_APERTURE)
	var tall: float = 64.0 * SPROUT_SCALE
	var step := Vector2(hole.get_center().x - tall * 0.5, hole.end.y - tall + 8.0)
	var back := step + Vector2(36.0, -28.0) ## slight right-diagonal back
	_play_sprout_run()
	var tw := create_tween()
	tw.tween_property(_hero, "position", step, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	var tw2 := create_tween()
	if not JuiceUi.reduce_motion_enabled(self):
		tw2.tween_property(_hero, "position", back, 0.38).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw2.parallel().tween_property(_hero, "modulate:a", 0.0, 0.38).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	else:
		tw2.tween_property(_hero, "modulate:a", 0.0, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tw2.finished
	hide_exit()
	deeper.emit()


## Gold arrows onto whatever Nib is talking about. Each tip is where the point lands.
class HaulPointers extends Control:
	const LONG := 56.0
	const INK := Color("100e0c")
	const GOLD := Color("ffd84a")
	var _tips: PackedVector2Array = PackedVector2Array()
	var _up := false
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		z_index = 96
		visible = false

	## up: the arrow stands under its target and points up at it.
	func show_at(tips: Array, up: bool = false) -> void:
		_tips = PackedVector2Array()
		for t in tips:
			if typeof(t) == TYPE_VECTOR2:
				_tips.append(t)
		_up = up
		visible = not _tips.is_empty()
		queue_redraw()

	func hide_pointers() -> void:
		visible = false
		_tips = PackedVector2Array()
		queue_redraw()

	func _process(delta: float) -> void:
		if visible and not JuiceUi.reduce_motion_enabled(self):
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var way: float = 1.0 if _up else -1.0
		for raw in _tips:
			var tip := raw + Vector2(0, way * (6.0 + 8.0 * absf(sin(_t * 4.0))))
			var neck := tip + Vector2(0, way * 24.0)
			var tail := tip + Vector2(0, way * LONG)
			draw_line(tail + Vector2(0, way * 4.0), neck, INK, 20.0)
			draw_colored_polygon(PackedVector2Array([tip - Vector2(0, way * 7.0), neck + Vector2(-26, way * 4.0), neck + Vector2(26, way * 4.0)]), INK)
			draw_line(tail, neck, GOLD, 12.0)
			draw_colored_polygon(PackedVector2Array([tip, neck + Vector2(-18, 0), neck + Vector2(18, 0)]), GOLD)


## Dashed slate rim for token/curse dud tiles on the Rest Area floor.
class _DudDashBorder extends Control:
	const COL := Color("4a4254")
	const DASH := 6.0
	const GAP := 4.0
	const W := 2.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size).grow(-1.0)
		_dash_line(r.position, r.position + Vector2(r.size.x, 0))
		_dash_line(r.position + Vector2(r.size.x, 0), r.end)
		_dash_line(r.end, r.position + Vector2(0, r.size.y))
		_dash_line(r.position + Vector2(0, r.size.y), r.position)

	func _dash_line(a: Vector2, b: Vector2) -> void:
		var delta: Vector2 = b - a
		var length: float = delta.length()
		if length < 1.0:
			return
		var dir: Vector2 = delta / length
		var t: float = 0.0
		while t < length:
			var t2: float = mini(t + DASH, length)
			draw_line(a + dir * t, a + dir * t2, COL, W)
			t = t2 + GAP
