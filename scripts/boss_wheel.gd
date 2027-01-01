extends Control
## Stone wheel. Frameless sprites: Weak/Tough 48 native, Deadly 64 native, both at WHEEL_SPRITE_SCALE (2x → 96 / 128px). B4 name tag + medallion. HP left, ATK right.

signal slice_clicked(index: int)
signal slice_hovered(index: int)
signal slice_right_clicked(index: int)
signal segment_passed(index: int, speed01: float)
## One beat of the blocked-arrow tug: the wheel starts to twist towards `dir`
## and Magneton slingshots it back. main plays the resistance sound on it.
signal magnet_tug(dir: int)
signal atk_ticked(going_up: bool)
signal hp_ticked
signal stat_style_changed(style: int)

const KEY_POINTER := preload("res://scripts/keys/key_pointer.gd")
const AwaitUtil := preload("res://scripts/await_util.gd")
const RANK_COLORS := preload("res://scripts/ui/rank_colors.gd")
const HEARTS := preload("res://scripts/ui/hearts.gd")
const SHOW_STAT_LAYOUT := false

var show_shift: bool = false

const COPY := preload("res://scripts/player_copy.gd")
const FX_RAYS := preload("res://scripts/fx_rays.gd")
const ABILITY_CARD := preload("res://scripts/ui/ability_card.gd")
const FX_BUDGET := preload("res://scripts/combat_fx_budget.gd")
const KEYWORD_TIP := preload("res://scripts/keyword_tip.gd")
const FRAME_METRICS := preload("res://scripts/frame_metrics.gd")
const DUNGEON_ART := preload("res://scripts/dungeon_art.gd")
const FX_ONESHOT := preload("res://scripts/fx_oneshot.gd")
const JUICE := preload("res://scripts/fx/juice_combat.gd")
const BEGGAR_HOLD := preload("res://scripts/fx/beggar_hold.gd")
const CUES := preload("res://scripts/ui/colour_cues.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const INK_ON_DARK := Color("f0e6d8")
const TAG_GOLD := Color("FFD84A")
const SHADOW_COL := Color(0.039, 0.024, 0.016, 0.47)
const OUTLINE_PX := Color("100e0c")
## Medallion beside each name tag: the ability family's icon (audit C11). One table for
## family colour, icon, movement and sound: scripts/fx/ability_families.gd.
const FAMILIES := preload("res://scripts/fx/ability_families.gd")

const SIX := PI / 2.0
const EMPTY_FILL := Color("1c1914")
const STONE := Color("2a231e")
const STONE_DEEP := Color("1c1814")
const RING := Color("c4a574")
const HUB := Color("100e0c")
const HUB_FRAC := 0.34
const HUB_HERO_EDGE := 56.0
## 64px Sprout frames in the hub. Was 1.5 (96px) → Wave 2 1.95 (125px, shifted low)
## → 2.145 (~137px, ~10% over Wave 2) and re-centered on the hub.
const HUB_SPROUT_NATIVE := 64.0
const HUB_SPROUT_SCALE := 2.145
## Display scale of wheel seat art. Deadly seats are 64 native → 128px; Weak/Tough are 48 native → 96px.
## Opaque pixels fill that box (empty canvas padding is ignored by _tex_used when cropping).
const WHEEL_SPRITE_SCALE := 2.0
const WHEEL_SPRITE_MAX := 128.0
const WHEEL_SEAT_NATIVE_WEAK := 48.0
const WHEEL_SEAT_NATIVE_DEADLY := 64.0
## Gold who-ring overlay. Weak/Tough 48n seats use 64n hoop; Deadly 64n seats use 80n hoop.
const WHO_RING_NATIVE_WEAK := 64
const WHO_RING_NATIVE_DEADLY := 80
const WHEEL_FIT_H := 128.0
const WHEEL_FIT_W := 132.0
const WHEEL_SCALE_STEP := 0.25
const MEDAL_PX := 28.0
const BADGE_ICON_PX := 24.0
const TAG_H := 48.0
const TAG_H_CALL := 70.0
const FACE_RIM := Color("e8c36a")
const PLACE_RIM := Color("8dcb8d")
const MARK_GREEN := Color("8FD18F")
const MARK_GREEN_HOT := Color("7BC950")
const BRIBE_RIM := Color("d19a66")
const ATK_COL := Color("e8dcc8")
const ATK_FILL := Color("c45a14")
const ATK_EDGE := Color("f0a040")
const HP_COL := Color("f0e6d8")
const HP_FILL := Color("c4282a")
const DOWN_COL := Color("c45c5c")
const UP_COL := Color("7dba7d")
const SPIN_COL := Color("e8c36a")
# Total spin_to tween length. Nathan 2026-11-19: keep the full 1.56s in-out spin (core feel, >=1 visible lap).
const SPIN_DURATION := 1.56
## Fight speed setting (1, 1.5 or 2). 1 keeps the full SPIN_DURATION. main.gd sets it
## before each Spin; the spin tween ignores Engine.time_scale, so it needs its own knob.
var spin_speed: float = 1.0
## Wedge close after a kill. Was 0.48 s.
const COLLAPSE_DURATION := 0.336
## Slay stamp. Was 0.55 s.
const SLAY_DURATION := 0.38
## Neighbor kills / ended visuals continue once the stamp is readable (~0.2s).
const SLAY_RELEASE := 0.2

var slices: Array = []
var facing_index: int = -1
var selected_index: int = -1
var hover_index: int = -1
var closed_empties: bool = false
var spinning: bool = false
var highlight: String = "none"
var preview: Dictionary = {}
var log_focus: Dictionary = {}
var rot: float = 0.0:
	set(v):
		rot = v
		queue_redraw()

var tex_heart: Texture2D
var tex_poison: Texture2D
var tex_atk: Texture2D
var _atk_variant_cache: Dictionary = {}
var tex_plus: Texture2D
var tex_shield: Texture2D
var tex_heart_full: Texture2D
var tex_heart_empty: Texture2D
var tex_pip_skull_hp: Texture2D
var tex_by_id: Dictionary = {}
var tex_special: Dictionary = {}
var tex_portraits: Dictionary = {}
var tex_wheel_frames: Dictionary = {}
## Picture for an item a monster holds (Beggar's stolen item): main.gd hands in
## `func(item: Dictionary) -> Texture2D`. Without it the plain item art is used.
var held_tex_source: Callable
## Seat index → slash frames, while Straight Shot is adding to Take.
var _seat_slash: Dictionary = {}
var _seat_slash_sig: String = ""
## Pillar 2 hover telegraph: seat portrait aura (does NOT clobber Huntsman slash).
var _hover_tele_seats: Dictionary = {} ## index → Color
var _hover_tele_u: float = 0.0
## Slice 7: item-hover focus — targets pop, non-targets soften. Independent of tele rings.
var _hover_focus_on: bool = false
var _hover_focus_targets: Dictionary = {} ## index → true
const HOVER_FOCUS_POP := 0.42
const HOVER_FOCUS_DIM := 0.58
## Beam in wheel-local space. Drawn under seat numbers and the Take control.
var _shot_polys: Array = []
var _shot_burst: Vector2 = Vector2.ZERO
var _shot_u: float = 0.0
var tex_name_tag: Texture2D
var tex_pointer: Texture2D
var _seat_mark_frames: Dictionary = {} ## "slay"|"block"|"escape" → Array[Texture2D]
var _heart_break_frames: Array = []
var _heart_refill_frames: Array = []
var _heart_slot_fx: Dictionary = {} ## slot int → {kind, t, life}
var _pointer_tick_spr: AnimatedSprite2D
var _art = null
var tex_medals: Dictionary = {}
var _used_cache: Dictionary = {}
var _fit_cache: Dictionary = {}
var _fit_sig: String = ""
## Perf: solved seat layouts keyed by the full fit signature. set_slices() and
## friends clear `_fit_sig` on every refresh; without this memo each refresh
## re-ran the ~270k-sample search (150–350 ms frame on Take / item use / slay).
var _fit_memo: Dictionary = {}
const FIT_MEMO_MAX := 32
var _fit_clearance: Array = []
var _tag_fs: Dictionary = {}
var _ability_cards: Array = []
## Tutorial line about one monster's ability. -1 means hover / facing picks the plate.
var tutorial_pin_slice: int = -1
var _chrome_hover: int = -1
var _mark_hover: bool = false
var _mark_tip: PanelContainer = null
var ability_suppressed: bool = false
## Direction A: hovering a poison/marked pip opens the keyword card and hides that monster's plate.
var pip_hover_active: bool = false
var _pip_hover_id: String = ""
var _pip_hover_index: int = -1
var _pip_hits: Dictionary = {} ## index -> {poison: Rect2, marked: Rect2} in local space
var _pip_ring: TextureRect = null

var _spin_tween: Tween
var _recenter_tween: Tween
var _tick_seg: int = -1
var _tick_last_rot: float = 0.0
var _peak_omega: float = 0.0
var _lift: Dictionary = {}
var _floaters: Array = []
## The small picture of what caused the next floating numbers (an item or a monster).
## main sets it as an item or monster acts; numbers made within the hold carry it.
var _floater_src: Texture2D = null
var _floater_src_until: int = 0
const FLOATER_SRC_HOLD_MS := 1500
const FLOATER_ICON_PX := 24.0
## Floating numbers stay readable this long (seconds) before they finish fading.
const FLOATER_LIFE := 1.6
var _flash: Dictionary = {}
var _burn: Dictionary = {}
var _tex_fire: Texture2D
var _hp_disp: Dictionary = {}
var _hp_punch: Dictionary = {}
var _atk_disp: Dictionary = {}
var _atk_punch: Dictionary = {}
var slay_index: int = -1
var slay_kind: String = "slay"
## Tutorial Golem exit only. Core fights keep the sprite until the seat actually clears.
var fade_escape_sprite: bool = false
var slay_t: float = 0.0:
	set(v):
		slay_t = v
		queue_redraw()
var collapse: float = 0.0:
	set(v):
		collapse = v
		queue_redraw()
## Dungeon-clear resolve: Heavy wood collapse. 0 = intact, 1 = fully crumbled.
## Do NOT reuse collapse/collapse_slice — those are per-kill wedge close.
var fold: float = 0.0:
	set(v):
		fold = clampf(v, 0.0, 1.0)
		queue_redraw()
const FOLD_HINGE := PI * 0.5   # bottom (pointer side), screen-down in Godot
const FOLD_STAGGER := 0.045    # legacy name kept for selftests; wood uses kill order
const FOLD_GHOST_SEATS := 6    # empty wheel collapses delve-seat ghosts
## Heavy wood nest / seat pop / collapse (swap-friendly texture paths).
@export var nest_dust_tex_path: String = "res://assets/fx/wheel/dust_puff_0.png"
@export var wood_crack_outline: Color = Color("100e0c")
@export var wood_crack_inner: Color = Color("3a322b")
const WOOD_COLLAPSE_BASE_S := 1.90
const WOOD_COLLAPSE_MAX_S := 2.20
const WOOD_SHUDDER_S := 0.30
const WOOD_CRACK_GAP_S := 0.12
const WOOD_SINGLE_BEAT_S := 0.15
const WOOD_FALL_S := 1.05
const WOOD_CRACK_GROW_S := 0.25
const WOOD_HUB_DROP_S := 0.32
const SEAT_POP_STAGGER_S := 0.075
const SEAT_POP_DUR_S := 0.20
## Stone-slam intro: seat flies in from outside along its radial dir.
const STONE_SLAM_DIST_PX := 220.0
const WOOD_DUST_DIR := "res://assets/fx/wheel/"
const WOOD_DUST_FALLBACK_F0 := "res://assets/dungeon/home/fx/dust_puff_f0.png"
const WOOD_DUST_FPS := 14.0
const WOOD_BREAK_OUTLINE := Color("100e0c")
const WOOD_CRACK_LIGHT := Color(0.62, 0.54, 0.42, 1.0)
## Nest visual squash/stretch (draw-only — Control rect stays gameplay size).
var nest_visual_scale: Vector2 = Vector2.ONE
var nest_visual_active: bool = false
## Outline-only nest: rim ring + hub (+ Sprout). No wedges / seats.
var nest_outline_only: bool = false
## Telescope-fan intro: draw nothing of the base wheel (overlay owns the look).
var intro_blank: bool = false
## Telescope-fan capture: wedges + rim through the hub, no hub disc / Sprout.
var intro_hubless_draw: bool = false
## Per-seat pop-in 0..1 (1 = fully seated). Empty = no pop anim.
var seat_pop: Dictionary = {}
## Stone-slam flight 0..1 (0 = outside, 1 = seated). Whole wedge+chrome.
var seat_slam: Dictionary = {}
## Monster-sprite inertia after slam impact: {off: Vector2, tilt: float}.
var seat_inertia: Dictionary = {}
## Final-resolution kill seats (crack first); others follow as emptied earlier.
var wood_kill_order: Array[int] = []
var wood_collapse_duration: float = WOOD_COLLAPSE_BASE_S
var wood_single_weighty: bool = false
var _wood_shake: Vector2 = Vector2.ZERO
## Live snapshot of the wheel at collapse start (ImageTexture). No procedural stripes.
var _wood_atlas: Texture2D = null
var _wood_atlas_side: float = 0.0
## HARD RULE: when capturing / holding the collapse atlas, draw only wood wedges,
## spokes and rim — never portraits, HP chips, seat badges, intent icons, or the hub pointer.
var wood_chrome_suppress: bool = false
## After a wood-only atlas is captured, keep drawing it at fold==0 so vacated empty
## seats never flash dark between death beats and the shudder/cracks.
var wood_atlas_hold: bool = false
var _wood_burst_fired: Dictionary = {}
var _wood_crack_puff_fired: Dictionary = {}
var _wood_poly_layer: Node2D = null
var _wood_polys: Array = []
## Shared jagged radial break polylines (wheel-local). Index i = edge between seat i-1 and i.
var _wood_break_edges: Array = []
var _wood_dust_frames: Array = []
var _wood_splinter_tex: Array = []
## 0 = hub present, 1 = hub fully dropped away under Sprout.
var wood_hub_drop: float = 0.0
var _wood_hub_gone: bool = false
## End-of-dungeon victory seal (own node; emblem not baked into the wood atlas).
## Flow outro ~4.0s: flip → twist → fitted rise → slam → stone FX → glint.
const VICTORY_SEAL_DURATION := 4.0
## Impact / proud cue (seal hits the seat). Not a wood-grind-away anymore.
const VICTORY_SEAL_GRIND_START := 2.583
const VICTORY_SEAL_FACE_SWAP_T := 1.458
const VICTORY_SEAL_DIR := "res://assets/ui/wheel/victory_seal/"
var _victory_seal: Control = null
var victory_seal_t: float = 0.0
var _victory_seal_sfx: Dictionary = {}
## After the seal face opens (and after it grinds away), draw nothing of the
## base wheel — no dark disc, gold rim, + seats, hub, or HP hearts. Matches the
## old heavy-wood end state (wheel fully gone, only background). Cleared when
## hub_parade_hide drops for the next dungeon.
var victory_exit_blank: bool = false
var busy: bool = false
var hub_blk: int = -1
var hub_ghost: int = -1
var portrait_away: int = -1:
	set(v):
		portrait_away = v
		queue_redraw()
var hide_portraits: Array = []:
	set(v):
		hide_portraits = v
		queue_redraw()
var aura_index: int = -1:
	set(v):
		aura_index = v
		queue_redraw()
var threat_indices: Array[int] = []:
	set(v):
		var typed: Array[int] = []
		for x in v:
			typed.append(int(x))
		threat_indices = typed
		queue_redraw()
var hub_on: bool = false
var hub_flash: float = 0.0:
	set(v):
		hub_flash = v
		queue_redraw()
var hub_hp_flash: float = 0.0:
	set(v):
		hub_hp_flash = v
		queue_redraw()
var hub_sting: float = 0.0:
	set(v):
		hub_sting = v
		queue_redraw()
var hub_sting_kind: String = "hurt"
## Endless clear tally: gold hub ring pulse + staggered heart pops.
var _tally_ring_scale: float = 1.0:
	set(v):
		_tally_ring_scale = v
		queue_redraw()
var _tally_ring_bright: float = 0.0:
	set(v):
		_tally_ring_bright = v
		queue_redraw()
var _tally_heart_scales: Array = []
var _tally_tw: Tween
var hub_nudge: Vector2 = Vector2.ZERO:
	set(v):
		hub_nudge = v
		queue_redraw()
var _hub_old: String = ""
var _hub_old_t: float = 0.0:
	set(v):
		_hub_old_t = v
		queue_redraw()
var _hub_hp_old: String = ""
var _hub_hp_old_t: float = 0.0:
	set(v):
		_hub_hp_old_t = v
		queue_redraw()
var _pt_ghosts: Array = []
var tex_player: Array = []
var hub_hp: int = 6
var hub_hp_max: int = 6
var hub_hp_ghost: int = -1
## True while Take would kill Sprout — extra skull + crimson pulse on the heart arc.
var hub_lethal: bool = false
## Slice 3: pulse the hub process loop while any seat has player_danger (passive skulls).
var hub_moves: int = 0
var hub_moves_max: int = 0
## 0 number inside the icon, 1 plate under the icon, 2 both. F5 test button cycles these.
var stat_style: int = 0
var _icon_used: Dictionary = {}
var hurt_preview: bool = false
var move_hint_dir: int = 0
var move_hint_amt: float = 0.0
## Signed hover nudge, in radians. Wedges, sprites, and name tags all read this.
var _hint_ang: float = 0.0
## Magneton (Magnanimous) telegraph. main owns the rules and hands the result in
## through set_magnet_state; the wheel only shows it.
const MAGNET_ID := "magneton"
## One tug, in seconds. tools/audio/make_magneton_sfx.py uses the same beat.
const MAGNET_TUG_PERIOD := 0.95
## Part of the beat spent twisting out before the slingshot.
const MAGNET_TUG_STRAIN := 0.5
## How far the tug twists, in radians. About half the normal hover twist (0.32).
const MAGNET_TUG_ANG := 0.17
## Within this much of straight up or down, the leaning art is not mirrored.
const MAGNET_SIDE_DEAD := 0.12
## Seats of Magnetons that are alive and not Silenced.
var magnet_seats: Array = []
## Seats lit up because the player is hovering a Move arrow they are blocking.
var magnet_flare_seats: Array = []
## Direction of the blocked arrow under the pointer (+1 left / -1 right), 0 = none.
var magnet_tug_dir: int = 0
## Tug beats started since the wheel was made (self-tests read this).
var magnet_tug_count: int = 0
var _magnet_tug_t: float = 0.0
var _magnet_pull_tex: Array = []
var _magnet_face_tex: Array = []
var _magnet_tex_ready: bool = false
var _ability_avoids: Array = []
var hub_poison: int = 0
var hub_poison_locked: bool = false
## Hub Poison badge pop scale (1.0 idle). Popped by hub_poison_badge_gain.
var _hub_poison_scale: float = 1.0
## The line under the Poison drop ("Next Spin: -3 HP"), kept until the numbers change.
var _poison_cap_key: String = ""
var _poison_cap: String = ""
var _poison_drip: Array = []
var _poison_lock_tex: Texture2D
var _who_ghost: Array = []
var _who_ghost_deadly: Array = []
var _who_locked: Texture2D
var _who_locked_deadly: Texture2D
var _poison_badge_scale: Dictionary = {}
var _poison_clear_t: Dictionary = {}
## Wand of Nope temporary seat badge (Pixel 4-frame wag loop).
var _nope_badge_scale: Dictionary = {}
var _nope_clear_t: Dictionary = {}
var _nope_badge_frames: Array = []
## Permanent Silence seat badge (Quiet Bell / Nebula) — separate from Nope.
var _silence_badge_scale: Dictionary = {}
var _silence_badge_tex: Texture2D = null
## Kiss / Lifelink seat badge (Wraith + Kiss of Death).
var _lifelink_badge_scale: Dictionary = {}
var _lifelink_badge_tex: Texture2D = null
var _immune_badge_tex: Texture2D = null
var _aura_glyphs: Dictionary = {}
var _bond_anim: Dictionary = {}
var _bond_prev: Dictionary = {}
var _bond_hold_diff: bool = false
var _facing_for_bonds: int = -1
var threat_t: float = 0.0:
	set(v):
		threat_t = v
		queue_redraw()
var _threat_tween: Tween
var draft_glow: bool = false
var _glow_t: float = 0.0
var _decor_wait: float = 0.0
## R2-B #75: peg-tick recoil on pointer texture only (never rot/size).
var _ptr_kick: float = 0.0
## R2-B #76: winning-wedge gold rim pulse after spin land (seconds remaining).
var _win_rim_t: float = 0.0
var _win_rim_rm: bool = false
## Drawing-only. Main mirrors `_phantom_veil_all` here so the shuffle ring can play.
var phantom_veil_all: bool = false:
	set(v):
		if phantom_veil_all == v:
			return
		phantom_veil_all = v
		queue_redraw()
const SHROUD_FRAME_S := 0.15
var _shroud_idle: Array = []
var _shroud_cover: Array = []
var _shroud_uncover: Array = []
var _shroud_ring: Array = []
var _shroud_wave: Array = []
var _shroud_play: Dictionary = {}
var _shroud_art_tried: bool = false
var hub_pierce: bool = false
signal death_floor

const HERO_PRI := {
	"death": 0,
	"hit": 1,
	"block": 2,
	"heal": 3,
	"swipe": 4,
	"grab": 5,
	"use": 5,
	"victory": 6,
	"lowhp": 7,
	"idle": 8,
	"walkoff": 9,
}
const HERO_GEAR_ORDER := ["rope", "goggles", "cap", "helm"]

var _hero_layout: Dictionary = {}
var _hero_frames: Dictionary = {}
var _hero_gear: Dictionary = {}
var _badge_tex: Dictionary = {}
var hub_gear: Dictionary = {"head": "", "eyes": "", "belt": ""}
var hero_anim: String = "idle"
var hero_frame: int = 0
var _hero_t: float = 0.0
var _hero_rate: float = 1.0
var hub_death_dim: bool = false
var _sprout_hub: bool = false
## Hub Sprout can leave the wheel. Hearts and Block stay.
var hub_sprout_on: bool = true
## Clear-parade overlay owns the hub Sprout; keep the drawn hub hero off.
var hub_parade_hide: bool = false
var hub_flip: bool = false
var hub_sy: float = 1.0
var hub_mod: Color = Color.WHITE
## When set, badge painters draw onto this canvas instead of the wheel.
var _ext_ci: CanvasItem = null
var _sprout_blink_t: float = 0.0
var _sprout_blink_wait: float = 5.0
var _sprout_gear_warned: bool = false
var _hero_hold: bool = false
var _hero_loops: int = 1
var _hero_frozen: bool = false
var _hero_heavy_token: bool = false
var _pierce_float_t: float = -1.0
var _hp_punch_t: float = 0.0
var _blk_punch_t: float = 0.0
## PR-A hub badge juice (never touches wheel spin / layout).
var _hub_hp_heartbeat: float = 1.0
var _hub_hp_heart_t: float = 0.0
var _hub_low_rim_a: float = 0.0
var _moves_pip_scale: float = 1.0
var _blk_pip_scale: float = 1.0
var _blk_num_slam: float = 0.0


func set_hub_pierce(on: bool) -> void:
	if on and not hub_pierce:
		_pierce_float_t = 0.0
	if not on:
		_pierce_float_t = -1.0
	hub_pierce = on
	queue_redraw()


func set_hub_gear(worn: Dictionary) -> void:
	hub_gear = {
		"head": str(worn.get("head", "")),
		"eyes": str(worn.get("eyes", "")),
		"belt": str(worn.get("belt", "")),
	}
	queue_redraw()


func setup_run_hero(art) -> void:
	_art = art
	_hero_layout = {}
	if FileAccess.file_exists("res://assets/dungeon/hero_run/layout.json"):
		var txt: String = FileAccess.get_file_as_string("res://assets/dungeon/hero_run/layout.json")
		var parsed: Variant = JSON.parse_string(txt)
		if typeof(parsed) == TYPE_DICTIONARY:
			_hero_layout = parsed
	_hero_frames.clear()
	_hero_gear.clear()
	_badge_tex.clear()
	_sprout_hub = false
	if art and art.has_method("sprout_anim"):
		var idle: Array = art.sprout_anim("idle")
		if not idle.is_empty():
			_sprout_hub = true
			_hero_frames["idle"] = idle
			_hero_frames["lowhp"] = idle
			_hero_frames["swipe"] = art.sprout_anim("attack")
			_hero_frames["hit"] = art.sprout_anim("hit")
			_hero_frames["block"] = idle
			_hero_frames["heal"] = art.sprout_anim("grab")
			_hero_frames["death"] = art.sprout_anim("defeat")
			_hero_frames["victory"] = art.sprout_anim("victory")
			_hero_frames["grab"] = art.sprout_anim("grab")
			var use_frames: Array = art.sprout_anim("use")
			if use_frames.is_empty():
				use_frames = _hero_frames["grab"]
			_hero_frames["use"] = use_frames
			_hero_frames["walkoff"] = art.sprout_anim("run")
			_hero_frames["blink"] = art.sprout_anim("blink")
			_sprout_blink_t = 0.0
			_sprout_blink_wait = randf_range(4.0, 6.0)
	if not _sprout_hub:
		var anims: Dictionary = _hero_layout.get("anims", {})
		if anims.is_empty():
			anims = {
				"idle": {}, "lowhp": {}, "swipe": {}, "hit": {}, "block": {},
				"heal": {}, "death": {}, "victory": {}, "grab": {}, "walkoff": {},
			}
		for anim in anims.keys():
			var name: String = str(anim)
			if art and art.has_method("hero_run_anim"):
				_hero_frames[name] = art.hero_run_anim(name)
				for piece in HERO_GEAR_ORDER:
					if not _hero_gear.has(piece):
						_hero_gear[piece] = {}
					_hero_gear[piece][name] = art.hero_run_gear(piece, name)
	if art and art.has_method("hero_run_badge"):
		for stem in ["badge_hp", "badge_hp_flash", "badge_hp_low", "badge_hp_empty", "badge_blk", "badge_blk_empty", "badge_blk_up", "badge_blk_pierced"]:
			_badge_tex[stem] = art.hero_run_badge(stem)
	reset_hero()


func _exit_tree() -> void:
	_set_hero_heavy(false)


func _set_hero_heavy(on: bool) -> void:
	if on == _hero_heavy_token:
		return
	_hero_heavy_token = on
	if on:
		FX_BUDGET.begin_heavy()
	else:
		FX_BUDGET.end_heavy()


func reset_hero() -> void:
	hub_death_dim = false
	_pierce_float_t = -1.0
	_hp_punch_t = 0.0
	_blk_punch_t = 0.0
	_hero_frozen = false
	_set_hero_heavy(false)
	play_hero("idle", 1, true)
	queue_redraw()


func play_hero(anim: String, loops: int = 1, force: bool = false, rate: float = 1.0) -> void:
	if anim == "":
		return
	if not force:
		var pri: int = int(HERO_PRI.get(anim, 99))
		var cur: int = int(HERO_PRI.get(hero_anim, 99))
		if not _hero_is_loop(hero_anim) and pri > cur:
			return
	hero_anim = anim
	hero_frame = 0
	_hero_t = 0.0
	_hero_rate = maxf(0.01, rate)
	_hero_hold = false
	_hero_frozen = false
	_hero_loops = maxi(1, loops)
	# Hub now owns combat Sprout FX (face-off left stage retired). Mark heavy so
	# SP-30 still pauses portrait / hall / card idles during swipe / grab / hit.
	_set_hero_heavy(FX_BUDGET.is_heavy_state(anim))
	_on_hero_frame()


func debug_hero(anim: String, frame: int) -> void:
	hero_anim = anim
	hero_frame = maxi(0, frame)
	_hero_t = 0.0
	_hero_hold = true
	_hero_frozen = true
	_hero_loops = 1
	if anim == "death" and hero_frame >= 2:
		hub_death_dim = true
	queue_redraw()


func wait_hero_frame(anim: String, fi: int) -> void:
	if hero_anim != anim:
		play_hero(anim)
	while is_inside_tree() and hero_anim == anim and hero_frame < fi and not _hero_frozen:
		await get_tree().process_frame


func wait_hero_done() -> void:
	while is_inside_tree() and not _hero_is_loop(hero_anim) and not _hero_hold and not _hero_frozen:
		await get_tree().process_frame
	if hero_anim == "death":
		while is_inside_tree() and hero_frame < 4 and not _hero_frozen:
			await get_tree().process_frame


func _hero_is_loop(anim: String) -> bool:
	return anim == "idle" or anim == "lowhp" or anim == "walkoff"


func _hero_is_low() -> bool:
	if hub_hp <= 0:
		return false
	if hub_hp <= 3:
		return true
	return hub_hp_max > 0 and float(hub_hp) / float(hub_hp_max) <= 0.30


func _hero_spec(anim: String) -> Dictionary:
	var anims: Dictionary = _hero_layout.get("anims", {})
	var spec: Variant = anims.get(anim, {})
	if typeof(spec) == TYPE_DICTIONARY:
		return spec
	return {}


func _hero_return_idle() -> void:
	_set_hero_heavy(false)
	var nxt: String = "lowhp" if _hero_is_low() else "idle"
	play_hero(nxt, 1, true)


func _on_hero_frame() -> void:
	if hero_anim == "death":
		if hero_frame >= 2:
			hub_death_dim = true
		if hero_frame == 3:
			death_floor.emit()
	if hero_anim == "block" and hero_frame == 1:
		_start_blk_punch()
	queue_redraw()


func _hero_tick(delta: float) -> void:
	if _pierce_float_t >= 0.0:
		_pierce_float_t += delta
		if _pierce_float_t >= 0.7:
			_pierce_float_t = -1.0
	if _hp_punch_t > 0.0:
		_hp_punch_t = maxf(0.0, _hp_punch_t - delta)
	if _blk_punch_t > 0.0:
		_blk_punch_t = maxf(0.0, _blk_punch_t - delta)
	# PR-A #35: low-HP heartbeat + red rim breath (hub badge only). Off at HP > 30%.
	# Lethal Take telegraph also drives the pulse so the heart bar matches the End Combat button.
	# Slice 3: any seat with player_danger also needs a live redraw for blinking skulls.
	var seat_danger_pulse: bool = _any_player_danger_seat()
	if (hub_lethal or _hero_is_low() or seat_danger_pulse) and not JUICE.reduce_motion_on(self):
		_hub_hp_heart_t += delta
		# Double-pulse over 1.0s: 1.0→1.12→1.0→1.12→1.0
		var cycle: float = fmod(_hub_hp_heart_t, 1.0)
		var beat: float = 0.0
		if cycle < 0.18:
			beat = sin((cycle / 0.18) * PI)
		elif cycle > 0.28 and cycle < 0.46:
			beat = sin(((cycle - 0.28) / 0.18) * PI)
		var amp: float = 0.18 if hub_lethal else 0.12
		_hub_hp_heartbeat = 1.0 + amp * beat
		_hub_low_rim_a = lerpf(0.15 if not hub_lethal else 0.35, 0.35 if not hub_lethal else 0.65, 0.5 + 0.5 * sin(_hub_hp_heart_t * TAU))
		queue_redraw()
	else:
		_hub_hp_heartbeat = 1.0
		_hub_low_rim_a = 0.0
		_hub_hp_heart_t = 0.0
	if _hero_frozen or _hero_hold:
		return
	# Mid-spin: freeze hub idle/lowhp loops — rot redraw already paints.
	if spinning and _hero_is_loop(hero_anim):
		return
	if FX_BUDGET.hold_low_priority_idles() and _hero_is_loop(hero_anim):
		return
	if _hero_is_loop(hero_anim) and (hero_anim == "idle" or hero_anim == "lowhp"):
		var want: String = "lowhp" if _hero_is_low() else "idle"
		if want != hero_anim:
			play_hero(want, 1, true)
			return
	var spec: Dictionary = _hero_spec(hero_anim)
	var ms: Array = spec.get("ms", [])
	var nframes: int = int(spec.get("frames", _hero_frames.get(hero_anim, []).size()))
	if nframes <= 0:
		nframes = 1
	if hero_frame < 0 or hero_frame >= nframes:
		hero_frame = clampi(hero_frame, 0, nframes - 1)
	var wait_ms: float = 180.0
	if hero_frame < ms.size():
		wait_ms = float(ms[hero_frame])
	if wait_ms <= 0.0:
		_hero_hold = true
		hero_frame = nframes - 1
		_on_hero_frame()
		return
	_hero_t += delta * _hero_rate
	if _hero_t < wait_ms / 1000.0:
		return
	_hero_t = 0.0
	if hero_frame + 1 < nframes:
		hero_frame += 1
		_on_hero_frame()
		return
	if _hero_loops > 1:
		_hero_loops -= 1
		hero_frame = 0
		_on_hero_frame()
		return
	if str(spec.get("playback", "")) == "loop" or _hero_is_loop(hero_anim):
		hero_frame = 0
		_on_hero_frame()
		return
	_hero_return_idle()


func _start_blk_punch() -> void:
	# PR-A #32: block pip pop 1.0→1.25→1.0 + block_forge sparks; number slam 6px; ice-blue only.
	# H3-B2: Block pip lives on the Take arc — forge there, not the old hub badge.
	_blk_punch_t = 0.18
	hub_flash = 1.0
	_blk_pip_scale = 1.0
	_blk_num_slam = 0.0
	if JUICE.reduce_motion_on(self):
		return
	var tw := create_tween()
	tw.tween_property(self, "_blk_pip_scale", 1.25, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "_blk_num_slam", 6.0, 0.06)
	tw.tween_property(self, "_blk_pip_scale", 1.0, 0.10)
	tw.parallel().tween_property(self, "_blk_num_slam", 0.0, 0.10)
	var host: Node = get_tree().current_scene if get_tree() != null else self
	var art = get("art") if "art" in self else null
	if art == null and host != null and "art" in host:
		art = host.get("art")
	var at: Vector2 = Vector2.ZERO
	if host != null and host.has_method("_hub_blk_pos"):
		at = host._hub_blk_pos()
	if at == Vector2.ZERO and has_method("hub_blk_global"):
		at = hub_blk_global()
	if at == Vector2.ZERO:
		at = _center() + _badge_xy("blk", "number_anchor_from_c", Vector2(42, 41))
	JUICE.play_fx_or_fallback(host, art, "block_forge", at, func() -> void:
		JUICE.spawn_ice_ring(host, at, 6)
	, 3.0, 14.0, 48)


func _start_hp_punch() -> void:
	_hp_punch_t = 0.06
	hub_hp_flash = 1.0


func _layout_xy(folder: String, key: String, fallback: Vector2) -> Vector2:
	var d: Variant = _hero_layout.get(folder, {})
	if typeof(d) != TYPE_DICTIONARY:
		return fallback
	var v: Variant = (d as Dictionary).get(key, null)
	if typeof(v) != TYPE_ARRAY or (v as Array).size() < 2:
		return fallback
	var a: Array = v
	return Vector2(float(a[0]), float(a[1]))


func _badge_xy(which: String, key: String, fallback: Vector2) -> Vector2:
	var badges: Variant = _hero_layout.get("badges", {})
	if typeof(badges) != TYPE_DICTIONARY:
		return fallback
	var d: Variant = (badges as Dictionary).get(which, {})
	if typeof(d) != TYPE_DICTIONARY:
		return fallback
	var v: Variant = (d as Dictionary).get(key, null)
	if typeof(v) != TYPE_ARRAY or (v as Array).size() < 2:
		return fallback
	var a: Array = v
	return Vector2(float(a[0]), float(a[1]))


func _badge_rect_from_c(which: String) -> Rect2:
	var d: Dictionary = _hero_layout.get("badges", {}).get(which, {}) if typeof(_hero_layout.get("badges", {})) == TYPE_DICTIONARY else {}
	var r: Variant = d.get("rect_from_c", [])
	if typeof(r) == TYPE_ARRAY and (r as Array).size() >= 4:
		var a: Array = r
		return Rect2(float(a[0]), float(a[1]), float(a[2]), float(a[3]))
	if which == "hp":
		return Rect2(-64, 24, 44, 40)
	return Rect2(-22, 52, 44, 48)


func _heart_arc_layout() -> Dictionary:
	var c: Vector2 = _center()
	var hub_r: float = _radius() * HUB_FRAC
	var n: int = maxi(hub_hp_max, 1)
	var hs: float = clampf(hub_r * 0.25, 20.0, 32.0)
	var r_arc_inner: float = hub_r - 1.3
	var r: float = maxf((r_arc_inner + HUB_HERO_EDGE) * 0.5, HUB_HERO_EDGE + hs * 0.5)
	var span: float = deg_to_rad(112.0)
	if n > 1:
		hs = minf(hs, 2.0 * r * sin(span / float(n - 1) * 0.5) * 0.9)
	var a0: float = -PI * 0.5 - span * 0.5
	var pts: Array = []
	for i in n:
		var t: float = 0.5 if n <= 1 else float(i) / float(n - 1)
		var a: float = a0 + span * t
		pts.append(c + Vector2.from_angle(a) * r)
	return {"pts": pts, "hs": hs, "c": c, "r": r}


func _heart_arc_global_rect() -> Rect2:
	var laid: Dictionary = _heart_arc_layout()
	var pts: Array = laid.get("pts", [])
	var hs: float = float(laid.get("hs", 20.0))
	if pts.is_empty():
		return Rect2()
	var pad: float = hs * 0.6
	var tl: Vector2 = pts[0]
	var br: Vector2 = pts[0]
	for p in pts:
		tl = Vector2(minf(tl.x, p.x), minf(tl.y, p.y))
		br = Vector2(maxf(br.x, p.x), maxf(br.y, p.y))
	var local := Rect2(tl - Vector2(pad, pad), (br - tl) + Vector2(pad, pad) * 2.0)
	return _xform_rect(local)


func _draw_hub_poison_badge(font: Font, dim: float) -> void:
	if hub_poison <= 0 and _hub_poison_scale <= 1.01:
		return
	if hub_poison <= 0:
		return
	_ensure_poison_drip()
	var anchor: Vector2 = _center()
	var pts: Array = _heart_arc_layout().get("pts", [])
	if not pts.is_empty():
		anchor = pts[int(pts.size() / 2)] + Vector2(54, 0)
	var bob: float = 0.0 if hub_poison_locked else (2.0 * sin(_glow_t * 4.0))
	anchor.y += bob
	var sc: float = maxf(0.01, _hub_poison_scale)
	var sz := Vector2(40, 40) * sc
	# PixelLab drip/burst art already has its purple ramp — draw unmodulated.
	var art_col := Color(1, 1, 1, dim)
	var legacy_col := Color("7dba7d", dim)
	var drip_tex: Texture2D = null
	if not hub_poison_locked and not _poison_drip.is_empty():
		var fi: int = int(floor(_glow_t / 0.15)) % _poison_drip.size()
		drip_tex = _poison_drip[fi]
	if drip_tex != null:
		var ink := Color("100e0c", dim)
		var rim: Vector2 = sz + Vector2(4, 4) * sc
		draw_texture_rect(drip_tex, Rect2(anchor - rim * 0.5, rim), false, ink)
		draw_texture_rect(drip_tex, Rect2(anchor - sz * 0.5, sz), false, art_col)
	else:
		var tex: Texture2D = _poison_tex()
		if tex != null:
			draw_texture_rect(tex, Rect2(anchor - Vector2(12, 12) * sc, Vector2(24, 24) * sc), false, Color("100e0c", dim))
			draw_texture_rect(tex, Rect2(anchor - Vector2(10, 10) * sc, Vector2(20, 20) * sc), false, legacy_col)
		else:
			draw_circle(anchor, 8.0 * sc, Color("100e0c", dim))
			draw_circle(anchor, 6.0 * sc, legacy_col)
	_draw_bold_num(font, anchor, str(hub_poison), 14, Color("d8f0d0", dim))
	if hub_poison_locked and _poison_lock_tex != null:
		draw_texture_rect(_poison_lock_tex, Rect2(anchor + Vector2(10, 8), Vector2(12, 12)), false, Color(1, 1, 1, dim))
	## Say what it will take: your Poison is all paid at the next Spin. Red when that is all your HP.
	var all_of_it: bool = hub_hp > 0 and hub_poison >= hub_hp
	var cap_key: String = "%s|%d" % ["all" if all_of_it else "some", hub_poison]
	if cap_key != _poison_cap_key:
		_poison_cap_key = cap_key
		_poison_cap = COPY.fill("hub.poison_next_all" if all_of_it else "hub.poison_next", {"n": hub_poison})
	var cap: String = _poison_cap
	if cap != "":
		_draw_bold_num(font, anchor + Vector2(0, 30), cap, 12, Color("e07a7a", dim) if all_of_it else Color("bfe3b4", dim))


func _draw_hub_heart_arc(dim: float) -> void:
	var laid: Dictionary = _heart_arc_layout()
	var pts: Array = laid.get("pts", [])
	var hs: float = float(laid.get("hs", 20.0))
	var n: int = pts.size()
	var punch: bool = hub_hp_flash > 0.12 or _hp_punch_t > 0.0 or (hurt_preview and absf(sin(_glow_t * 7.0)) > 0.35) or hub_lethal
	var sz := Vector2(hs, hs)
	if punch:
		sz *= 1.12
	# PR-A #35 heartbeat scale on hub HP pips.
	sz *= _hub_hp_heartbeat
	for i in n:
		var live: bool = i < hub_hp
		## Damage ghost: hearts about to be lost. Heal ghost: empty hearts about to refill.
		var soon: bool = hub_hp_ghost >= 0 and i >= hub_hp_ghost and i < hub_hp
		var heal_soon: bool = hub_hp_ghost > hub_hp and i >= hub_hp and i < hub_hp_ghost
		if heal_soon:
			soon = true
		if hub_poison > 0:
			var from_p: int = maxi(0, hub_hp - hub_poison)
			if i >= from_p and i < hub_hp:
				soon = true
		var tint := Color(1, 1, 1, dim)
		if live and hub_hp_ghost >= 0 and hub_hp_ghost < hub_hp and i >= hub_hp_ghost and i < hub_hp:
			## Lethal: hotter crimson so every ghosted heart reads as "you die".
			tint = Color("ff6060" if hub_lethal else "e07a7a", dim)
		elif heal_soon:
			tint = Color("8fd18f", dim)
			live = true
		elif live and hub_poison > 0 and i >= maxi(0, hub_hp - hub_poison) and i < hub_hp:
			tint = Color("6ebd6e", dim)
		elif not live:
			tint = Color(1, 1, 1, 0.9 * dim)
		var pop: float = 1.0
		if i < _tally_heart_scales.size():
			pop = float(_tally_heart_scales[i])
		_draw_hub_pip(pts[i], sz * pop, live, soon, tint, i)
	## Skull above the heart arc when Take is lethal — pairs with Scary Mask's −1 face.
	if hub_lethal and not pts.is_empty():
		var mid: Vector2 = pts[mini(pts.size() - 1, pts.size() / 2)] as Vector2
		var blink: float = 0.45 + 0.55 * absf(sin(_glow_t * 8.0))
		_draw_lethal_skull(mid + Vector2(0.0, -hs * 1.15), hs * 1.1, blink)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = TEXTURE_FILTER_NEAREST
	resized.connect(queue_redraw)
	mouse_exited.connect(_on_mouse_out)
	set_process(true)
	_mark_tip = KEYWORD_TIP.new()
	add_child(_mark_tip)
	_mark_tip.setup()
	_mark_tip.z_index = 160
	_mark_tip.top_level = true
	call_deferred("_mount_mark_tip")
	# Dev cycle for where the numbers sit. Off unless this is turned on here.
	if SHOW_STAT_LAYOUT:
		var numbers := Button.new()
		numbers.name = "StatLayout"
		numbers.focus_mode = Control.FOCUS_NONE
		numbers.position = Vector2(8, 8)
		numbers.z_index = 30
		numbers.text = "Numbers: inside"
		numbers.pressed.connect(_cycle_stat_style)
		add_child(numbers)


func _mount_mark_tip() -> void:
	if _mark_tip == null:
		return
	## Parent on Main with top_level (same paint path as other keyword cards).
	## MarkTipLayer (CanvasLayer 90) failed to paint the parchment on Cherry QA.
	var host: Node = get_tree().root.get_node_or_null("Main")
	if host == null:
		host = get_tree().root
	if _mark_tip.get_parent() != host:
		if _mark_tip.get_parent() != null:
			_mark_tip.get_parent().remove_child(_mark_tip)
		host.add_child(_mark_tip)
	_mark_tip.top_level = true
	_mark_tip.z_index = 141
	## Tip manages its own mouse_filter (PASS while open / STOP while pinned).


func _cycle_stat_style() -> void:
	stat_style = (stat_style + 1) % 3
	var labels: PackedStringArray = PackedStringArray(["Numbers: inside", "Numbers: plate", "Numbers: both"])
	var btn: Node = get_node_or_null("StatLayout")
	if btn is Button:
		(btn as Button).text = labels[stat_style]
	_fit_sig = ""
	stat_style_changed.emit(stat_style)
	queue_redraw()


func set_atlas(heart: Texture2D, sword: Texture2D, plus: Texture2D, by_id: Dictionary, specials: Dictionary, shield: Texture2D = null) -> void:
	tex_heart = heart
	tex_atk = sword
	if ResourceLoader.exists("res://assets/ui/icons/atk_burst.png"):
		var burst: Texture2D = load("res://assets/ui/icons/atk_burst.png") as Texture2D
		if burst != null:
			tex_atk = burst
	tex_plus = plus
	tex_by_id = by_id
	tex_special = specials
	tex_shield = shield
	texture_filter = TEXTURE_FILTER_NEAREST
	_load_wheel_ui()
	queue_redraw()


func set_portraits(d: Dictionary) -> void:
	tex_portraits = d
	_fit_sig = ""
	queue_redraw()


func set_wheel_frames(d: Dictionary) -> void:
	tex_wheel_frames = d


## Play these frames on the named seats instead of the idle wheel sprite.
## Empty indices restores the normal seat art. Same seat list is a no-op.
func set_straight_shot_seats(indices: Array, frames: Array) -> void:
	var sig := ""
	for i in indices:
		sig += "%s," % int(i)
	if sig == _seat_slash_sig:
		return
	_seat_slash_sig = sig
	_seat_slash.clear()
	if not frames.is_empty():
		for i in indices:
			_seat_slash[int(i)] = frames
	queue_redraw()


## Global points. Returns true the frame the beam turns on.
func set_straight_shot_line(froms: Array, hub: Vector2, burst: Vector2) -> bool:
	var was_on := not _shot_polys.is_empty()
	var inv: Transform2D = get_global_transform().affine_inverse()
	_shot_burst = inv * burst
	var hub_l: Vector2 = inv * hub
	_shot_polys.clear()
	for origin_v in froms:
		var poly := PackedVector2Array()
		poly.append(inv * (origin_v as Vector2))
		poly.append(hub_l)
		poly.append(_shot_burst)
		_shot_polys.append(poly)
	if not was_on:
		_shot_u = 0.0
	queue_redraw()
	return not was_on and not _shot_polys.is_empty()


func clear_straight_shot_line() -> void:
	if _shot_polys.is_empty():
		return
	_shot_polys.clear()
	_shot_u = 0.0
	queue_redraw()
	_fit_sig = ""
	queue_redraw()


## Pillar 2: pulse portrait rings on seats. Independent of Straight Shot seats.
## indices: Array[int], colors: Array[Color] (or one Color reused).
func set_hover_telegraph_seats(indices: Array, colors: Array = []) -> void:
	_hover_tele_seats.clear()
	for i in range(indices.size()):
		var idx: int = int(indices[i])
		var col := Color("e07a7a")
		if i < colors.size() and colors[i] is Color:
			col = colors[i] as Color
		elif colors.size() == 1 and colors[0] is Color:
			col = colors[0] as Color
		_hover_tele_seats[idx] = col
	if indices.is_empty():
		_hover_tele_u = 0.0
	queue_redraw()


func clear_hover_telegraph_seats() -> void:
	if _hover_tele_seats.is_empty():
		return
	_hover_tele_seats.clear()
	_hover_tele_u = 0.0
	queue_redraw()


## Slice 7 eye-flow: pop targeted monsters, soften the rest. Empty clears.
func set_hover_focus_seats(indices: Array) -> void:
	_hover_focus_targets.clear()
	for raw in indices:
		var idx: int = int(raw)
		if idx >= 0:
			_hover_focus_targets[idx] = true
	var want: bool = not _hover_focus_targets.is_empty()
	if want == _hover_focus_on and not want:
		return
	_hover_focus_on = want
	## Ease lift toward pop on targets; release when cleared.
	if JUICE.reduce_motion_on(self):
		for i in slices.size():
			if _hover_focus_on and _hover_focus_targets.has(i):
				_lift[i] = maxf(float(_lift.get(i, 0.0)), HOVER_FOCUS_POP * 0.55)
			elif float(_lift.get(i, 0.0)) <= HOVER_FOCUS_POP + 0.05:
				_lift[i] = 0.0
		queue_redraw()
		return
	for i in slices.size():
		var cur: float = float(_lift.get(i, 0.0))
		if _hover_focus_on and _hover_focus_targets.has(i):
			_lift[i] = maxf(cur, HOVER_FOCUS_POP)
		elif cur > 0.0 and cur <= HOVER_FOCUS_POP + 0.08:
			_lift[i] = 0.0
	queue_redraw()


func clear_hover_focus_seats() -> void:
	if not _hover_focus_on and _hover_focus_targets.is_empty():
		return
	set_hover_focus_seats([])


func set_player(frames: Array) -> void:
	tex_player = frames
	queue_redraw()


func set_hub_hearts(full: Texture2D, empty: Texture2D) -> void:
	tex_heart_full = full
	tex_heart_empty = empty
	if HEARTS.full() != null:
		tex_heart_full = HEARTS.full()
	if HEARTS.empty() != null:
		tex_heart_empty = HEARTS.empty()
	queue_redraw()


func set_vitals(hp_n: int, hp_max: int, hp_ghost: int, blk_n: int, blk_ghost: int) -> void:
	if hub_on and hub_hp != hp_n and hub_hp >= 0:
		_hub_hp_old = "%s/%s" % [hub_hp, hub_hp_max]
		_hub_hp_old_t = 1.0
		hub_hp_flash = 1.0
		var htw := create_tween()
		htw.tween_property(self, "_hub_hp_old_t", 0.0, 0.28)
		var htw2 := create_tween()
		htw2.tween_property(self, "hub_hp_flash", 0.0, 0.34)
		_start_heart_slot_fx(hub_hp, hp_n)
	hub_hp = hp_n
	hub_hp_max = maxi(1, hp_max)
	hub_hp_ghost = hp_ghost
	if _hero_is_loop(hero_anim) and (hero_anim == "idle" or hero_anim == "lowhp"):
		var want: String = "lowhp" if _hero_is_low() else "idle"
		if want != hero_anim:
			play_hero(want, 1, true)
	if hub_on and hub_blk != blk_n and hub_blk >= 0:
		_hub_old = str(hub_blk)
		_hub_old_t = 1.0
		var tw := create_tween()
		tw.tween_property(self, "_hub_old_t", 0.0, 0.22)
	hub_blk = blk_n
	hub_ghost = blk_ghost
	hub_on = true
	queue_redraw()


func _start_heart_slot_fx(old_hp: int, new_hp: int) -> void:
	_ensure_hub_fx_frames()
	## Break stays ~5 frames @12fps. Refill holds longer so the pink frames read
	## over the dark hub (f0 is a near-black silhouette and was easy to miss).
	var break_life: float = 5.0 / 12.0
	var refill_life: float = 0.55
	if new_hp < old_hp:
		for i in range(new_hp, old_hp):
			_heart_slot_fx[i] = {"kind": "break", "t": 0.0, "life": break_life}
	elif new_hp > old_hp:
		for i in range(old_hp, new_hp):
			_heart_slot_fx[i] = {"kind": "refill", "t": 0.0, "life": refill_life}


func _ensure_hub_fx_frames() -> void:
	if _heart_break_frames.is_empty() or _heart_refill_frames.is_empty():
		var art_loader = DUNGEON_ART.new()
		if _heart_break_frames.is_empty():
			_heart_break_frames = art_loader.fx_frames("heart_break")
		if _heart_refill_frames.is_empty():
			_heart_refill_frames = art_loader.fx_frames("heart_refill")
	if _seat_mark_frames.is_empty():
		var art_loader2 = DUNGEON_ART.new()
		_seat_mark_frames["slay"] = art_loader2.fx_frames("seat_slain")
		_seat_mark_frames["block"] = art_loader2.fx_frames("seat_blocked")
		_seat_mark_frames["escape"] = art_loader2.fx_frames("seat_escaped")


## Claw / bite / thud overlay centered on the hub hero.
## Parent on the wheel (not Main): AnimatedSprite2D under the scene root paints
## behind Control siblings (play_field / hub), so the claw never showed over Take.
func play_take_overlay(variant: String = "thud") -> AnimatedSprite2D:
	var stem: String = "take_thud"
	match str(variant):
		"bite":
			stem = "take_bite"
		"claw":
			stem = "take_claw"
		_:
			stem = "take_thud"
	var frames: Array = DUNGEON_ART.new().fx_frames(stem)
	if frames.is_empty():
		return null
	var hero_rect: Rect2 = hub_sprout_rect_local()
	var at_global: Vector2 = get_global_transform() * hero_rect.get_center()
	# Same parent path as land_burst / pointer tick. z above hub draw; top_level
	# keeps it above nested Controls without leaving the wheel's canvas.
	var spr: AnimatedSprite2D = FX_ONESHOT.play(self, frames, at_global, 3.0, 14.0, false, 55)
	if spr != null:
		spr.top_level = true
		spr.z_as_relative = false
		spr.global_position = at_global
	return spr


func play_pointer_tick() -> void:
	if _pointer_tick_spr != null and is_instance_valid(_pointer_tick_spr) and _pointer_tick_spr.is_playing():
		return
	# R2-B #75: tip-only kick recoil (colour/transform on pointer art).
	if not JUICE.reduce_motion_on(self):
		_ptr_kick = 1.0
		queue_redraw()
	var frames: Array = DUNGEON_ART.new().fx_frames("wheel_pointer_tick")
	if frames.is_empty():
		return
	# Tip is top-centre; center the sprite half a frame below the tip.
	var tip: Vector2 = _pointer_tip_global()
	var first: Texture2D = frames[0] as Texture2D
	var half_h: float = 16.0 * WHEEL_SPRITE_SCALE
	if first != null:
		half_h = float(first.get_height()) * WHEEL_SPRITE_SCALE * 0.5
	_pointer_tick_spr = FX_ONESHOT.play(self, frames, tip + Vector2(0.0, half_h), WHEEL_SPRITE_SCALE, 24.0, false, 35)


func play_pointer_land() -> void:
	var frames: Array = DUNGEON_ART.new().fx_frames("wheel_pointer_land")
	if frames.is_empty():
		return
	var tip: Vector2 = _pointer_tip_global()
	var first: Texture2D = frames[0] as Texture2D
	var half_h: float = 16.0 * WHEEL_SPRITE_SCALE
	if first != null:
		half_h = float(first.get_height()) * WHEEL_SPRITE_SCALE * 0.5
	FX_ONESHOT.play(self, frames, tip + Vector2(0.0, half_h), WHEEL_SPRITE_SCALE, 14.0, false, 36)


func _pointer_tip_local() -> Vector2:
	var c: Vector2 = _center()
	var radius: float = _radius()
	return Vector2(c.x, c.y + radius - 4.0)


func _pointer_tip_global() -> Vector2:
	return global_position + _pointer_tip_local()


func clear_slay() -> void:
	slay_index = -1
	slay_t = 0.0
	slay_kind = "slay"
	fade_escape_sprite = false
	queue_redraw()


## Living seats must keep nameplate / HP / Attack even if a prior kill left
## collapse / slay_index stuck (e.g. Pick-2 opens on a just-seated replacement).
func ensure_living_chrome() -> void:
	var dirty := false
	if slay_index >= 0 and slay_index < slices.size():
		var s: Dictionary = slices[slay_index]
		if str(s.get("kind", "")) == "monster" and int(s.get("hp", 0)) > 0:
			slay_index = -1
			slay_t = 0.0
			slay_kind = "slay"
			fade_escape_sprite = false
			collapse = 0.0
			dirty = true
	elif collapse > 0.001 and slay_index < 0:
		## Orphaned accordion hold with no target seat — drop it.
		collapse = 0.0
		dirty = true
	if dirty:
		queue_redraw()


func set_slices(next: Array, face: int, mode: String = "none") -> void:
	var slay_key := ""
	if slay_index >= 0 and slay_index < slices.size():
		var held: Dictionary = slices[slay_index]
		slay_key = "%s:%s" % [held.get("kind", ""), held.get("card_id", "")]
	var bonds_before: Dictionary = _bond_prev if _bond_hold_diff else _bond_pair_map()
	_bond_hold_diff = false
	var held_close: bool = collapse > 0.001
	var old_n: int = slices.size()
	## enter_pending monsters stay empty seats until their clockwise pop-in.
	## Harden here so callers that pass raw `wheel` cannot dump all six early.
	var filtered: Array = []
	for raw in next:
		if typeof(raw) == TYPE_DICTIONARY and bool(raw.get("enter_pending", false)):
			filtered.append({
				"kind": "empty",
				"slot": str(raw.get("slot", "")),
				"enter_hold": true,
			})
		else:
			filtered.append(raw)
	slices = filtered
	## Keep an in-flight dungeon-clear fold. set_slices from caller _refresh()
	## during the resolve (phase still ready) used to snap fold back to 0 and
	## fight clear_parade's mid-fold pose — especially on freeze_at holds.
	## Next dungeon: hub_parade_hide is false, so fold resets to 0 as before.
	if not hub_parade_hide:
		fold = 0.0
		victory_exit_blank = false
	if held_close:
		# Keep the closed layout until the seat is actually gone, then drop
		# collapse on the new n-1 equal wedges so the wheel does not pop
		# back to n equal slices for a frame.
		collapse = 0.0
		slay_index = -1
		slay_t = 0.0
		slay_kind = "slay"
	facing_index = face
	_facing_for_bonds = face
	highlight = mode
	_fit_sig = ""
	if slay_index >= 0:
		if slay_index >= slices.size():
			clear_slay()
			collapse = 0.0
		else:
			var now: Dictionary = slices[slay_index]
			var now_key := "%s:%s" % [now.get("kind", ""), now.get("card_id", "")]
			## The wheel array is the same one the fight mutates. Replacing the
			## monster in place made both keys "empty" and left "Escaped" stuck
			## on a blank wedge.
			if now_key != slay_key or str(now.get("kind", "")) != "monster":
				clear_slay()
				collapse = 0.0
			elif int(now.get("hp", 0)) > 0 and collapse > 0.001:
				## Living replacement on a collapsing seat — restore nameplate/HP/ATK.
				clear_slay()
				collapse = 0.0
	## Seat count changed → equal wedges are a new layout. Snap the facing
	## Monster under the pointer so TAU/n spin math matches the painted seats.
	## Empty-deck collapse used to leave rot from the old n when auto-Spin ran
	## before a deferred refresh committed the shorter wheel.
	if face >= 0 and face < slices.size() and slices.size() != old_n:
		rot = fposmod(rotation_for_index(face), TAU)
	# Old HP/ATK used to be drawn again on top of the new number for a short fade.
	# That left a second number on the badge and a loose number on the slice.
	_pt_ghosts.clear()
	_bond_prev = _bond_pair_map()
	_start_bond_diff(bonds_before, _bond_prev)
	_sync_shroud_edges()
	queue_redraw()


func set_preview(next: Dictionary) -> void:
	preview = next
	queue_redraw()


func set_log_focus(next: Dictionary) -> void:
	log_focus = next
	queue_redraw()


func set_hub(blk_n: int, ghost: int, on: bool) -> void:
	if on and hub_on and hub_blk != blk_n and hub_blk >= 0:
		_hub_old = str(hub_blk)
		_hub_old_t = 1.0
		var tw := create_tween()
		tw.tween_property(self, "_hub_old_t", 0.0, 0.22)
	hub_blk = blk_n
	hub_ghost = ghost
	hub_on = on
	queue_redraw()


func punch_hub() -> void:
	_start_blk_punch()
	var tw := create_tween()
	tw.tween_property(self, "hub_flash", 0.0, 0.18)


## Rubber Vest: elastic squash-and-spring on hub Sprout (attack bounced off the player).
## release_early: return after the compress snap so resolve overlaps the settle.
func play_hub_bounce(release_early: bool = true) -> void:
	hub_sting_kind = "block"
	hub_sting = 1.0
	hub_flash = 0.75
	if JUICE.reduce_motion_on(self):
		var fade := create_tween()
		fade.tween_property(self, "hub_flash", 0.0, 0.16)
		fade.parallel().tween_property(self, "hub_sting", 0.0, 0.16)
		return
	play_hero("block")
	var tw := create_tween()
	## Compress down into the vest, then spring up and settle.
	tw.tween_property(self, "hub_nudge", Vector2(0.0, 7.0), 0.055).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "hub_nudge", Vector2(0.0, -9.0), 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "hub_nudge", Vector2.ZERO, 0.14).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var fade2 := create_tween()
	fade2.tween_property(self, "hub_flash", 0.0, 0.28)
	fade2.parallel().tween_property(self, "hub_sting", 0.0, 0.28)
	if release_early:
		if get_tree() != null:
			await get_tree().create_timer(0.08).timeout
		return
	await _await_bound_tween(tw)


## Small player-hub hit / block tell. Not the faced-slice BLOCKED stamp.
## release_early: return after the knock snap so resolve overlaps the settle.
## PR-A #34 hurt: hp_shatter + HP number slam-in (hub badge only).
## One-shot cause picture for the next hurt floater (a Poison tick sets the droplet).
var hurt_icon: Texture2D = null


func play_hub_sting(kind: String, amount: int = 0, release_early: bool = false) -> void:
	hub_sting_kind = kind
	hub_sting = 1.0
	var c: Vector2 = _center()
	if kind == "hurt":
		play_hero("hit")
		if amount > 0:
			var hp_anchor: Vector2 = _badge_xy("hp", "number_anchor_from_c", Vector2(-42, 41))
			var hurt_f := {
				"pos": c + hp_anchor,
				"text": "-%s" % amount,
				"col": DOWN_COL,
				"t": 0.0,
				"life": FLOATER_LIFE,
			}
			if hurt_icon != null:
				hurt_f["icon"] = hurt_icon
				hurt_icon = null
			_add_floater(hurt_f)
			_start_hp_punch()
			var htw := create_tween()
			htw.tween_property(self, "hub_hp_flash", 0.0, 0.26)
			# HP number slam-in.
			if not JUICE.reduce_motion_on(self):
				_hp_punch_t = 0.18
			var host: Node = get_tree().current_scene if get_tree() != null else self
			var art = get("art") if "art" in self else null
			if art == null and host != null and "art" in host:
				art = host.get("art")
			JUICE.play_fx_or_fallback(host, art, "hp_shatter", c + hp_anchor, func() -> void:
				_burst_hub_hurt_fallback(c + hp_anchor)
			, 3.0, 14.0, 48)
	elif kind == "block":
		play_hero("block")
	var knock := Vector2(5.0, 3.0) if kind == "hurt" else Vector2(-2.5, 0.0)
	var dur: float = 0.30 if kind == "hurt" else 0.34
	var tw := create_tween()
	tw.tween_property(self, "hub_nudge", knock, 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "hub_nudge", Vector2.ZERO, dur - 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var fade := create_tween()
	fade.tween_property(self, "hub_sting", 0.0, dur)
	if release_early:
		# Knock snap is the tell; settle continues while resolve moves on.
		await get_tree().create_timer(0.06).timeout
		return
	await _await_bound_tween(tw)


func _burst_hub_hurt_fallback(at: Vector2) -> void:
	# Procedural red spark when hp_shatter frames are missing.
	var spr := Sprite2D.new()
	spr.centered = true
	spr.modulate = Color(0.9, 0.25, 0.2, 0.7)
	var img := Image.create(6, 6, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 1))
	spr.texture = ImageTexture.create_from_image(img)
	add_child(spr)
	spr.global_position = at
	var tw := spr.create_tween()
	tw.tween_property(spr, "scale", Vector2(6, 6), 0.18)
	tw.parallel().tween_property(spr, "modulate:a", 0.0, 0.18)
	tw.tween_callback(spr.queue_free)


func _await_bound_tween(tw: Tween) -> void:
	await AwaitUtil.bound_tween(self, tw)


## SLAIN stamp on the defeated seat. Always cleared when the tween ends —
## same contract as play_block — so it cannot linger over a replaced Cube
## (or any other follow-up occupant) after release_early returns.
func play_slay(index: int, release_early: bool = false) -> void:
	busy = true
	slay_kind = "slay"
	slay_index = index
	slay_t = 0.0
	var tw := create_tween()
	tw.tween_property(self, "slay_t", 1.0, SLAY_DURATION)
	tw.finished.connect(_clear_slay_stamp.bind(index), CONNECT_ONE_SHOT)
	if release_early:
		await get_tree().create_timer(SLAY_RELEASE).timeout
		busy = false
		return
	await _await_bound_tween(tw)
	_clear_slay_stamp(index)
	busy = false


func _clear_slay_stamp(index: int) -> void:
	if slay_kind == "slay" and slay_index == index:
		clear_slay()


func play_escape(index: int) -> void:
	busy = true
	slay_kind = "escape"
	slay_index = index
	slay_t = 0.0
	var tw := create_tween()
	tw.tween_property(self, "slay_t", 1.0, 0.5)
	await _await_bound_tween(tw)
	busy = false


## BLOCKED stamp on the attacking slice. Always cleared when the tween ends —
## it must not linger on the faced monster after Signpost or a blocked Take.
## release_early returns once the word is readable (slay_t > 0.18) so Take
## can overlap; the stamp still vanishes at 0.5s.
func play_block(index: int, release_early: bool = false) -> void:
	busy = true
	slay_kind = "block"
	slay_index = index
	slay_t = 0.0
	var tw := create_tween()
	tw.tween_property(self, "slay_t", 1.0, 0.5)
	tw.finished.connect(_clear_block_stamp.bind(index), CONNECT_ONE_SHOT)
	if release_early:
		await get_tree().create_timer(0.20).timeout
		busy = false
		return
	await _await_bound_tween(tw)
	_clear_block_stamp(index)
	busy = false


func _clear_block_stamp(index: int) -> void:
	if slay_kind == "block" and slay_index == index:
		clear_slay()


## `settle` plays the small wobble after the slice closes. Pass false when a Spin starts
## right away: the Spin is the motion, and the wobble is only a wait before it.
func collapse_slice(index: int, pin: int = -1, settle: bool = true) -> void:
	busy = true
	slay_index = index
	collapse = 0.0
	_bond_prev = _bond_pair_map()
	_bond_hold_diff = true
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_CUBIC)
	tw.set_ease(Tween.EASE_IN_OUT)
	if pin >= 0 and pin != index:
		tw.tween_method(
			func(v: float) -> void:
				collapse = v
				rot = rot_to_center(pin)
				queue_redraw(),
			0.0,
			1.0,
			COLLAPSE_DURATION
		)
	else:
		tw.tween_property(self, "collapse", 1.0, COLLAPSE_DURATION)
	await _await_bound_tween(tw)
	if pin >= 0 and pin != index:
		rot = rot_to_center(pin)
	elif settle:
		var base: float = rot
		var jostle := create_tween()
		jostle.tween_property(self, "rot", base + 0.04, 0.05)
		jostle.tween_property(self, "rot", base - 0.024, 0.055)
		jostle.tween_property(self, "rot", base, 0.055)
		await _await_bound_tween(jostle)
	# Leave collapse at 1 so remaining sprites stay on the closed wedges until
	# set_slices receives the shorter wheel. Resetting here popped n equal slices
	# back open, then shoved the portraits onto n-1 seats in one frame.
	busy = false
	_bond_hold_diff = true
	queue_redraw()


func prepare_expand(next: Array, face: int, index: int) -> void:
	slices = next
	facing_index = face
	_facing_for_bonds = face
	slay_index = index
	collapse = 1.0
	_fit_sig = ""
	queue_redraw()


func expand_slice(index: int) -> void:
	if index < 0 or index >= slices.size():
		return
	busy = true
	slay_index = index
	collapse = 1.0
	_bond_prev = _bond_pair_map()
	_bond_hold_diff = true
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_CUBIC)
	tw.set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "collapse", 0.0, COLLAPSE_DURATION)
	await _await_bound_tween(tw)
	slay_index = -1
	collapse = 0.0
	busy = false
	_bond_hold_diff = true
	queue_redraw()


func pulse_arrive(index: int) -> void:
	if index < 0 or index >= slices.size():
		return
	_lift[index] = 1.25
	queue_redraw()
	# Seat rings at dungeon setup: quieter variant. Full burst stays for spin land.
	_play_land_burst(index, true)
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_BACK)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_method(
		func(v: float) -> void:
			_lift[index] = v
			queue_redraw(),
		1.25,
		0.0,
		0.42
	)


func reset_nest_visual() -> void:
	nest_visual_scale = Vector2.ONE
	nest_visual_active = false
	nest_outline_only = false
	intro_blank = false
	intro_hubless_draw = false
	seat_slam.clear()
	seat_inertia.clear()
	## Clear Control-scale nest squash (Sprout draws via normal hub path).
	pivot_offset = Vector2.ZERO
	scale = Vector2.ONE
	_wood_shake = Vector2.ZERO
	## Nest is a new wheel — drop any leftover clear-collapse atlas hold.
	if wood_atlas_hold or _wood_atlas != null:
		clear_wood_atlas_hold()
	else:
		queue_redraw()


func set_nest_outline_only(on: bool) -> void:
	nest_outline_only = on
	queue_redraw()


func clear_seat_slam_state() -> void:
	seat_slam.clear()
	seat_inertia.clear()
	queue_redraw()


## Radial mid-angle for seat i (live rot). Used for slam flight direction.
func seat_mid_angle(i: int) -> float:
	var starts: PackedFloat32Array = _starts()
	if i < 0 or i >= starts.size():
		return -PI * 0.5
	return starts[i] + _span(i) * 0.5


## Outward unit dir for seat i (12 o'clock ≈ UP).
func seat_outward_dir(i: int) -> Vector2:
	return Vector2.from_angle(seat_mid_angle(i))


func _slam_ease(u: float) -> float:
	## Hard ease-in: slow start, slam home.
	u = clampf(u, 0.0, 1.0)
	return u * u * u


func _slam_offset_for(i: int) -> Vector2:
	if not seat_slam.has(i):
		return Vector2.ZERO
	var u: float = _slam_ease(float(seat_slam[i]))
	var dist: float = STONE_SLAM_DIST_PX * (1.0 - u)
	return seat_outward_dir(i) * dist


func set_nest_visual(sc: Vector2, active: bool) -> void:
	nest_visual_scale = sc
	## Squash via Control.scale + bottom-rim pivot so hub Sprout stays drawn
	## (draw_set_transform was clipping / misplacing the 137px Sprout mid-fall).
	nest_visual_active = false
	if active:
		var c: Vector2 = size * 0.5
		var rad: float = minf(size.x, size.y) * 0.5
		pivot_offset = c + Vector2(0.0, rad)
		scale = sc
	else:
		pivot_offset = Vector2.ZERO
		scale = Vector2.ONE
	queue_redraw()


func spawn_nest_dust_particles() -> void:
	## Landing dust behind the wheel along the bottom rim and out to the sides.
	if JUICE.reduce_motion_on(self):
		return
	var c: Vector2 = _center()
	var rad: float = _radius()
	var n: int = randi_range(8, 12)
	for i in n:
		var ang: float = PI * 0.5 + lerpf(-1.05, 1.05, float(i) / float(maxi(n - 1, 1)))
		var at_local: Vector2 = c + Vector2.from_angle(ang) * rad * randf_range(0.88, 1.02)
		at_local.x += randf_range(-18.0, 18.0)
		var at_global: Vector2 = get_global_transform() * at_local
		spawn_wheel_dust_puff(at_global, 1, true)
		if i % 2 == 0:
			spawn_wheel_splinters(at_global, 2, 1.1)


## Clockwise-from-top seat pop: scale 0.55→1 with slight inward slide, BACK ease, 0.20s each, 0.075s stagger.
func play_heavy_seat_pops(indices: Array = []) -> void:
	var seats: Array[int] = []
	if indices.is_empty():
		for i in slices.size():
			if str(slices[i].get("kind", "")) == "monster":
				seats.append(i)
	else:
		for raw in indices:
			seats.append(int(raw))
	if seats.is_empty():
		return
	seats = _order_seats_clockwise_from_top(seats)
	seat_pop.clear()
	for i in seats:
		seat_pop[i] = 0.0
	queue_redraw()
	var tw := create_tween()
	tw.set_parallel(true)
	for k in seats.size():
		var idx: int = seats[k]
		var delay: float = float(k) * SEAT_POP_STAGGER_S
		tw.tween_method(
			func(v: float, seat: int = idx) -> void:
				seat_pop[seat] = v
				queue_redraw(),
			0.0,
			1.0,
			SEAT_POP_DUR_S
		).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(func() -> void:
		seat_pop.clear()
		queue_redraw()
	)


func _order_seats_clockwise_from_top(seats: Array[int]) -> Array[int]:
	## Top = -PI/2. Godot 2D angles increase clockwise, so clockwise-from-top
	## is ascending mid from -PI/2 (12 → 3 → 6 → 9).
	var scored: Array = []
	var starts: PackedFloat32Array = _starts() if not slices.is_empty() else PackedFloat32Array()
	for i in seats:
		var mid: float = 0.0
		if i >= 0 and i < starts.size():
			mid = starts[i] + _span(i) * 0.5
		else:
			mid = float(i) * (TAU / float(maxi(seats.size(), 1))) + rot
		var from_top: float = fposmod(mid - (-PI * 0.5), TAU)
		scored.append({"i": i, "a": from_top})
	scored.sort_custom(func(a, b) -> bool: return float(a["a"]) < float(b["a"]))
	var out: Array[int] = []
	for row in scored:
		out.append(int(row["i"]))
	return out


func wood_collapse_duration_for(kill_n: int) -> float:
	## Keep ≤ 2.2s even with 6 simultaneous final kills; base single-kill ≈ 1.90s.
	var n: int = maxi(1, kill_n)
	var stagger: float = WOOD_CRACK_GAP_S
	if n > 1:
		var budget: float = WOOD_COLLAPSE_MAX_S - WOOD_SHUDDER_S - WOOD_FALL_S - 0.35
		stagger = minf(WOOD_CRACK_GAP_S, budget / float(n - 1))
	var chain: float = WOOD_SHUDDER_S + float(maxi(n - 1, 0)) * stagger
	if n == 1:
		chain += WOOD_SINGLE_BEAT_S
	var total: float = chain + WOOD_FALL_S + 0.40
	return clampf(total, 1.70, WOOD_COLLAPSE_MAX_S)


func configure_wood_collapse(kills: Array, duration: float = -1.0) -> void:
	wood_kill_order.clear()
	for raw in kills:
		wood_kill_order.append(int(raw))
	wood_single_weighty = wood_kill_order.size() == 1
	if duration > 0.0:
		wood_collapse_duration = duration
	else:
		wood_collapse_duration = wood_collapse_duration_for(wood_kill_order.size())
	_wood_shake = Vector2.ZERO
	wood_hub_drop = 0.0
	_wood_hub_gone = false
	_wood_burst_fired.clear()
	_wood_crack_puff_fired.clear()
	## Prefer a live viewport snapshot already captured (wood-only, pre-vacate).
	## Fall back only if capture was skipped (headless selftest without a frame).
	if _wood_atlas == null:
		_bake_wood_atlas_fallback()
	wood_atlas_hold = _wood_atlas != null
	_build_wood_break_edges()
	_rebuild_wood_polys()
	queue_redraw()


func has_wood_atlas() -> bool:
	return _wood_atlas != null


func clear_wood_atlas_hold() -> void:
	wood_atlas_hold = false
	wood_chrome_suppress = false
	_wood_atlas = null
	_wood_atlas_side = 0.0
	if _wood_poly_layer != null and is_instance_valid(_wood_poly_layer):
		_wood_poly_layer.visible = false
	queue_redraw()


## Victory seal face: biome plate + upright stone-relief etchings of seeded monsters.
## Plate is a separate node (never baked into the wood atlas). Sprout stays hub-sized on top.
func show_victory_seal(plate: Texture2D, seed_ids: Array) -> void:
	## Do not call hide_victory_seal() — that would clear victory_exit_blank mid-setup.
	if _victory_seal != null and is_instance_valid(_victory_seal):
		_victory_seal.queue_free()
	_victory_seal = null
	victory_seal_t = 0.0
	_victory_seal_sfx.clear()
	_wood_shake = Vector2.ZERO
	victory_exit_blank = false
	var face = preload("res://scripts/cabin/victory_seal_face.gd").new()
	face.name = "VictorySealFace"
	## Above wood polys / dust (z≈39) and the pip ring; Sprout overlay is on CanvasLayer 40.
	face.z_index = 80
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(face)
	## Match the wheel rect so the 594 disc lines up with the drawn wheel.
	face.set_anchors_preset(Control.PRESET_TOP_LEFT)
	face.position = Vector2.ZERO
	face.size = size
	var front: Texture2D = _wood_atlas
	face.setup(plate, seed_ids, front)
	_victory_seal = face
	victory_seal_t = 0.0
	_victory_seal_sfx.clear()
	## Keep wood look under the seal while the front face is visible; fold stays 0.
	fold = 0.0
	wood_atlas_hold = _wood_atlas != null
	if _pip_ring != null and is_instance_valid(_pip_ring):
		_pip_ring.visible = false
	queue_redraw()


func hide_victory_seal() -> void:
	if _victory_seal != null and is_instance_valid(_victory_seal):
		_victory_seal.queue_free()
	_victory_seal = null
	victory_seal_t = 0.0
	_victory_seal_sfx.clear()
	_wood_shake = Vector2.ZERO
	## Keep blanking the base wheel after the seal is gone (Pixel review #1091).
	## Next dungeon clears this via set_slices when hub_parade_hide is false.
	victory_exit_blank = true
	wood_atlas_hold = false
	if _wood_poly_layer != null and is_instance_valid(_wood_poly_layer):
		_wood_poly_layer.visible = false
	if _pip_ring != null and is_instance_valid(_pip_ring):
		_pip_ring.visible = false
	queue_redraw()


func has_victory_seal() -> bool:
	return _victory_seal != null and is_instance_valid(_victory_seal)


func victory_seal_node() -> Control:
	return _victory_seal


func set_victory_seal_t(t: float) -> void:
	victory_seal_t = maxf(0.0, t)
	if _victory_seal == null or not is_instance_valid(_victory_seal):
		return
	if _victory_seal.has_method("apply_t"):
		var shake: Vector2 = _victory_seal.apply_t(victory_seal_t)
		_wood_shake = shake
	## Seal side open (first edge-on swap): release wood-atlas hold and blank the
	## base wheel so only the seal face (and later background) remains.
	if victory_seal_t >= VICTORY_SEAL_FACE_SWAP_T:
		victory_exit_blank = true
		if wood_atlas_hold:
			wood_atlas_hold = false
		if _wood_poly_layer != null and is_instance_valid(_wood_poly_layer):
			_wood_poly_layer.visible = false
		if _pip_ring != null and is_instance_valid(_pip_ring):
			_pip_ring.visible = false
	_drive_victory_seal_sfx(victory_seal_t)
	queue_redraw()


func _drive_victory_seal_sfx(t: float) -> void:
	var host = get_parent()
	var sfx = host.get("sfx") if host != null else null
	if sfx == null:
		return
	## Stone only on this outro — no wood creaks/cracks/thunks.
	## First edge-on (face swap): short stone scrape.
	if t >= VICTORY_SEAL_FACE_SWAP_T and not _victory_seal_sfx.has("flip"):
		_victory_seal_sfx["flip"] = true
		if sfx.has_method("play_event"):
			sfx.play_event(&"anchor_petrify_crack", {"pitch_mul": 0.92, "db_offset": -10.0})
	## Second edge-on (twist): another quiet stone scrape.
	if t >= 1.792 and not _victory_seal_sfx.has("twist"):
		_victory_seal_sfx["twist"] = true
		if sfx.has_method("play_event"):
			sfx.play_event(&"anchor_petrify_crack", {"pitch_mul": 1.05, "db_offset": -12.0})
	## Impact slam: stone thunk (boulder hit). Face spawns stone dust/chips itself.
	if t >= VICTORY_SEAL_GRIND_START and not _victory_seal_sfx.has("impact"):
		_victory_seal_sfx["impact"] = true
		if sfx.has_method("play_event"):
			sfx.play_event(&"item.hit.big_boulder", {"pitch_mul": 0.92, "db_offset": -1.0})
	## Optional soft shimmer under the gold glint.
	if t >= 3.375 and not _victory_seal_sfx.has("glint"):
		_victory_seal_sfx["glint"] = true
		if sfx.has_method("play_event"):
			sfx.play_event(&"anchor_petrify_crack", {"pitch_mul": 1.35, "db_offset": -16.0})


## Snapshot the BossWheel with wedge chrome suppressed (wood fills + rim only).
## Live hub + Sprout still draw on every capture frame; the hub disc is punched
## out of the atlas so wedges never cover it and live hub redraws on top.
## Call while seats still hold their fill colors (before vacate). fold must be 0.
func capture_live_wood_atlas() -> void:
	fold = 0.0
	wood_hub_drop = 0.0
	_wood_hub_gone = false
	nest_visual_active = false
	nest_visual_scale = Vector2.ONE
	## HARD RULE: wood-only wedges for the collapse atlas.
	## Do NOT hide hub/Sprout — they stay live every frame; atlas punches the hub.
	var prev_suppress: bool = wood_chrome_suppress
	var prev_face: int = facing_index
	var prev_hover: int = hover_index
	var prev_sel: int = selected_index
	var prev_slay: int = slay_index
	var prev_slay_t: float = slay_t
	wood_chrome_suppress = true
	facing_index = -1
	hover_index = -1
	selected_index = -1
	slay_index = -1
	slay_t = 0.0
	queue_redraw()
	## Two frames so the wood-only wedge draw lands in the texture.
	## Headless DisplayServer never emits `frame_post_draw` — awaiting it
	## deadlocks dungeon clear (last-monster Poison / Bear Trap tip smoke).
	await get_tree().process_frame
	if DisplayServer.get_name() == "headless":
		await get_tree().process_frame
	else:
		await RenderingServer.frame_post_draw
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
	var vp := get_viewport()
	var full: Image = null
	if vp != null:
		var vtex: ViewportTexture = vp.get_texture()
		if vtex != null:
			full = vtex.get_image()
	if full == null or full.get_width() < 8:
		_restore_wood_capture_state(prev_suppress, prev_face, prev_hover, prev_sel, prev_slay, prev_slay_t)
		_bake_wood_atlas_fallback()
		wood_atlas_hold = _wood_atlas != null
		return
	var gr: Rect2 = get_global_rect()
	var vsize: Vector2 = vp.get_visible_rect().size
	if vsize.x < 1.0 or vsize.y < 1.0:
		_restore_wood_capture_state(prev_suppress, prev_face, prev_hover, prev_sel, prev_slay, prev_slay_t)
		_bake_wood_atlas_fallback()
		wood_atlas_hold = _wood_atlas != null
		return
	var img_sz := Vector2(float(full.get_width()), float(full.get_height()))
	var scale: Vector2 = img_sz / vsize
	var r := Rect2i(
		Vector2i(floor(gr.position.x * scale.x), floor(gr.position.y * scale.y)),
		Vector2i(ceil(gr.size.x * scale.x), ceil(gr.size.y * scale.y))
	)
	r = r.intersection(Rect2i(0, 0, full.get_width(), full.get_height()))
	if r.size.x < 16 or r.size.y < 16:
		_restore_wood_capture_state(prev_suppress, prev_face, prev_hover, prev_sel, prev_slay, prev_slay_t)
		_bake_wood_atlas_fallback()
		wood_atlas_hold = _wood_atlas != null
		return
	var crop: Image = full.get_region(r)
	_finalize_wood_atlas_image(crop)
	_restore_wood_capture_state(prev_suppress, prev_face, prev_hover, prev_sel, prev_slay, prev_slay_t)
	## Hold the wood look so vacated empties never flash dark before fold rises.
	wood_atlas_hold = _wood_atlas != null
	queue_redraw()


func _restore_wood_capture_state(
	prev_suppress: bool,
	prev_face: int,
	prev_hover: int,
	prev_sel: int,
	prev_slay: int,
	prev_slay_t: float
) -> void:
	wood_chrome_suppress = prev_suppress
	facing_index = prev_face
	hover_index = prev_hover
	selected_index = prev_sel
	slay_index = prev_slay
	slay_t = prev_slay_t


## Live hub disc + Sprout/hearts on top of the punched atlas hole.
## Atlas must never cover the hub — call this after every atlas/intact draw.
func _draw_live_hub_over_atlas(c: Vector2, radius: float) -> void:
	draw_circle(c, radius * HUB_FRAC, HUB)
	draw_arc(c, radius * HUB_FRAC, 0.0, TAU, 48, RING, 2.6, true)
	_draw_hub_block(c, radius)


func _finalize_wood_atlas_image(crop: Image) -> void:
	if crop == null or crop.get_width() < 16:
		_bake_wood_atlas_fallback()
		return
	## Punch the hub disc transparent so live hub / Sprout draw on top.
	## Slightly oversized vs HUB_FRAC so Sprout feet / hearts never stick in wedges.
	var side: int = mini(crop.get_width(), crop.get_height())
	var cx: float = float(crop.get_width()) * 0.5
	var cy: float = float(crop.get_height()) * 0.5
	var rad: float = float(side) * 0.5 - 2.0
	var hub_r: float = rad * HUB_FRAC * 1.08
	var goldish := 0
	var woodish := 0
	var opaque := 0
	for y in crop.get_height():
		for x in crop.get_width():
			var d: float = Vector2(float(x) + 0.5, float(y) + 0.5).distance_to(Vector2(cx, cy))
			if d <= hub_r:
				crop.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			if d > rad:
				continue
			var px: Color = crop.get_pixel(x, y)
			if px.a < 0.05:
				continue
			opaque += 1
			## Warm wood / gold rim samples — reject a bad crop (chrome / black).
			if px.r > 0.45 and px.g > 0.30 and px.b < 0.55:
				goldish += 1
			if px.r > 0.18 and px.g > 0.12 and px.b < 0.35:
				woodish += 1
	if opaque < 400 or (goldish < 30 and woodish < 120):
		_bake_wood_atlas_fallback()
		return
	_wood_atlas = ImageTexture.create_from_image(crop)
	_wood_atlas_side = float(maxi(crop.get_width(), crop.get_height()))


func wood_time_at_fold() -> float:
	## Cap below 1.0 so fold==1 never blanks the wheel mid-parade.
	return minf(fold, 0.999) * wood_collapse_duration


func _bake_wood_atlas_fallback() -> void:
	## Last-resort bake matching the live empty-wheel look: warm wood fill + thick gold rim.
	## No diagonal stripes.
	var side: int = maxi(64, int(ceil(_radius() * 2.0)) + 4)
	side = mini(side, 1024)
	var img := Image.create(side, side, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(float(side) * 0.5, float(side) * 0.5)
	var r: float = float(side) * 0.5 - 2.0
	var hub_r: float = r * HUB_FRAC
	## Seat wedge tints sampled from the live empty / filled look (tan wood family).
	var seat_cols: Array[Color] = [
		Color("6a4e32"), Color("5a4028"), Color("7a5a3a"),
		Color("4a3824"), Color("6e5234"), Color("584028"),
	]
	var n_seats: int = slices.size() if not slices.is_empty() else FOLD_GHOST_SEATS
	for y in side:
		for x in side:
			var p := Vector2(float(x) + 0.5, float(y) + 0.5)
			var d: float = p.distance_to(c)
			if d > r or d <= hub_r:
				continue
			var ang: float = (p - c).angle()
			var seat_i: int = int(floor(fposmod(ang - rot + PI, TAU) / (TAU / float(n_seats)))) % n_seats
			var base: Color = seat_cols[seat_i % seat_cols.size()]
			## Soft radial wood grain (concentric), not diagonal stripes.
			var grain: float = sin(d * 0.35) * 0.04 + cos(d * 0.11 + float(seat_i)) * 0.03
			var col: Color = base.lightened(grain)
			if d > r - 5.0:
				col = RING
			elif d > r - 10.0:
				col = col.lerp(RING, 0.55)
			elif d < hub_r + 3.0:
				col = col.lerp(RING, 0.35)
			img.set_pixel(x, y, col)
	_wood_atlas = ImageTexture.create_from_image(img)
	_wood_atlas_side = float(side)


func _build_wood_break_edges() -> void:
	## One shared jagged polyline per radial seat boundary (5–7 pts, 3–8 px offsets).
	_wood_break_edges.clear()
	var n: int = slices.size() if not slices.is_empty() else FOLD_GHOST_SEATS
	var base_span: float = TAU / float(n)
	var starts: PackedFloat32Array = _starts() if not slices.is_empty() else PackedFloat32Array()
	var c: Vector2 = _center()
	var radius: float = _radius()
	var hub_r: float = radius * HUB_FRAC
	for i in n:
		var edge_a: float
		if starts.is_empty():
			edge_a = float(i) * base_span + rot - base_span * 0.5
		else:
			edge_a = starts[i]
		var steps: int = 5 + (i % 3)  ## 5..7
		var pts := PackedVector2Array()
		var side_v: Vector2 = Vector2(-sin(edge_a), cos(edge_a))
		for s in steps + 1:
			var u: float = float(s) / float(steps)
			var along: float = lerpf(hub_r, radius, u)
			## Deterministic jagged offsets in 3..8 px so neighbors share the same edge.
			var jag: float = sin(u * 17.0 + edge_a * 4.1 + float(i) * 1.7) * 5.5
			jag += cos(u * 31.0 + float(i)) * 2.0
			jag = clampf(jag, -8.0, 8.0)
			if absf(jag) < 3.0:
				jag = 3.0 * signf(jag if jag != 0.0 else 1.0)
			pts.append(c + Vector2.from_angle(edge_a) * along + side_v * jag)
		_wood_break_edges.append(pts)


func _rebuild_wood_polys() -> void:
	## Falling wedges UV-mapped from the live wood snapshot; break edges shared.
	if _wood_poly_layer != null and is_instance_valid(_wood_poly_layer):
		_wood_poly_layer.queue_free()
	_wood_poly_layer = null
	_wood_polys.clear()
	if _wood_atlas == null:
		return
	if _wood_break_edges.is_empty():
		_build_wood_break_edges()
	_wood_poly_layer = Node2D.new()
	_wood_poly_layer.name = "WoodWedgeLayer"
	_wood_poly_layer.z_index = 2
	add_child(_wood_poly_layer)
	var n: int = slices.size() if not slices.is_empty() else FOLD_GHOST_SEATS
	var base_span: float = TAU / float(n)
	var starts: PackedFloat32Array = _starts() if not slices.is_empty() else PackedFloat32Array()
	var c: Vector2 = _center()
	var radius: float = _radius()
	var hub_r: float = radius * HUB_FRAC
	var side: float = _wood_atlas_side
	for i in n:
		var a0: float
		var a1: float
		if starts.is_empty():
			a0 = float(i) * base_span + rot - base_span * 0.5
			a1 = a0 + base_span
		else:
			a0 = starts[i]
			a1 = starts[i] + _span(i)
		var seat_mid: float = (a0 + a1) * 0.5
		var mid_pt: Vector2 = c + Vector2.from_angle(seat_mid) * ((hub_r + radius) * 0.5)
		var edge0: PackedVector2Array = _wood_break_edges[i] if i < _wood_break_edges.size() else PackedVector2Array()
		var edge1: PackedVector2Array = _wood_break_edges[(i + 1) % n] if not _wood_break_edges.is_empty() else PackedVector2Array()
		## Clean radial wedge for UV fill (jagged edges are outline-only — keeps triangulation valid).
		var pts_abs: PackedVector2Array = _wood_wedge_pts(c, radius, hub_r, a0, a1, false)
		var poly := Polygon2D.new()
		poly.texture = _wood_atlas
		poly.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var atlas_c := Vector2(side * 0.5, side * 0.5)
		var atlas_r: float = side * 0.5 - 2.0
		for p in pts_abs:
			pts.append(p - mid_pt)
			var local: Vector2 = (p - c) / maxf(radius, 1.0) * atlas_r
			uvs.append(atlas_c + local)
		poly.polygon = pts
		poly.uv = uvs
		poly.position = mid_pt
		poly.visible = false
		## 1px #100e0c outline — one Line2D per shared jagged edge (no cross-mid stroke).
		var outline0 := Line2D.new()
		outline0.width = 1.0
		outline0.default_color = WOOD_BREAK_OUTLINE
		outline0.joint_mode = Line2D.LINE_JOINT_SHARP
		outline0.begin_cap_mode = Line2D.LINE_CAP_BOX
		outline0.end_cap_mode = Line2D.LINE_CAP_BOX
		var edge0_local := PackedVector2Array()
		for ep in edge0:
			edge0_local.append(ep - mid_pt)
		outline0.points = edge0_local
		poly.add_child(outline0)
		var outline1 := Line2D.new()
		outline1.width = 1.0
		outline1.default_color = WOOD_BREAK_OUTLINE
		outline1.joint_mode = Line2D.LINE_JOINT_SHARP
		outline1.begin_cap_mode = Line2D.LINE_CAP_BOX
		outline1.end_cap_mode = Line2D.LINE_CAP_BOX
		var edge1_local := PackedVector2Array()
		for ep2 in edge1:
			edge1_local.append(ep2 - mid_pt)
		outline1.points = edge1_local
		poly.add_child(outline1)
		_wood_poly_layer.add_child(poly)
		_wood_polys.append({
			"node": poly,
			"outline": outline0,
			"outline1": outline1,
			"a0": a0,
			"a1": a1,
			"i": i,
			"mid": mid_pt,
			"seat_mid": seat_mid,
			"edge0": edge0,
			"edge1": edge1,
		})


func _wood_wedge_pts_from_edges(c: Vector2, radius: float, hub_r: float, a0: float, a1: float, edge0: PackedVector2Array, edge1: PackedVector2Array) -> PackedVector2Array:
	## Build a simple fan: rim arc, then a1 edge down, hub arc, then a0 edge up.
	## Skip duplicated endpoints so Geometry2D triangulation stays valid.
	var pts := PackedVector2Array()
	var steps: int = maxi(6, int(absf(a1 - a0) / 0.1))
	for s in steps + 1:
		var u: float = float(s) / float(steps)
		pts.append(c + Vector2.from_angle(lerpf(a0, a1, u)) * radius)
	## a1 edge rim→hub (edge1 stored hub→rim). Skip the rim endpoint (already added).
	if edge1.size() >= 2:
		for s in range(edge1.size() - 2, -1, -1):
			pts.append(edge1[s])
	else:
		pts.append(c + Vector2.from_angle(a1) * hub_r)
	## Hub arc a1 → a0 (skip first hub point if edge1 already placed it).
	for s in range(1, steps + 1):
		var u: float = float(s) / float(steps)
		pts.append(c + Vector2.from_angle(lerpf(a1, a0, u)) * hub_r)
	## a0 edge hub→rim (skip hub endpoint).
	if edge0.size() >= 2:
		for s in range(1, edge0.size()):
			pts.append(edge0[s])
	return pts


func _wood_wedge_pts(c: Vector2, radius: float, hub_r: float, a0: float, a1: float, jagged: bool) -> PackedVector2Array:
	## Legacy helper kept for textured attached draws when edges are ready.
	var n: int = _wood_break_edges.size()
	if jagged and n > 0:
		var i0: int = 0
		var best: float = 999.0
		for i in n:
			var ea: float = (a0)
			## Pick edge closest to a0 by first-point angle.
			var pts: PackedVector2Array = _wood_break_edges[i]
			if pts.is_empty():
				continue
			var ang: float = (pts[pts.size() - 1] - c).angle()
			var d: float = absf(angle_difference(ang, a0))
			if d < best:
				best = d
				i0 = i
		var edge0: PackedVector2Array = _wood_break_edges[i0]
		var edge1: PackedVector2Array = _wood_break_edges[(i0 + 1) % n]
		return _wood_wedge_pts_from_edges(c, radius, hub_r, a0, a1, edge0, edge1)
	var pts := PackedVector2Array()
	var steps: int = maxi(8, int(absf(a1 - a0) / 0.08))
	for s in steps + 1:
		var u: float = float(s) / float(steps)
		pts.append(c + Vector2.from_angle(lerpf(a0, a1, u)) * radius)
	for s in steps + 1:
		var u: float = float(s) / float(steps)
		pts.append(c + Vector2.from_angle(lerpf(a1, a0, u)) * hub_r)
	return pts


func _ensure_wheel_fx_frames() -> void:
	if not _wood_dust_frames.is_empty() and not _wood_splinter_tex.is_empty():
		return
	_wood_dust_frames.clear()
	for i in 6:
		var p: String = WOOD_DUST_DIR + "dust_puff_%d.png" % i
		if ResourceLoader.exists(p):
			_wood_dust_frames.append(load(p) as Texture2D)
	if _wood_dust_frames.is_empty():
		for i in 3:
			var old: String = "res://assets/dungeon/home/fx/dust_puff_f%d.png" % i
			if ResourceLoader.exists(old):
				_wood_dust_frames.append(load(old) as Texture2D)
		if _wood_dust_frames.is_empty() and ResourceLoader.exists(WOOD_DUST_FALLBACK_F0):
			_wood_dust_frames.append(load(WOOD_DUST_FALLBACK_F0) as Texture2D)
		elif _wood_dust_frames.is_empty() and ResourceLoader.exists(nest_dust_tex_path):
			_wood_dust_frames.append(load(nest_dust_tex_path) as Texture2D)
	_wood_splinter_tex.clear()
	for i in 3:
		var sp: String = WOOD_DUST_DIR + "splinter_%d.png" % i
		if ResourceLoader.exists(sp):
			_wood_splinter_tex.append(load(sp) as Texture2D)


## Animated dust puff (6 frames @ ~14 fps). Scale 0.7–1.3, random flip_h, outward+up drift.
func spawn_wheel_dust_puff(at_global: Vector2, count: int = 1, behind: bool = false) -> void:
	if JUICE.reduce_motion_on(self):
		return
	_ensure_wheel_fx_frames()
	if _wood_dust_frames.is_empty():
		return
	for _i in maxi(1, count):
		var sc: float = randf_range(0.7, 1.3)
		var flip: bool = randf() < 0.5
		var jitter: Vector2 = Vector2(randf_range(-14, 14), randf_range(-4, 10))
		var delay: float = randf_range(0.0, 0.08)
		var spr: AnimatedSprite2D = FX_ONESHOT.play(
			self, _wood_dust_frames, at_global + jitter, sc, WOOD_DUST_FPS, false, -2 if behind else 38, true, flip
		)
		if spr == null:
			continue
		if behind:
			spr.show_behind_parent = true
			spr.z_index = -2
		var drift_y: float = randf_range(22.0, 48.0)
		var drift_x: float = randf_range(-28.0, 28.0)
		var tw := spr.create_tween()
		if delay > 0.001:
			spr.visible = false
			tw.tween_callback(func() -> void: spr.visible = true).set_delay(delay)
		tw.tween_property(spr, "global_position", spr.global_position + Vector2(drift_x, -drift_y), 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Wood splinters that spin as they fly (larger / denser on breaks).
func spawn_wheel_splinters(at_global: Vector2, count: int = 4, scale_mul: float = 1.0) -> void:
	if JUICE.reduce_motion_on(self):
		return
	_ensure_wheel_fx_frames()
	for i in maxi(1, count):
		var spr := Sprite2D.new()
		spr.name = "WoodSplinter"
		spr.centered = true
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.z_index = 39
		if not _wood_splinter_tex.is_empty():
			spr.texture = _wood_splinter_tex[randi() % _wood_splinter_tex.size()]
		else:
			var chip := Image.create(6, 3, false, Image.FORMAT_RGBA8)
			chip.fill(Color(0, 0, 0, 0))
			for yy in 3:
				for xx in 6:
					if yy == 1 or (xx > 0 and xx < 5):
						chip.set_pixel(xx, yy, Color("6a4e32"))
			spr.texture = ImageTexture.create_from_image(chip)
		spr.scale = Vector2.ONE * randf_range(1.0, 1.5) * scale_mul
		spr.flip_h = randf() < 0.5
		add_child(spr)
		spr.global_position = at_global + Vector2(randf_range(-6, 6), randf_range(-6, 6))
		var ang: float = randf_range(-PI * 0.9, -PI * 0.1)
		var speed: float = randf_range(110.0, 260.0)
		var vel := Vector2.from_angle(ang) * speed
		var spin: float = randf_range(-18.0, 18.0)
		var life: float = randf_range(0.38, 0.62)
		var end_pos: Vector2 = spr.global_position + vel * life + Vector2(0, 0.5 * 480.0 * life * life)
		var tw := spr.create_tween()
		tw.set_parallel(true)
		tw.tween_property(spr, "global_position", end_pos, life).set_trans(Tween.TRANS_LINEAR)
		tw.tween_property(spr, "rotation", spr.rotation + spin * life, life)
		tw.tween_property(spr, "modulate:a", 0.0, life * 0.45).set_delay(life * 0.55)
		tw.chain().tween_callback(spr.queue_free)


func spawn_wood_break_burst(at: Vector2, weighty: bool = false) -> void:
	## Dust + spinning splinters at a crack/break. `at` is wheel-local.
	if JUICE.reduce_motion_on(self):
		return
	var at_global: Vector2 = get_global_transform() * at
	var dust_n: int = 6 if weighty else 4
	var splinter_n: int = 10 if weighty else 7
	spawn_wheel_dust_puff(at_global, dust_n, false)
	spawn_wheel_splinters(at_global, splinter_n, 1.15 if weighty else 1.0)


func _sync_wood_polys(t: float, c: Vector2, radius: float, plan: Dictionary) -> void:
	if _wood_polys.is_empty():
		return
	var kill_rows: Array = plan.get("kills", [])
	var follow_t: float = float(plan.get("follow_t", WOOD_SHUDDER_S))
	var used: Dictionary = plan.get("used", {})
	for row in _wood_polys:
		var poly: Polygon2D = row.get("node")
		if poly == null or not is_instance_valid(poly):
			continue
		var i: int = int(row.get("i", 0))
		var start_t: float = follow_t
		var weighty := false
		for kr in kill_rows:
			if int(kr["i"]) == i:
				start_t = float(kr["t"])
				weighty = bool(kr.get("weighty", false))
				break
		if not used.has(i) and not wood_kill_order.is_empty():
			start_t = follow_t
		elif wood_kill_order.is_empty():
			start_t = WOOD_SHUDDER_S + float(i) * 0.05
		var local: float = t - start_t
		var seat_mid: float = float(row.get("seat_mid", 0.0))
		var mid0: Vector2 = row.get("mid", c)
		var tip_dir: Vector2 = Vector2.from_angle(seat_mid)
		## Still attached: keep the Polygon2D at rest with the live atlas
		## (draw_polygon UV looked dark/empty on GLES — same atlas via Polygon2D is fine).
		if local < 0.0:
			poly.visible = true
			poly.position = mid0 + _wood_shake
			poly.rotation = 0.0
			poly.modulate.a = 1.0
			continue
		## Weighty single-kill: faster blast (shorter span + hard ease).
		var fall_span: float = WOOD_FALL_S * (0.42 if weighty else 1.0)
		var fu_raw: float = clampf(local / fall_span, 0.0, 1.0)
		var fu: float = fu_raw * fu_raw if weighty else _wood_fall_u(fu_raw)
		if fu >= 0.999:
			poly.visible = false
			continue
		poly.visible = true
		var out_max: float = radius * (1.55 if weighty else 0.55)
		var rot_max: float = (3.6 if weighty else 0.9) * signf(tip_dir.x + 0.001)
		var outward: float = lerpf(0.0, out_max, fu)
		var drop: float = (280.0 if weighty else 180.0) * fu * fu + 40.0 * fu
		var rot_add: float = lerpf(0.0, rot_max, fu)
		poly.position = mid0 + tip_dir * outward + Vector2(0, drop) + _wood_shake
		poly.rotation = rot_add
		poly.modulate.a = lerpf(1.0, 0.0, clampf((fu - 0.50) / 0.50, 0.0, 1.0))
		var bkey: String = "b%d" % i
		if not _wood_burst_fired.has(bkey):
			_wood_burst_fired[bkey] = true
			var burst_at: Vector2 = c + tip_dir * radius * 0.72
			spawn_wood_break_burst(burst_at, weighty)
			if weighty:
				## 4px hit shake on the killed wedge's blast.
				_wood_shake = Vector2(4.0, -2.0)


## Domino-beat: brief anticipation flash + lift on the source seat before its arc.
## Shorter and quieter than pulse_arrive / land burst — reads as "about to fire".
func pulse_seat(index: int, dur_s: float = 0.11) -> void:
	if index < 0 or index >= slices.size():
		return
	var life: float = maxf(0.03, dur_s)
	_flash[index] = 0.85
	_lift[index] = maxf(float(_lift.get(index, 0.0)), 0.55)
	queue_redraw()
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_method(
		func(v: float) -> void:
			_flash[index] = v
			queue_redraw(),
		0.85,
		0.0,
		life
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_method(
		func(v: float) -> void:
			_lift[index] = v
			queue_redraw(),
		0.55,
		0.0,
		life
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Gold ring at a seat. `quiet` ≈60% scale, lower alpha, no glints — for seating only.
func _play_land_burst(index: int, quiet: bool = false) -> void:
	if index < 0 or index >= slices.size():
		return
	var frames: Array = DUNGEON_ART.new().fx_frames("land_burst")
	if frames.is_empty():
		return
	var at: Vector2 = slice_portrait_global(index)
	var draw_scale: float = WHEEL_SPRITE_SCALE * (0.6 if quiet else 1.0)
	var spr: AnimatedSprite2D = FX_ONESHOT.play(self, frames, at, draw_scale, 14.0, false, 34)
	if spr != null and quiet:
		spr.modulate = Color(1, 1, 1, 0.45)
		# Drop glint-looking late frames so the seat ring stays a soft pulse.
		var anim_name := &"fx"
		if spr.sprite_frames != null and spr.sprite_frames.get_frame_count(anim_name) > 2:
			var keep: int = mini(2, spr.sprite_frames.get_frame_count(anim_name))
			while spr.sprite_frames.get_frame_count(anim_name) > keep:
				spr.sprite_frames.remove_frame(anim_name, spr.sprite_frames.get_frame_count(anim_name) - 1)


func hit_feedback(index: int, hp_lost: int, atk_delta: int = 0) -> void:
	if index < 0 or index >= slices.size():
		return
	_flash[index] = 0.5
	var pos: Vector2 = _hp_pos(index)
	if hp_lost > 0:
		_add_floater({"pos": pos, "text": "-%s" % hp_lost, "col": DOWN_COL, "t": 0.0, "life": FLOATER_LIFE})
	elif hp_lost < 0:
		_add_floater({"pos": pos, "text": "+%s" % -hp_lost, "col": UP_COL, "t": 0.0, "life": FLOATER_LIFE})
	if atk_delta < 0:
		_add_floater({"pos": _atk_pos(index), "text": "%s" % atk_delta, "col": DOWN_COL, "t": 0.0, "life": FLOATER_LIFE})
	elif atk_delta > 0:
		_add_floater({"pos": _atk_pos(index), "text": "+%s" % atk_delta, "col": UP_COL, "t": 0.0, "life": FLOATER_LIFE})
	queue_redraw()


func rotation_for_index(index: int) -> float:
	var n: int = _n()
	var ang: float = TAU / float(n)
	var center_at_zero: float = float(index) * ang + ang * 0.5
	return SIX - center_at_zero


func _seg_under_pointer() -> int:
	var n: int = _n()
	var ang: float = TAU / float(n)
	var shifted: float = fposmod(SIX - rot - ang * 0.5, TAU)
	return posmod(int(floor(shifted / ang)), n)


func rotation_for_top(index: int) -> float:
	return rotation_for_index(index) + PI


func rotate_index_to_top(index: int, dur: float = 0.42) -> void:
	if index < 0 or index >= slices.size():
		return
	## Selftests assert the vacated hole is already empty here (no dead portrait).
	var seat: Dictionary = slices[index] if typeof(slices[index]) == TYPE_DICTIONARY else {}
	set_meta("rotate_top_index", index)
	set_meta("rotate_top_kind", str(seat.get("kind", "")))
	set_meta("rotate_top_card", str(seat.get("card_id", seat.get("loot_id", ""))))
	var target: float = rotation_for_top(index)
	var delta: float = fposmod(target - rot + PI, TAU) - PI
	if absf(delta) < 0.01:
		rot = fposmod(target, TAU)
		return
	busy = true
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_CUBIC)
	tw.set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "rot", rot + delta, dur)
	await _await_bound_tween(tw)
	rot = fposmod(rot, TAU)
	busy = false
	queue_redraw()


func rot_to_center(index: int) -> float:
	if index < 0 or index >= slices.size():
		return rot
	var mid: float = _span(index) * 0.5
	for i in index:
		mid += _span(i)
	return SIX - mid


func snap_to_index(index: int) -> void:
	if index < 0 or index >= slices.size():
		return
	rot = fposmod(rotation_for_index(index), TAU)
	facing_index = index
	queue_redraw()


func set_moves(left: int, cap: int) -> void:
	# PR-A #36: spend = pip pop out+shrink; gain = pip pop in 1.3 overshoot; empty shake.
	var prev: int = hub_moves
	hub_moves = maxi(0, left)
	hub_moves_max = maxi(0, cap)
	if JUICE.reduce_motion_on(self):
		queue_redraw()
		return
	if hub_moves < prev:
		# Spend: pip pops out + shrink.
		_moves_pip_scale = 1.15
		var tw := create_tween()
		tw.tween_property(self, "_moves_pip_scale", 0.7, 0.08)
		tw.tween_property(self, "_moves_pip_scale", 1.0, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if hub_moves <= 0:
			# Empty: 0-Moves shake 4px ×3 + dim.
			var base_nudge := hub_nudge
			var sh := create_tween()
			for _i in 3:
				sh.tween_property(self, "hub_nudge", base_nudge + Vector2(4, 0), 0.03)
				sh.tween_property(self, "hub_nudge", base_nudge + Vector2(-4, 0), 0.03)
			sh.tween_property(self, "hub_nudge", base_nudge, 0.04)
			hub_flash = 0.4
	elif hub_moves > prev:
		# Gain: pip pops in 1.3 overshoot.
		_moves_pip_scale = 0.6
		var tw2 := create_tween()
		tw2.tween_property(self, "_moves_pip_scale", 1.3, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw2.tween_property(self, "_moves_pip_scale", 1.0, 0.10)
	queue_redraw()


func punch_moves(wiping: bool = false) -> void:
	## Crisp Moves-UI flash (Speed Demon wipe / +2 grant). Reuses hub flash.
	## PR-A #36 hub/pip only — wheel geometry untouched.
	hub_flash = 1.0 if wiping else 0.85
	var tw := create_tween()
	tw.tween_property(self, "hub_flash", 0.0, 0.18 if wiping else 0.14)
	if wiping and not JUICE.reduce_motion_on(self):
		_moves_pip_scale = 1.2
		tw.parallel().tween_property(self, "_moves_pip_scale", 0.75, 0.10)
		tw.tween_property(self, "_moves_pip_scale", 1.0, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif not wiping and not JUICE.reduce_motion_on(self):
		_moves_pip_scale = 0.7
		tw.parallel().tween_property(self, "_moves_pip_scale", 1.3, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "_moves_pip_scale", 1.0, 0.10)
	queue_redraw()


func set_ability_avoids(rects: Array) -> void:
	_ability_avoids = rects
	_sync_ability_cards()


func recenter_on(index: int, dur: float = 0.28) -> void:
	if index < 0 or index >= slices.size():
		return
	var target: float = rotation_for_index(index)
	var delta: float = fposmod(target - rot + PI, TAU) - PI
	if absf(delta) < 0.01:
		rot = fposmod(target, TAU)
		return
	_kill_recenter()
	busy = true
	_recenter_tween = create_tween()
	_recenter_tween.set_trans(Tween.TRANS_CUBIC)
	_recenter_tween.set_ease(Tween.EASE_OUT)
	_recenter_tween.tween_property(self, "rot", rot + delta, dur)
	var guard := 0
	while _recenter_tween != null and _recenter_tween.is_valid() and _recenter_tween.is_running() and guard < 90:
		await get_tree().process_frame
		guard += 1
	if _recenter_tween != null and _recenter_tween.is_valid():
		rot = fposmod(rot, TAU)
	_recenter_tween = null
	busy = false
	queue_redraw()


func spin_to(index: int) -> void:
	if _spin_tween != null:
		_spin_tween.kill()
	if slay_index >= 0:
		clear_slay()
	## New Spin: drop any frozen Block forge / ice ring over the Take arc.
	var host: Node = get_tree().current_scene if get_tree() != null else self
	JUICE.clear_block_ring_fx(host)
	spinning = true
	FX_BUDGET.set_spinning(true)
	facing_index = -1
	hover_index = -1
	preview.clear()
	for card in _ability_cards:
		card.visible = false
	queue_redraw()
	var target: float = rotation_for_index(index)
	var instant: bool = OS.has_feature("editor") and bool(get_meta("qa_instant", false))
	if instant:
		rot = fposmod(target, TAU)
		spinning = false
		FX_BUDGET.set_spinning(false)
		facing_index = index
		play_pointer_land()
		_play_land_burst(index)
		_arm_win_rim()
		queue_redraw()
		return
	var delta: float = fposmod(target - rot, TAU)
	if delta < 0.45:
		delta += TAU
	delta += TAU
	_spin_tween = create_tween()
	_spin_tween.set_ignore_time_scale(true)
	_spin_tween.set_trans(Tween.TRANS_CUBIC)
	_spin_tween.set_ease(Tween.EASE_IN_OUT)
	_tick_seg = -1
	_tick_last_rot = rot
	_peak_omega = 0.0
	_spin_tween.tween_property(self, "rot", rot + delta, SPIN_DURATION / maxf(1.0, spin_speed))
	await _await_bound_tween(_spin_tween)
	rot = fposmod(rot, TAU)
	spinning = false
	FX_BUDGET.set_spinning(false)
	facing_index = index
	play_pointer_land()
	_play_land_burst(index)
	_arm_win_rim()
	_play_threat()
	queue_redraw()


func _arm_win_rim() -> void:
	## R2-B #76: gold facing-wedge pulse. Does not touch spin tween / SPIN_DURATION.
	_win_rim_rm = JUICE.reduce_motion_on(self)
	_win_rim_t = 0.2 if _win_rim_rm else 0.5
	queue_redraw()


func _kill_recenter() -> void:
	if _recenter_tween != null:
		_recenter_tween.kill()
		_recenter_tween = null
	busy = false


func kill_spin() -> void:
	if _spin_tween != null:
		_spin_tween.kill()
		_spin_tween = null
	spinning = false
	FX_BUDGET.set_spinning(false)
	_kill_recenter()
	## Undo / invalidate must never leave the wheel claiming busy after a kill.
	busy = false


func _n() -> int:
	return maxi(slices.size(), 1)


func _center() -> Vector2:
	return size * 0.5


func _play_threat() -> void:
	if _threat_tween != null:
		_threat_tween.kill()
	threat_t = 0.0
	_threat_tween = create_tween()
	_threat_tween.tween_property(self, "threat_t", 1.0, 0.72).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _radius() -> float:
	# 0.50 of the 640 wheel (R=320) so 64-native Deadly seats (128px on-screen)
	# keep wedge clearance next to 48-native (96px) neighbors on dense rings.
	return minf(size.x, size.y) * 0.50


func _process(delta: float) -> void:
	_glow_t += delta
	if _ptr_kick > 0.0:
		# Decay 1→0 over ~0.07s.
		_ptr_kick = maxf(0.0, _ptr_kick - delta / 0.07)
		queue_redraw()
	if _win_rim_t > 0.0:
		_win_rim_t = maxf(0.0, _win_rim_t - delta)
		queue_redraw()
	if not _heart_slot_fx.is_empty():
		var keep_fx: Dictionary = {}
		for k in _heart_slot_fx.keys():
			var ent: Dictionary = _heart_slot_fx[k]
			ent["t"] = float(ent.get("t", 0.0)) + delta
			if float(ent["t"]) < float(ent.get("life", 0.4)):
				keep_fx[k] = ent
		_heart_slot_fx = keep_fx
		queue_redraw()
	if not _shot_polys.is_empty():
		_shot_u = fposmod(_shot_u + delta / 1.15, 1.0)
	if not _hover_tele_seats.is_empty():
		if not JUICE.reduce_motion_on(self):
			_hover_tele_u = fposmod(_hover_tele_u + delta / 1.15, 1.0)
		queue_redraw()
	# One angle for the whole wheel. Seats used to snap in 0.02 rad steps while the wedges eased, so the art looked like it was stuttering against the rim.
	var hint_goal: float = -0.32 * float(move_hint_dir)
	var hint_k: float = 1.0 - exp(-delta * 8.0)
	if _magnet_tugging():
		_magnet_tug_tick(delta)
	else:
		_hint_ang = lerpf(_hint_ang, hint_goal, hint_k)
		if absf(_hint_ang - hint_goal) < 0.0004:
			_hint_ang = hint_goal
	move_hint_amt = clampf(absf(_hint_ang) / 0.32, 0.0, 1.0)
	var anim_dirty: bool = false
	for k in _bond_anim.keys():
		var ent: Dictionary = _bond_anim[k]
		ent["t"] = float(ent.get("t", 0.0)) + delta
		_bond_anim[k] = ent
		anim_dirty = true
	if anim_dirty:
		queue_redraw()
	if spinning:
		var drot: float = absf(rot - _tick_last_rot)
		_tick_last_rot = rot
		var omega: float = drot / maxf(delta, 0.0001)
		if omega > _peak_omega:
			_peak_omega = omega
		var speed01: float = omega / maxf(_peak_omega, 0.001)
		var seg: int = _seg_under_pointer()
		if seg != _tick_seg:
			_tick_seg = seg
			segment_passed.emit(seg, speed01)
			play_pointer_tick()
	for i in slices.size():
		var want: float = 0.0
		if not spinning:
			if i == selected_index and facing_index < 0:
				want = 0.62 + 0.28 * sin(_glow_t * 5.0)
			elif threat_indices.has(i) and facing_index < 0:
				want = 0.72 + 0.28 * sin(_glow_t * 7.0)
			elif highlight == "mark" and i < slices.size() and bool(slices[i].get("markable", false)):
				want = 0.78 + 0.22 * absf(sin(_glow_t * 6.5))
			elif i == hover_index:
				want = 0.7
			elif i == facing_index:
				want = 0.12
		var cur: float = float(_lift.get(i, 0.0))
		var nxt: float = lerpf(cur, want, clampf(delta * 10.0, 0.0, 1.0))
		if absf(nxt - cur) > 0.002:
			_lift[i] = nxt
		else:
			_lift[i] = want
	var keep: Array = []
	for f in _floaters:
		f["t"] = float(f["t"]) + delta
		if float(f["t"]) < float(f["life"]):
			keep.append(f)
	_floaters = keep
	var gkeep: Array = []
	for g in _pt_ghosts:
		g["t"] = float(g["t"]) + delta
		if float(g["t"]) < float(g["life"]):
			gkeep.append(g)
	_pt_ghosts = gkeep
	var flash_keep := {}
	for k in _flash.keys():
		var t: float = float(_flash[k]) - delta
		if t > 0.0:
			flash_keep[k] = t
	_flash = flash_keep
	var burn_keep := {}
	for bk in _burn.keys():
		var bv: float = float(_burn[bk]) - delta * 1.6
		if bv > 0.02:
			burn_keep[bk] = bv
	_burn = burn_keep
	var punch_keep := {}
	for pk in _hp_punch.keys():
		var pv: float = float(_hp_punch[pk]) - delta * 3.4
		if pv > 0.02:
			punch_keep[pk] = pv
	_hp_punch = punch_keep
	var atk_punch_keep := {}
	for ak in _atk_punch.keys():
		var av: float = float(_atk_punch[ak]) - delta * 3.4
		if av > 0.02:
			atk_punch_keep[ak] = av
	_atk_punch = atk_punch_keep
	_hero_tick(delta)
	_tick_shroud_anims(delta)
	if not spinning:
		_poll_tutorial_hover()
		_sync_chrome_hover()
		_sync_mark_hover()
		_sync_pip_hover()
		_sync_ability_cards()
		# Mid-spin: `rot` setter already queue_redraws each tween tick.
		# note_wheel lives in `_draw` (truthful, same as hall).
		if _wheel_wants_live_draw():
			_queue_decor_redraw(delta)


func _wheel_wants_live_draw() -> bool:
	if not _seat_slash.is_empty() or not _shot_polys.is_empty():
		return true
	# Hit / punch / burn / floater reads always paint — attack must stay readable.
	if not _floaters.is_empty() or not _pt_ghosts.is_empty():
		return true
	if not _flash.is_empty() or not _hp_punch.is_empty() or not _atk_punch.is_empty() or not _burn.is_empty():
		return true
	if not _bond_anim.is_empty():
		return true
	if phantom_veil_all:
		return true
	for shroud_s in slices:
		if bool(shroud_s.get("phantom_shroud", false)):
			return true
	for shroud_ent in _shroud_play.values():
		var shroud_kind: String = str(shroud_ent.get("kind", ""))
		if shroud_kind == "cover" or shroud_kind == "uncover":
			return true
	# Non-loop hub combat anims (swipe / grab / hit / attack) need paced
	# redraws — `_on_hero_frame` already queues, but decor capping still
	# applies between advances when heavy FX is up.
	if hub_sprout_on and not hub_parade_hide and not _hero_is_loop(hero_anim) and not _hero_hold and not _hero_frozen:
		return true
	# During attack/slash heavy, pause decorative-only live draws (hover,
	# selected/threat pulse, draft glow, hall-adjacent poison bob, rage
	# seat fire, hint arc). Seat idles already freeze via `_wheel_idle_held`.
	if FX_BUDGET.hold_low_priority_idles():
		return false
	if facing_index < 0 and (selected_index >= 0 or not threat_indices.is_empty()):
		return true
	if hover_index >= 0:
		return true
	if _mark_hover:
		return true
	for marked in slices:
		if bool(marked.get("hunter_mark", false)):
			return true
	if hurt_preview or draft_glow or hub_poison > 0:
		return true
	if absf(_hint_ang) > 0.0004:
		return true
	# Magneton never stops pulling: his seat keeps animating while unfaced.
	if _magnet_any_live() and not JUICE.reduce_motion_on(self):
		return true
	for s in slices:
		if bool(s.get("rage_fire", false)):
			return true
	if _who_ring_any():
		return true
	return false


func _queue_decor_redraw(delta: float) -> void:
	# Uses CombatFxBudget.decor_step(): heavy→4fps, else→12fps (web + desktop
	# fight-idle). Spin redraws come from the `rot` setter, not this path.
	# note_wheel is counted in `_draw`.
	var step: float = FX_BUDGET.decor_step()
	if step <= 0.0:
		queue_redraw()
		return
	_decor_wait -= delta
	if _decor_wait > 0.0:
		return
	_decor_wait = step
	queue_redraw()


func slice_at(local: Vector2) -> int:
	if slices.is_empty() or spinning or busy:
		return -1
	var c: Vector2 = _center()
	var v: Vector2 = local - c
	var radius: float = _radius()
	var d: float = v.length()
	# Outer band reaches past Deadly 128px seats + 160px who-rings near the rim.
	if d < radius * 0.14 or d > radius * 1.42:
		return -1
	var a: float = fposmod(v.angle() - rot, TAU)
	var starts: PackedFloat32Array = _starts()
	var n: int = slices.size()
	for i in n:
		var a0: float = fposmod(starts[i] - rot, TAU)
		var a1: float = a0 + _span(i)
		if a >= a0 and a < a1:
			return i
		if a1 > TAU and a < a1 - TAU:
			return i
	return clampi(int(a / (TAU / float(n))), 0, n - 1)


func _gui_input(event: InputEvent) -> void:
	## Feel pass B: motion still updates hover while spinning/busy; only clicks are blocked.
	if event is InputEventMouseMotion:
		var i: int = slice_at(event.position)
		if i != hover_index:
			hover_index = i
			slice_hovered.emit(i)
			queue_redraw()
		return
	## A finger cannot hover, so a tap on a seat also reads it. Touch arrives here as an
	## emulated mouse press.
	if event is InputEventMouseButton and event.pressed and event.device == InputEvent.DEVICE_ID_EMULATION:
		var tapped: int = slice_at(event.position)
		if tapped != hover_index:
			hover_index = tapped
			slice_hovered.emit(tapped)
			queue_redraw()
	if spinning or busy:
		return
	if event is InputEventMouseButton and event.pressed:
		var i2: int = slice_at(event.position)
		if i2 < 0:
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			slice_clicked.emit(i2)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			slice_right_clicked.emit(i2)


func _on_mouse_out() -> void:
	## Always clear hover_index. Tutorial poll / hover reconciler re-applies if
	## the cursor is still on a seat (click shield can fake a leave).
	if hover_index != -1:
		hover_index = -1
		slice_hovered.emit(-1)
		queue_redraw()
	_set_mark_hover(false)


func _lift_of(i: int) -> float:
	return float(_lift.get(i, 0.0))


func _weight(i: int) -> float:
	if i == slay_index and collapse > 0.0:
		return maxf(1.0 - collapse, 0.0)
	return 1.0


func _span(i: int) -> float:
	var tot: float = 0.0
	for j in slices.size():
		tot += _weight(j)
	if tot <= 0.0:
		return TAU / float(_n())
	return TAU * _weight(i) / tot


func _move_hint_angle() -> float:
	# Left hover is move_hint_dir +1. That click faces the monster on the left,
	# and the wheel turns counterclockwise to get there.
	return _hint_ang


func _starts() -> PackedFloat32Array:
	return _wedge_starts(rot + _move_hint_angle())


func _wedge_starts(base_angle: float) -> PackedFloat32Array:
	var n: int = slices.size()
	var s := PackedFloat32Array()
	s.resize(n)
	var a: float = base_angle
	for i in n:
		s[i] = a
		a += _span(i)
	return s


func _dir_of(i: int) -> Vector2:
	var starts: PackedFloat32Array = _starts()
	if i < 0 or i >= starts.size():
		return Vector2.DOWN
	var mid: float = starts[i] + _span(i) * 0.5
	return Vector2.from_angle(mid)


func _bezel_pos(i: int) -> Vector2:
	return _hp_pos(i)


func _spoke(i: int) -> Dictionary:
	# Fit + seat chrome live in base (rot=0) space; spin the whole spoke by
	# live wheel angle + move-hint. Keeps pass6 fit cached across a Spin.
	var built: Dictionary = _spoke_rest(i)
	return _spin_spoke(built, rot + _move_hint_angle())


func _spoke_rest(i: int) -> Dictionary:
	var c: Vector2 = _center()
	# Base-space geometry (rot=0). `_spoke` applies live rot + hint.
	var starts: PackedFloat32Array = _wedge_starts(0.0)
	var dir: Vector2 = Vector2.DOWN
	if i >= 0 and i < starts.size():
		dir = Vector2.from_angle(starts[i] + _span(i) * 0.5)
	var tan: Vector2 = Vector2(-dir.y, dir.x)
	var lift: float = _lift_of(i)
	# Slay push must use base dir here — `_dir_of` is live (rot+hint).
	var push: Vector2 = Vector2.ZERO
	if i == slay_index and collapse > 0.0:
		push = dir * collapse * _radius() * 0.42
	## Stone-slam: whole spoke flies in from outside along radial dir.
	var slam_off: Vector2 = Vector2.ZERO
	if seat_slam.has(i):
		var u: float = _slam_ease(float(seat_slam[i]))
		slam_off = dir * (STONE_SLAM_DIST_PX * (1.0 - u))
	var origin: Vector2 = c + dir * (lift * 8.0) + push + slam_off
	var r: float = _radius() + lift * 12.0
	var sz: Vector2 = _seat_sprite_size(i)
	var w: float = sz.x
	var h: float = sz.y
	var feet: Vector2 = origin
	var table: Array = _fit_table(slices.size())
	if i >= 0 and i < table.size():
		if collapse > 0.001 and slay_index >= 0:
			# Fit table is the equal-n rest pose. During close, keep each
			# sprite on the live wedge ray so portraits ride the growing seats.
			var rad: float = ((table[i] as Vector2) - c).length()
			feet = c + dir * rad + dir * (lift * 8.0) + push + slam_off
		else:
			feet = table[i] + dir * (lift * 8.0) + push + slam_off
	else:
		feet = origin + dir * (r * 0.60)
	if _breathe_bob(i):
		var odd: int = int(_glow_t / 0.6 + float(i) * 0.37) % 2
		feet += Vector2(0, -4.0 if odd == 1 else 0.0)
	var port: Vector2 = feet - Vector2(0, h * 0.5)
	# Deadly seats are 128px wide; keep HP/ATK just outside the sprite edge.
	var dx: float = clampf(w * 0.5 + 4.0, 30.0, 72.0)
	var hp: Vector2 = feet + Vector2(-dx, -8.0)
	var atk: Vector2 = feet + Vector2(dx, -8.0)
	var tag_w: float = _tag_width_px(i)
	var tag_h: float = _tag_height_px(i)
	var tag_rect := Rect2(Vector2(feet.x - tag_w * 0.5, feet.y + 10.0), Vector2(tag_w, tag_h))
	var icon_px := 36.0
	var atk_rect := Rect2(atk - Vector2(icon_px * 0.5, icon_px * 0.5), Vector2(icon_px, icon_px))
	var hp_rect := Rect2(hp - Vector2(icon_px * 0.5, icon_px * 0.5), Vector2(icon_px, icon_px))
	var shell := tag_rect.grow_individual(18.0, 2.0, 4.0, 2.0)
	var steps := 0
	while steps < 16 and (shell.intersects(atk_rect.grow(4.0)) or shell.intersects(hp_rect.grow(4.0))):
		tag_rect.position.y += 4.0
		shell.position.y += 4.0
		steps += 1
	var medal := Vector2(tag_rect.position.x - 2.0, tag_rect.position.y + tag_h * 0.5)
	var sprite_rect := Rect2(Vector2(feet.x - w * 0.5, feet.y - h), Vector2(w, h))
	return {
		"c": c,
		"dir": dir,
		"tan": tan,
		"origin": origin,
		"r": r,
		"win": h if h > 1.0 else WHEEL_SPRITE_MAX,
		"plate_r": maxf(w, h) * 0.5 if h > 1.0 else 48.0,
		"port": port,
		"feet": feet,
		"name": Vector2(feet.x, feet.y + 60.0),
		"atk": atk,
		"hp": hp,
		"tag_rect": tag_rect,
		"medal": medal,
		"sprite_rect": sprite_rect,
		"span": _span(i),
	}


func slice_portrait_global(i: int) -> Vector2:
	if i < 0 or i >= slices.size():
		return global_position
	var local: Vector2 = _spoke(i)["port"]
	return get_global_transform() * local


func slice_avoid_global(i: int) -> Rect2:
	if i < 0 or i >= slices.size():
		return Rect2(global_position, Vector2(8, 8))
	var sp: Dictionary = _spoke(i)
	var local: Rect2 = sp.get("sprite_rect", Rect2())
	var tag: Rect2 = sp.get("tag_rect", Rect2())
	if tag.size.x > 1.0:
		local = local.merge(tag)
	var medal: Vector2 = sp.get("medal", Vector2.ZERO)
	local = local.merge(Rect2(medal - Vector2(MEDAL_PX * 0.5, MEDAL_PX * 0.5), Vector2(MEDAL_PX, MEDAL_PX)))
	local = local.merge(Rect2(sp["hp"] - Vector2(BADGE_ICON_PX * 0.5, BADGE_ICON_PX * 0.5), Vector2(BADGE_ICON_PX, BADGE_ICON_PX)))
	local = local.merge(Rect2(sp["atk"] - Vector2(BADGE_ICON_PX * 0.5, BADGE_ICON_PX * 0.5), Vector2(BADGE_ICON_PX, BADGE_ICON_PX)))
	return _xform_rect(local)


func hub_edge_global(i: int) -> Vector2:
	var c: Vector2 = _center()
	var dir: Vector2 = _dir_of(i)
	var hub_r: float = _radius() * HUB_FRAC
	return get_global_transform() * (c + dir * (hub_r + 40.0))


func qa_hover_chrome(i: int) -> void:
	hover_index = i
	_chrome_hover = i
	_sync_ability_cards()
	queue_redraw()


func fit_clearances() -> Array:
	_fit_table(slices.size())
	return _fit_clearance.duplicate()


func _xform_rect(r: Rect2) -> Rect2:
	var xf: Transform2D = get_global_transform()
	var p1: Vector2 = xf * r.position
	var p2: Vector2 = xf * (r.position + Vector2(r.size.x, 0))
	var p3: Vector2 = xf * (r.position + Vector2(0, r.size.y))
	var p4: Vector2 = xf * r.end
	var tl := Vector2(minf(minf(p1.x, p2.x), minf(p3.x, p4.x)), minf(minf(p1.y, p2.y), minf(p3.y, p4.y)))
	var br := Vector2(maxf(maxf(p1.x, p2.x), maxf(p3.x, p4.x)), maxf(maxf(p1.y, p2.y), maxf(p3.y, p4.y)))
	return Rect2(tl, br - tl)


func hp_global(i: int) -> Vector2:
	if i < 0 or i >= slices.size():
		return global_position
	return get_global_transform() * _hp_pos(i)


func atk_global(i: int) -> Vector2:
	if i < 0 or i >= slices.size():
		return global_position
	return get_global_transform() * _atk_pos(i)


func hub_hearts_global() -> Vector2:
	var laid: Dictionary = _heart_arc_layout()
	var pts: Array = laid.get("pts", [])
	if pts.is_empty():
		return get_global_transform() * _center()
	var mid: int = int(pts.size() / 2)
	return get_global_transform() * pts[mid]


func hub_center_global() -> Vector2:
	return get_global_transform() * _center()


## Shipped draw size for hub Sprout (64 native × HUB_SPROUT_SCALE), rounded.
static func hub_sprout_draw_px() -> float:
	return roundf(HUB_SPROUT_NATIVE * HUB_SPROUT_SCALE)


## Local hub Sprout texture rect (uniform scale, centered on hub + hub_nudge).
## Ignores hero_run/layout.json texture_top_left (authored for the old 96px run-hero).
func hub_sprout_rect_local() -> Rect2:
	return _hub_hero_rect(_center())


func _hub_hero_rect(c: Vector2) -> Rect2:
	var sz: float = hub_sprout_draw_px()
	var top := Vector2(-sz * 0.5, -sz * 0.5)
	var rect := Rect2(c + top + hub_nudge, Vector2(sz, sz))
	rect.position = rect.position.round()
	return rect


## Gold ring pulse + staggered heart pop for Endless clear tally.
func pulse_endless_clear_tally(reduce_motion: bool = false) -> void:
	if _tally_tw:
		_tally_tw.kill()
	var n: int = maxi(hub_hp_max, 1)
	_tally_heart_scales.clear()
	for _i in n:
		_tally_heart_scales.append(1.0)
	_tally_ring_scale = 1.0
	_tally_ring_bright = 0.0
	_tally_tw = create_tween()
	_tally_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if reduce_motion:
		_tally_ring_bright = 0.55
		_tally_tw.tween_property(self, "_tally_ring_bright", 0.0, 0.18)
		for i in n:
			_tally_heart_scales[i] = 1.12
		queue_redraw()
		_tally_tw.tween_callback(_reset_tally_heart_scales)
		return
	_tally_tw.tween_property(self, "_tally_ring_scale", 1.06, 0.12)
	_tally_tw.parallel().tween_property(self, "_tally_ring_bright", 1.0, 0.12)
	_tally_tw.tween_property(self, "_tally_ring_scale", 1.0, 0.14)
	_tally_tw.parallel().tween_property(self, "_tally_ring_bright", 0.0, 0.18)
	for i in n:
		var delay: float = float(i) * 0.04
		_tally_tw.parallel().tween_method(_set_tally_heart_scale.bind(i), 1.0, 1.25, 0.08).set_delay(delay)
		_tally_tw.parallel().tween_method(_set_tally_heart_scale.bind(i), 1.25, 1.0, 0.1).set_delay(delay + 0.08)


func _set_tally_heart_scale(v: float, idx: int) -> void:
	if idx < 0 or idx >= _tally_heart_scales.size():
		return
	_tally_heart_scales[idx] = v
	queue_redraw()


func _reset_tally_heart_scales() -> void:
	for i in _tally_heart_scales.size():
		_tally_heart_scales[i] = 1.0
	queue_redraw()


func hub_blk_global() -> Vector2:
	var c: Vector2 = _center()
	var local: Rect2 = _badge_rect_from_c("blk")
	var vis: Vector2 = _badge_xy("blk", "visual_centre_from_c", local.position + local.size * 0.5)
	return get_global_transform() * (c + vis)


func play_burn(index: int) -> void:
	if index < 0 or index >= slices.size():
		return
	_burn[index] = 1.0
	_flash[index] = 0.7
	queue_redraw()
	if get_tree():
		await get_tree().create_timer(0.34).timeout


func _fire_tex() -> Texture2D:
	if _tex_fire == null and ResourceLoader.exists("res://assets/dungeon/vfx/fire.png"):
		_tex_fire = load("res://assets/dungeon/vfx/fire.png") as Texture2D
	return _tex_fire


func punch_hp(index: int) -> void:
	if index < 0 or index >= slices.size():
		return
	_hp_punch[index] = 1.0
	_flash[index] = 0.55
	queue_redraw()


func punch_atk(index: int) -> void:
	if index < 0 or index >= slices.size():
		return
	_atk_punch[index] = 1.0
	_flash[index] = 0.55
	queue_redraw()


func play_atk_ticks(index: int, from_n: int, to_n: int, step_s: float = -1.0) -> void:
	if index < 0 or index >= slices.size() or from_n == to_n:
		punch_atk(index)
		return
	var step: int = -1 if to_n < from_n else 1
	var going_up: bool = step > 0
	var steps: int = absi(to_n - from_n)
	var wait: float = step_s if step_s >= 0.0 else minf(0.035, 0.5 / float(maxi(steps, 1)))
	var n: int = from_n
	_atk_disp[index] = n
	punch_atk(index)
	while n != to_n:
		n += step
		_atk_disp[index] = n
		punch_atk(index)
		atk_ticked.emit(going_up)
		if get_tree() and wait > 0.0:
			await get_tree().create_timer(wait).timeout
		elif get_tree() and absi(n - from_n) % 64 == 0:
			## wait<=0 used to spin sync for huge deltas and pin the main thread.
			await get_tree().process_frame
	_atk_disp.erase(index)
	queue_redraw()


func play_hp_ticks(index: int, from_n: int, to_n: int, step_s: float = -1.0) -> void:
	if index < 0 or index >= slices.size() or from_n == to_n:
		punch_hp(index)
		return
	var step: int = -1 if to_n < from_n else 1
	var steps: int = absi(to_n - from_n)
	var wait: float = step_s if step_s >= 0.0 else minf(0.035, 0.5 / float(maxi(steps, 1)))
	var n: int = from_n
	_hp_disp[index] = n
	punch_hp(index)
	while n != to_n:
		n += step
		_hp_disp[index] = n
		punch_hp(index)
		hp_ticked.emit()
		if get_tree() and wait > 0.0:
			await get_tree().create_timer(wait).timeout
		elif get_tree() and absi(n - from_n) % 64 == 0:
			await get_tree().process_frame
	_hp_disp.erase(index)
	queue_redraw()


func _atk_pos(i: int) -> Vector2:
	return _spoke(i)["atk"]


func _hp_pos(i: int) -> Vector2:
	return _spoke(i)["hp"]


func focus_rect(kind: String) -> Rect2:
	var c: Vector2 = _center()
	if kind == "hub_hp":
		return _heart_arc_global_rect()
	if kind == "hub_blk":
		var local: Rect2 = _badge_rect_from_c("blk")
		var vis: Vector2 = _badge_xy("blk", "visual_centre_from_c", local.position + local.size * 0.5)
		return _global_badge(c + vis, maxf(local.size.x, local.size.y) * 0.55)
	if kind == "atk" and facing_index >= 0:
		return _global_badge(_atk_pos(facing_index), 34.0)
	if kind == "hp" and facing_index >= 0:
		return _global_badge(_hp_pos(facing_index), 34.0)
	if kind == "empty":
		return _slice_annulus_rect(_first_empty_slice())
	if kind == "moves" and hub_moves_max > 0:
		var hub_r: float = _radius() * HUB_FRAC
		var gap: float = _hub_move_gap()
		var y: float = c.y + hub_r - 16.0
		var total: float = gap * float(hub_moves_max - 1)
		var left: float = c.x - total * 0.5 - 16.0
		var right: float = c.x + total * 0.5 + 16.0
		var xf: Transform2D = get_global_transform()
		var p0: Vector2 = xf * Vector2(left, y - 16.0)
		var p1: Vector2 = xf * Vector2(right, y + 16.0)
		return Rect2(p0, p1 - p0)
	if kind == "face" and facing_index >= 0:
		return _slice_global_rect(facing_index)
	return Rect2()


func _global_badge(local: Vector2, rad: float) -> Rect2:
	var g: Vector2 = get_global_transform() * local
	return Rect2(g - Vector2(rad, rad), Vector2(rad * 2.0, rad * 2.0))


func _first_empty_slice() -> int:
	for i in slices.size():
		if str(slices[i].get("kind", "")) != "monster":
			return i
	return -1


func slice_rect(i: int) -> Rect2:
	return _slice_global_rect(i)


## Tight teach target for a monster seat: sprite + name tag + badges, not the
## whole pie-slice AABB that also covers the hub / player (tutorial B23…).
func slice_teach_rect(i: int) -> Rect2:
	var hug: Rect2 = slice_avoid_global(i)
	if hug.size.x >= 8.0 and hug.size.y >= 8.0:
		return hug.grow(6.0)
	## Fallback: a small box around the portrait when spoke data is missing.
	var port: Vector2 = slice_portrait_global(i)
	return Rect2(port - Vector2(56.0, 72.0), Vector2(112.0, 144.0))


## Ability sentence on the hover plate for this seat, or the call name on the name tag.
func callout_ability_rect(i: int) -> Rect2:
	for card in _ability_cards:
		if not card.visible or int(card.bound_slice) != i:
			continue
		if card.has_method("ability_text_global_rect"):
			var plate: Rect2 = card.ability_text_global_rect()
			if plate.size.x >= 8.0 and plate.size.y >= 8.0:
				return plate
	return call_name_global_rect(i)


func call_name_global_rect(i: int) -> Rect2:
	if i < 0 or i >= slices.size():
		return Rect2()
	var call_s: String = _call_of_slice(i)
	if call_s == "":
		return Rect2()
	var font: Font = get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	if font == null:
		return Rect2()
	var sp: Dictionary = _spoke(i)
	var tag: Rect2 = sp.get("tag_rect", Rect2())
	if tag.size.x < 4.0:
		return Rect2()
	var fs: int = int(_tag_fs.get(i, 15))
	var text_x: float = tag.position.x + 10.0
	var text_w: float = maxf(24.0, tag.size.x - 10.0)
	var name_y: float = tag.position.y + 6.0 + font.get_ascent(fs)
	var call_y: float = name_y + (font.get_height(fs) - font.get_ascent(fs)) + 1.0 + font.get_ascent(11)
	var csz: Vector2 = font.get_string_size(call_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
	var cx: float = text_x + (text_w - csz.x) * 0.5
	var top: float = call_y - font.get_ascent(11)
	var local := Rect2(Vector2(cx, top), Vector2(csz.x, font.get_height(11))).grow(6.0)
	var xf: Transform2D = get_global_transform()
	var p0: Vector2 = xf * local.position
	var p1: Vector2 = xf * local.end
	return Rect2(p0, p1 - p0)


func _slice_annulus_rect(i: int) -> Rect2:
	if i < 0 or i >= slices.size():
		return Rect2()
	var starts: PackedFloat32Array = _starts()
	var a0: float = starts[i]
	var a1: float = a0 + _span(i)
	var c: Vector2 = _center()
	var radius: float = _radius()
	var inner: float = radius * 0.42
	var mn := Vector2(1.0e9, 1.0e9)
	var mx := Vector2(-1.0e9, -1.0e9)
	for k in 9:
		var ang: float = lerpf(a0, a1, float(k) / 8.0)
		for rad in [inner, radius]:
			var g: Vector2 = get_global_transform() * (c + Vector2.from_angle(ang) * rad)
			mn.x = minf(mn.x, g.x)
			mn.y = minf(mn.y, g.y)
			mx.x = maxf(mx.x, g.x)
			mx.y = maxf(mx.y, g.y)
	return Rect2(mn, mx - mn).grow(4.0)


func _slice_global_rect(i: int) -> Rect2:
	if i < 0 or i >= slices.size():
		return Rect2()
	var starts: PackedFloat32Array = _starts()
	var a0: float = starts[i]
	var a1: float = a0 + _span(i)
	var c: Vector2 = _center()
	var radius: float = _radius()
	var mn := Vector2(1.0e9, 1.0e9)
	var mx := Vector2(-1.0e9, -1.0e9)
	var pts: Array[Vector2] = [c]
	for k in 9:
		pts.append(c + Vector2.from_angle(lerpf(a0, a1, float(k) / 8.0)) * radius)
	for p in pts:
		var g: Vector2 = get_global_transform() * p
		mn.x = minf(mn.x, g.x)
		mn.y = minf(mn.y, g.y)
		mx.x = maxf(mx.x, g.x)
		mx.y = maxf(mx.y, g.y)
	return Rect2(mn, mx - mn).grow(10.0)


func _clamp_to_rim(pos: Vector2, icon_r: float) -> Vector2:
	# Kept for old callers. Badges no longer clamp to the rim.
	return pos


func _load_wheel_ui() -> void:
	_ensure_who_rings()
	if ResourceLoader.exists("res://assets/ui/wheel/name_tag.png"):
		tex_name_tag = load("res://assets/ui/wheel/name_tag.png") as Texture2D
	if ResourceLoader.exists("res://assets/ui/wheel/wheel_pointer.png"):
		tex_pointer = load("res://assets/ui/wheel/wheel_pointer.png") as Texture2D
	_ensure_hub_fx_frames()
	for key in FAMILIES.all_icons():
		var path: String = FAMILIES.icon_path(key)
		if ResourceLoader.exists(path):
			tex_medals[key] = load(path) as Texture2D


func _medal_key(id: String) -> String:
	return FAMILIES.icon_of(id)


func _medal_tex(id: String) -> Texture2D:
	return tex_medals.get(_medal_key(id), null)


func medal_tex_for(card_id: String) -> Texture2D:
	if tex_medals.is_empty():
		_load_wheel_ui()
	return _medal_tex(card_id)


func ability_color_for(sid: String) -> Color:
	return _ability_icon_color(sid)


func _shadow_display_index(i: int) -> int:
	if i < 0 or i >= slices.size():
		return i
	if str(slices[i].get("card_id", "")) != "shadow_puppet":
		return i
	var src: int = int(slices[i].get("shadow_src", -1))
	if src < 0 or src >= slices.size() or src == i:
		return i
	if str(slices[src].get("card_id", "")) == "shadow_puppet":
		return i
	return src


func _wheel_tex(i: int) -> Texture2D:
	if i < 0 or i >= slices.size():
		return null
	if _seat_slash.has(i):
		var over: Array = _seat_slash[i]
		if not over.is_empty():
			var slash_i: int = int(_glow_t / 0.11) % over.size()
			var slash_tex: Texture2D = over[slash_i] as Texture2D
			if slash_tex != null:
				return slash_tex
	var mag: Array = magnet_seat_strip(i)
	if not mag.is_empty():
		var mag_tex: Texture2D = mag[_magnet_frame(i, mag.size())] as Texture2D
		if mag_tex != null:
			return mag_tex
	var vis: int = _shadow_display_index(i)
	var pid: String = str(slices[vis].get("card_id", ""))
	var frames: Array = tex_wheel_frames.get(pid, [])
	## Holding a stolen item: the held-item pose strip, when its art exists.
	if BEGGAR_HOLD.holding(slices[vis]):
		var hold: Array = tex_wheel_frames.get(BEGGAR_HOLD.frames_key(pid), [])
		if not hold.is_empty():
			frames = hold
	if frames.is_empty():
		if tex_portraits.has(pid):
			return tex_portraits[pid]
		return null
	var fi: int = seat_frame_index(vis)
	if fi < 0:
		return frames[0]
	return frames[fi % frames.size()]


func _held_item_tex(held: Dictionary) -> Texture2D:
	if held_tex_source.is_valid():
		var got: Variant = held_tex_source.call(held)
		if got is Texture2D:
			return got
	if _art != null and _art.has_method("item_tex"):
		return _art.item_tex(str(held.get("card_id", "")))
	return null


## The stolen item in Beggar's hands, at this frame's hand anchor. Drawn inside the
## sprite's own flip transform, so it mirrors and bobs with him.
func _draw_held_item(i: int, s: Dictionary, dest: Rect2, mod: Color, outline: Color) -> void:
	var held: Dictionary = BEGGAR_HOLD.item_of(s)
	if held.is_empty() or _seat_slash.has(i):
		return
	var tex: Texture2D = _held_item_tex(held)
	if tex == null:
		return
	var at: Rect2 = BEGGAR_HOLD.held_rect(dest, maxi(0, seat_frame_index(i)))
	for k in 4:
		draw_texture_rect(tex, Rect2(at.position + Vector2.from_angle(float(k) * TAU / 4.0) * WHEEL_SPRITE_SCALE, at.size), false, outline)
	draw_texture_rect(tex, at, false, mod)


## Pure idle frame index for seat i. Matches `_wheel_tex` (sans slash overlay).
## Returns -1 when there are no frames; 0 when idle is held or the strip is 1 frame.
func seat_frame_index(i: int) -> int:
	if i < 0 or i >= slices.size():
		return -1
	var pid: String = str(slices[i].get("card_id", ""))
	var frames: Array = tex_wheel_frames.get(pid, [])
	if frames.is_empty():
		return -1
	if frames.size() == 1 or _wheel_idle_held(i):
		return 0
	# IDLE_FRAME_SEC (200ms). Process delta already follows Engine.time_scale.
	return int(_glow_t / DUNGEON_ART.IDLE_FRAME_SEC + float(i) * 0.37) % frames.size()


func _wheel_idle_held(i: int) -> bool:
	if i < 0 or i >= slices.size():
		return true
	var s: Dictionary = slices[i]
	if int(s.get("hp", 1)) <= 0:
		return true
	if bool(s.get("fled_once", false)):
		return true
	if bool(s.get("petrified", false)) or int(s.get("petrify_n", 0)) > 0:
		return true
	# Mid-spin: freeze seat breathe frames — spin paints rotation, not idles.
	if spinning:
		return true
	# Same seats _draw_slice_contents draws dimmed while a fight is facing someone else.
	# Magneton is the exception: his pull never rests, so his seat keeps moving
	# (Reduce Motion puts him back under the normal rule).
	if facing_index >= 0 and i != facing_index and i != hover_index:
		if not magnet_pulling(i) or JUICE.reduce_motion_on(self):
			return true
	if FX_BUDGET.hold_low_priority_idles():
		return true
	return false


## --- Magneton (Magnanimous) telegraph ---------------------------------------

## main hands in the seats of Magnetons that are alive and not Silenced, the ones
## to light up, and the direction of the blocked Move arrow under the pointer
## (0 = none). Silence or a defeat simply drops the seat from `active`.
func set_magnet_state(active: Array, flare: Array = [], tug_dir: int = 0) -> void:
	var dirty: bool = false
	if active != magnet_seats:
		magnet_seats = active.duplicate()
		dirty = true
	if flare != magnet_flare_seats:
		magnet_flare_seats = flare.duplicate()
		dirty = true
	var dir: int = signi(tug_dir)
	if magnet_seats.is_empty():
		dir = 0
	if dir != magnet_tug_dir:
		magnet_tug_dir = dir
		_magnet_tug_t = 0.0
		dirty = true
		if dir != 0:
			_magnet_tug_beat()
	if dirty:
		queue_redraw()


func _magnet_tug_beat() -> void:
	magnet_tug_count += 1
	magnet_tug.emit(magnet_tug_dir)


## The tug runs only while the wheel is at rest and no real Move hover is up.
func _magnet_tugging() -> bool:
	return magnet_tug_dir != 0 and move_hint_dir == 0 and not spinning and not busy


func _magnet_tug_tick(delta: float) -> void:
	_magnet_tug_t += delta
	while _magnet_tug_t >= MAGNET_TUG_PERIOD:
		_magnet_tug_t -= MAGNET_TUG_PERIOD
		_magnet_tug_beat()
	if JUICE.reduce_motion_on(self):
		# Reduce Motion: the beat (sound, lit Magneton) stays, the wheel does not twist.
		_hint_ang = lerpf(_hint_ang, 0.0, clampf(delta * 8.0, 0.0, 1.0))
	else:
		_hint_ang = -MAGNET_TUG_ANG * float(magnet_tug_dir) * magnet_tug_curve(_magnet_tug_t / MAGNET_TUG_PERIOD)
	queue_redraw()


## Twist over one beat, 0..1 in, about -0.2..1 out: strain towards the hovered
## side with a growing shudder, slingshot back past rest, settle, wait.
static func magnet_tug_curve(u: float) -> float:
	var strain: float = MAGNET_TUG_STRAIN
	if u < strain:
		var x: float = u / strain
		return (1.0 - (1.0 - x) * (1.0 - x)) + 0.045 * x * sin(x * 38.0)
	var snap_end: float = strain + 0.13
	if u < snap_end:
		var y: float = (u - strain) / 0.13
		return lerpf(1.0, -0.2, y * y)
	var settle_end: float = snap_end + 0.2
	if u < settle_end:
		var z: float = (u - snap_end) / 0.2
		return -0.2 * (1.0 - z) * cos(z * PI * 1.5)
	return 0.0


func _magnet_any_live() -> bool:
	for raw in magnet_seats:
		if magnet_seat_active(int(raw)):
			return true
	return false


## An alive Magneton that is not Silenced sits here.
func magnet_seat_active(i: int) -> bool:
	if i < 0 or i >= slices.size() or not magnet_seats.has(i):
		return false
	var s: Dictionary = slices[i]
	return str(s.get("card_id", "")) == MAGNET_ID and int(s.get("hp", 0)) > 0


## The faced seat. Mid-spin nobody is faced.
func _magnet_faced(i: int) -> bool:
	return i == facing_index and not spinning


## He leans and pulls from every seat but the faced one.
func magnet_pulling(i: int) -> bool:
	return magnet_seat_active(i) and not _magnet_faced(i)


func magnet_flaring(i: int) -> bool:
	return magnet_seat_active(i) and magnet_flare_seats.has(i)


## Which half of the wheel seat i is on right now: -1 left, +1 right, 0 straight
## up or down. Uses the wheel's real angle, not the hover twist, so a tug cannot
## flip him back and forth.
func magnet_side(i: int) -> int:
	var starts: PackedFloat32Array = _wedge_starts(rot)
	if i < 0 or i >= starts.size():
		return 0
	var x: float = cos(starts[i] + _span(i) * 0.5)
	if absf(x) < MAGNET_SIDE_DEAD:
		return 0
	return 1 if x > 0.0 else -1


## The leaning art faces right. On the wheel's left half (and straight up) it is
## drawn as is, leaning down-right towards the Move arrows; on the right half it
## is mirrored to lean down-left. Faced or Silenced: never mirrored.
func magnet_flip_h(i: int) -> bool:
	return magnet_pulling(i) and magnet_side(i) > 0


## "pull" (leaning), "facing" (the faced seat) or "idle" (upright: Silenced,
## defeated, or not a Magneton at all).
func magnet_pose(i: int) -> String:
	if i < 0 or i >= slices.size() or str(slices[i].get("card_id", "")) != MAGNET_ID:
		return "idle"
	if _magnet_faced(i):
		return "facing"
	if magnet_seat_active(i):
		return "pull"
	return "idle"


func _magnet_load_tex() -> void:
	if _magnet_tex_ready or _art == null:
		return
	_magnet_tex_ready = true
	if _art.has_method("monster_wheel_pull_frames"):
		_magnet_pull_tex = _art.monster_wheel_pull_frames(MAGNET_ID)
	if _art.has_method("monster_facing_idle"):
		_magnet_face_tex = _art.monster_facing_idle(MAGNET_ID)


## True once Pixel's magneton_wheel_pull_f0..f3.png are in assets/dungeon/anim/wheel.
func magnet_pull_art_ready() -> bool:
	_magnet_load_tex()
	return not _magnet_pull_tex.is_empty()


## Frames for a Magneton seat when they are not the plain upright wheel idle.
## Empty = use tex_wheel_frames as for any monster (also the fallback until the
## pull PNGs exist).
func magnet_seat_strip(i: int) -> Array:
	var pose: String = magnet_pose(i)
	if pose == "idle":
		return []
	_magnet_load_tex()
	return _magnet_face_tex if pose == "facing" else _magnet_pull_tex


func _magnet_frame(i: int, count: int) -> int:
	if count <= 1 or _wheel_idle_held(i):
		return 0
	return int(_glow_t / DUNGEON_ART.IDLE_FRAME_SEC + float(i) * 0.37) % count


## Field rings closing in on Magneton: faint while he pulls, bright and fast while
## the player leans on a Move arrow he is blocking.
func _draw_magnet_aura(at: Vector2, plate_r: float, dim: float, i: int) -> void:
	var flare: bool = magnet_flaring(i)
	var still: bool = JUICE.reduce_motion_on(self)
	var cool := Color("7fd0ff")
	var hot := Color("ff5a4a")
	if flare:
		var beat: float = 1.0 if still else 0.6 + 0.4 * absf(sin(_glow_t * TAU / MAGNET_TUG_PERIOD))
		draw_circle(at, plate_r + 14.0, Color(hot.r, hot.g, hot.b, 0.26 * beat * dim))
		draw_arc(at, plate_r + 20.0, 0.0, TAU, 32, Color(1.0, 0.86, 0.72, 0.85 * beat * dim), 4.0, true)
	var rings: int = 3 if flare else 2
	var speed: float = 1.9 if flare else 0.75
	for k in rings:
		var u: float = float(k) / float(rings)
		if not still:
			u = fposmod(_glow_t * speed + u, 1.0)
		var r: float = plate_r + lerpf(34.0 if flare else 26.0, 6.0, u)
		var a: float = sin(u * PI) * (0.85 if flare else 0.30) * dim
		if still:
			a = (0.7 if flare else 0.24) * dim
		var col: Color = hot.lerp(cool, u) if flare else cool
		col.a = a
		# Two opposite arcs, like the two poles of his magnet.
		var turn: float = (0.0 if still else _glow_t * (1.4 if flare else 0.5)) + float(k) * 0.9
		draw_arc(at, r, turn, turn + PI * 0.62, 14, col, 3.4 if flare else 2.0, true)
		draw_arc(at, r, turn + PI, turn + PI * 1.62, 14, col, 3.4 if flare else 2.0, true)


func _breathe_bob(_i: int) -> bool:
	## HARD RULE: wheel seats never bob/resize during combat, spin, or Damsel
	## resolve. Motion stays inside sprite frames + VFX overlays only.
	return false


func _tex_used(tex: Texture2D) -> Rect2:
	if tex == null:
		return Rect2()
	var key: String = str(tex.resource_path)
	if key == "":
		key = str(tex.get_instance_id())
	if _used_cache.has(key):
		return _used_cache[key]
	var full := Rect2(0, 0, tex.get_width(), tex.get_height())
	## SPI-4 PR4: skip `get_image()` on web (CPU decode hitch). Desktop keeps crop.
	if not OS.has_feature("web"):
		var img: Image = tex.get_image()
		if img != null:
			var used: Rect2i = img.get_used_rect()
			if used.size.x >= 1 and used.size.y >= 1:
				full = Rect2(used)
	_used_cache[key] = full
	return full


func _sprite_slot(i: int) -> float:
	var span: float = _span(i) if i >= 0 else 1.0
	var chord: float = _radius() * maxf(span, 0.2) * 0.72
	# Allow Deadly 128px seats; keep a soft floor for Weak/Tough 96px.
	return clampf(minf(chord, _radius() * 0.42), 96.0, 160.0)


## Native seat canvas by difficulty. Deadly (tier 3) → 64; everything else → 48.
## Catalog `tier` only — never shown as the word "Tier" on screen.
static func seat_native_px_for_tier(tier: int) -> int:
	return int(WHEEL_SEAT_NATIVE_DEADLY) if tier >= 3 else int(WHEEL_SEAT_NATIVE_WEAK)


## Overlay hoop native size. Same catalog-tier split as seat art; hoop is larger than the seat.
static func who_ring_native_px_for_tier(tier: int) -> int:
	return WHO_RING_NATIVE_DEADLY if seat_native_px_for_tier(tier) >= int(WHEEL_SEAT_NATIVE_DEADLY) else WHO_RING_NATIVE_WEAK


func _seat_tier(i: int) -> int:
	if i < 0 or i >= slices.size():
		return 1
	var s: Dictionary = slices[i]
	var t: int = int(s.get("pack_tier", 0))
	if t <= 0:
		t = int(s.get("tier", 1))
	return t


func _seat_sprite_size(i: int) -> Vector2:
	var native: float = float(seat_native_px_for_tier(_seat_tier(i)))
	var tex: Texture2D = null
	if i >= 0 and i < slices.size():
		var pid := str(slices[i].get("card_id", ""))
		var frames: Array = tex_wheel_frames.get(pid, [])
		if frames.size() > 0:
			tex = frames[0]
	if tex == null:
		tex = _wheel_tex(i)
	if tex != null:
		return _contain_in_seat(tex.get_width(), tex.get_height(), native)
	return Vector2(native, native) * WHEEL_SPRITE_SCALE


## Fit the art inside the seat box on whichever side is tighter. Never stretch.
static func _contain_in_seat(tex_w: int, tex_h: int, native: float) -> Vector2:
	var tw: float = maxf(1.0, float(tex_w))
	var th: float = maxf(1.0, float(tex_h))
	var box: float = maxf(1.0, native)
	var s: float = minf(box / tw, box / th) * WHEEL_SPRITE_SCALE
	return Vector2(tw, th) * s


func _call_of_slice(i: int) -> String:
	if i < 0 or i >= slices.size():
		return ""
	var s: Dictionary = slices[i]
	if bool(s.get("silenced", false)):
		return ""
	if bool(s.get("noped", false)):
		return "Nope'd"
	var call_s: String = str(s.get("call_name", "")).strip_edges()
	if call_s == "":
		return ""
	return call_s


func _tag_height_px(i: int) -> float:
	var font: Font = get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	var fs: int = int(_tag_fs.get(i, 15))
	var h: float = 6.0 + font.get_height(fs) + 8.0
	if _call_of_slice(i) != "":
		h += 1.0 + font.get_height(11)
	return h


func _tag_width_px(i: int) -> float:
	var font: Font = get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	var name_s: String = ""
	var call_s: String = _call_of_slice(i)
	if i >= 0 and i < slices.size():
		name_s = str(slices[i].get("name", "")).strip_edges()
	var fs: int = int(_tag_fs.get(i, 15))
	var name_px: float = 48.0
	if font != null and name_s != "":
		name_px = font.get_string_size(name_s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if call_s != "":
			name_px = maxf(name_px, font.get_string_size(call_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x)
	var native_w: float = maxf(36.0, ceil((name_px + 40.0) / 3.0))
	return native_w * 3.0


func _fit_sig_of(n: int) -> String:
	# Do NOT key on `rot`. Pass6 fit is base-space; `_spoke` spins it.
	# Mac spin_x5 @ c208e866: rot in the sig rebuilt `_search_feet` every
	# ~0.02 rad (~80–100 ms frames, process_ms ≈ 433 on wheel spikes).
	var bits: PackedStringArray = PackedStringArray()
	bits.append(str(n))
	bits.append(str(int(_radius())))
	## Center and wedge count feed the search too (memo must not go stale).
	bits.append(str(size))
	bits.append(str(slices.size()))
	for i in n:
		var sz: Vector2 = _seat_sprite_size(i)
		var name_s := ""
		if i < slices.size():
			name_s = str(slices[i].get("name", ""))
		bits.append("%s:%s:%s:%s" % [sz.x, sz.y, name_s, _call_of_slice(i)])
	return ",".join(bits)


func _fit_table(n: int) -> Array:
	if n <= 0:
		return []
	var sig: String = _fit_sig_of(n)
	if _fit_sig == sig and _fit_cache.has(n) and (_fit_cache[n] as Array).size() == n:
		return _fit_cache[n]
	if collapse > 0.001 and _fit_cache.has(n) and (_fit_cache[n] as Array).size() == n:
		# Never bake collapsing spans into the equal-n cache.
		return _fit_cache[n]
	if _fit_memo.has(sig):
		var memo: Dictionary = _fit_memo[sig]
		_fit_cache[n] = (memo["feet"] as Array).duplicate()
		_fit_clearance = (memo["cl"] as Array).duplicate()
		_tag_fs = (memo["fs"] as Dictionary).duplicate()
		_fit_sig = sig
		return _fit_cache[n]
	var saved_collapse: float = collapse
	var saved_slay: int = slay_index
	collapse = 0.0
	slay_index = -1
	var c: Vector2 = _center()
	var R: float = _radius()
	var hub_r: float = R * HUB_FRAC
	# Fit once in base space (rot=0). Live Spin / move-hint rotate via `_spoke`.
	# Re-fitting every rot tick was the Mac spin hitch (search_feet × N seats).
	var starts: PackedFloat32Array = _wedge_starts(0.0)
	var feet_out: Array = []
	_fit_clearance.clear()
	_tag_fs.clear()
	for i in n:
		_tag_fs[i] = 15
		var dir: Vector2 = Vector2.DOWN
		if i >= 0 and i < starts.size():
			dir = Vector2.from_angle(starts[i] + _span(i) * 0.5)
		var a0: float = starts[i] if i < starts.size() else (-PI * 0.5 + float(i) * TAU / float(n))
		var a1: float = a0 + _span(i)
		var sz: Vector2 = _seat_sprite_size(i)
		var best_f: Vector2 = c + dir * (R * 0.60)
		var best_cl: float = -1.0e9
		var best_r: float = R * 0.60
		var best_dy: float = 0.0
		var found := _search_feet(c, R, hub_r, dir, a0, a1, sz, i, best_f)
		best_f = found.feet
		best_cl = found.cl
		best_r = found.rr
		best_dy = found.dy
		if best_cl < 0.0:
			_tag_fs[i] = 13
			found = _search_feet(c, R, hub_r, dir, a0, a1, sz, i, best_f)
			best_f = found.feet
			best_cl = found.cl
			best_r = found.rr
			best_dy = found.dy
			if best_cl < 0.0:
				push_warning("pass6 fit: seat %s clearance %s still < 0 (r=%s dy=%s)" % [i, best_cl, best_r, best_dy])
		feet_out.append(best_f)
		_fit_clearance.append(best_cl)
	_fit_cache[n] = feet_out
	_fit_sig = sig
	if _fit_memo.size() >= FIT_MEMO_MAX:
		_fit_memo.clear()
	_fit_memo[sig] = {"feet": feet_out.duplicate(), "cl": _fit_clearance.duplicate(), "fs": _tag_fs.duplicate()}
	collapse = saved_collapse
	slay_index = saved_slay
	if not spinning:
		print("[pass6-fit] n=%s clearances=%s" % [n, _fit_clearance])
	return feet_out


func _spin_pt(p: Vector2, c: Vector2, ang: float) -> Vector2:
	var d: Vector2 = p - c
	var cs: float = cos(ang)
	var sn: float = sin(ang)
	return c + Vector2(d.x * cs - d.y * sn, d.x * sn + d.y * cs)


func _spin_spoke(sp: Dictionary, ang: float) -> Dictionary:
	if absf(ang) < 0.00001:
		return sp
	var c: Vector2 = sp["c"]
	# Spin the seat's feet around the hub, then rebuild upright chrome from that
	# point. Spinning the tag/sprite AABBs by their centers (#138, 5d91ca4b) left
	# sprites standing on-screen-down while name tags and medallions orbited,
	# so the top seats had tags on the rim and medals beside the monster.
	var rest_feet: Vector2 = sp["feet"]
	var feet: Vector2 = _spin_pt(rest_feet, c, ang)
	var origin: Vector2 = _spin_pt(sp["origin"] as Vector2, c, ang)
	var dir: Vector2 = (sp["dir"] as Vector2).rotated(ang)
	var sprite: Rect2 = sp["sprite_rect"]
	var tag: Rect2 = sp["tag_rect"]
	var w: float = sprite.size.x
	var h: float = sprite.size.y
	var tag_w: float = tag.size.x
	var tag_h: float = tag.size.y
	var extra_y: float = tag.position.y - (rest_feet.y + 10.0)
	var dx: float = clampf(w * 0.5 + 4.0, 30.0, 72.0)
	var tag_rect := Rect2(Vector2(feet.x - tag_w * 0.5, feet.y + 10.0 + extra_y), Vector2(tag_w, tag_h))
	sp["origin"] = origin
	sp["dir"] = dir
	sp["tan"] = Vector2(-dir.y, dir.x)
	sp["feet"] = feet
	sp["port"] = feet - Vector2(0, h * 0.5)
	sp["name"] = Vector2(feet.x, feet.y + 60.0)
	sp["hp"] = feet + Vector2(-dx, -8.0)
	sp["atk"] = feet + Vector2(dx, -8.0)
	sp["tag_rect"] = tag_rect
	sp["medal"] = Vector2(tag_rect.position.x - 2.0, tag_rect.position.y + tag_h * 0.5)
	sp["sprite_rect"] = Rect2(Vector2(feet.x - w * 0.5, feet.y - h), Vector2(w, h))
	return sp


func _search_feet(c: Vector2, R: float, hub_r: float, dir: Vector2, a0: float, a1: float, sz: Vector2, i: int, fallback: Vector2) -> Dictionary:
	var best_f: Vector2 = fallback
	var best_cl: float = -1.0e9
	var best_r: float = R * 0.60
	var best_dy: float = 0.0
	# Deadly 128px seats need a wider radial + vertical search than 96px seats.
	var r: float = R * 0.42
	var r_hi: float = R * 0.96
	var dy_span: float = 36.0 if sz.y >= 110.0 else 28.0
	## Perf: tag size and wedge normals are constant for this seat's search.
	var tag_w: float = _tag_width_px(i)
	var tag_h: float = _tag_height_px(i)
	var n0: Vector2 = Vector2.from_angle(a0).rotated(PI * 0.5)
	var n1: Vector2 = Vector2.from_angle(a1).rotated(-PI * 0.5)
	while r <= r_hi + 0.01:
		var dy: float = -dy_span
		while dy <= dy_span + 0.01:
			var f: Vector2 = c + dir * r + Vector2(0, dy)
			var cl: float = _block_clearance_pre(f, c, R, hub_r, n0, n1, sz, tag_w, tag_h)
			var cl_cmp: float = snappedf(cl, 4.0)
			var best_cmp: float = snappedf(best_cl, 4.0)
			var better: bool = cl_cmp > best_cmp
			if is_equal_approx(cl_cmp, best_cmp):
				var d0: float = absf(r - R * 0.60)
				var d1: float = absf(best_r - R * 0.60)
				better = d0 < d1 or (is_equal_approx(d0, d1) and absf(dy) < absf(best_dy))
			if better:
				best_cl = cl
				best_f = f
				best_r = r
				best_dy = dy
			dy += 4.0
		r += 3.0
	return {"feet": best_f, "cl": best_cl, "rr": best_r, "dy": best_dy}


func _block_clearance(f: Vector2, c: Vector2, R: float, hub_r: float, a0: float, a1: float, sz: Vector2, i: int) -> float:
	var w: float = sz.x
	var h: float = sz.y
	var tag_w: float = _tag_width_px(i)
	var tag_h: float = _tag_height_px(i)
	var rects: Array[Rect2] = [
		Rect2(Vector2(f.x - w * 0.5, f.y - h), Vector2(w, h)),
		Rect2(Vector2(f.x - (w * 0.5 + 28.0), f.y - 32.0), Vector2(w + 56.0, 40.0)),
		Rect2(Vector2(f.x - tag_w * 0.5, f.y + 10.0), Vector2(tag_w, tag_h)),
	]
	var worst: float = 1.0e9
	for rec in rects:
		for p in _rect_samples(rec):
			worst = minf(worst, _point_clearance(p, c, R, hub_r, a0, a1))
	return worst


## Same result as _block_clearance, with per-seat constants hoisted and no
## per-sample Array allocation (this runs ~11k times per seat-layout solve).
func _block_clearance_pre(f: Vector2, c: Vector2, R: float, hub_r: float, n0: Vector2, n1: Vector2, sz: Vector2, tag_w: float, tag_h: float) -> float:
	var w: float = sz.x
	var h: float = sz.y
	var worst: float = 1.0e9
	worst = minf(worst, _rect_clearance_pre(Vector2(f.x - w * 0.5, f.y - h), Vector2(w, h), c, R, hub_r, n0, n1))
	worst = minf(worst, _rect_clearance_pre(Vector2(f.x - (w * 0.5 + 28.0), f.y - 32.0), Vector2(w + 56.0, 40.0), c, R, hub_r, n0, n1))
	worst = minf(worst, _rect_clearance_pre(Vector2(f.x - tag_w * 0.5, f.y + 10.0), Vector2(tag_w, tag_h), c, R, hub_r, n0, n1))
	return worst


func _rect_clearance_pre(p: Vector2, s: Vector2, c: Vector2, R: float, hub_r: float, n0: Vector2, n1: Vector2) -> float:
	## Unrolled _rect_samples + _point_clearance (same 8 points, same math).
	var lo: float = hub_r + 6.0
	var hi: float = R - 6.0
	var worst: float = 1.0e9
	var d: Vector2
	var dist: float
	d = p - c
	dist = d.length()
	worst = minf(worst, minf(minf(d.dot(n0), d.dot(n1)), minf(dist - lo, hi - dist)))
	d = p + Vector2(s.x, 0) - c
	dist = d.length()
	worst = minf(worst, minf(minf(d.dot(n0), d.dot(n1)), minf(dist - lo, hi - dist)))
	d = p + Vector2(0, s.y) - c
	dist = d.length()
	worst = minf(worst, minf(minf(d.dot(n0), d.dot(n1)), minf(dist - lo, hi - dist)))
	d = p + s - c
	dist = d.length()
	worst = minf(worst, minf(minf(d.dot(n0), d.dot(n1)), minf(dist - lo, hi - dist)))
	d = p + Vector2(s.x * 0.5, 0) - c
	dist = d.length()
	worst = minf(worst, minf(minf(d.dot(n0), d.dot(n1)), minf(dist - lo, hi - dist)))
	d = p + Vector2(s.x * 0.5, s.y) - c
	dist = d.length()
	worst = minf(worst, minf(minf(d.dot(n0), d.dot(n1)), minf(dist - lo, hi - dist)))
	d = p + Vector2(0, s.y * 0.5) - c
	dist = d.length()
	worst = minf(worst, minf(minf(d.dot(n0), d.dot(n1)), minf(dist - lo, hi - dist)))
	d = p + Vector2(s.x, s.y * 0.5) - c
	dist = d.length()
	worst = minf(worst, minf(minf(d.dot(n0), d.dot(n1)), minf(dist - lo, hi - dist)))
	return worst


func _rect_samples(r: Rect2) -> Array[Vector2]:
	var p: Vector2 = r.position
	var s: Vector2 = r.size
	return [
		p,
		p + Vector2(s.x, 0),
		p + Vector2(0, s.y),
		p + s,
		p + Vector2(s.x * 0.5, 0),
		p + Vector2(s.x * 0.5, s.y),
		p + Vector2(0, s.y * 0.5),
		p + Vector2(s.x, s.y * 0.5),
	]


func _point_clearance(p: Vector2, c: Vector2, R: float, hub_r: float, a0: float, a1: float) -> float:
	var d: Vector2 = p - c
	var n0: Vector2 = Vector2.from_angle(a0).rotated(PI * 0.5)
	var n1: Vector2 = Vector2.from_angle(a1).rotated(-PI * 0.5)
	var wedge: float = minf(d.dot(n0), d.dot(n1))
	var dist: float = d.length()
	return minf(wedge, minf(dist - (hub_r + 6.0), (R - 6.0) - dist))


func _sync_chrome_hover() -> void:
	if spinning or busy:
		_chrome_hover = -1
		return
	var local: Vector2 = KEY_POINTER.local(self)
	_chrome_hover = -1
	if hover_index >= 0 and hover_index < slices.size() and str(slices[hover_index].get("kind", "")) == "monster":
		var sp: Dictionary = _spoke(hover_index)
		var tag: Rect2 = sp.get("tag_rect", Rect2())
		var medal := Rect2(sp["medal"] - Vector2(MEDAL_PX * 0.5, MEDAL_PX * 0.5), Vector2(MEDAL_PX, MEDAL_PX))
		if tag.has_point(local) or medal.has_point(local):
			_chrome_hover = hover_index


func _mark_chip_rect(sp: Dictionary, font: Font) -> Rect2:
	var tag: Rect2 = sp.get("tag_rect", Rect2())
	if tag.size.x < 4.0:
		return Rect2()
	var label := "Marked"
	var fs := 11
	var tsz: Vector2 = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var pad_x := 10.0
	var h := 20.0
	var w: float = maxf(56.0, tsz.x + pad_x * 2.0)
	var x: float = tag.position.x + (tag.size.x - w) * 0.5
	var y: float = tag.position.y + tag.size.y - 1.0
	return Rect2(Vector2(x, y), Vector2(w, h))


func _draw_mark_chip(font: Font, sp: Dictionary, dim: float, _i: int) -> void:
	var chip: Rect2 = _mark_chip_rect(sp, font)
	if chip.size.x < 4.0:
		return
	var pulse: float = 0.55 + 0.45 * absf(sin(_glow_t * 5.0))
	var fill := Color("100e0c")
	fill.a = 0.92 * dim
	var edge := MARK_GREEN_HOT
	edge.a = (0.82 + 0.18 * pulse) * dim
	_draw_capsule(chip, fill, edge)
	var tag: Rect2 = sp.get("tag_rect", Rect2())
	if tag.size.x > 4.0:
		var neck_x: float = chip.position.x + chip.size.x * 0.5
		var neck_y0: float = tag.position.y + tag.size.y - 1.0
		var neck_y1: float = chip.position.y + 2.0
		draw_line(Vector2(neck_x - 10.0, neck_y0), Vector2(neck_x + 10.0, neck_y0), edge, 3.0, true)
		draw_line(Vector2(neck_x, neck_y0), Vector2(neck_x, neck_y1), edge, 2.0, true)
	var fs := 11
	var label := "Marked"
	var tsz: Vector2 = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var p := Vector2(chip.position.x + (chip.size.x - tsz.x) * 0.5, chip.position.y + 4.0 + font.get_ascent(fs))
	var ink := Color("100e0c")
	ink.a = dim
	var col := MARK_GREEN
	col.a = dim
	if _mark_hover:
		col = MARK_GREEN_HOT
		col.a = dim
	for ox in range(-2, 3):
		for oy in range(-2, 3):
			if ox == 0 and oy == 0:
				continue
			draw_string(font, p + Vector2(ox, oy), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	draw_string(font, p, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _sync_mark_hover() -> void:
	if spinning or busy:
		_set_mark_hover(false)
		return
	var local: Vector2 = KEY_POINTER.local(self)
	var font: Font = ThemeDB.fallback_font
	var hit := false
	for i in slices.size():
		if str(slices[i].get("kind", "")) != "monster":
			continue
		if not bool(slices[i].get("hunter_mark", false)):
			continue
		var sp: Dictionary = _spoke(i)
		var sprite: Rect2 = sp.get("sprite_rect", Rect2()).grow(10.0)
		var chip: Rect2 = _mark_chip_rect(sp, font)
		if sprite.has_point(local) or chip.has_point(local):
			hit = true
			break
	_set_mark_hover(hit)


func _set_mark_hover(on: bool) -> void:
	if on == _mark_hover:
		return
	_mark_hover = on
	queue_redraw()
	## Marked pip hover is handled by _sync_pip_hover (side-rail card).


func _poison_badge_local(i: int, big: bool = false) -> Vector2:
	if i < 0 or i >= slices.size():
		return Vector2.ZERO
	var sp: Dictionary = _spoke(i)
	var hp_pos: Vector2 = sp.get("hp", sp.get("port", Vector2.ZERO))
	return hp_pos + Vector2(26.0 if big else 22.0, -16.0 if big else -14.0)


func _sync_pip_hover() -> void:
	if spinning or busy:
		_clear_pip_hover()
		return
	var local: Vector2 = KEY_POINTER.local(self)
	var hit_id := ""
	var hit_i := -1
	var hit_rect := Rect2()
	for i in slices.size():
		if str(slices[i].get("kind", "")) != "monster":
			continue
		var big: bool = i == facing_index
		if _poison_n(slices[i]) > 0:
			var ppos: Vector2 = _poison_badge_local(i, big)
			var pr := Rect2(ppos - Vector2(14, 14), Vector2(28, 28))
			if pr.has_point(local):
				hit_id = "poison"
				hit_i = i
				hit_rect = pr
				break
		if bool(slices[i].get("hunter_mark", false)):
			var font: Font = ThemeDB.fallback_font
			var sp: Dictionary = _spoke(i)
			var chip: Rect2 = _mark_chip_rect(sp, font).grow(4.0)
			if chip.has_point(local):
				hit_id = "marked"
				hit_i = i
				hit_rect = chip
				break
	if hit_id == "":
		_clear_pip_hover()
		return
	pip_hover_active = true
	_pip_hover_id = hit_id
	_pip_hover_index = hit_i
	_show_pip_ring(hit_rect)
	if _mark_tip != null:
		var global_r := Rect2(get_global_transform() * hit_rect.position, hit_rect.size)
		if _mark_tip.has_method("offer_teach"):
			_mark_tip.offer_teach(hit_id, null, "pip")
		if _mark_tip.has_method("show_def_at"):
			_mark_tip.show_def_at(global_r, UxStyle.def_of(hit_id), hit_id, "pip")
		elif _mark_tip.has_method("show_def"):
			_mark_tip.show_def(UxStyle.def_of(hit_id), null, hit_id, "pip")


func _clear_pip_hover() -> void:
	if not pip_hover_active and _pip_hover_id == "":
		if _pip_ring:
			_pip_ring.visible = false
		return
	pip_hover_active = false
	_pip_hover_id = ""
	_pip_hover_index = -1
	if _pip_ring:
		_pip_ring.visible = false
	if _mark_tip != null and not bool(_mark_tip.get("_pinned")) and not bool(_mark_tip.get("_teach_dismiss_pending")):
		if _mark_tip.has_method("hide_def"):
			_mark_tip.hide_def()


func _show_pip_ring(local_rect: Rect2) -> void:
	if _pip_ring == null:
		_pip_ring = TextureRect.new()
		_pip_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pip_ring.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_pip_ring.stretch_mode = TextureRect.STRETCH_KEEP
		_pip_ring.z_index = 40
		if ResourceLoader.exists("res://assets/ui/keyword/kw_pip_ring.png"):
			_pip_ring.texture = load("res://assets/ui/keyword/kw_pip_ring.png") as Texture2D
		add_child(_pip_ring)
	_pip_ring.visible = true
	_pip_ring.position = local_rect.get_center() - Vector2(14, 14)
	_pip_ring.size = Vector2(28, 28)


func _item_held() -> bool:
	if ability_suppressed:
		return true
	var root: Node = get_parent()
	if root == null:
		return false
	return _scan_held(root)


func _scan_held(n: Node) -> bool:
	if n.get("_holding") == true:
		return true
	for c in n.get_children():
		if _scan_held(c):
			return true
	return false


func _ensure_ability_cards() -> void:
	while _ability_cards.size() < 8:
		var card = ABILITY_CARD.new()
		add_child(card)
		_ability_cards.append(card)


func _board_main() -> Node:
	var n: Node = self
	while n != null:
		if n.has_method("_fill_inspect_from_slice"):
			return n
		n = n.get_parent()
	return null


func _poll_tutorial_hover() -> void:
	## Nib's continue shield eats wheel gui input. Hover still has to reach the slice.
	var main: Node = _board_main()
	if main == null or main.in_tutorial != true:
		return
	if spinning or busy or not is_visible_in_tree():
		return
	var blocked := false
	var tut: Node = main.tut
	if tut != null and tut.has_method("pointer_blocks_hover"):
		blocked = tut.pointer_blocks_hover(KEY_POINTER.global(self)) == true
	var i := -1
	if not blocked:
		var on_deck: bool = main.has_method("_tutorial_mouse_on_deck") and main._tutorial_mouse_on_deck(KEY_POINTER.global(self))
		if not on_deck:
			i = slice_at(KEY_POINTER.local(self))
	if i == hover_index:
		return
	hover_index = i
	slice_hovered.emit(i)
	queue_redraw()


func _sync_ability_cards() -> void:
	## Hover and facing capsules ("Evasive / Immune to Attacks", Headstrong, and
	## the rest) stay hidden in every mode, including the tutorial and Shift.
	_ensure_ability_cards()
	for card in _ability_cards:
		card.visible = false
		card.bound_slice = -1


func _slay_push(i: int) -> Vector2:
	if i != slay_index or collapse <= 0.0:
		return Vector2.ZERO
	return _dir_of(i) * collapse * _radius() * 0.42


func _draw_hover_telegraph_seats() -> void:
	if _hover_tele_seats.is_empty():
		return
	var reduce: bool = JUICE.reduce_motion_on(self)
	var pulse: float = 1.0 if reduce else (0.55 + 0.45 * (0.5 + 0.5 * sin(_hover_tele_u * TAU)))
	for idx in _hover_tele_seats.keys():
		var i: int = int(idx)
		if i < 0 or i >= slices.size():
			continue
		var port: Vector2 = _spoke(i)["port"]
		var col: Color = _hover_tele_seats[idx] as Color
		var rr: float = 28.0 if reduce else (22.0 + 10.0 * pulse)
		draw_arc(port, rr, 0.0, TAU, 24, Color(col.r, col.g, col.b, 0.75), 3.2, false)
		draw_arc(port, rr * 0.62, 0.0, TAU, 18, Color(1.0, 0.97, 0.9, 0.35 * pulse), 2.0, false)


func _draw_straight_shot_line() -> void:
	if _shot_polys.is_empty():
		return
	var gold := Color("FFD84A")
	var core := Color("fff8e8")
	var amber := Color("c45a12")
	var glow_a: float = 0.35 + 0.15 * sin(_shot_u * TAU)
	for poly_v in _shot_polys:
		var poly: PackedVector2Array = poly_v
		if poly.size() < 2:
			continue
		draw_polyline(poly, Color(amber, glow_a + 0.25), 22.0, false)
		draw_polyline(poly, Color(gold, 0.95), 8.0, false)
		draw_polyline(poly, core, 2.0, false)
		var head: PackedVector2Array = _shot_slice(poly, maxf(_shot_u - 0.16, 0.0), _shot_u)
		if head.size() >= 2:
			draw_polyline(head, core, 10.0, false)
			draw_polyline(head, gold, 4.0, false)
		var tip: Vector2 = _shot_at(poly, _shot_u)
		var prev_p: Vector2 = _shot_at(poly, maxf(_shot_u - 0.04, 0.0))
		var dir: Vector2 = tip - prev_p
		if dir.length() > 0.5:
			var tan := Vector2(-dir.y, dir.x).normalized()
			draw_line(tip - tan * 14.0, tip + tan * 14.0, Color(core, 0.85), 2.0, false)
		draw_arc(poly[0], 10.0 + 8.0 * _shot_u, 0.0, TAU, 16, Color(gold, 0.55 * (1.0 - _shot_u)), 2.0, false)
	var ring: float = 8.0 + 18.0 * _shot_u
	draw_arc(_shot_burst, ring, 0.0, TAU, 20, Color(gold, 0.45 * (1.0 - _shot_u)), 2.0, false)


func _shot_slice(poly: PackedVector2Array, u0: float, u1: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.append(_shot_at(poly, u0))
	var metrics: Dictionary = _shot_metrics(poly)
	var lens: PackedFloat32Array = metrics["lens"]
	var total: float = float(metrics["total"])
	var d0: float = u0 * total
	var d1: float = u1 * total
	for i in range(1, poly.size() - 1):
		var d: float = float(lens[i])
		if d > d0 and d < d1:
			out.append(poly[i])
	out.append(_shot_at(poly, u1))
	return out


func _shot_at(poly: PackedVector2Array, u: float) -> Vector2:
	var metrics: Dictionary = _shot_metrics(poly)
	var lens: PackedFloat32Array = metrics["lens"]
	var total: float = float(metrics["total"])
	var dist: float = clampf(u, 0.0, 1.0) * total
	for i in range(1, poly.size()):
		var a: float = float(lens[i - 1])
		var b: float = float(lens[i])
		if dist <= b or i == poly.size() - 1:
			var span: float = maxf(b - a, 0.001)
			return poly[i - 1].lerp(poly[i], clampf((dist - a) / span, 0.0, 1.0))
	return poly[poly.size() - 1]


func _shot_metrics(poly: PackedVector2Array) -> Dictionary:
	var lens := PackedFloat32Array()
	var total := 0.0
	lens.append(0.0)
	for i in range(1, poly.size()):
		total += poly[i - 1].distance_to(poly[i])
		lens.append(total)
	return {"lens": lens, "total": maxf(total, 1.0)}


func _draw() -> void:
	# Count real draws — queue_redraw in _process inflated wheel spike tags.
	FRAME_METRICS.note_wheel()
	var c: Vector2 = _center()
	var radius: float = _radius()
	# Dungeon-clear Heavy wood collapse — not per-kill collapse.
	# Nest squash uses Control.scale (set_nest_visual), not draw_set_transform.
	if fold > 0.001:
		_draw_fold(c, radius)
		return
	## Telescope-fan intro overlay owns the wheel look; base draw stays blank.
	if intro_blank:
		if _wood_poly_layer != null and is_instance_valid(_wood_poly_layer):
			_wood_poly_layer.visible = false
		if _pip_ring != null and is_instance_valid(_pip_ring):
			_pip_ring.visible = false
		return
	## Victory seal exit: once the seal face is open (and after it grinds away),
	## draw nothing of the base wheel — background only. Seal node (child) still
	## paints itself; Sprout lives on the clear_parade overlay.
	if victory_exit_blank:
		if _wood_poly_layer != null and is_instance_valid(_wood_poly_layer):
			_wood_poly_layer.visible = false
		if _pip_ring != null and is_instance_valid(_pip_ring):
			_pip_ring.visible = false
		return
	## Collapse over — hide any leftover wood wedge polys.
	if _wood_poly_layer != null and is_instance_valid(_wood_poly_layer):
		_wood_poly_layer.visible = false
	## Hold the wood-only atlas after capture so vacated seats never flash dark.
	## Atlas hub is punched transparent — always redraw live hub + Sprout on top.
	if wood_atlas_hold and _wood_atlas != null and not wood_chrome_suppress:
		_draw_wood_intact_disc(c, radius)
		_draw_live_hub_over_atlas(c, radius)
		return
	## Stone-slam nest: rim + hub only while the outline falls into place.
	if nest_outline_only:
		draw_arc(c, radius, 0.0, TAU, 80, RING, 3.0, true)
		_draw_live_hub_over_atlas(c, radius)
		return
	if slices.is_empty():
		draw_arc(c, radius, 0.0, TAU, 72, Color("3a322b"), 2.0, true)
		if not wood_chrome_suppress:
			_draw_pointer(c, radius)
		_draw_live_hub_over_atlas(c, radius)
		return
	var n: int = slices.size()
	var starts: PackedFloat32Array = _starts()
	var top: Array[int] = []
	for i in n:
		if (not wood_chrome_suppress) and (i == hover_index or i == facing_index):
			top.append(i)
		else:
			_draw_slice(c, radius, starts[i], starts[i] + _span(i), i)
	draw_arc(c, radius, 0.0, TAU, 80, RING, 3.0, true)
	## Wood-only capture: wedges + rim, then LIVE hub/Sprout (never skip the hub).
	if wood_chrome_suppress:
		if not intro_hubless_draw:
			_draw_live_hub_over_atlas(c, radius)
		return
	## Telescope-fan hubless capture: keep wedges + outer rim; no hub disc / Sprout.
	if intro_hubless_draw:
		for i in top:
			_draw_slice(c, radius, starts[i], starts[i] + _span(i), i)
		var font_h: Font = get_theme_default_font()
		if font_h == null:
			font_h = ThemeDB.fallback_font
		for i2 in n:
			_draw_slice_contents(font_h, c, radius, starts[i2], _span(i2), i2)
		return
	draw_circle(c, radius * HUB_FRAC, HUB)
	draw_arc(c, radius * HUB_FRAC, 0.0, TAU, 48, RING, 2.6, true)
	if _tally_ring_bright > 0.01:
		var gold := Color("e8c36a")
		gold.a = 0.35 + 0.55 * _tally_ring_bright
		var rr: float = radius * HUB_FRAC * _tally_ring_scale
		draw_arc(c, rr, 0.0, TAU, 56, gold, 3.4 + 2.0 * _tally_ring_bright, true)
		draw_arc(c, rr * 1.08, 0.0, TAU, 48, Color(gold.r, gold.g, gold.b, gold.a * 0.45), 2.0, true)
	for i in top:
		_draw_slice(c, radius, starts[i], starts[i] + _span(i), i)
	_draw_win_rim(c, radius)
	_draw_pointer(c, radius)
	## Under seat attack numbers and the Take control, which paints later.
	_draw_straight_shot_line()
	_draw_hover_telegraph_seats()
	var font: Font = get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	for i in n:
		_draw_slice_contents(font, c, radius, starts[i], _span(i), i)
	_draw_shroud_shuffle_ring(c, radius)
	# Mid-spin: skip bond/hint/threat chrome — rotation is the read.
	if not spinning:
		_draw_bonds(c, radius)
		_draw_move_hint(c, radius)
		_draw_across_aim()
	_draw_hub_block(c, radius)
	if not spinning:
		_draw_threat(c, radius)
		_draw_floaters(font)
	if slay_index >= 0 and slay_t > 0.0:
		_draw_slay(font, c, radius)


func _fold_ease(t: float) -> float:
	## Kept for legacy callers / selftests. Heavy wood uses _wood_fall_u.
	t = clampf(t, 0.0, 1.0)
	var eased: float = t
	if t > 0.85:
		var u: float = (t - 0.85) / 0.15
		eased = lerpf(eased, 1.06, u * u)
	return clampf(eased, 0.0, 1.0)


func _wood_fall_u(local_t: float) -> float:
	## Gravity-ish ease: slow tip then accelerate.
	local_t = clampf(local_t, 0.0, 1.0)
	return local_t * local_t


func _wood_crack_times(n_seats: int) -> Dictionary:
	## Returns { "kills": Array[Dictionary{i,t}], "follow_t": float, "dur": float }.
	var kills: Array = []
	var used: Dictionary = {}
	var n_kill: int = wood_kill_order.size()
	var stagger: float = WOOD_CRACK_GAP_S
	if n_kill > 1:
		var budget: float = wood_collapse_duration - WOOD_SHUDDER_S - WOOD_FALL_S - 0.35
		stagger = minf(WOOD_CRACK_GAP_S, maxf(0.04, budget / float(n_kill - 1)))
	for k in wood_kill_order.size():
		var si: int = int(wood_kill_order[k])
		if si < 0 or si >= n_seats or used.has(si):
			continue
		used[si] = true
		var ct: float = WOOD_SHUDDER_S + float(k) * stagger
		kills.append({"i": si, "t": ct, "weighty": wood_single_weighty and k == 0})
	var follow_t: float = WOOD_SHUDDER_S
	if not kills.is_empty():
		follow_t = float(kills[kills.size() - 1]["t"])
		if wood_single_weighty:
			follow_t += WOOD_SINGLE_BEAT_S
		else:
			follow_t += minf(stagger, 0.08)
	else:
		follow_t = WOOD_SHUDDER_S + 0.05
	return {"kills": kills, "follow_t": follow_t, "used": used}


func _draw_fold(c: Vector2, radius: float) -> void:
	## Heavy wood collapse: real-wheel snapshot stays visible, cracks grow, then
	## pieces replace it on the same frame — no dark/ghost/transparent flash.
	var n: int = slices.size()
	var ghost := false
	if n <= 0:
		n = FOLD_GHOST_SEATS
		ghost = true
	var base_span: float = TAU / float(n)
	var starts: PackedFloat32Array
	if not ghost:
		starts = _starts()
	var t: float = wood_time_at_fold()
	var plan: Dictionary = _wood_crack_times(n)
	var kill_rows: Array = plan.get("kills", [])
	var follow_t: float = float(plan.get("follow_t", WOOD_SHUDDER_S))
	var used: Dictionary = plan.get("used", {})
	## First detach time — before this, draw the intact live snapshot + cracks.
	var first_break: float = follow_t
	if not kill_rows.is_empty():
		first_break = float(kill_rows[0]["t"])
	## Shudder on the whole disc (not a freeze / darken).
	_wood_shake = Vector2.ZERO
	if t < WOOD_SHUDDER_S or t < first_break:
		var su: float = clampf(t / maxf(first_break, 0.001), 0.0, 1.0)
		var amp: float = lerpf(3.0, 0.6, su)
		_wood_shake = Vector2(sin(t * 62.0) * amp, cos(t * 49.0) * amp * 0.6)
	var shake_c: Vector2 = c + _wood_shake
	## Hub drop after wedges have mostly fallen (under Sprout as he jumps).
	var hub_drop_t0: float = follow_t + WOOD_FALL_S * 0.55
	wood_hub_drop = clampf((t - hub_drop_t0) / WOOD_HUB_DROP_S, 0.0, 1.0)
	if wood_hub_drop >= 0.999:
		_wood_hub_gone = true
	## Cracks grow rim→hub over 0.25s along the shared jagged break lines.
	var crack_u: float = clampf(t / WOOD_CRACK_GROW_S, 0.0, 1.0)
	if t < first_break:
		## Intact real wheel — draw the snapshot disc (tan wood + gold rim).
		_draw_wood_intact_disc(shake_c, radius)
		if crack_u > 0.02:
			_draw_wood_cracks(shake_c, radius, crack_u, n, base_span, starts, ghost)
		_draw_fold_hub(c, radius)
		return
	## Pieces: Polygon2D children hold the live atlas for attached + flying wedges.
	## (Avoid draw_polygon UV on GLES — it read dark/empty vs the same ImageTexture.)
	if _wood_poly_layer != null and is_instance_valid(_wood_poly_layer):
		_wood_poly_layer.visible = true
	_sync_wood_polys(t, c, radius, plan)
	if crack_u > 0.02 and t < follow_t + WOOD_FALL_S * 0.55:
		_draw_wood_cracks(shake_c, radius, crack_u, n, base_span, starts, ghost)
	_draw_fold_hub(c, radius)


func _draw_wood_intact_disc(c: Vector2, radius: float) -> void:
	if _wood_atlas == null or _wood_atlas_side < 1.0:
		## Fallback: empty wedges + rim (still the real EMPTY_FILL look).
		var n: int = slices.size() if not slices.is_empty() else FOLD_GHOST_SEATS
		var base_span: float = TAU / float(n)
		var starts: PackedFloat32Array = _starts() if not slices.is_empty() else PackedFloat32Array()
		for i in n:
			var a0: float
			var a1: float
			if starts.is_empty():
				a0 = float(i) * base_span + rot - base_span * 0.5
				a1 = a0 + base_span
			else:
				a0 = starts[i]
				a1 = starts[i] + _span(i)
			_draw_wedge(c, radius, a0, a1, EMPTY_FILL)
		draw_arc(c, radius, 0.0, TAU, 80, RING, 3.0, true)
		return
	var side: float = radius * 2.0
	var dest := Rect2(c.x - radius, c.y - radius, side, side)
	draw_texture_rect(_wood_atlas, dest, false)


func _draw_fold_hub(c: Vector2, radius: float) -> void:
	## Hub disc cracks and drops away under Sprout; keep Sprout at gameplay size.
	## clear_parade sets hub_parade_hide when its overlay owns Sprout — do not force-hide here.
	if _wood_hub_gone or wood_hub_drop >= 0.999:
		_draw_hub_block(c, radius)
		return
	var hub_r: float = radius * HUB_FRAC
	var drop_off: Vector2 = Vector2(0.0, 28.0 * wood_hub_drop * wood_hub_drop)
	var hub_c: Vector2 = c + drop_off
	var a: float = 1.0 - wood_hub_drop
	if a > 0.02:
		var fill: Color = HUB
		fill.a = a
		var ring_c: Color = RING
		ring_c.a = a
		draw_circle(hub_c, hub_r, fill)
		draw_arc(hub_c, hub_r, 0.0, TAU, 48, ring_c, 2.6, true)
		if wood_hub_drop > 0.05:
			## Crack the hub disc as it falls.
			for k in 3:
				var ang: float = float(k) * TAU / 3.0 + wood_hub_drop * 2.0
				var d0: Vector2 = hub_c + Vector2.from_angle(ang) * hub_r * 0.15
				var d1: Vector2 = hub_c + Vector2.from_angle(ang) * hub_r * 0.95
				var col := Color(WOOD_BREAK_OUTLINE.r, WOOD_BREAK_OUTLINE.g, WOOD_BREAK_OUTLINE.b, a)
				draw_line(d0, d1, col, 2.0, true)
	_draw_hub_block(c, radius)


func _draw_wood_wedge_textured(c: Vector2, radius: float, a0: float, a1: float) -> void:
	var hub_r: float = radius * HUB_FRAC
	## Clean wedge fill (jagged break lines drawn separately as cracks/outlines).
	var pts: PackedVector2Array = _wood_wedge_pts(c, radius, hub_r, a0, a1, false)
	var uvs := PackedVector2Array()
	var side: float = _wood_atlas_side
	var atlas_c := Vector2(side * 0.5, side * 0.5)
	var atlas_r: float = side * 0.5 - 2.0
	for p in pts:
		var local: Vector2 = (p - c) / maxf(radius, 1.0) * atlas_r
		uvs.append(atlas_c + local)
	var cols := PackedColorArray()
	for _i in pts.size():
		cols.append(Color.WHITE)
	draw_polygon(pts, cols, uvs, _wood_atlas)


func _draw_wood_cracks(c: Vector2, radius: float, u: float, n: int, base_span: float, starts: PackedFloat32Array, ghost: bool) -> void:
	## 3px #100e0c + 1px lighter edge along shared jagged break lines, rim→hub over 0.25s.
	if _wood_break_edges.is_empty():
		_build_wood_break_edges()
	var crack_n: int = mini(n, _wood_break_edges.size())
	for i in crack_n:
		var pts_full: PackedVector2Array = _wood_break_edges[i]
		if pts_full.size() < 2:
			continue
		## Edges are stored hub→rim; grow from rim toward hub.
		var grow: float = clampf(u, 0.0, 1.0)
		var visible_n: int = maxi(2, int(ceil(float(pts_full.size()) * grow)))
		var pts := PackedVector2Array()
		## Take from the rim end backward.
		var start_i: int = maxi(0, pts_full.size() - visible_n)
		for s in range(pts_full.size() - 1, start_i - 1, -1):
			pts.append(pts_full[s])
		for s in pts.size() - 1:
			var a: Vector2 = pts[s]
			var b: Vector2 = pts[s + 1]
			var tangent: Vector2 = (b - a).normalized()
			var side: Vector2 = Vector2(-tangent.y, tangent.x)
			draw_line(a, b, Color(WOOD_BREAK_OUTLINE.r, WOOD_BREAK_OUTLINE.g, WOOD_BREAK_OUTLINE.b, 1.0), 3.0, true)
			draw_line(a + side * 1.2, b + side * 1.2, WOOD_CRACK_LIGHT, 1.0, true)
		var ckey: String = "c%d" % i
		if u > 0.35 and not _wood_crack_puff_fired.has(ckey):
			_wood_crack_puff_fired[ckey] = true
			var tip: Vector2 = pts[pts.size() - 1]
			spawn_wheel_dust_puff(get_global_transform() * tip, 1, false)
			spawn_wheel_splinters(get_global_transform() * tip, 3, 1.1)


func _across_aimed(i: int) -> bool:
	if hover_index < 0 or hover_index >= slices.size() or hover_index == i:
		return false
	return int(slices[hover_index].get("across", -1)) == i


func _draw_across_aim() -> void:
	if highlight != "mark" or hover_index < 0 or hover_index >= slices.size():
		return
	var dest: int = int(slices[hover_index].get("across", -1))
	if dest < 0 or dest >= slices.size() or dest == hover_index:
		return
	var a: Vector2 = _spoke(hover_index)["port"]
	var b: Vector2 = _spoke(dest)["port"]
	var pulse: float = 0.45 + 0.35 * absf(sin(_glow_t * 9.0))
	draw_circle(b, 64.0, Color(0.78, 0.08, 0.08, 0.22 + 0.16 * pulse))
	draw_arc(b, 58.0, 0.0, TAU, 32, Color(0.95, 0.22, 0.16, 0.45 + 0.4 * pulse), 3.0, true)
	var delta: Vector2 = b - a
	var length: float = delta.length()
	if length < 24.0:
		return
	var nrm: Vector2 = delta / length
	var travel: float = fposmod(_glow_t * 84.0, 26.0)
	var start: float = 40.0
	var end: float = length - 52.0
	var t: float = start + travel
	while t < end:
		var p: Vector2 = a + nrm * t
		var seg: float = minf(12.0, end - t)
		draw_line(p, p + nrm * seg, Color(0.86, 0.12, 0.1, 0.9), 4.0, true)
		t += 26.0
	var tip: Vector2 = b - nrm * 50.0
	var side: Vector2 = Vector2(-nrm.y, nrm.x)
	draw_colored_polygon(PackedVector2Array([
		tip + nrm * 18.0,
		tip - nrm * 6.0 + side * 9.0,
		tip - nrm * 6.0 - side * 9.0,
	]), Color(0.92, 0.16, 0.12, 0.95))


func _draw_win_rim(c: Vector2, radius: float) -> void:
	## R2-B #76: gold arc over the facing wedge after land. Colour/alpha only.
	if _win_rim_t <= 0.0 or facing_index < 0 or spinning:
		return
	if facing_index >= slices.size():
		return
	var starts: PackedFloat32Array = _starts()
	if facing_index >= starts.size():
		return
	var a0: float = starts[facing_index]
	var a1: float = a0 + _span(facing_index)
	var pulse: float = 1.0
	if _win_rim_rm:
		pulse = clampf(_win_rim_t / 0.2, 0.0, 1.0)
	else:
		var elapsed: float = 0.5 - _win_rim_t
		pulse = absf(sin(elapsed * TAU * 2.0))
	draw_arc(c, radius + 6.0, a0, a1, 24, Color(1.0, 0.85, 0.29, pulse), 6.0, true)


func _draw_pointer(c: Vector2, radius: float) -> void:
	var reduce: bool = JUICE.reduce_motion_on(self)
	# R2-B #77: bob while idle/ready (not spinning); RM keeps bob at 3.0 constant.
	var bob: float = 3.0
	if not reduce and not spinning:
		bob = 3.0 + absf(sin(_glow_t * 8.0)) * 6.0
	var tip := Vector2(c.x, c.y + radius - 4.0)
	var pulse: float = 0.45 + 0.55 * absf(sin(_glow_t * 7.0))
	draw_arc(c, radius + 8.0, SIX - 0.18, SIX + 0.18, 12, Color(1.0, 0.85, 0.29, 0.35 + 0.4 * pulse), 7.0, true)
	if tex_pointer != null:
		# Tip is the top-centre pixel of the 24×32 native art; draw at 2× with tip on the rim.
		var native := Vector2(float(tex_pointer.get_width()), float(tex_pointer.get_height()))
		if native.x < 1.0 or native.y < 1.0:
			native = Vector2(24, 32)
		var sz: Vector2 = native * WHEEL_SPRITE_SCALE
		# R2-B #75: kick rotates around tip only — never wheel rot/size.
		var kick: float = 0.0 if reduce else _ptr_kick
		draw_set_transform(tip, -0.14 * kick, Vector2.ONE)
		draw_texture_rect(tex_pointer, Rect2(Vector2(-sz.x * 0.5, bob), sz), false)
		# R2-B #77: idle sheen every 3.2s (0.25s pass). RM: no sheen.
		if not reduce and not spinning:
			var sheen_cycle: float = fposmod(_glow_t, 3.2)
			if sheen_cycle < 0.25:
				var u: float = sheen_cycle / 0.25
				var y: float = bob + u * sz.y
				var a: float = 0.55 * (1.0 - absf(u - 0.5) * 2.0)
				draw_line(Vector2(-sz.x * 0.5 + 2.0, y), Vector2(sz.x * 0.5 - 2.0, y), Color(1, 1, 1, a), 1.0, false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var left := Vector2(c.x - 22.0, c.y + radius + 28.0 + bob)
	var right := Vector2(c.x + 22.0, c.y + radius + 28.0 + bob)
	draw_colored_polygon(PackedVector2Array([tip, left, right]), Color("100e0c"))
	draw_colored_polygon(PackedVector2Array([
		tip + Vector2(0.0, 6.0),
		left + Vector2(5.0, -3.0),
		right + Vector2(-5.0, -3.0),
	]), FACE_RIM)
	draw_colored_polygon(PackedVector2Array([
		tip + Vector2(0.0, 10.0),
		left + Vector2(8.0, -6.0),
		right + Vector2(-8.0, -6.0),
	]), Color("f0e6d8"))


func _fill_for(s: Dictionary, is_face: bool, is_hover: bool) -> Color:
	if str(s.get("kind", "")) != "monster":
		if highlight == "place":
			return Color("1a2a1a")
		if highlight == "bribe":
			return Color("2a1c14")
		return EMPTY_FILL
	var fill: Color = STONE
	var pt: int = int(s.get("pack_tier", 0))
	if pt <= 0:
		pt = int(s.get("tier", 0))
	if pt == 3:
		fill = Color(0.58, 0.16, 0.08)
	elif pt == 2:
		fill = Color(0.14, 0.30, 0.48)
	elif pt == 1:
		fill = Color(0.52, 0.28, 0.10)
	elif str(s.get("rarity", "")) == "uncommon":
		fill = Color("24262a")
	if is_face:
		fill = fill.lightened(0.16)
	elif is_hover:
		fill = fill.lightened(0.10)
	elif facing_index >= 0 and (not spinning) and str(s.get("kind", "")) == "monster":
		fill = fill.darkened(0.18)
	if bool(s.get("crossbowed", false)):
		fill = fill.lerp(Color("5a4a18"), 0.45)
	# Poison must never recolor the wedge. Badge only.
	if highlight == "mark" and bool(s.get("markable", false)):
		fill = fill.lightened(0.16)
	return fill


func _draw_wedge(origin: Vector2, r: float, a0: float, a1: float, fill: Color) -> void:
	var span: float = a1 - a0
	if r < 1.0 or fill.a <= 0.001 or absf(span) < 0.001:
		return
	if absf(span) >= TAU - 0.02:
		draw_circle(origin, r, fill)
		return
	var steps: int = clampi(int(ceili(absf(span) / 0.14)), 8, 48)
	var prev: Vector2 = origin + Vector2.from_angle(a0) * r
	for k in range(1, steps + 1):
		var nxt: Vector2 = origin + Vector2.from_angle(lerpf(a0, a1, float(k) / float(steps))) * r
		if absf((prev - origin).cross(nxt - origin)) < 0.5:
			prev = nxt
			continue
		draw_colored_polygon(PackedVector2Array([origin, prev, nxt]), fill)
		prev = nxt


func _draw_slice(c: Vector2, radius: float, a0: float, a1: float, i: int) -> void:
	if i < 0 or i >= slices.size():
		return
	var s: Dictionary = slices[i]
	var is_face: bool = (not spinning) and i == facing_index
	var is_hover: bool = i == hover_index
	var is_sel: bool = (not spinning) and i == selected_index and facing_index < 0
	var is_threat: bool = (not spinning) and facing_index < 0 and threat_indices.has(i)
	var lift: float = _lift_of(i)
	var mid_ang: float = (a0 + a1) * 0.5
	var half_span: float = absf(a1 - a0) * 0.5
	var dir: Vector2 = Vector2.from_angle(mid_ang)
	var origin: Vector2 = c + dir * (lift * 8.0) + _slay_push(i)
	var r: float = radius + lift * 12.0
	## Heavy wood seat pop: scale from 0.55 + slight inward slide while popping in.
	if seat_pop.has(i):
		var pop_u: float = clampf(float(seat_pop[i]), 0.0, 1.0)
		var sc: float = lerpf(0.55, 1.0, pop_u)
		origin = c + dir * (radius * (1.0 - sc) * 0.22 + lift * 8.0) + _slay_push(i)
		r = (radius + lift * 12.0) * sc
		half_span *= sc
		a0 = mid_ang - half_span
		a1 = mid_ang + half_span
	## Stone-slam flight: translate whole wedge from outside → seat (hard ease-in).
	if seat_slam.has(i):
		var su: float = _slam_ease(float(seat_slam[i]))
		origin = origin + dir * (STONE_SLAM_DIST_PX * (1.0 - su))
	## Wood-only capture: keep seat fill colors, drop face/hover lifts that read as chrome.
	var fill: Color = _fill_for(s, false if wood_chrome_suppress else (is_face or is_sel), false if wood_chrome_suppress else is_hover)
	if (not wood_chrome_suppress) and _flash.has(i):
		fill = fill.lerp(DOWN_COL, clampf(float(_flash[i]) * 1.4, 0.0, 0.55))
	if (not wood_chrome_suppress) and i == slay_index and collapse > 0.0:
		fill.a *= 1.0 - collapse * 0.85
	_draw_wedge(origin, r, a0, a1, fill)
	if str(s.get("kind", "")) == "monster":
		var wash: Color = fill.lightened(0.22)
		wash.a = 0.42
		_draw_wedge(origin, r * 0.86, a0 + 0.03, a1 - 0.03, wash)
		var glow: Color = fill.lightened(0.38)
		glow.a = 0.22
		_draw_wedge(origin, r * 0.70, a0 + 0.05, a1 - 0.05, glow)
	## Wood-only: plain spoke rim — no face/select/threat/mark intent rings or rank metal.
	if wood_chrome_suppress:
		draw_arc(origin, r, a0, a1, 26, Color("2a241e"), 1.6, true)
		return
	var rim: Color = Color("2a241e")
	var rw: float = 1.4
	if is_face:
		rim = FACE_RIM
		rw = 5.2
	elif is_sel or is_threat:
		rim = FACE_RIM
		rw = 6.4 if is_sel else 7.2
	elif highlight == "place" and str(s.get("kind", "")) == "empty":
		rim = PLACE_RIM
		rw = 2.5
	elif highlight == "bribe" and is_hover:
		rim = BRIBE_RIM
		rw = 3.0
	elif highlight == "mark" and bool(s.get("markable", false)):
		var mark_pulse: float = 0.55 + 0.45 * absf(sin(_glow_t * 7.0))
		var pv_mark: Dictionary = preview.get(i, preview.get(str(i), {}))
		if typeof(pv_mark) != TYPE_DICTIONARY:
			pv_mark = {}
		## Wand of Nope telegraph: violet intent ring (distinct from green Neighbor mark).
		var nope_aim: bool = bool(pv_mark.get("nope", false))
		if is_hover and int(s.get("across", -1)) >= 0:
			rim = Color("ffd84a")
			rw = 4.2 + mark_pulse * 1.6
		elif is_hover:
			rim = Color("ffd84a") if not nope_aim else Color("c9a0ff")
			rw = 4.6 + mark_pulse * 1.8
		elif nope_aim:
			rim = Color("9b6ad6").lerp(Color("c9a0ff"), mark_pulse)
			rw = 4.2 + mark_pulse * 2.0
		else:
			rim = Color("e8c36a").lerp(Color("8dcb8d"), 0.35)
			rw = 4.0 + mark_pulse * 2.2
		var glow_col: Color = Color(1.0, 0.90, 0.40, 0.28 + 0.42 * mark_pulse)
		if nope_aim:
			glow_col = Color(0.72, 0.45, 0.95, 0.30 + 0.40 * mark_pulse)
		draw_arc(origin, r + 8.0 + mark_pulse * 4.0, a0, a1, 26, glow_col, 3.5 + mark_pulse * 2.0, true)
	elif str(s.get("kind", "")) == "monster":
		var t: int = _plate_tier(s)
		rim = RANK_COLORS.metal(t)
		rw = 2.6
		if t == 2:
			rw = 3.2
		elif t >= 3:
			rw = 3.8
		if is_hover:
			rim = rim.lightened(0.18)
			rw += 0.8
	elif is_hover:
		rim = Color("f0e6d8")
		rw = 2.4
	if int(log_focus.get("wheel", -1)) == i:
		rim = Color("fff0c0")
		rw += 2.4
		var pulse: float = 0.55 + 0.45 * sin(_glow_t * 8.0)
		draw_arc(origin, r + 6.0, a0, a1, 26, Color(1.0, 0.94, 0.75, 0.35 + 0.4 * pulse), 4.0, true)
	elif _across_aimed(i):
		rim = Color("c42828")
		rw = 4.6
	draw_arc(origin, r, a0, a1, 26, rim, rw, true)
	## Rank pips just inside the rim: the slice's colour is not the only way to tell.
	if str(s.get("kind", "")) == "monster" and not bool(s.get("phantom_shroud", false)) and absf(a1 - a0) > 0.2:
		var mid: float = (a0 + a1) * 0.5
		var pip_a: float = 1.0 - collapse * 0.85 if i == slay_index else 1.0
		CUES.draw_pips(self, origin + Vector2.from_angle(mid) * (r - 11.0), Vector2.from_angle(mid + PI * 0.5), _plate_tier(s), UxStyle.metal(_plate_tier(s)), 3.6, pip_a)
	# R2-B #78: boss (pack_tier==3) outer danger rim when not facing. Internal tier only.
	if str(s.get("kind", "")) == "monster" and not is_face:
		var pt: int = int(s.get("pack_tier", 0))
		if pt <= 0:
			pt = int(s.get("tier", 0))
		if pt == 3:
			var boss_a: float = 0.22
			if JUICE.reduce_motion_on(self):
				boss_a = 0.22
			else:
				boss_a = lerpf(0.12, 0.32, 0.5 + 0.5 * sin(_glow_t * (TAU / 2.2) + float(i) * 1.7))
			draw_arc(origin, r + 5.0, a0, a1, 22, Color(0.910, 0.341, 0.165, boss_a), 3.2, true)


func _draw_slice_contents(font: Font, c: Vector2, radius: float, a0: float, ang: float, i: int) -> void:
	if i < 0 or i >= slices.size():
		return
	var s: Dictionary = slices[i]
	var sp: Dictionary = _spoke(i)
	var dir: Vector2 = sp["dir"]
	var origin: Vector2 = sp["origin"]
	var r: float = sp["r"]
	var is_face: bool = (not spinning) and i == facing_index
	var is_hover: bool = i == hover_index
	var dim: float = 1.0
	if facing_index >= 0 and not spinning and not is_face and not is_hover:
		dim = 0.84
	## Slice 7: item hover — targets stay bright, everyone else softens.
	if _hover_focus_on and not spinning:
		if _hover_focus_targets.has(i):
			dim = 1.0
		else:
			dim *= HOVER_FOCUS_DIM
	if str(s.get("kind", "")) != "monster":
		if closed_empties:
			_draw_closed_empty(origin, dir, r)
		elif tex_plus != null:
			var p: Vector2 = origin + dir * r * 0.58
			var a: float = 0.88 if highlight == "place" else 0.42
			draw_texture_rect(tex_plus, Rect2(p - Vector2(16, 16), Vector2(32, 32)), false, Color(1, 1, 1, a))
		return
	var pv: Dictionary = preview.get(i, preview.get(str(i), {}))
	if typeof(pv) != TYPE_DICTIONARY:
		pv = {}
	var pid: String = str(s.get("card_id", ""))
	var port_pos: Vector2 = sp["port"]
	var sprite_rect: Rect2 = sp.get("sprite_rect", Rect2(port_pos - Vector2(64, 64), Vector2(128, 128)))
	var plate_r: float = float(sp.get("plate_r", maxf(sprite_rect.size.x, sprite_rect.size.y) * 0.5))
	if plate_r < 8.0:
		plate_r = 48.0
	if bool(s.get("phantom_shroud", false)):
		_draw_shroud_wedge(sprite_rect, i)
		return
	if i == aura_index or threat_indices.has(i):
		var glow := Color("e8c36a")
		glow.a = 0.50 + 0.28 * absf(sin(_glow_t * 9.0))
		draw_circle(port_pos, plate_r + 16.0, glow)
		draw_arc(port_pos, plate_r + 20.0, 0.0, TAU, 28, Color(1.0, 0.90, 0.35, 0.45 + 0.35 * absf(sin(_glow_t * 9.0))), 3.5, true)
	if _mark_hover and str(s.get("card_id", "")) == "kobold_trapper":
		var trap_pulse: float = 0.55 + 0.45 * absf(sin(_glow_t * 8.0))
		var trap_fill := MARK_GREEN_HOT
		trap_fill.a = 0.38 + 0.28 * trap_pulse
		draw_circle(port_pos, plate_r + 18.0, trap_fill)
		draw_arc(port_pos, plate_r + 22.0, 0.0, TAU, 32, Color(MARK_GREEN_HOT.r, MARK_GREEN_HOT.g, MARK_GREEN_HOT.b, 0.75 + 0.25 * trap_pulse), 4.2, true)
	if i != portrait_away and not hide_portraits.has(i):
		if i == slay_index and collapse > 0.0:
			dim *= maxf(0.0, 1.0 - collapse)
		if fade_escape_sprite and i == slay_index and slay_kind == "escape":
			dim *= maxf(0.0, 1.0 - clampf(slay_t * 1.15, 0.0, 1.0))
		if dim > 0.04:
			if magnet_seat_active(i):
				_draw_magnet_aura(port_pos, plate_r, dim, i)
			_draw_wheel_sprite(i, sp, s, dim)
	_draw_shroud_uncover_overlay(sprite_rect, i)
	_draw_who_ring(i, sp)
	if bool(s.get("hunter_mark", false)):
		_draw_hunter_mark(sprite_rect.grow(8.0), dim)
	## Imp: this is where Spinning onto the Imp will send you.
	## Wave 2 Batch C-2: only draw Imp aim when a living Imp is still on the wheel.
	if bool(s.get("imp_aim", false)) and _any_living_imp():
		_draw_imp_aim(sprite_rect, dim)
	var burn: float = float(_burn.get(i, 0.0))
	if burn > 0.02:
		var fire: Texture2D = _fire_tex()
		var bob := Vector2(0, -6.0 * sin(_glow_t * 18.0))
		var fr := Rect2(port_pos + bob - Vector2(28, 36), Vector2(56, 56))
		if fire != null:
			draw_texture_rect(fire, fr, false, Color(1, 1, 1, clampf(burn, 0.35, 1.0)))
		draw_circle(port_pos + bob, 18.0 + 8.0 * burn, Color(1.0, 0.42, 0.08, 0.35 * burn))
	if bool(s.get("rage_fire", false)):
		var flicker: float = 0.45 + 0.35 * absf(sin(_glow_t * 11.0))
		draw_circle(port_pos, plate_r + 10.0, Color(1.0, 0.35, 0.08, flicker * 0.55))
		draw_circle(port_pos + Vector2(0, -plate_r * 0.35), plate_r * 0.55, Color(1.0, 0.78, 0.18, flicker * 0.4))
	if bool(s.get("fled_once", false)):
		var dust := Color(0.62, 0.58, 0.52, 0.55 * dim)
		draw_circle(port_pos + Vector2(plate_r * 0.55, -plate_r * 0.55), 7.0, dust)
		draw_arc(port_pos, plate_r + 4.0, 0.2, 1.4, 8, Color(0.78, 0.74, 0.68, 0.7 * dim), 2.0, true)
	## Junkie (Hoarder) — Sage-Tin aura ring + last-Common copy badge (layout invariant).
	if bool(s.get("junkie_aura", false)) and str(s.get("card_id", "")) == "junkie":
		_draw_junkie_seat_chrome(port_pos, plate_r, dim, s)
		if bool(s.get("junkie_tax_aura", false)):
			var tax_pulse: float = 0.55 + 0.45 * absf(sin(_glow_t * 7.0))
			draw_arc(port_pos, plate_r + 16.0 + 4.0 * tax_pulse, 0.0, TAU, 32, Color(0.62, 0.76, 0.56, (0.75 + 0.25 * tax_pulse) * dim), 3.4, true)
	if bool(s.get("keg_fuse_aura", false)) and str(s.get("card_id", "")) == "powder_keg":
		var fuse_p: float = 0.45 + 0.55 * absf(sin(_glow_t * 9.0))
		var fuse_c := Color(0.95, 0.28, 0.12, (0.55 + 0.40 * fuse_p) * dim)
		draw_arc(port_pos, plate_r + 8.0 + 5.0 * fuse_p, 0.0, TAU, 28, fuse_c, 3.2, true)
		draw_arc(sp["hp"], 16.0 + 4.0 * fuse_p, 0.0, TAU, 18, fuse_c, 2.4, true)
	## Wand of Nope temporary seat badge (same footprint as poison drip).
	if bool(s.get("noped", false)) and not bool(s.get("silenced", false)):
		_draw_nope_badge(port_pos, plate_r, dim, i, s)
	## Permanent Silence badge (Quiet Bell / Nebula) — never replaces Nope's temporary art.
	elif bool(s.get("silenced", false)):
		_draw_silence_badge(port_pos, plate_r, dim, i, s)
	## Lifelink / Kissed badge (Wraith native or Kiss of Death) when not Silence-stripped.
	if _seat_shows_lifelink(s):
		_draw_lifelink_badge(port_pos, plate_r, dim, i, s)
	## Blood Diamond Immune badge (top-right of wheel sprite once Uncut Gems flips).
	if bool(s.get("immune_badge", false)) and str(s.get("card_id", "")) == "blood_diamond":
		_draw_immune_badge(port_pos, plate_r, dim)
	var sid: String = str(s.get("special_id", ""))
	if sid != "" and tex_special.has(sid) and _wheel_tex(i) == null:
		var st: Texture2D = tex_special[sid]
		draw_texture_rect(st, Rect2(port_pos - Vector2(9, 9), Vector2(18, 18)), false, Color(dim, dim, dim, dim))
	## Slice 3: passive danger skull — this Monster's Attack or On-Spin would kill Sprout.
	if bool(s.get("player_danger", false)) and int(s.get("hp", 0)) > 0 and not spinning:
		var blink: float = 0.45 + 0.55 * absf(sin(_glow_t * 8.0))
		_draw_lethal_skull(port_pos + Vector2(plate_r * 0.55, -plate_r * 0.72), 18.0, blink)
		## Soft crimson rim so the seat reads as danger without hover.
		var rim_a: float = 0.22 + 0.28 * blink
		draw_arc(port_pos, plate_r + 6.0, 0.0, TAU, 28, Color(0.88, 0.22, 0.18, rim_a), 3.0, true)
	## Collapsing empty / dying seats hide chrome. A living replacement on this
	## seat (Pick-2 after a hole fill) must still show nameplate / HP / Attack.
	if i == slay_index and collapse > 0.4:
		var living: bool = str(s.get("kind", "")) == "monster" and int(s.get("hp", 0)) > 0
		if not living:
			return
		## Stale collapse on a living seat — fall through and draw chrome.
	var big: bool = true
	_draw_name_tag(font, sp, s, is_face, dim, is_hover or i == _chrome_hover, i)
	if bool(s.get("hunter_mark", false)):
		_draw_mark_chip(font, sp, dim, i)
	_draw_heart_stat(font, sp["hp"], s, pv, big, i, is_hover)
	_draw_atk_stat(font, sp["atk"], s, pv, big, i, is_hover)
	var would_die: bool = int(s.get("hp", 0)) + int(pv.get("hp", 0)) <= 0 and int(pv.get("hp", 0)) < 0
	if bool(pv.get("fairy_save", false)):
		would_die = false
	if would_die or bool(pv.get("kill", false)):
		var xa: float = 0.55 + 0.25 * sin(_glow_t * 12.0)
		var xc := Color(DOWN_COL.r, DOWN_COL.g, DOWN_COL.b, xa)
		var arm: float = 22.0
		draw_line(port_pos + Vector2(-arm, -arm), port_pos + Vector2(arm, arm), xc, 4.0, true)
		draw_line(port_pos + Vector2(arm, -arm), port_pos + Vector2(-arm, arm), xc, 4.0, true)


func _any_player_danger_seat() -> bool:
	for s in slices:
		if typeof(s) != TYPE_DICTIONARY:
			continue
		if bool((s as Dictionary).get("player_danger", false)) and int((s as Dictionary).get("hp", 0)) > 0:
			return true
	return false


func _draw_shroud_wedge(sprite_rect: Rect2, i: int = -1) -> void:
	# Same dest box `_draw_wheel_sprite` uses: feet on the bottom of sprite_rect.
	var tex: Texture2D = _shroud_tex_for(i, true)
	if tex == null:
		return
	_draw_shroud_tex(sprite_rect, tex)


func _draw_shroud_uncover_overlay(sprite_rect: Rect2, i: int) -> void:
	var tex: Texture2D = _shroud_tex_for(i, false)
	if tex == null:
		return
	_draw_shroud_tex(sprite_rect, tex)


func _draw_shroud_tex(sprite_rect: Rect2, tex: Texture2D) -> void:
	var dest: Rect2 = sprite_rect
	if dest.size.x < 1.0 or dest.size.y < 1.0:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_texture_rect(tex, dest, false)


func _draw_shroud_shuffle_ring(c: Vector2, radius: float) -> void:
	if not phantom_veil_all:
		return
	_ensure_shroud_art()
	if _shroud_ring.is_empty() and _shroud_wave.is_empty():
		return
	var reduce: bool = JUICE.reduce_motion_on(self)
	# R2-B #80: unused shroud_shuffle_wave under the ring, same frame clock.
	if not _shroud_wave.is_empty():
		var wfi: int = 0 if reduce else int(_glow_t / SHROUD_FRAME_S) % _shroud_wave.size()
		var wtex: Texture2D = _shroud_wave[wfi]
		if wtex != null:
			var wsz: Vector2 = Vector2(float(wtex.get_width()), float(wtex.get_height())) * WHEEL_SPRITE_SCALE
			draw_texture_rect(wtex, Rect2(c - wsz * 0.5, wsz), false)
	if _shroud_ring.is_empty():
		return
	var fi: int = 0 if reduce else int(_glow_t / SHROUD_FRAME_S) % _shroud_ring.size()
	var tex: Texture2D = _shroud_ring[fi]
	if tex == null:
		return
	var side: float = radius * 2.0
	draw_texture_rect(tex, Rect2(c - Vector2(side, side) * 0.5, Vector2(side, side)), false)


func _ensure_shroud_art() -> void:
	if _shroud_art_tried:
		return
	_shroud_art_tried = true
	_shroud_idle = _load_shroud_frames("res://assets/dungeon/vfx/shroud_apparition_f%s.png")
	_shroud_cover = _load_shroud_frames("res://assets/dungeon/vfx/shroud_cover_f%s.png")
	_shroud_uncover = _load_shroud_frames("res://assets/dungeon/vfx/shroud_uncover_f%s.png")
	_shroud_ring = _load_shroud_frames("res://assets/dungeon/vfx/shroud_shuffle_ring_f%s.png")
	_shroud_wave = _load_shroud_frames("res://assets/dungeon/vfx/shroud_shuffle_wave_f%s.png")


func _load_shroud_frames(path_fmt: String) -> Array:
	var out: Array = []
	for fi in 4:
		var path: String = path_fmt % fi
		if not ResourceLoader.exists(path):
			continue
		var tex: Texture2D = load(path) as Texture2D
		if tex != null:
			out.append(tex)
	return out


func _sync_shroud_edges() -> void:
	var keep := {}
	for i in slices.size():
		var s: Dictionary = slices[i]
		var now: bool = str(s.get("kind", "")) == "monster" and bool(s.get("phantom_shroud", false))
		var uid: int = int(s.get("seat_uid", -1))
		var prev: Dictionary = _shroud_play.get(i, {})
		var was: bool = bool(prev.get("on", false))
		var kind: String = str(prev.get("kind", ""))
		var t: float = float(prev.get("t", 0.0))
		if now and not was:
			if phantom_veil_all:
				kind = "idle"
				t = 0.0
			else:
				kind = "cover"
				t = 0.0
		elif (not now) and was:
			kind = "uncover"
			t = 0.0
		elif now and (kind == "" or kind == "uncover"):
			kind = "idle"
			t = 0.0
		elif (not now) and kind != "uncover":
			kind = ""
			t = 0.0
		keep[i] = {"on": now, "uid": uid, "kind": kind, "t": t}
	_shroud_play = keep


func _tick_shroud_anims(delta: float) -> void:
	if _shroud_play.is_empty():
		return
	var dirty: bool = false
	for k in _shroud_play.keys():
		var ent: Dictionary = _shroud_play[k]
		var kind: String = str(ent.get("kind", ""))
		if kind != "cover" and kind != "uncover":
			continue
		ent["t"] = float(ent.get("t", 0.0)) + delta
		if float(ent["t"]) >= SHROUD_FRAME_S * 4.0:
			if kind == "cover":
				ent["kind"] = "idle"
				ent["t"] = 0.0
			else:
				ent["kind"] = ""
				ent["t"] = 0.0
		_shroud_play[k] = ent
		dirty = true
	if dirty:
		queue_redraw()


func _shroud_tex_for(i: int, covered: bool) -> Texture2D:
	_ensure_shroud_art()
	var ent: Dictionary = _shroud_play.get(i, {})
	var kind: String = str(ent.get("kind", "idle" if covered else ""))
	var t: float = float(ent.get("t", 0.0))
	if covered:
		if kind == "cover" and not _shroud_cover.is_empty():
			var cfi: int = clampi(int(t / SHROUD_FRAME_S), 0, _shroud_cover.size() - 1)
			return _shroud_cover[cfi]
		if _shroud_idle.is_empty():
			return null
		return _shroud_idle[int(_glow_t / SHROUD_FRAME_S) % _shroud_idle.size()]
	if kind == "uncover" and not _shroud_uncover.is_empty():
		var ufi: int = clampi(int(t / SHROUD_FRAME_S), 0, _shroud_uncover.size() - 1)
		return _shroud_uncover[ufi]
	return null


func _plate_tier(s: Dictionary) -> int:
	var t: int = int(s.get("pack_tier", 0))
	if t < 1:
		t = int(s.get("tier", 1))
	return t


func _plate_pts(center: Vector2, rad: float, tier: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	if tier >= 3:
		for k in 10:
			var a: float = -PI * 0.5 + float(k) * TAU / 10.0
			var rr: float = rad * (1.12 if k % 2 == 0 else 0.72)
			pts.append(center + Vector2.from_angle(a) * rr)
	elif tier == 2:
		for k2 in 6:
			var a2: float = -PI * 0.5 + float(k2) * TAU / 6.0
			pts.append(center + Vector2.from_angle(a2) * rad)
	else:
		for k3 in 24:
			var a3: float = -PI * 0.5 + float(k3) * TAU / 24.0
			pts.append(center + Vector2.from_angle(a3) * rad)
	return pts


func _draw_tier_plate(center: Vector2, rad: float, s: Dictionary) -> void:
	var t: int = _plate_tier(s)
	var fill: Color = UxStyle.metal_well(t)
	var rim: Color = UxStyle.metal(t)
	var w: float = 2.2
	if t == 2:
		w = 2.6
	elif t >= 3:
		w = 3.0
	if draft_glow:
		var pulse: float = 0.50 + 0.50 * absf(sin(_glow_t * 3.0 + float(t) * 0.7))
		rim = rim.lerp(rim.lightened(0.55), pulse * 0.75)
		w += pulse * (2.4 if t >= 3 else 1.6)
	UxStyle.draw_squircle(self, center, rad, t, fill, rim, w)


func _fill_poly(pts: PackedVector2Array, col: Color) -> void:
	var count: int = pts.size()
	if count < 3:
		return
	var mid: Vector2 = Vector2.ZERO
	for p in pts:
		mid += p
	mid /= float(count)
	for i in count:
		draw_colored_polygon(PackedVector2Array([mid, pts[i], pts[(i + 1) % count]]), col)


func _draw_tier_num(_font: Font, _pos: Vector2, _s: Dictionary, _is_face: bool, _crowded: bool) -> void:
	pass


func _draw_tier_rim(_center: Vector2, _rad: float, _s: Dictionary) -> void:
	pass


## Bobbing arrow over the seat the Imp will move you to.


func _any_living_imp() -> bool:
	for row in slices:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var m: Dictionary = row
		if str(m.get("card_id", "")) != "imp":
			continue
		if int(m.get("hp", 0)) > 0 and not bool(m.get("silenced", false)):
			return true
	return false


func _draw_imp_aim(rect: Rect2, dim: float) -> void:
	var bob: float = 4.0 * sin(_glow_t * 4.0)
	var tip := Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y - 4.0 + bob)
	var w: float = 13.0
	var h: float = 15.0
	var head := PackedVector2Array([tip, tip + Vector2(-w, -h), tip + Vector2(w, -h)])
	var stem := Rect2(tip + Vector2(-4.5, -h - 12.0), Vector2(9.0, 13.0))
	## Wave 2 Batch C-2: gold drawn arrow only — the old purple PNG read as a
	## stray purple marker above seats like Gargoyle.
	var ink := Color("100e0c")
	ink.a = 0.92 * dim
	var fill := Color("e8c36a")
	fill.a = (0.80 + 0.20 * absf(sin(_glow_t * 5.0))) * dim
	draw_rect(stem.grow(2.0), ink, true)
	draw_colored_polygon(PackedVector2Array([tip + Vector2(0, 3.0), tip + Vector2(-w - 3.0, -h - 1.5), tip + Vector2(w + 3.0, -h - 1.5)]), ink)
	draw_rect(stem, fill, true)
	draw_colored_polygon(head, fill)


func _draw_hunter_mark(rect: Rect2, dim: float) -> void:
	var pulse: float = 0.55 + 0.45 * absf(sin(_glow_t * 5.0))
	var inset: float = 2.0 + 1.5 * sin(_glow_t * 3.2)
	var arm: float = 18.0
	var x: float = rect.position.x + inset
	var y: float = rect.position.y + inset
	var w: float = maxf(12.0, rect.size.x - inset * 2.0)
	var h: float = maxf(12.0, rect.size.y - inset * 2.0)
	var wash := MARK_GREEN
	wash.a = (0.22 + 0.16 * pulse) * dim
	draw_rect(Rect2(x, y, w, h), wash, false, 3.0)
	var ink := Color("100e0c")
	ink.a = 0.92 * dim
	var green := MARK_GREEN_HOT
	green.a = (0.82 + 0.18 * pulse) * dim
	var corners: Array = [
		[Vector2(x, y), Vector2(1, 0), Vector2(0, 1)],
		[Vector2(x + w, y), Vector2(-1, 0), Vector2(0, 1)],
		[Vector2(x + w, y + h), Vector2(-1, 0), Vector2(0, -1)],
		[Vector2(x, y + h), Vector2(1, 0), Vector2(0, -1)],
	]
	for c in corners:
		var row: Array = c
		var origin: Vector2 = row[0] as Vector2
		var a: Vector2 = row[1] as Vector2
		var b: Vector2 = row[2] as Vector2
		draw_line(origin, origin + a * arm, ink, 5.2, true)
		draw_line(origin, origin + b * arm, ink, 5.2, true)
		draw_line(origin, origin + a * arm, green, 3.2, true)
		draw_line(origin, origin + b * arm, green, 3.2, true)


func _draw_portrait_window(center: Vector2, rad: float, s: Dictionary, tex: Texture2D, face_ang: float, dim: float = 1.0) -> void:
	if tex == null:
		return
	var side: float = rad * 1.55
	var box := Rect2(center - Vector2(side, side) * 0.5, Vector2(side, side))
	var dest := _native_feet_rect(tex, box)
	var mod := Color(dim, dim, dim, 1.0)
	var glow: Color = RANK_COLORS.metal(_plate_tier(s))
	glow.a = dim
	if absf(face_ang) > 0.01:
		draw_set_transform(center, face_ang, Vector2.ONE)
		var local := Rect2(dest.position - center, dest.size)
		_draw_tex_outline(tex, local, glow)
		draw_texture_rect(tex, local, false, mod)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		_draw_tex_outline(tex, dest, glow)
		draw_texture_rect(tex, dest, false, mod)


func _native_feet_rect(tex: Texture2D, box: Rect2) -> Rect2:
	var tw: float = maxf(1.0, float(tex.get_width()))
	var th: float = maxf(1.0, float(tex.get_height()))
	var k: float = minf(box.size.x / tw, box.size.y / th)
	var sz := Vector2(tw * k, th * k)
	return Rect2(Vector2(box.position.x + (box.size.x - sz.x) * 0.5, box.end.y - sz.y), sz)


func _draw_tex_outline(tex: Texture2D, dest: Rect2, col: Color) -> void:
	for ox in [-1, 0, 1]:
		for oy in [-1, 0, 1]:
			if ox == 0 and oy == 0:
				continue
			draw_texture_rect(tex, Rect2(dest.position + Vector2(ox, oy) * 1.5, dest.size), false, col)


func _draw_outlined_string(font: Font, pos: Vector2, text: String, fs: int, col: Color, outline: Color) -> void:
	var tsz: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var p: Vector2 = pos + Vector2(-tsz.x * 0.5, 0.0)
	for ox in [-1, 0, 1]:
		for oy in [-1, 0, 1]:
			if ox == 0 and oy == 0:
				continue
			draw_string(font, p + Vector2(ox, oy), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, outline)
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _edge_angle_between(i: int, j: int) -> float:
	var n: int = slices.size()
	var starts: PackedFloat32Array = _starts()
	if n == 0 or i < 0 or j < 0:
		return 0.0
	if j == (i + 1) % n:
		return starts[j]
	return starts[i]


func _draw_edge_ticks(i: int, j: int, col: Color) -> void:
	var c: Vector2 = _center()
	var radius: float = _radius()
	var ang: float = _edge_angle_between(i, j)
	var a: Vector2 = Vector2.from_angle(ang)
	draw_line(c + a * radius * HUB_FRAC, c + a * radius * 0.76, col, 3.2, true)


func set_facing_for_bonds(index: int) -> void:
	_facing_for_bonds = index
	queue_redraw()


func poison_badge_gain(index: int, loud: bool = false) -> void:
	var peak: float = 2.05 if loud else 1.35
	var dur: float = 0.28 if loud else 0.14
	_poison_badge_scale[index] = peak
	queue_redraw()
	var tw := create_tween()
	tw.tween_method(
		func(v: float) -> void:
			_poison_badge_scale[index] = v
			queue_redraw(),
		peak,
		1.0,
		dur
	)


func hub_poison_badge_gain(amount: int = 1) -> void:
	## Crisp hub Poison badge pop when the player gains Poison.
	var peak: float = 1.85 if amount >= 2 else 1.55
	_hub_poison_scale = peak
	queue_redraw()
	var tw := create_tween()
	tw.tween_method(
		func(v: float) -> void:
			_hub_poison_scale = v
			queue_redraw(),
		peak,
		1.0,
		0.18
	)


func poison_badge_clear(index: int) -> void:
	_poison_clear_t[index] = 1.0
	queue_redraw()
	var tw := create_tween()
	tw.tween_method(
		func(v: float) -> void:
			_poison_clear_t[index] = v
			queue_redraw(),
		1.0,
		0.0,
		0.18
	)


func _ensure_nope_badge() -> void:
	if not _nope_badge_frames.is_empty():
		return
	for i in 4:
		var p := "res://assets/ui/anim/nope_badge_f%s.png" % i
		if ResourceLoader.exists(p):
			_nope_badge_frames.append(load(p) as Texture2D)


func _nope_badge_local(i: int, big: bool = false, has_poison: bool = false) -> Vector2:
	## Same top-right footprint as the poison drip; sit left of the drip when both show.
	if i < 0 or i >= slices.size():
		return Vector2.ZERO
	var sp: Dictionary = _spoke(i)
	var hp_pos: Vector2 = sp.get("hp", sp.get("port", Vector2.ZERO))
	var base: Vector2 = hp_pos + Vector2(26.0 if big else 22.0, -16.0 if big else -14.0)
	if has_poison:
		base.x -= 24.0 if big else 20.0
	return base


func _draw_junkie_seat_chrome(port_pos: Vector2, plate_r: float, dim: float, s: Dictionary) -> void:
	## Sage outer aura (matches hotbar Keep rim) — never resizes the wheel.
	var sage := Color("9EC28E")
	var pulse: float = 0.55 + 0.45 * absf(sin(_glow_t * 5.5))
	var rr: float = plate_r + 10.0 + 3.0 * pulse
	draw_arc(port_pos, rr, 0.0, TAU, 28, Color(sage.r, sage.g, sage.b, (0.55 + 0.30 * pulse) * dim), 2.6, true)
	draw_arc(port_pos, rr * 0.72, 0.0, TAU, 20, Color(sage.r, sage.g, sage.b, 0.22 * dim), 1.6, true)
	var copy_id: String = str(s.get("junkie_copy_id", "")).strip_edges()
	if copy_id == "":
		return
	var tex: Texture2D = null
	if _art != null and _art.has_method("item_tex"):
		tex = _art.item_tex(copy_id)
	if tex == null:
		return
	## Compact last-Common mini icon — top-right of the portrait plate.
	var sz := Vector2(18, 18)
	var badge_pos: Vector2 = port_pos + Vector2(plate_r * 0.52, -plate_r * 0.62)
	var tin := Color("C8D4E0")
	draw_circle(badge_pos, 12.0, Color("100e0c", 0.75 * dim))
	draw_arc(badge_pos, 11.0, 0.0, TAU, 16, Color(tin.r, tin.g, tin.b, 0.95 * dim), 1.8, true)
	draw_texture_rect(tex, Rect2(badge_pos - sz * 0.5, sz), false, Color(1, 1, 1, dim))


func _draw_nope_badge(port_pos: Vector2, plate_r: float, dim: float, i: int, s: Dictionary = {}) -> void:
	var sc: float = float(_nope_badge_scale.get(i, 1.0))
	var clear_t: float = float(_nope_clear_t.get(i, 0.0))
	var a: float = dim * (1.0 - clear_t)
	if a <= 0.02:
		return
	_ensure_nope_badge()
	var big: bool = i == facing_index
	var has_poison: bool = _poison_n(s) > 0 if not s.is_empty() else false
	var badge_pos: Vector2 = _nope_badge_local(i, big, has_poison)
	if badge_pos == Vector2.ZERO:
		badge_pos = port_pos + Vector2(plate_r * 0.55, -plate_r * 0.62)
	var bob: float = 2.0 * sin(_glow_t * 4.0)
	badge_pos.y += bob
	var base_sz := Vector2(32, 32) if big else Vector2(28, 28)
	var sz: Vector2 = base_sz * sc
	var art_col := Color(1, 1, 1, a)
	var ci := _d()
	if not _nope_badge_frames.is_empty():
		var fi: int = int(floor(_glow_t / 0.15)) % _nope_badge_frames.size()
		var tex: Texture2D = _nope_badge_frames[fi]
		var ink := Color("100e0c", a)
		var rim: Vector2 = sz + Vector2(5, 5)
		ci.draw_texture_rect(tex, Rect2(badge_pos - rim * 0.5, rim), false, ink)
		ci.draw_texture_rect(tex, Rect2(badge_pos - sz * 0.5, sz), false, art_col)
	else:
		## Fallback circle if art failed to load.
		draw_circle(badge_pos, 11.0 * sc, Color(0.55, 0.28, 0.78, 0.92 * a))


func _draw_immune_badge(port_pos: Vector2, plate_r: float, dim: float) -> void:
	if _immune_badge_tex == null:
		_immune_badge_tex = load("res://assets/ui/icons/immune_badge.png") as Texture2D
	## Native 24×24 at top-right of the seated sprite (Pixel mockup: badge beside 2x seat).
	var badge_pos: Vector2 = port_pos + Vector2(plate_r * 0.58, -plate_r * 0.62)
	var sz := Vector2(24, 24)
	if _immune_badge_tex != null:
		draw_texture_rect(_immune_badge_tex, Rect2(badge_pos - sz * 0.5, sz), false, Color(1, 1, 1, dim))
	else:
		draw_circle(badge_pos, 10.0, Color(0.75, 0.92, 1.0, 0.9 * dim))
		draw_arc(badge_pos, 10.0, 0.0, TAU, 16, Color("100e0c", dim), 1.5, true)


func nope_badge_gain(index: int) -> void:
	_nope_badge_scale[index] = 1.85
	_nope_clear_t.erase(index)
	queue_redraw()
	var tw := create_tween()
	tw.tween_method(
		func(v: float) -> void:
			_nope_badge_scale[index] = v
			queue_redraw(),
		1.85,
		1.0,
		0.22
	)


func _seat_shows_lifelink(s: Dictionary) -> bool:
	if s.is_empty() or bool(s.get("silenced", false)):
		return false
	if bool(s.get("kiss_lifelink", false)):
		return true
	var id: String = str(s.get("card_id", ""))
	if id == "wraith":
		return true
	return str(s.get("special_id", "")) == "lifelink"


func _ensure_silence_badge() -> void:
	if _silence_badge_tex != null:
		return
	if ResourceLoader.exists("res://assets/ui/anim/silence_badge.png"):
		_silence_badge_tex = load("res://assets/ui/anim/silence_badge.png") as Texture2D


func _ensure_lifelink_badge() -> void:
	if _lifelink_badge_tex != null:
		return
	if ResourceLoader.exists("res://assets/ui/anim/lifelink_badge.png"):
		_lifelink_badge_tex = load("res://assets/ui/anim/lifelink_badge.png") as Texture2D


func _status_badge_local(i: int, big: bool, has_poison: bool, slot: int = 0) -> Vector2:
	## slot 0 = primary (Silence / Nope), slot 1 = Lifelink sits left of primary.
	if i < 0 or i >= slices.size():
		return Vector2.ZERO
	var sp: Dictionary = _spoke(i)
	var hp_pos: Vector2 = sp.get("hp", sp.get("port", Vector2.ZERO))
	var base: Vector2 = hp_pos + Vector2(26.0 if big else 22.0, -16.0 if big else -14.0)
	if has_poison:
		base.x -= 24.0 if big else 20.0
	if slot > 0:
		base.x -= (24.0 if big else 20.0) * float(slot)
	return base


func _draw_silence_badge(port_pos: Vector2, plate_r: float, dim: float, i: int, s: Dictionary = {}) -> void:
	var sc: float = float(_silence_badge_scale.get(i, 1.0))
	var a: float = dim
	if a <= 0.02:
		return
	_ensure_silence_badge()
	var big: bool = i == facing_index
	var has_poison: bool = _poison_n(s) > 0 if not s.is_empty() else false
	var badge_pos: Vector2 = _status_badge_local(i, big, has_poison, 0)
	if badge_pos == Vector2.ZERO:
		badge_pos = port_pos + Vector2(plate_r * 0.55, -plate_r * 0.62)
	badge_pos.y += 2.0 * sin(_glow_t * 4.0)
	var base_sz := Vector2(32, 32) if big else Vector2(28, 28)
	var sz: Vector2 = base_sz * sc
	var art_col := Color(1, 1, 1, a)
	var ci := _d()
	if _silence_badge_tex != null:
		var ink := Color("100e0c", a)
		var rim: Vector2 = sz + Vector2(5, 5)
		ci.draw_texture_rect(_silence_badge_tex, Rect2(badge_pos - rim * 0.5, rim), false, ink)
		ci.draw_texture_rect(_silence_badge_tex, Rect2(badge_pos - sz * 0.5, sz), false, art_col)
	else:
		draw_circle(badge_pos, 11.0 * sc, Color(0.35, 0.16, 0.48, 0.92 * a))


func _draw_lifelink_badge(port_pos: Vector2, plate_r: float, dim: float, i: int, s: Dictionary = {}) -> void:
	var sc: float = float(_lifelink_badge_scale.get(i, 1.0))
	var a: float = dim
	if a <= 0.02:
		return
	_ensure_lifelink_badge()
	var big: bool = i == facing_index
	var has_poison: bool = _poison_n(s) > 0 if not s.is_empty() else false
	## Sit left of Silence / Nope when those also show; otherwise primary slot.
	var slot: int = 0
	if bool(s.get("silenced", false)) or (bool(s.get("noped", false)) and not bool(s.get("silenced", false))):
		slot = 1
	var badge_pos: Vector2 = _status_badge_local(i, big, has_poison, slot)
	if badge_pos == Vector2.ZERO:
		badge_pos = port_pos + Vector2(plate_r * 0.35, -plate_r * 0.62)
	badge_pos.y += 2.0 * sin(_glow_t * 3.6 + 0.7)
	var base_sz := Vector2(32, 32) if big else Vector2(28, 28)
	var sz: Vector2 = base_sz * sc
	var art_col := Color(1, 1, 1, a)
	var ci := _d()
	if _lifelink_badge_tex != null:
		var ink := Color("100e0c", a)
		var rim: Vector2 = sz + Vector2(5, 5)
		ci.draw_texture_rect(_lifelink_badge_tex, Rect2(badge_pos - rim * 0.5, rim), false, ink)
		ci.draw_texture_rect(_lifelink_badge_tex, Rect2(badge_pos - sz * 0.5, sz), false, art_col)
	else:
		draw_circle(badge_pos, 11.0 * sc, Color(0.66, 0.09, 0.16, 0.92 * a))


func silence_badge_gain(index: int) -> void:
	_silence_badge_scale[index] = 1.85
	queue_redraw()
	var tw := create_tween()
	tw.tween_method(
		func(v: float) -> void:
			_silence_badge_scale[index] = v
			queue_redraw(),
		1.85,
		1.0,
		0.22
	)


func lifelink_badge_gain(index: int) -> void:
	_lifelink_badge_scale[index] = 1.85
	queue_redraw()
	var tw := create_tween()
	tw.tween_method(
		func(v: float) -> void:
			_lifelink_badge_scale[index] = v
			queue_redraw(),
		1.85,
		1.0,
		0.22
	)


func nope_badge_clear(index: int) -> void:
	_nope_clear_t[index] = 1.0
	queue_redraw()
	var tw := create_tween()
	tw.tween_method(
		func(v: float) -> void:
			_nope_clear_t[index] = v
			queue_redraw(),
		1.0,
		0.0,
		0.18
	)
	tw.tween_callback(func() -> void:
		_nope_badge_scale.erase(index)
		_nope_clear_t.erase(index)
	)


func hub_poison_badge_global() -> Vector2:
	return hub_hearts_global() + Vector2(54, 0)


func _start_bond_diff(before: Dictionary, after: Dictionary) -> void:
	if before.is_empty() and after.is_empty():
		return
	var lost: Array = []
	var gained: Array = []
	for k in before.keys():
		if not after.has(k):
			lost.append(before[k])
	for k2 in after.keys():
		if not before.has(k2):
			gained.append(after[k2])
	if lost.is_empty() and gained.is_empty():
		return
	for pair in lost:
		var key: String = str(pair.get("key", ""))
		_bond_anim[key] = {"t": 0.0, "kind": "snap", "pair": pair}
	var stagger: int = 0
	for pair2 in gained:
		var key2: String = str(pair2.get("key", ""))
		_bond_anim[key2] = {"t": -0.08 * float(stagger), "kind": "tie", "pair": pair2}
		stagger += 1
		var j: int = int(pair2.get("j", -1))
		if j >= 0:
			if str(pair2.get("punch", "")) == "hp":
				punch_hp(j)
			else:
				punch_atk(j)
	queue_redraw()


func _bond_pair_map() -> Dictionary:
	var out := {}
	for pair in _collect_bond_pairs():
		out[str(pair.get("key", ""))] = pair
	return out


func _collect_bond_pairs() -> Array:
	var n: int = slices.size()
	var out: Array = []
	if n == 0:
		return out
	for i in n:
		var s: Dictionary = slices[i]
		if str(s.get("kind", "")) != "monster":
			continue
		if int(s.get("hp", 0)) <= 0:
			continue
		# Kiss replaced this ability. Do not keep drawing the old bond.
		if bool(s.get("kiss_lifelink", false)):
			continue
		var cid: String = str(s.get("card_id", ""))
		var silenced: bool = bool(s.get("silenced", false))
		match cid:
			"commander":
				# Still draw when silenced (grey); only skip if the aura was stripped for another reason.
				for off in [n - 1, 1]:
					var j: int = (i + off) % n
					if not _living_neighbor(j):
						continue
					out.append(_bond_pair(i, j, "commander", Color("d63a2a"), "sword", false, false, silenced, "atk"))
			"fairy":
				for off_f in [n - 1, 1]:
					var jf: int = (i + off_f) % n
					if not _living_neighbor(jf):
						continue
					out.append(_bond_pair(i, jf, "fairy", Color("FFD84A"), "wisp", false, false, silenced, "hp"))
			"plague_doctor":
				for off3 in [n - 1, 1]:
					var j3: int = (i + off3) % n
					if not _living_neighbor(j3):
						continue
					out.append(_bond_pair(i, j3, "plague", Color("9a5bd1"), "drop", false, false, silenced, "hp", true))
			"slime_boss":
				out.append({"key": "slime:%s" % i, "i": i, "j": i, "kind": "slime", "col": Color(0.45, 0.82, 0.42, 0.85), "glyph": "", "dashed": false, "dotted": false, "silenced": false, "punch": "", "lock": false, "special": "slime"})
			"bodyguard":
				for off4 in [n - 1, 1]:
					var j4: int = (i + off4) % n
					if not _living_neighbor(j4):
						continue
					# Arrow from neighbour → Bodyguard.
					out.append(_bond_pair(j4, i, "bodyguard", Color("a0a8b8"), "shield", false, false, silenced, "hp"))
			"prism":
				for off5 in [n - 1, 1]:
					var j5: int = (i + off5) % n
					if not _living_neighbor(j5):
						continue
					out.append(_bond_pair(i, j5, "prism", Color("e8c36a"), "", false, false, silenced, "atk", false, true))
			"wick":
				for off6 in [n - 1, 1]:
					var j6: int = (i + off6) % n
					if not _living_neighbor(j6):
						continue
					out.append(_bond_pair(i, j6, "wick", Color("f0d48a"), "", false, true, silenced, "hp"))
			"leech_league":
				if i != _facing_for_bonds:
					continue
				var low: int = _lowest_hp_other(i)
				if low >= 0:
					out.append(_bond_pair(i, low, "leech", Color("6a1c14"), "", false, false, silenced, "hp"))
	return out


func _bond_pair(i: int, j: int, kind: String, col: Color, glyph: String, dashed: bool, dotted: bool, silenced: bool, punch: String, lock_end: bool = false, rainbow: bool = false) -> Dictionary:
	return {
		"key": "%s:%s>%s" % [kind, i, j],
		"i": i,
		"j": j,
		"kind": kind,
		"col": col,
		"glyph": glyph,
		"dashed": dashed,
		"dotted": dotted,
		"silenced": silenced,
		"punch": punch,
		"lock": lock_end,
		"rainbow": rainbow,
		"special": "",
	}


func _lowest_hp_other(i: int) -> int:
	var best: int = -1
	var best_hp: int = 999999
	for j in slices.size():
		if j == i or not _living_neighbor(j):
			continue
		var h: int = int(slices[j].get("hp", 0))
		if h < best_hp:
			best_hp = h
			best = j
	return best


func rim_global() -> Vector2:
	return get_global_transform() * _center()


func rim_radius() -> float:
	return _radius()


func _step_living(from: int, dir: int) -> int:
	var n: int = slices.size()
	if n <= 0 or from < 0 or dir == 0:
		return -1
	var i: int = from
	for _step in n:
		i = (i + dir) % n
		if i < 0:
			i += n
		if i == from:
			return -1
		if str(slices[i].get("kind", "")) != "monster":
			continue
		if int(slices[i].get("hp", 0)) <= 0:
			continue
		return i
	return -1


func _draw_move_hint(c: Vector2, radius: float) -> void:
	if move_hint_dir == 0 or move_hint_amt < 0.04 or facing_index < 0:
		return
	var dest: int = _step_living(facing_index, move_hint_dir)
	if dest < 0:
		return
	var starts: PackedFloat32Array = _starts()
	if dest >= starts.size():
		return
	var a0: float = starts[dest]
	var a1: float = a0 + _span(dest)
	var col := Color("FFD84A", 0.25 + 0.55 * move_hint_amt)
	draw_arc(c, radius + 10.0, a0, a1, 20, col, 7.0, true)
	# R2-B #81: travelling bright segment + leading chevron. Colour/alpha only.
	if JUICE.reduce_motion_on(self):
		return
	var span: float = a1 - a0
	if absf(span) < 0.001:
		return
	var seg: float = span * 0.2
	var u: float = fposmod(_glow_t / 0.9, 1.0)
	var lead: float = a0 + span * u
	if move_hint_dir < 0:
		lead = a1 - span * u
	var s0: float = lead - seg * 0.5
	var s1: float = lead + seg * 0.5
	var bright := Color(1.0, 0.95, 0.55, 0.55 + 0.35 * move_hint_amt)
	draw_arc(c, radius + 10.0, s0, s1, 12, bright, 8.5, true)
	# 2-step chevron tick at the leading edge.
	var nrm: Vector2 = Vector2.from_angle(lead)
	var tip: Vector2 = c + nrm * (radius + 18.0)
	var dir_s: float = 1.0 if move_hint_dir >= 0 else -1.0
	var tang: Vector2 = Vector2(-nrm.y, nrm.x) * dir_s
	var ch_col := Color(1.0, 0.92, 0.40, 0.75 + 0.2 * move_hint_amt)
	for step in 2:
		var base: Vector2 = tip + tang * float(step) * 7.0
		var dir_out: Vector2 = nrm * 5.0
		var side: Vector2 = Vector2(-nrm.y, nrm.x) * 4.0
		draw_colored_polygon(PackedVector2Array([
			base + dir_out,
			base - dir_out * 0.4 + side,
			base - dir_out * 0.4 - side,
		]), ch_col)


func _draw_bonds(_c: Vector2, _radius: float) -> void:
	var n: int = slices.size()
	if n == 0:
		return
	var pulse: float = 0.50 + 0.50 * sin(_glow_t * 6.0)
	var font: Font = get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	_ensure_aura_glyphs()
	for pair in _collect_bond_pairs():
		if str(pair.get("special", "")) == "slime":
			var i_s: int = int(pair.get("i", -1))
			if i_s < 0:
				continue
			var sp_s: Dictionary = _spoke(i_s)
			var midp: Vector2 = (sp_s["atk"] + sp_s["hp"]) * 0.5
			_draw_outlined_string(font, midp + Vector2(0, 5), "=", 15, Color(0.45, 0.82, 0.42, 0.85), Color("1c120c"))
			continue
		var i: int = int(pair.get("i", -1))
		var j: int = int(pair.get("j", -1))
		if i < 0 or j < 0 or i >= n or j >= n:
			continue
		var key: String = str(pair.get("key", ""))
		var anim: Dictionary = _bond_anim.get(key, {})
		var kind: String = str(anim.get("kind", ""))
		var at: float = float(anim.get("t", 0.0))
		if kind == "snap":
			_draw_bond_snap(pair, at)
			if at >= 0.18:
				_bond_anim.erase(key)
			continue
		var u_draw: float = 1.0
		if kind == "tie":
			if at < 0.0:
				continue
			u_draw = clampf(at / 0.24, 0.0, 1.0)
			if at >= 0.24:
				_bond_anim.erase(key)
		var pv_i: Dictionary = preview.get(i, preview.get(str(i), {}))
		var pv_j: Dictionary = preview.get(j, preview.get(str(j), {}))
		if typeof(pv_i) != TYPE_DICTIONARY:
			pv_i = {}
		if typeof(pv_j) != TYPE_DICTIONARY:
			pv_j = {}
		var fairy_save: bool = str(pair.get("kind", "")) == "fairy" and (bool(pv_i.get("fairy_save", false)) or bool(pv_j.get("fairy_save", false)))
		var hot: bool = i == hover_index or j == hover_index or fairy_save
		var col: Color = pair.get("col", Color.WHITE)
		if bool(pair.get("rainbow", false)):
			var hue: float = fposmod(_glow_t * 0.35, 1.0)
			col = Color.from_hsv(hue, 0.65, 0.95)
		if bool(pair.get("silenced", false)):
			col = Color(0.55, 0.55, 0.55, 0.25)
		else:
			var a: float = (0.82 + 0.18 * pulse) if hot else (0.30 + 0.10 * pulse)
			if fairy_save:
				a = 0.92 + 0.08 * pulse
			col.a = a
		if i == hover_index:
			var ring: float = 18.0 + 10.0 * absf(sin(_glow_t * 5.0))
			draw_arc(_spoke(i)["port"], ring, 0.0, TAU, 24, Color(col.r, col.g, col.b, 0.55), 2.4, true)
		var a_sp: Dictionary = _spoke(i)
		var b_sp: Dictionary = _spoke(j)
		var a_pt: Vector2 = a_sp.get("feet", a_sp["port"])
		var b_pt: Vector2 = b_sp.get("feet", b_sp["port"])
		var hub: Vector2 = _center()
		var mid: Vector2 = (a_pt + b_pt) * 0.5
		var bow: Vector2 = mid.lerp(hub, 0.35)
		bow = mid + (bow - mid).normalized() * 18.0
		if u_draw < 0.999:
			b_pt = _quad_bezier(a_pt, bow, b_pt, u_draw)
			bow = a_pt.lerp(bow, u_draw)
		_draw_thread(a_pt, bow, b_pt, col, hot or fairy_save, bool(pair.get("dashed", false)), bool(pair.get("dotted", false)))
		if fairy_save:
			var save_pulse: float = 0.55 + 0.45 * absf(sin(_glow_t * 9.0))
			draw_arc(b_pt, 22.0 + 8.0 * save_pulse, 0.0, TAU, 24, Color("FFD84A", 0.45 + 0.40 * save_pulse), 3.6, true)
			draw_arc(a_pt, 16.0 + 4.0 * save_pulse, 0.0, TAU, 20, Color("FFD84A", 0.35 + 0.30 * save_pulse), 2.8, true)
		var glyph: String = str(pair.get("glyph", ""))
		# Glyphs sit on the thread near the bow (never over either portrait).
		if glyph != "" and u_draw > 0.85:
			var gp: Vector2 = _quad_bezier(a_pt, bow, b_pt, 0.48)
			_draw_aura_glyph(gp, glyph, col)
		if bool(pair.get("lock", false)) and u_draw > 0.85:
			var lock_p: Vector2 = _quad_bezier(a_pt, bow, b_pt, 0.58) + Vector2(6, -8)
			_draw_aura_glyph(lock_p, "lock", col)
		if bool(pair.get("silenced", false)):
			var lab: String = COPY.text("status.silenced", "Silenced")
			_draw_outlined_string(font, bow + Vector2(0, -10), lab, 11, Color(0.78, 0.78, 0.78, 0.70), Color("100e0c"))


func _draw_bond_snap(pair: Dictionary, t: float) -> void:
	var i: int = int(pair.get("i", -1))
	var j: int = int(pair.get("j", -1))
	var n_now: int = slices.size()
	if i < 0 or j < 0 or i >= n_now or j >= n_now:
		return
	var a_sp: Dictionary = _spoke(i)
	var b_sp: Dictionary = _spoke(j)
	var a_pt: Vector2 = a_sp.get("feet", a_sp["port"])
	var b_pt: Vector2 = b_sp.get("feet", b_sp["port"])
	var mid: Vector2 = (a_pt + b_pt) * 0.5
	var hub: Vector2 = _center()
	var bow: Vector2 = mid + (mid.lerp(hub, 0.35) - mid).normalized() * 18.0
	var u: float = clampf(t / 0.18, 0.0, 1.0)
	var col: Color = pair.get("col", Color.WHITE)
	col.a = 0.55 * (1.0 - u)
	var left_end: Vector2 = mid.lerp(a_pt, u)
	var right_end: Vector2 = mid.lerp(b_pt, u)
	draw_line(a_pt, left_end, Color("100e0c", col.a), 5.0 if false else 4.0, true)
	draw_line(a_pt, left_end, col, 3.0, true)
	draw_line(b_pt, right_end, Color("100e0c", col.a), 4.0, true)
	draw_line(b_pt, right_end, col, 3.0, true)
	if ResourceLoader.exists("res://assets/dungeon/vfx/spark.png") and u < 0.5:
		var spark: Texture2D = load("res://assets/dungeon/vfx/spark.png") as Texture2D
		if spark != null:
			for k in 3:
				var ang: float = float(k) * TAU / 3.0 + t * 8.0
				var off := Vector2.from_angle(ang) * (4.0 + u * 10.0)
				draw_texture_rect(spark, Rect2(bow + off - Vector2(4, 4), Vector2(8, 8)), false, Color(1, 1, 1, 1.0 - u))


func _draw_thread(a: Vector2, bow: Vector2, b: Vector2, col: Color, hot: bool, dashed: bool, dotted: bool) -> void:
	var w: float = 4.0 if hot else 3.0
	var ink := Color("100e0c", col.a * 0.85)
	var pts: PackedVector2Array = PackedVector2Array()
	var steps: int = 12
	for s in steps + 1:
		var u: float = float(s) / float(steps)
		pts.append(_quad_bezier(a, bow, b, u))
	if dashed or dotted:
		var gap: int = 2 if dotted else 3
		var on: int = 1 if dotted else 2
		var i: int = 0
		while i < pts.size() - 1:
			if (i % (on + gap)) < on:
				draw_line(pts[i], pts[i + 1], ink, w + 1.0, true)
				draw_line(pts[i], pts[i + 1], col, w, true)
			i += 1
	else:
		for i2 in pts.size() - 1:
			draw_line(pts[i2], pts[i2 + 1], ink, w + 1.0, true)
			draw_line(pts[i2], pts[i2 + 1], col, w, true)


func _quad_bezier(a: Vector2, b: Vector2, c: Vector2, t: float) -> Vector2:
	var u: float = 1.0 - t
	return u * u * a + 2.0 * u * t * b + t * t * c


func _ensure_aura_glyphs() -> void:
	if not _aura_glyphs.is_empty():
		return
	for name in ["sword", "wisp", "drop", "lock", "shield"]:
		var p := "res://assets/ui/anim/aura_glyph_%s.png" % name
		if name == "sword":
			p = "res://assets/ui/icons/atk_burst_18.png"
		if ResourceLoader.exists(p):
			_aura_glyphs[name] = load(p) as Texture2D


func _draw_aura_glyph(pos: Vector2, name: String, col: Color) -> void:
	var tex: Texture2D = _aura_glyphs.get(name, null)
	# 8×8 native at 3× = 24px. PixelLab glyphs keep their own colours (unmodulated).
	var sz := Vector2(24, 24)
	if tex != null:
		var a: float = clampf(col.a + 0.35, 0.0, 1.0)
		draw_texture_rect(tex, Rect2(pos - sz * 0.5, sz), false, Color(1, 1, 1, a))
	else:
		draw_circle(pos, 4.0, col)


func _living_neighbor(j: int) -> bool:
	if j < 0 or j >= slices.size():
		return false
	if str(slices[j].get("kind", "")) != "monster":
		return false
	return int(slices[j].get("hp", 0)) > 0


func _draw_bold_name(font: Font, pos: Vector2, text: String, fs: int, col: Color, wrap: float = 108.0) -> void:
	_draw_outlined_string(font, pos, text, fs, col, Color("100e0c"))


func _draw_wheel_sprite(_i: int, sp: Dictionary, s: Dictionary, dim: float) -> void:
	var tex: Texture2D = _wheel_tex(_i)
	var sprite_rect: Rect2 = sp.get("sprite_rect", Rect2())
	var feet: Vector2 = sp.get("feet", sp["port"] + Vector2(0, WHEEL_SPRITE_MAX * 0.5))
	var w: float = sprite_rect.size.x if sprite_rect.size.x > 1.0 else WHEEL_SPRITE_MAX
	var h: float = sprite_rect.size.y if sprite_rect.size.y > 1.0 else WHEEL_SPRITE_MAX
	var dest := sprite_rect
	if dest.size.x < 1.0 or dest.size.y < 1.0:
		dest = Rect2(Vector2(feet.x - w * 0.5, feet.y - h), Vector2(w, h))
	## Slam inertia: sprite only (segment already stopped). Offset + tilt in travel dir.
	var inn_off := Vector2.ZERO
	var inn_tilt := 0.0
	if seat_inertia.has(_i):
		var inn: Dictionary = seat_inertia[_i]
		inn_off = inn.get("off", Vector2.ZERO)
		inn_tilt = float(inn.get("tilt", 0.0))
		dest.position += inn_off
		feet += inn_off
	var shadow_at := Vector2(dest.position.x + dest.size.x * 0.5, dest.end.y)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_colored_polygon(_shadow_pts(shadow_at, dest.size.x * 0.9, 10.0), SHADOW_COL)
	if tex == null:
		return
	var card_id := str(s.get("card_id", ""))
	var flip: bool = _art != null and _art.has_method("monster_flip_h") and _art.monster_flip_h(card_id, "L")
	if card_id == MAGNET_ID and magnet_flip_h(_i):
		flip = not flip
	var src := Rect2(0, 0, tex.get_width(), tex.get_height())
	## Pivot at feet for inertia lean; flip still mirrors about the shadow axis.
	if absf(inn_tilt) > 0.001:
		draw_set_transform(feet, inn_tilt, Vector2(-1.0 if flip else 1.0, 1.0))
		dest = Rect2(dest.position - feet, dest.size)
		shadow_at = Vector2(dest.position.x + dest.size.x * 0.5, dest.end.y)
	elif flip:
		draw_set_transform(Vector2(2.0 * shadow_at.x, 0.0), 0.0, Vector2(-1.0, 1.0))
	var outline := Color(OUTLINE_PX.r, OUTLINE_PX.g, OUTLINE_PX.b, dim)
	var ring: float = WHEEL_SPRITE_SCALE
	for k in 8:
		var a: float = float(k) * TAU / 8.0
		draw_texture_rect_region(tex, Rect2(dest.position + Vector2.from_angle(a) * ring, dest.size), src, outline)
	var mod := Color(dim, dim, dim, 1.0)
	if card_id == "shadow_puppet":
		mod = Color(0, 0, 0, dim)
	draw_texture_rect_region(tex, dest, src, mod)
	_draw_held_item(_i, s, dest, mod, outline)
	if flip or absf(inn_tilt) > 0.001:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# R2-B #79: petrified stone glint every 2.8s (per-index). RM: none.
	var stone: bool = bool(s.get("petrified", false)) or int(s.get("petrify_n", 0)) > 0
	if stone and not JUICE.reduce_motion_on(self):
		var phase: float = fposmod(_glow_t + float(_i) * 0.73, 2.8)
		if phase < 0.3:
			var u: float = phase / 0.3
			var band: float = 6.0
			var x0: float = dest.position.x + (dest.size.x + band) * u - band
			var pts := PackedVector2Array([
				Vector2(clampf(x0, dest.position.x, dest.end.x), dest.position.y),
				Vector2(clampf(x0 + band, dest.position.x, dest.end.x), dest.position.y),
				Vector2(clampf(x0 + band - dest.size.y * 0.35, dest.position.x, dest.end.x), dest.end.y),
				Vector2(clampf(x0 - dest.size.y * 0.35, dest.position.x, dest.end.x), dest.end.y),
			])
			draw_colored_polygon(pts, Color(0.92, 0.90, 0.86, 0.35))


func _ensure_who_rings() -> void:
	if not _who_ghost.is_empty():
		return
	for i in 4:
		var p := "res://assets/ui/anim/seat_target_ghost_f%s.png" % i
		if ResourceLoader.exists(p):
			_who_ghost.append(load(p) as Texture2D)
		var pd := "res://assets/ui/anim/seat_target_ghost_deadly_f%s.png" % i
		if ResourceLoader.exists(pd):
			_who_ghost_deadly.append(load(pd) as Texture2D)
	if _who_locked == null and ResourceLoader.exists("res://assets/ui/anim/seat_target_locked.png"):
		_who_locked = load("res://assets/ui/anim/seat_target_locked.png") as Texture2D
	if _who_locked_deadly == null and ResourceLoader.exists("res://assets/ui/anim/seat_target_locked_deadly.png"):
		_who_locked_deadly = load("res://assets/ui/anim/seat_target_locked_deadly.png") as Texture2D


func _preview_slot(i: int) -> Dictionary:
	var pv: Variant = preview.get(i, preview.get(str(i), {}))
	return pv if typeof(pv) == TYPE_DICTIONARY else {}


func _who_ring_from_preview(i: int) -> bool:
	var pv: Dictionary = _preview_slot(i)
	if pv.is_empty():
		return false
	var mark: String = str(pv.get("mark", ""))
	if mark == "spin" or mark == "log":
		return false
	## Hover and click-to-pick both store mark=true on every legal living seat.
	## A kill ghost is not required — Poison must ring Vampire as well as Hornet.
	if mark == "true" or bool(pv.get("who", false)) or bool(pv.get("kill", false)) or bool(pv.get("aim", false)):
		return true
	return int(pv.get("hp", 0)) != 0


## A seat left the wheel. Poison badge pops are stored by index, so shift them
## with the survivors or the drip stays on the wrong monster.
func shift_seat_fx(removed: int) -> void:
	_poison_badge_scale = _shift_index_dict(_poison_badge_scale, removed)
	_poison_clear_t = _shift_index_dict(_poison_clear_t, removed)
	_nope_badge_scale = _shift_index_dict(_nope_badge_scale, removed)
	_nope_clear_t = _shift_index_dict(_nope_clear_t, removed)
	_silence_badge_scale = _shift_index_dict(_silence_badge_scale, removed)
	_lifelink_badge_scale = _shift_index_dict(_lifelink_badge_scale, removed)
	queue_redraw()


func shift_seat_fx_insert(inserted: int) -> void:
	_poison_badge_scale = _shift_index_dict_insert(_poison_badge_scale, inserted)
	_poison_clear_t = _shift_index_dict_insert(_poison_clear_t, inserted)
	_nope_badge_scale = _shift_index_dict_insert(_nope_badge_scale, inserted)
	_nope_clear_t = _shift_index_dict_insert(_nope_clear_t, inserted)
	_silence_badge_scale = _shift_index_dict_insert(_silence_badge_scale, inserted)
	_lifelink_badge_scale = _shift_index_dict_insert(_lifelink_badge_scale, inserted)
	queue_redraw()


func _shift_index_dict(src: Dictionary, removed: int) -> Dictionary:
	var out: Dictionary = {}
	for k in src.keys():
		var i: int = int(k)
		if i == removed:
			continue
		if i > removed:
			i -= 1
		out[i] = src[k]
	return out


func _shift_index_dict_insert(src: Dictionary, inserted: int) -> Dictionary:
	var out: Dictionary = {}
	for k in src.keys():
		var i: int = int(k)
		if i >= inserted:
			i += 1
		out[i] = src[k]
	return out


func _who_ring_damsel_neighbor(i: int) -> bool:
	if facing_index < 0 or facing_index >= slices.size() or i < 0 or i >= slices.size():
		return false
	if i == facing_index:
		return false
	var face: Dictionary = slices[facing_index]
	if str(face.get("card_id", "")) != "damsel_in_distress":
		return false
	if bool(face.get("silenced", false)) or bool(face.get("kiss_lifelink", false)):
		return false
	if str(slices[i].get("kind", "")) != "monster":
		return false
	var n: int = slices.size()
	if n < 2:
		return false
	return i == (facing_index - 1 + n) % n or i == (facing_index + 1) % n


func _who_ring_locked(i: int) -> bool:
	if highlight != "mark":
		return false
	if i != hover_index or i < 0 or i >= slices.size():
		return false
	return bool(slices[i].get("markable", false))


func _who_ring_ghost(i: int) -> bool:
	if _who_ring_locked(i):
		return false
	if highlight == "mark" and i >= 0 and i < slices.size() and bool(slices[i].get("markable", false)):
		return true
	if _who_ring_from_preview(i):
		return true
	return _who_ring_damsel_neighbor(i)


func _who_ring_any() -> bool:
	for i in slices.size():
		if _who_ring_locked(i) or _who_ring_ghost(i):
			return true
	return false


func _draw_who_ring(i: int, sp: Dictionary) -> void:
	if spinning:
		return
	var locked: bool = _who_ring_locked(i)
	var ghost: bool = _who_ring_ghost(i)
	if not locked and not ghost:
		return
	_ensure_who_rings()
	var deadly: bool = seat_native_px_for_tier(_seat_tier(i)) >= int(WHEEL_SEAT_NATIVE_DEADLY)
	var tex: Texture2D = null
	if locked:
		tex = _who_locked_deadly if deadly else _who_locked
	else:
		var frames: Array = _who_ghost_deadly if deadly else _who_ghost
		if frames.is_empty():
			return
		var fi: int = int(_glow_t / 0.15) % frames.size()
		tex = frames[fi]
	if tex == null:
		return
	var on: float = float(tex.get_width()) * WHEEL_SPRITE_SCALE
	var sprite_rect: Rect2 = sp.get("sprite_rect", Rect2())
	var center: Vector2 = sp.get("port", Vector2.ZERO)
	if sprite_rect.size.x > 1.0:
		center = sprite_rect.get_center()
	draw_texture_rect(tex, Rect2(center - Vector2(on, on) * 0.5, Vector2(on, on)), false)


func _shadow_pts(feet: Vector2, width: float, height: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 16:
		var a: float = float(k) * TAU / 16.0
		pts.append(feet + Vector2(cos(a) * width * 0.5, sin(a) * height * 0.5))
	return pts


func _draw_nine_slice(tex: Texture2D, dest: Rect2, src_m: float, dst_m: float) -> void:
	if tex == null:
		draw_rect(dest, Color("1c1814"), true)
		draw_rect(dest, Color("c4a574"), false, 2.0)
		return
	var tw := float(tex.get_width())
	var th := float(tex.get_height())
	var sx: Array[float] = [0.0, src_m, tw - src_m, tw]
	var sy: Array[float] = [0.0, src_m, th - src_m, th]
	var dx: Array[float] = [dest.position.x, dest.position.x + dst_m, dest.end.x - dst_m, dest.end.x]
	var dy: Array[float] = [dest.position.y, dest.position.y + dst_m, dest.end.y - dst_m, dest.end.y]
	for iy in 3:
		for ix in 3:
			var src := Rect2(sx[ix], sy[iy], sx[ix + 1] - sx[ix], sy[iy + 1] - sy[iy])
			var dst := Rect2(dx[ix], dy[iy], dx[ix + 1] - dx[ix], dy[iy + 1] - dy[iy])
			if src.size.x < 0.5 or src.size.y < 0.5 or dst.size.x < 0.5 or dst.size.y < 0.5:
				continue
			draw_texture_rect_region(tex, dst, src)


## Monsters Grandpa's Will has revealed and the player has not faced yet: the same gold
## star the item cards wear, on the corner of the name plate. main.gd keeps the list.
var new_ids: Array = []
const NEW_STAR := "res://assets/ui/hud/new_star.png"


func set_new_ids(ids: Array) -> void:
	if ids != new_ids:
		new_ids = ids.duplicate()
		queue_redraw()


func _draw_name_tag(font: Font, sp: Dictionary, s: Dictionary, is_face: bool, dim: float, is_hover: bool, i: int = -1) -> void:
	var name_s: String = str(s.get("name", "")).strip_edges()
	if name_s == "":
		return
	var fs: int = int(_tag_fs.get(i, 15))
	## Monster / boss nameplate = key title → Crimson Pro Bold serif; call name stays sans.
	var name_font: Font = GAME_FONTS.card_title()
	if name_font == null:
		name_font = font
	var call_font: Font = font if font != null else ThemeDB.fallback_font
	var tag: Rect2 = sp.get("tag_rect", Rect2())
	var lip := 16.0
	var shell := Rect2(tag.position - Vector2(lip, 0.0), Vector2(tag.size.x + lip, tag.size.y))
	_draw_nine_slice(tex_name_tag, shell, 5.0, minf(8.0, shell.size.y * 0.28))
	var col: Color = Color("e8c36a") if is_face else INK_ON_DARK
	col.a = dim
	var call_s: String = _call_of_slice(i)
	var text_box := Rect2(tag.position.x + 10.0, tag.position.y, maxf(24.0, tag.size.x - 10.0), tag.size.y)
	var name_y: float = text_box.position.y + 6.0 + name_font.get_ascent(fs)
	var tsz: Vector2 = name_font.get_string_size(name_s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var p: Vector2 = Vector2(text_box.position.x + (text_box.size.x - tsz.x) * 0.5, name_y)
	for ox in range(-3, 4):
		for oy in range(-3, 4):
			if ox == 0 and oy == 0:
				continue
			draw_string(name_font, p + Vector2(ox, oy), name_s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("100e0c"))
	draw_string(name_font, p, name_s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	if call_s != "":
		var call_col: Color = _ability_icon_color(str(s.get("special_id", "")))
		call_col.a = dim
		var csz: Vector2 = call_font.get_string_size(call_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
		var call_y: float = name_y + (name_font.get_height(fs) - name_font.get_ascent(fs)) + 1.0 + call_font.get_ascent(11)
		var cp: Vector2 = Vector2(text_box.position.x + (text_box.size.x - csz.x) * 0.5, call_y)
		for ox2 in range(-2, 3):
			for oy2 in range(-2, 3):
				if ox2 == 0 and oy2 == 0:
					continue
				draw_string(call_font, cp + Vector2(ox2, oy2), call_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("100e0c"))
		draw_string(call_font, cp, call_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, call_col)
	var medal: Vector2 = sp.get("medal", Vector2(shell.position.x + 14.0, shell.position.y + shell.size.y * 0.5))
	var mtex: Texture2D = _medal_tex(str(s.get("card_id", "")))
	var ring: float = MEDAL_PX * 0.62
	var ma: float = 0.45 if bool(s.get("silenced", false)) else dim
	draw_circle(medal, ring + 1.5, Color("1a120e", ma))
	draw_arc(medal, ring + 1.5, 0.0, TAU, 28, Color("c4a574", ma), 3.0, true)
	var mdest := Rect2(medal - Vector2(MEDAL_PX * 0.5, MEDAL_PX * 0.5), Vector2(MEDAL_PX, MEDAL_PX))
	if mtex != null:
		draw_texture_rect(mtex, mdest, false, Color(1, 1, 1, ma))
	else:
		draw_circle(medal, MEDAL_PX * 0.34, Color(0.16, 0.14, 0.12, ma))
	if new_ids.has(str(s.get("card_id", ""))) and ResourceLoader.exists(NEW_STAR):
		draw_texture_rect(load(NEW_STAR), Rect2(Vector2(shell.end.x - 18.0, shell.position.y - 14.0), Vector2(28, 28)), false, Color(1, 1, 1, dim))
	if is_hover and show_shift:
		draw_arc(Vector2(mdest.get_center()), MEDAL_PX * 0.55, 0.0, TAU, 28, TAG_GOLD, 3.0, true)


func _draw_slice_title(font: Font, sp: Dictionary, s: Dictionary, is_face: bool, crowded: bool, dim: float = 1.0, is_hover: bool = false) -> void:
	var laid: Dictionary = _title_metrics(font, sp, s, is_face, crowded, is_hover)
	if laid.is_empty():
		return
	var name_fs: int = int(laid.name_fs)
	var call_fs: int = int(laid.call_fs)
	var rect: Rect2 = laid.rect
	var name_txt: String = str(laid.name_txt)
	var call_txt: String = str(laid.call_txt)
	name_fs = int(laid.name_fs)
	call_fs = int(laid.call_fs)
	var inner_w: float = float(laid.inner_w)
	var fill := Color(0.08, 0.06, 0.05, 0.90 * dim)
	var edge: Color = Color("e8c36a") if is_face else Color("c4a574")
	edge.a = dim
	_draw_capsule(rect, fill, edge)
	var ink := Color(0.06, 0.05, 0.04, dim)
	var name_col: Color = Color("e8c36a") if is_face else Color("f0e6d8")
	name_col.a = dim
	var np := Vector2(float(laid.name_x), float(laid.name_base))
	for ox in [-1, 0, 1]:
		for oy in [-1, 0, 1]:
			if ox == 0 and oy == 0:
				continue
			draw_multiline_string(font, np + Vector2(ox, oy), name_txt, HORIZONTAL_ALIGNMENT_CENTER, inner_w, name_fs, 2, ink)
	draw_multiline_string(font, np, name_txt, HORIZONTAL_ALIGNMENT_CENTER, inner_w, name_fs, 2, name_col)
	if call_txt != "":
		var col: Color = _ability_icon_color(str(s.get("special_id", "")))
		col.a = dim
		var cp := Vector2(float(laid.name_x), float(laid.call_base))
		for ox2 in [-1, 0, 1]:
			for oy2 in [-1, 0, 1]:
				if ox2 == 0 and oy2 == 0:
					continue
				draw_multiline_string(font, cp + Vector2(ox2, oy2), call_txt, HORIZONTAL_ALIGNMENT_CENTER, inner_w, call_fs, 2, ink)
		draw_multiline_string(font, cp, call_txt, HORIZONTAL_ALIGNMENT_CENTER, inner_w, call_fs, 2, col)


func _title_metrics(font: Font, sp: Dictionary, s: Dictionary, is_face: bool, crowded: bool, is_hover: bool) -> Dictionary:
	var name_s: String = str(s.get("name", "")).strip_edges()
	var call_s: String = str(s.get("call_name", "")).strip_edges()
	if bool(s.get("silenced", false)):
		call_s = COPY.text("status.silenced", "Silenced")
	elif bool(s.get("noped", false)):
		call_s = "Nope'd"
	elif show_shift and str(s.get("card_id", "")) != "golem" and str(s.get("card_id", "")) != "wizard":
		var shift_s: String = str(s.get("reminder", "")).strip_edges()
		if shift_s == "" or shift_s == "---":
			shift_s = str(s.get("ability", "")).strip_edges()
		if shift_s != "":
			call_s = shift_s
	if name_s == "":
		return {}
	var name_fs: int = 18 if is_face else (15 if is_hover else 13)
	var call_fs: int = 12 if is_face else 11
	if crowded:
		name_fs = maxi(12, name_fs - 2)
		call_fs = maxi(10, call_fs - 1)
	var span: float = absf(float(sp.get("span", 0.6)))
	var max_w: float = clampf(_radius() * maxf(span, 0.18) * 0.92, 88.0, 168.0)
	var name_fit: Dictionary = _fit_plate_label(font, name_s, name_fs, 10 if crowded else 11, max_w)
	name_fs = int(name_fit.get("fs", name_fs))
	var name_txt: String = str(name_fit.get("text", name_s))
	var edge_w := 1.6
	var sub_clear := 2.0
	# Text is stroked 1px, and the capsule stroke sits on the rect edge.
	var pad_x := 8.0
	var pad_top := 4.0
	var pad_bot := sub_clear + edge_w + 1.0
	var gap := 2.0
	var max_h: float = clampf(_radius() * 0.30, 56.0, 108.0)
	var name_sz: Vector2 = font.get_multiline_string_size(name_txt, HORIZONTAL_ALIGNMENT_CENTER, max_w, name_fs)
	var call_txt := ""
	var call_sz := Vector2.ZERO
	if call_s != "":
		var room: float = max_h - pad_top - pad_bot - name_sz.y - gap
		room = maxf(font.get_height(8), room)
		var plan: Dictionary = FitLabelBox.plan(font, call_s, Vector2(max_w, room), call_fs, 8 if crowded else 9, 2)
		call_fs = int(plan.get("size", call_fs))
		if bool(plan.get("wrap", false)):
			var wrapped: String = _wrap_at_break_only(font, call_s, call_fs, max_w)
			call_txt = wrapped if wrapped != "" else call_s
		else:
			call_txt = call_s
		call_sz = font.get_multiline_string_size(call_txt, HORIZONTAL_ALIGNMENT_CENTER, max_w, call_fs)
	var inner_w: float = minf(maxf(name_sz.x, call_sz.x), max_w)
	var w: float = inner_w + pad_x * 2.0
	var h: float = pad_top + name_sz.y + pad_bot
	if call_txt != "":
		h += gap + call_sz.y
	var dir: Vector2 = sp["dir"]
	var port: Vector2 = sp["port"]
	var plate_r: float = float(sp.get("plate_r", 36.0))
	var rim: Vector2 = Vector2(sp["origin"]) + dir * float(sp["r"])
	var band_a: Vector2 = port + dir * (plate_r + 10.0)
	var band_b: Vector2 = rim - dir * (h * 0.5 + 6.0)
	var pos: Vector2 = band_a.lerp(band_b, 0.42) if band_a.distance_to(band_b) > 4.0 else Vector2(sp["name"])
	var top_left := Vector2(pos.x - w * 0.5, pos.y - h * 0.5)
	var name_base: float = top_left.y + pad_top + font.get_ascent(name_fs)
	var cursor: float = top_left.y + pad_top + name_sz.y
	var call_base := 0.0
	if call_txt != "":
		call_base = cursor + gap + font.get_ascent(call_fs)
		cursor += gap + call_sz.y
	return {
		"rect": Rect2(top_left, Vector2(w, h)),
		"name_txt": name_txt,
		"call_txt": call_txt,
		"tier_txt": "",
		"name_fs": name_fs,
		"call_fs": call_fs,
		"tier_fs": 0,
		"inner_w": inner_w,
		"name_x": top_left.x + pad_x,
		"name_base": name_base,
		"call_base": call_base,
		"tier_base": 0.0,
	}


func _ability_icon_color(sid: String) -> Color:
	match sid:
		"item_atk", "two_items", "gift", "eat_item", "petrify", "petrify_gaze", "no_keep", "item_swings", "hunter_mark", "bear_trap", "fair_trade", "gift_shield", "insure", "triple_threat", "hunger_pains", "dance_swap", "hatch", "rebirth", "adaptation", "fairy_dust", "fairy_bottle", "cats_eye", "toxic_skin", "decay":
			return Color("e8c36a")
		"no_atk_dmg", "double_hit", "self_deconstruct", "atk_spin", "copy_atk", "buff_atk", "pierce", "thorns", "queen_hits", "interrupt", "even_twice", "left_atk", "pass_right", "coward", "blood_thresh", "conductive", "vindictive", "winded", "hungry_heads":
			return Color("e07040")
		"last_hp", "buff_hp", "undying", "hp_spin", "pack_hp", "leech_lowest", "one_chip", "headstrong", "take_instead", "blood_pact", "three_hp", "cultivator", "lifelink", "noble_death":
			return Color("e8a0a0")
		"kill_scale", "atk_eq_hp":
			return Color("c9a0ff")
		"wickrise":
			return Color("e8c36a")
		"split_t2", "synchronize":
			return Color("c5cdd8")
		"refract":
			return Color("7eb6d6")
		"toll_dead":
			return Color("d4a24a")
		"sink_charge":
			return Color("FFD84A")
		"rust":
			return Color("c47a3a")
		_:
			if sid == "":
				return Color("c5cdd8")
			var palette: Array[Color] = [
				Color("7eb6d6"), Color("d4a24a"), Color("c47a3a"), Color("7dba7d"),
				Color("c9a0ff"), Color("e07040"), Color("e8a0a0"), Color("c5cdd8"),
			]
			return palette[absi(sid.hash()) % palette.size()]


func _fit_plate_label(font: Font, label: String, start_fs: int, min_fs: int, max_w: float) -> Dictionary:
	if label == "":
		return {"text": "", "fs": start_fs}
	var fs: int = start_fs
	while fs >= min_fs:
		if font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= max_w:
			return {"text": label, "fs": fs}
		var wrapped: String = _wrap_at_break_only(font, label, fs, max_w)
		if wrapped != "":
			return {"text": wrapped, "fs": fs}
		fs -= 1
	var last: String = _wrap_at_break_only(font, label, min_fs, max_w)
	if last != "":
		return {"text": last, "fs": min_fs}
	return {"text": label, "fs": min_fs}


func _wrap_at_break_only(font: Font, label: String, fs: int, max_w: float) -> String:
	var best := -1
	for i in label.length():
		var ch: String = label.substr(i, 1)
		if ch != " " and ch != "-":
			continue
		var left: String = label.substr(0, i + (1 if ch == "-" else 0))
		if font.get_string_size(left, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= max_w:
			best = i
	if best < 0:
		return ""
	var cut: int = best + (1 if label.substr(best, 1) == "-" else 0)
	var a: String = label.substr(0, cut).strip_edges()
	var b: String = label.substr(cut).strip_edges()
	if b.begins_with("-"):
		b = b.substr(1).strip_edges()
	if a == "" or b == "":
		return ""
	return a + "\n" + b


func _draw_capsule(rect: Rect2, fill: Color, edge: Color) -> void:
	var rr: float = rect.size.y * 0.5
	var y: float = rect.position.y + rr
	var x0: float = rect.position.x + rr
	var x1: float = rect.position.x + rect.size.x - rr
	draw_circle(Vector2(x0, y), rr, fill)
	draw_circle(Vector2(x1, y), rr, fill)
	draw_rect(Rect2(x0, rect.position.y, maxf(0.0, x1 - x0), rect.size.y), fill, true)
	draw_arc(Vector2(x0, y), rr, PI * 0.5, PI * 1.5, 12, edge, 1.6, true)
	draw_arc(Vector2(x1, y), rr, -PI * 0.5, PI * 0.5, 12, edge, 1.6, true)
	draw_line(Vector2(x0, rect.position.y), Vector2(x1, rect.position.y), edge, 1.6, true)
	draw_line(Vector2(x0, rect.position.y + rect.size.y), Vector2(x1, rect.position.y + rect.size.y), edge, 1.6, true)


func _d() -> CanvasItem:
	return _ext_ci if _ext_ci != null else self


func _draw_bold_num(font: Font, pos: Vector2, txt: String, fs: int, col: Color) -> void:
	var tsz: Vector2 = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var p: Vector2 = pos + Vector2(-tsz.x * 0.5, fs * 0.36)
	var ink := Color("100e0c")
	var ci := _d()
	for ox in [-1, 0, 1]:
		for oy in [-1, 0, 1]:
			if ox == 0 and oy == 0:
				continue
			ci.draw_string(font, p + Vector2(ox, oy), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	ci.draw_string(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _star_pts(c: Vector2, outer: float, inner: float, n: int = 8) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n * 2:
		var rad: float = outer if i % 2 == 0 else inner
		var a: float = -PI * 0.5 + float(i) * PI / float(n)
		pts.append(c + Vector2.from_angle(a) * rad)
	return pts


func _atk_variant_texture(kind: String) -> Texture2D:
	var key: String = kind if kind == "loop" or kind == "double" else "single"
	if _atk_variant_cache.has(key):
		return _atk_variant_cache[key]
	var path := "res://assets/ui/icons/atk_burst_%s_s18_2x.png" % key
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null:
		tex = tex_atk
	_atk_variant_cache[key] = tex
	return tex


func _draw_atk_variant(pos: Vector2, kind: String, punch: float, fill: Color) -> Vector2:
	var tex: Texture2D = _atk_variant_texture(kind)
	var front: Vector2 = Vector2(18.0, 18.0)
	if kind == "double":
		front = Vector2(18.0, 24.0)
	if tex == null:
		_draw_stat_icon(pos, null, 36.0, fill, false, true)
		return pos + Vector2(18.0, -18.0)
	var grow: float = 1.0 + punch * 0.08
	var draw_sz: Vector2 = tex.get_size() * grow
	var top_left: Vector2 = pos - front * grow
	var rect := Rect2(top_left, draw_sz)
	var ci := _d()
	for k in 8:
		var o: Vector2 = Vector2.from_angle(float(k) * TAU / 8.0) * 2.2
		ci.draw_texture_rect(tex, Rect2(rect.position + o, rect.size), false, Color("100e0c"))
	ci.draw_texture_rect(tex, rect, false, Color.WHITE)
	return top_left + Vector2(draw_sz.x, 0.0)


func _draw_closed_empty(origin: Vector2, dir: Vector2, r: float) -> void:
	var mid: Vector2 = origin + dir * r * 0.62
	var plank := Color("2a2218")
	var rim := Color("6a5a48")
	var w := 34.0
	var h := 42.0
	draw_rect(Rect2(mid - Vector2(w * 0.5, h * 0.5), Vector2(w, h)), plank, true)
	draw_rect(Rect2(mid - Vector2(w * 0.5, h * 0.5), Vector2(w, h)), rim, false, 2.0)
	draw_line(mid + Vector2(-w * 0.42, -h * 0.38), mid + Vector2(w * 0.42, h * 0.38), Color("100e0c"), 5.0, true)
	draw_line(mid + Vector2(w * 0.42, -h * 0.38), mid + Vector2(-w * 0.42, h * 0.38), Color("100e0c"), 5.0, true)
	draw_line(mid + Vector2(-w * 0.42, -h * 0.38), mid + Vector2(w * 0.42, h * 0.38), Color("8a7a62"), 2.2, true)
	draw_line(mid + Vector2(w * 0.42, -h * 0.38), mid + Vector2(-w * 0.42, h * 0.38), Color("8a7a62"), 2.2, true)


func _draw_atk_stat(font: Font, pos: Vector2, s: Dictionary, pv: Dictionary, big: bool, i: int = -1, is_hover: bool = false) -> void:
	if bool(s.get("phantom_shroud", false)):
		var icon_sz: float = 36.0
		_draw_stat_plate(pos, icon_sz)
		_draw_atk_variant(pos, "single", 0.0, ATK_FILL)
		_draw_stat_number(font, pos, icon_sz, "?", 0.0)
		return
	var atk: int = int(s.get("atk", 0))
	if i >= 0 and _atk_disp.has(i):
		atk = int(_atk_disp[i])
	var atk_d: int = int(pv.get("atk", 0))
	var atk_next: int = atk + atk_d
	var pulse: float = 0.55 + 0.45 * sin(_glow_t * 7.0)
	var fill: Color = ATK_FILL
	if bool(s.get("atk_variable", false)) or str(pv.get("mark", "")) == "spin" or (int(log_focus.get("wheel", -1)) == i and bool(log_focus.get("atk", false))):
		fill = fill.lerp(SPIN_COL, 0.25 * pulse)
	if atk_d < 0:
		fill = fill.lerp(DOWN_COL, 0.45)
	elif atk_d > 0:
		fill = fill.lerp(UP_COL, 0.35)
	var punch: float = float(_atk_punch.get(i, 0.0)) if i >= 0 else 0.0
	if punch > 0.02:
		fill = fill.lerp(Color("ffd0a0"), punch * 0.55)
	var icon_sz: float = 36.0 + punch * 4.0
	var atk_kind: String = str(s.get("atk_kind", "single"))
	if atk_kind != "loop" and atk_kind != "double":
		atk_kind = "single"
	var atk_n: int = int(s.get("atk_n", 1))
	_draw_stat_plate(pos, icon_sz)
	if is_hover:
		var glow: float = 0.40 + 0.45 * absf(sin(_glow_t * 8.0))
		_d().draw_arc(pos, icon_sz * 0.72, 0.0, TAU, 22, Color(1.0, 0.85, 0.29, glow), 3.2, true)
	var drawn: Vector2 = _draw_atk_variant(pos, atk_kind, punch, fill)
	var ci := _d()
	if bool(s.get("cmd_buff", false)):
		ci.draw_arc(pos, icon_sz * 0.58, 0.0, TAU, 24, Color(0.95, 0.22, 0.16, 0.45 + 0.5 * pulse), 2.6, true)
	if int(s.get("copy_from", -1)) >= 0:
		ci.draw_arc(pos, icon_sz * 0.55, 0.0, TAU, 24, Color(0.72, 0.42, 0.92, 0.4 + 0.45 * pulse), 2.4, true)
	_draw_stat_number(font, pos, icon_sz, str(atk), 0.0)
	if atk_d != 0:
		var blink: float = 0.40 + 0.60 * absf(sin(_glow_t * 10.0))
		var dc: Color = UP_COL if atk_d > 0 else DOWN_COL
		dc.a = blink
		_draw_bold_num(font, pos + Vector2(0.0, -icon_sz * 0.62), str(atk_next), 18 if big else 15, dc)
		ci.draw_string(font, pos + Vector2(icon_sz * 0.28, -icon_sz * 0.38), _delta_text(atk_d), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, dc)
	if atk_kind == "double" and atk_n >= 3:
		UxStyle.draw_multi_tag(ci, drawn, "×%d" % atk_n, font)
	elif atk_kind == "loop" and atk_n >= 2:
		UxStyle.draw_multi_tag(ci, drawn, "×%d" % atk_n, font)


func _draw_atk_badge(pos: Vector2, rad: float, fill: Color) -> void:
	var ink := Color("100e0c")
	var edge: Color = ATK_EDGE
	_fill_star(pos, rad * 1.22, rad * 0.46, ink)
	_fill_star(pos, rad * 1.08, rad * 0.40, fill)
	_d().draw_arc(pos, rad * 0.42, 0.0, TAU, 22, edge, 1.6, true)


func _fill_star(c: Vector2, outer: float, inner: float, col: Color, n: int = 8) -> void:
	var pts: PackedVector2Array = _star_pts(c, outer, inner, n)
	var count: int = pts.size()
	if count < 3:
		return
	var ci := _d()
	for i in count:
		ci.draw_colored_polygon(PackedVector2Array([c, pts[i], pts[(i + 1) % count]]), col)


func _draw_heart_stat(font: Font, pos: Vector2, s: Dictionary, pv: Dictionary, big: bool, i: int = -1, is_hover: bool = false) -> void:
	if bool(s.get("phantom_shroud", false)):
		var hs: float = 36.0
		var heart_tex: Texture2D = tex_heart_full if tex_heart_full != null else tex_heart
		_draw_stat_plate(pos, hs)
		_draw_stat_icon(pos, heart_tex, hs, HP_FILL, true, true)
		_draw_stat_number(font, pos, hs, "?", -0.08)
		return
	var hp: int = int(s.get("hp", 0))
	if i >= 0 and _hp_disp.has(i):
		hp = int(_hp_disp[i])
	var hp_d: int = int(pv.get("hp", 0))
	## Wave 1 telegraph: the preview never reads below 0 ("-3" on a 2 HP monster), and a
	## hit that finishes it flashes a skull beside the 0.
	var hp_next: int = maxi(0, hp + hp_d)
	var lethal: bool = (bool(pv.get("kill", false)) or (hp_d < 0 and hp + hp_d <= 0)) and not bool(pv.get("fairy_save", false))
	var pulse: float = 0.55 + 0.45 * sin(_glow_t * 7.0)
	var fill: Color = HP_FILL
	if bool(s.get("hp_variable", false)) or str(pv.get("mark", "")) == "spin" or (int(log_focus.get("wheel", -1)) == i and bool(log_focus.get("hp", false))):
		fill = fill.lerp(SPIN_COL, 0.25 * pulse)
	if hp_d < 0:
		## The heart itself flashes while the hit is previewed.
		fill = fill.lerp(DOWN_COL, 0.35 + 0.45 * absf(sin(_glow_t * 10.0)))
	elif hp_d > 0:
		fill = fill.lerp(UP_COL, 0.35)
	var punch: float = float(_hp_punch.get(i, 0.0)) if i >= 0 else 0.0
	if punch > 0.02:
		fill = fill.lerp(Color("ffd0a0"), punch * 0.55)
	var hs: float = 36.0 + punch * 4.0
	var heart_tex: Texture2D = tex_heart_full if tex_heart_full != null else tex_heart
	var is_skull_hp := false
	if str(s.get("card_id", "")) == "lich":
		const PIP_SKULL_HP := "res://assets/ui/icons/pips/pip_skull_hp_s24_2x.png"
		if tex_pip_skull_hp == null and ResourceLoader.exists(PIP_SKULL_HP):
			tex_pip_skull_hp = load(PIP_SKULL_HP) as Texture2D
		if tex_pip_skull_hp != null:
			heart_tex = tex_pip_skull_hp
			is_skull_hp = true
	_draw_stat_plate(pos, hs)
	if is_hover:
		var glow: float = 0.40 + 0.45 * absf(sin(_glow_t * 8.0))
		_d().draw_arc(pos, hs * 0.72, 0.0, TAU, 22, Color(1.0, 0.85, 0.29, glow), 3.2, true)
	_draw_stat_icon(pos, heart_tex, hs, fill, true, not is_skull_hp)
	var ci := _d()
	if punch > 0.35:
		var slash := Color("f0e6d8", punch * 0.85)
		var arm: float = hs * 0.42
		ci.draw_line(pos + Vector2(-arm, -arm * 0.2), pos + Vector2(arm, arm * 0.55), Color("1c120c", punch), 4.2, true)
		ci.draw_line(pos + Vector2(-arm, -arm * 0.2), pos + Vector2(arm, arm * 0.55), slash, 2.4, true)
	if bool(s.get("lich_buff", false)):
		var pulse2: float = 0.55 + 0.45 * sin(_glow_t * 7.0)
		ci.draw_arc(pos, hs * 0.52, 0.0, TAU, 20, Color(0.95, 0.88, 0.72, 0.4 + 0.5 * pulse2), 2.6, true)
	if bool(pv.get("fairy_save", false)):
		var dust: float = 0.55 + 0.45 * absf(sin(_glow_t * 8.0))
		ci.draw_arc(pos, hs * 0.62, 0.0, TAU, 22, Color("FFD84A", 0.55 + 0.45 * dust), 3.2, true)
	_draw_stat_number(font, pos, hs, str(hp), -0.14 if is_skull_hp else -0.08)
	_draw_fled_skull(pos, hs, s)
	_draw_poison_badge(font, pos, s, big, i)
	if hp_d != 0:
		var blink: float = 0.40 + 0.60 * absf(sin(_glow_t * 10.0))
		var dc: Color = UP_COL if hp_d > 0 else DOWN_COL
		dc.a = blink
		_draw_bold_num(font, pos + Vector2(0.0, -hs * 0.62), str(hp_next), 18 if big else 15, dc)
		ci.draw_string(font, pos + Vector2(hs * 0.28, -hs * 0.38), _delta_text(hp_d), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, dc)
		if lethal:
			_draw_lethal_skull(pos + Vector2(-hs * 0.62, -hs * 0.66), (20.0 if big else 17.0), blink)


## Blinking skull beside a previewed 0: this hit Defeats it.
func _draw_lethal_skull(at: Vector2, side: float, blink: float) -> void:
	const PIP_SKULL_HP := "res://assets/ui/icons/pips/pip_skull_hp_s24_2x.png"
	if tex_pip_skull_hp == null and ResourceLoader.exists(PIP_SKULL_HP):
		tex_pip_skull_hp = load(PIP_SKULL_HP) as Texture2D
	var ci := _d()
	var tint := Color(1.0, 0.92, 0.88, 0.45 + 0.55 * blink)
	if tex_pip_skull_hp != null:
		ci.draw_texture_rect(tex_pip_skull_hp, Rect2(at - Vector2(side, side) * 0.5, Vector2(side, side)), false, tint)
		return
	## No art: a small drawn skull (round head, two eyes).
	ci.draw_circle(at, side * 0.42, Color(0.95, 0.9, 0.85, tint.a))
	ci.draw_circle(at + Vector2(-side * 0.15, -side * 0.02), side * 0.1, Color(0.1, 0.05, 0.05, tint.a))
	ci.draw_circle(at + Vector2(side * 0.15, -side * 0.02), side * 0.1, Color(0.1, 0.05, 0.05, tint.a))



## Superscript on the heart: this Commander already fled once. The next Defeat removes him.
func _draw_fled_skull(pos: Vector2, hs: float, s: Dictionary) -> void:
	if str(s.get("card_id", "")) != "commander" or not bool(s.get("fled_once", false)):
		return
	const PIP_SKULL_HP := "res://assets/ui/icons/pips/pip_skull_hp_s24_2x.png"
	if tex_pip_skull_hp == null and ResourceLoader.exists(PIP_SKULL_HP):
		tex_pip_skull_hp = load(PIP_SKULL_HP) as Texture2D
	if tex_pip_skull_hp == null:
		return
	var ci := _d()
	var sz: float = maxf(14.0, hs * 0.46)
	# Raised off the heart's upper-right. Poison stays further right.
	var corner := pos + Vector2(hs * 0.22, -hs * 0.58)
	var rect := Rect2(corner - Vector2(sz, sz) * 0.5, Vector2(sz, sz))
	for k in 8:
		var o := Vector2.from_angle(float(k) * TAU / 8.0) * 1.5
		ci.draw_texture_rect(tex_pip_skull_hp, Rect2(rect.position + o, rect.size), false, Color("100e0c"))
	ci.draw_texture_rect(tex_pip_skull_hp, rect, false, Color.WHITE)


func _poison_n(s: Dictionary) -> int:
	if s.has("poison"):
		return maxi(0, int(s.get("poison", 0)))
	return 5 if bool(s.get("poisoned", false)) else 0


func _poison_tex() -> Texture2D:
	if tex_poison == null and ResourceLoader.exists("res://assets/icons/droplet.svg"):
		tex_poison = load("res://assets/icons/droplet.svg") as Texture2D
	return tex_poison


func _ensure_poison_drip() -> void:
	if not _poison_drip.is_empty():
		return
	for i in 4:
		var p := "res://assets/ui/anim/poison_badge_drip_f%s.png" % i
		if ResourceLoader.exists(p):
			_poison_drip.append(load(p) as Texture2D)
	if _poison_lock_tex == null and ResourceLoader.exists("res://assets/ui/anim/poison_lock.png"):
		_poison_lock_tex = load("res://assets/ui/anim/poison_lock.png") as Texture2D


func _draw_poison_badge(font: Font, pos: Vector2, s: Dictionary, big: bool, idx: int = -1) -> void:
	var n: int = _poison_n(s)
	var clear_t: float = float(_poison_clear_t.get(idx, 0.0)) if idx >= 0 else 0.0
	if n <= 0 and clear_t <= 0.01:
		return
	_ensure_poison_drip()
	var locked: bool = bool(s.get("plague_held", false))
	var drop_pos: Vector2 = pos + Vector2(26.0 if big else 22.0, -16.0 if big else -14.0)
	var bob: float = 0.0 if locked else (2.0 * sin(_glow_t * 4.0))
	drop_pos.y += bob
	var sc: float = float(_poison_badge_scale.get(idx, 1.0)) if idx >= 0 else 1.0
	if clear_t > 0.01:
		sc *= clear_t
	var base_sz := Vector2(32, 32) if big else Vector2(28, 28)
	var sz: Vector2 = base_sz * sc
	var art_col := Color.WHITE
	var legacy_col := Color("7dba7d")
	var drip_tex: Texture2D = null
	if not locked and not _poison_drip.is_empty():
		var fi: int = int(floor(_glow_t / 0.15)) % _poison_drip.size()
		drip_tex = _poison_drip[fi]
	var ci := _d()
	if drip_tex != null:
		var ink := Color("100e0c", art_col.a)
		var rim: Vector2 = sz + Vector2(5, 5)
		ci.draw_texture_rect(drip_tex, Rect2(drop_pos - rim * 0.5, rim), false, ink)
		ci.draw_texture_rect(drip_tex, Rect2(drop_pos - sz * 0.5, sz), false, art_col)
	else:
		var tex: Texture2D = _poison_tex()
		if tex != null:
			ci.draw_texture_rect(tex, Rect2(drop_pos - sz * 0.5, sz * 0.5), false, Color("100e0c"))
			ci.draw_texture_rect(tex, Rect2(drop_pos - sz * 0.45, sz * 0.42), false, legacy_col)
		else:
			ci.draw_circle(drop_pos, 8.0 * sc if big else 7.0 * sc, Color("100e0c"))
			ci.draw_circle(drop_pos, 6.0 * sc if big else 5.0 * sc, legacy_col)
	if n > 0:
		_draw_bold_num(font, drop_pos, str(n), 12 if big else 11, Color("d8f0d0"))
	if locked and _poison_lock_tex != null:
		var lz := Vector2(12, 12) if big else Vector2(10, 10)
		ci.draw_texture_rect(_poison_lock_tex, Rect2(drop_pos + Vector2(6, 4) - lz * 0.5, lz), false, Color.WHITE)
	elif locked:
		ci.draw_rect(Rect2(drop_pos + Vector2(4, 2), Vector2(6, 7)), Color("e8c36a"))


func _delta_text(d: int) -> String:
	if d > 0:
		return "+%s" % d
	return str(d)


## What caused the numbers that follow (an item's or a monster's picture). null clears it.
func set_floater_source(tex: Texture2D, hold_ms: int = FLOATER_SRC_HOLD_MS) -> void:
	_floater_src = tex
	_floater_src_until = Time.get_ticks_msec() + hold_ms if tex != null else 0


func floater_source_now() -> Texture2D:
	if _floater_src != null and Time.get_ticks_msec() <= _floater_src_until:
		return _floater_src
	return null


## Wave 1: every change to the player's hub numbers gets the same floating delta with the
## small picture of its cause, like damage already did: "hp" heals ("+2"), "blk" Block
## gained or spent ("+3" / "-2"), "poison" for Poison ticks. `icon` overrides the cause.
const BLK_FLOAT_COL := Color("7fb6e6")
const POISON_FLOAT_COL := Color("b27ad6")


func hub_delta(kind: String, amount: int, icon: Texture2D = null) -> void:
	if amount == 0:
		return
	var c: Vector2 = _center()
	var at: Vector2
	var col: Color
	match kind:
		"blk":
			at = c + _badge_xy("blk", "number_anchor_from_c", Vector2(42, 41))
			col = BLK_FLOAT_COL
		"poison":
			at = c + _badge_xy("hp", "number_anchor_from_c", Vector2(-42, 41))
			col = POISON_FLOAT_COL
		_:
			at = c + _badge_xy("hp", "number_anchor_from_c", Vector2(-42, 41))
			col = UP_COL if amount > 0 else DOWN_COL
	var f := {
		"pos": at,
		"text": ("+%s" % amount) if amount > 0 else ("-%s" % -amount),
		"col": col,
		"t": 0.0,
		"life": FLOATER_LIFE,
	}
	if icon != null:
		f["icon"] = icon
	elif kind == "poison" and _poison_tex() != null:
		f["icon"] = _poison_tex()
	_add_floater(f)
	queue_redraw()


## The same for a monster's seat (a Poison tick or any chip of HP).
func slice_delta(index: int, amount: int, icon: Texture2D = null, col: Color = DOWN_COL) -> void:
	if index < 0 or index >= slices.size() or amount == 0:
		return
	var f := {
		"pos": _hp_pos(index),
		"text": ("+%s" % amount) if amount > 0 else ("-%s" % -amount),
		"col": col,
		"t": 0.0,
		"life": FLOATER_LIFE,
	}
	if icon != null:
		f["icon"] = icon
	_add_floater(f)
	queue_redraw()


func poison_icon() -> Texture2D:
	return _poison_tex()


## A floating number. It carries the picture of its cause when one is known.
func _add_floater(f: Dictionary) -> void:
	var src: Texture2D = floater_source_now()
	if src != null and not f.has("icon"):
		f["icon"] = src
	_floaters.append(f)


func _draw_floaters(font: Font) -> void:
	for f in _floaters:
		var t: float = float(f["t"])
		var life: float = float(f["life"])
		## Full strength for the first half, then fade, so the number can be read.
		var a: float = clampf(2.0 - 2.0 * t / life, 0.0, 1.0)
		var pos: Vector2 = f["pos"] + Vector2(0.0, -22.0 * t)
		var col: Color = f["col"]
		col.a = a
		var fs: int = int(f.get("fs", 26))
		var icon: Variant = f.get("icon", null)
		if icon is Texture2D:
			var ic := FLOATER_ICON_PX
			var r := Rect2(pos + Vector2(-ic - 4.0, -ic * 0.5 - float(fs) * 0.35), Vector2(ic, ic))
			draw_texture_rect(icon as Texture2D, r, false, Color(1, 1, 1, a))
		draw_string(font, pos, str(f["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	for g in _pt_ghosts:
		var t2: float = float(g["t"])
		var life2: float = float(g["life"])
		var a2: float = 1.0 - t2 / life2
		var pos2: Vector2 = g["pos"] + Vector2(0.0, -16.0 * t2)
		var col2: Color = g["col"]
		col2.a = a2
		draw_string(font, pos2, str(g["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(g.get("fs", 18)), col2)


func _draw_hub_block(c: Vector2, _radius: float) -> void:
	var sting_tint := Color.WHITE
	if hub_sting > 0.02:
		if hub_sting_kind == "hurt":
			sting_tint = Color.WHITE.lerp(Color("e07a7a"), hub_sting * 0.85)
		else:
			sting_tint = Color.WHITE.lerp(Color("8ec8f0"), hub_sting * 0.7)
	var hero_rect: Rect2 = _hub_hero_rect(c)
	var frames: Array = _hero_frames.get(hero_anim, tex_player)
	var tex: Texture2D = null
	if typeof(frames) == TYPE_ARRAY and not frames.is_empty():
		var fi: int = clampi(hero_frame, 0, frames.size() - 1)
		tex = frames[fi]
	if tex and hub_sprout_on and not hub_parade_hide and hub_mod.a > 0.01:
		var tint: Color = sting_tint * hub_mod
		var pivot := Vector2(hero_rect.get_center().x, hero_rect.end.y)
		var scx: float = -1.0 if hub_flip else 1.0
		## Nest squash uses Control.scale — always draw Sprout on the normal hub path.
		draw_set_transform(pivot, 0.0, Vector2(scx, hub_sy))
		draw_texture_rect(tex, Rect2(hero_rect.position - pivot, hero_rect.size), false, tint)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if not hub_flip and is_equal_approx(hub_sy, 1.0):
			_draw_hub_gear(hero_rect, tint)
	elif tex == null and not hub_parade_hide:
		draw_circle(c + Vector2(0, 8) + hub_nudge, 16.0, Color("c4a574") * sting_tint)
	var font: Font = get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	var dim: float = 0.35 if hub_death_dim else 1.0
	_draw_hub_heart_arc(dim)
	_draw_hub_poison_badge(font, dim)
	## H3-B2: Block nest removed from the wheel hole. Block pip lives on the Take arc.
	if hub_sting > 0.02 and hub_sting_kind == "hurt":
		var ink: Color = Color("e07a7a")
		ink.a = hub_sting * 0.9
		var origin: Vector2 = c + Vector2(0, 8)
		var burst: float = lerpf(22.0, 10.0, hub_sting)
		draw_arc(origin, burst * 0.55, 0.0, TAU, 18, Color(ink.r, ink.g, ink.b, hub_sting * 0.45), 2.0, true)
		for i in 6:
			var ang: float = float(i) * TAU / 6.0
			var inner: Vector2 = origin + Vector2.from_angle(ang) * burst * 0.22
			var outer: Vector2 = origin + Vector2.from_angle(ang) * burst
			draw_line(inner, outer, ink, 2.4, true)


func _draw_hub_gear(hero_rect: Rect2, sting_tint: Color) -> void:
	var head: String = str(hub_gear.get("head", ""))
	for piece in HERO_GEAR_ORDER:
		var worn: bool = false
		if piece == "rope":
			worn = str(hub_gear.get("belt", "")) == "rope"
		elif piece == "goggles":
			worn = str(hub_gear.get("eyes", "")) == "goggles"
		elif piece == "cap" or piece == "helm":
			worn = head == piece
		if not worn:
			continue
		var by_anim: Dictionary = _hero_gear.get(piece, {})
		var frames: Array = by_anim.get(hero_anim, [])
		if frames.is_empty():
			continue
		var fi: int = clampi(hero_frame, 0, frames.size() - 1)
		var gtex: Texture2D = frames[fi]
		if gtex:
			draw_texture_rect(gtex, hero_rect, false, sting_tint)


func _hp_badge_stem() -> String:
	if hub_hp <= 0:
		return "badge_hp_empty"
	if _hero_is_low():
		return "badge_hp_low"
	var flashing: bool = (hub_hp_ghost >= 0 and hub_hp_ghost < hub_hp) or bool(log_focus.get("hub_hp", false))
	if flashing and sin(_glow_t * 12.0) > 0.0:
		return "badge_hp_flash"
	return "badge_hp"


func _blk_badge_stem() -> String:
	if hub_pierce:
		return "badge_blk_pierced"
	var shown: int = hub_ghost if hub_ghost >= 0 else hub_blk
	if shown <= 0:
		return "badge_blk_empty"
	if (hub_ghost >= 0 and hub_ghost > hub_blk) or bool(log_focus.get("hub_blk", false)):
		return "badge_blk_up"
	return "badge_blk"


func _draw_badge_tex(c: Vector2, which: String, stem: String, punch: bool, dim: float) -> Rect2:
	var local: Rect2 = _badge_rect_from_c(which)
	var vis: Vector2 = _badge_xy(which, "visual_centre_from_c", local.position + local.size * 0.5)
	var size: Vector2 = local.size
	var pip_sc: float = 1.0
	if which == "blk":
		pip_sc = _blk_pip_scale
	elif which == "hp":
		pip_sc = _hub_hp_heartbeat
	if punch:
		size = size * 1.25
	size *= pip_sc
	var pos: Vector2 = c + vis - size * 0.5
	if not punch and is_equal_approx(pip_sc, 1.0):
		pos = (c + local.position).round()
		size = local.size
	var rect := Rect2(pos.round() if punch or not is_equal_approx(pip_sc, 1.0) else pos, size)
	var tex: Texture2D = _badge_tex.get(stem, null)
	var col := Color(1, 1, 1, dim)
	if which == "blk" and (punch or _blk_punch_t > 0.0):
		col = Color(0.43, 0.78, 0.91, dim) # ice-blue only during block forge punch
	if tex:
		draw_texture_rect(tex, rect, false, col)
	return rect


func _draw_hp_badge(c: Vector2, font: Font, dim: float) -> void:
	_draw_badge_tex(c, "hp", _hp_badge_stem(), _hp_punch_t > 0.0, dim)
	var anchor: Vector2 = c + _badge_xy("hp", "number_anchor_from_c", Vector2(-42, 41))
	# PR-A #34/#35: slam + heartbeat on HP number.
	anchor.y += (1.0 - _hub_hp_heartbeat) * -4.0
	if _hp_punch_t > 0.0:
		anchor.y += 6.0 * clampf(_hp_punch_t / 0.18, 0.0, 1.0)
	var ncol := Color("f0e6d8")
	ncol.a = dim
	_draw_bold_num(font, anchor, str(maxi(hub_hp, 0)), 18, ncol)
	if _hub_low_rim_a > 0.01:
		draw_arc(anchor, 22.0, 0.0, TAU, 24, Color(0.9, 0.2, 0.15, _hub_low_rim_a), 2.0, true)


func _draw_blk_badge(c: Vector2, font: Font, dim: float) -> void:
	_draw_badge_tex(c, "blk", _blk_badge_stem(), _blk_punch_t > 0.0, dim)
	var shown: int = hub_ghost if hub_ghost >= 0 else hub_blk
	var txt: String = str(maxi(shown, 0))
	var anchor: Vector2 = c + _badge_xy("blk", "number_anchor_from_c", Vector2(0, 72))
	anchor.y += _blk_num_slam # PR-A #32 number slam 6px down
	var ncol := Color("6ec8e8") if _blk_punch_t > 0.0 else Color("f0e6d8")
	ncol.a = dim
	_draw_bold_num(font, anchor, txt, 18, ncol)
	if _hub_old_t > 0.0 and _hub_old != txt:
		var oc := Color(0.94, 0.90, 0.85, _hub_old_t * dim)
		var osz: Vector2 = font.get_string_size(_hub_old, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
		draw_string(font, anchor + Vector2(-osz.x * 0.5, 8.0 - (1.0 - _hub_old_t) * 16.0), _hub_old, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, oc)
	if _pierce_float_t >= 0.0:
		var t: float = clampf(_pierce_float_t / 0.7, 0.0, 1.0)
		var from_c: Vector2 = _badge_xy("blk", "from_c", Vector2(0, 48))
		var pierce: Dictionary = _hero_layout.get("badges", {}).get("pierce_text", {}) if typeof(_hero_layout.get("badges", {})) == TYPE_DICTIONARY else {}
		var from_a: Variant = pierce.get("from_c", [0, 48])
		var to_a: Variant = pierce.get("to_c", [0, 34])
		if typeof(from_a) == TYPE_ARRAY and (from_a as Array).size() >= 2:
			from_c = Vector2(float(from_a[0]), float(from_a[1]))
		var to_c := Vector2(0, 34)
		if typeof(to_a) == TYPE_ARRAY and (to_a as Array).size() >= 2:
			to_c = Vector2(float(to_a[0]), float(to_a[1]))
		var pos: Vector2 = c + from_c.lerp(to_c, t)
		var a: float = 1.0
		if _pierce_float_t > 0.4:
			a = clampf(1.0 - (_pierce_float_t - 0.4) / 0.3, 0.0, 1.0)
		var col := Color("e8c36a", a)
		var ink := Color("100e0c", a)
		_draw_outlined_string(font, pos + Vector2(0, 4), "IGNORED", 10, col, ink)


func _heart_pts(pos: Vector2, hs: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 28:
		var th: float = TAU * float(k) / 28.0
		var x: float = 16.0 * pow(sin(th), 3.0)
		var y: float = -(13.0 * cos(th) - 5.0 * cos(2.0 * th) - 2.0 * cos(3.0 * th) - cos(4.0 * th))
		pts.append(pos + Vector2(x, y) * (hs / 34.0))
	return pts


func _draw_heart_shape(pos: Vector2, hs: float, fill: Color, outline: Color) -> void:
	var ci := _d()
	var outer: PackedVector2Array = _heart_pts(pos, hs * 1.14)
	ci.draw_colored_polygon(outer, outline)
	var inner: PackedVector2Array = _heart_pts(pos, hs)
	ci.draw_colored_polygon(inner, fill)
	ci.draw_circle(pos + Vector2(-hs * 0.16, -hs * 0.10), hs * 0.11, fill.lightened(0.28))


func _draw_stat_plate(pos: Vector2, px: float) -> void:
	if stat_style == 0:
		return
	var plate := Rect2(pos - Vector2(px * 0.72, px * 0.62), Vector2(px * 1.44, px * 1.35))
	var ci := _d()
	ci.draw_rect(plate, Color("100e0c", 0.82), true)
	ci.draw_rect(plate, Color("c4a574"), false, 1.5)


func _draw_stat_number(font: Font, pos: Vector2, px: float, txt: String, y_k: float = 0.08) -> void:
	var at: Vector2 = pos
	var fs: int = 15
	if stat_style == 1:
		at = pos + Vector2(0.0, px * 0.55)
		fs = 14
	elif stat_style == 0:
		at = pos + Vector2(0.0, px * y_k)
	else:
		at = pos + Vector2(0.0, px * 0.08)
	_draw_bold_num(font, at, txt, fs, Color("f0e6d8"))


func _icon_region(tex: Texture2D) -> Rect2:
	var key: String = tex.resource_path
	if _icon_used.has(key):
		return _icon_used[key]
	var img: Image = tex.get_image()
	var region := Rect2(Vector2.ZERO, tex.get_size())
	if img != null:
		var used: Rect2 = img.get_used_rect()
		if used.size.x >= 1.0 and used.size.y >= 1.0:
			region = used
	_icon_used[key] = region
	return region


func _draw_stat_icon(pos: Vector2, tex: Texture2D, px: float, tint: Color, heart_shape: bool, outline: bool = false) -> void:
	if tex != null:
		var region: Rect2 = _icon_region(tex)
		var rect := Rect2(pos - Vector2(px, px) * 0.5, Vector2(px, px))
		var ci := _d()
		# Runtime 8-copy fringe only when requested. Baked pip outlines pass outline=false
		# so they don't pick up the white-square halo from tiles/skull + fringe.
		if outline:
			for k in 8:
				var o: Vector2 = Vector2.from_angle(float(k) * TAU / 8.0) * 2.2
				ci.draw_texture_rect_region(tex, Rect2(rect.position + o, rect.size), region, Color("100e0c"))
		# Hearts keep Color.WHITE (authored red PNG + fringe). Baked pips flash via a
		# white→fill lerp so bone/ice don't get muddied by saturated HP_FILL.
		var mod: Color = Color.WHITE
		if not outline:
			mod = Color.WHITE.lerp(tint, 0.55)
		ci.draw_texture_rect_region(tex, rect, region, mod)
		return
	if heart_shape:
		_draw_heart_shape(pos, px * 0.42, tint, Color("1c120c"))
	else:
		_draw_atk_badge(pos, px * 0.42, tint)


## Moves carried over can run past the usual three: the row squeezes instead of growing.
func _hub_move_gap() -> float:
	return minf(24.0, 120.0 / float(maxi(1, hub_moves_max - 1)))


func _draw_hub_move_pips(dim: float) -> void:
	if hub_moves_max <= 0:
		return
	var c: Vector2 = _center()
	var hub_r: float = _radius() * HUB_FRAC
	var n: int = hub_moves_max
	var gap: float = _hub_move_gap()
	var y: float = c.y + hub_r - 16.0
	var total: float = gap * float(n - 1)
	for i in n:
		var p := Vector2(c.x - total * 0.5 + gap * float(i), y)
		_draw_winged_foot(p, 11.0, i < hub_moves, dim)


func _draw_winged_foot(pos: Vector2, s: float, live: bool, dim: float) -> void:
	var a: float = dim if live else dim * 0.38
	var ink := Color("100e0c", a)
	var gold := Color("FFD84A", a)
	var leather := Color("7a4e2b", a)
	var cream := Color("f0e6d8", a)
	if not live:
		gold = Color("6a5f52", a)
		leather = Color("3a322b", a)
		cream = Color("5c6474", a)
	# The five-point wing crosses itself (upper tip through the notch). Godot will not triangulate that.
	var wing_root := pos + Vector2(-s * 0.15, -s * 0.05)
	var wing_notch := pos + Vector2(-s * 0.35, -s * 0.55)
	draw_colored_polygon(PackedVector2Array([
		wing_root,
		pos + Vector2(-s * 1.05, -s * 0.85),
		wing_notch,
	]), ink)
	draw_colored_polygon(PackedVector2Array([
		wing_root,
		wing_notch,
		pos + Vector2(-s * 1.15, -s * 0.25),
		pos + Vector2(-s * 0.20, s * 0.10),
	]), ink)
	var fill: Color = gold if live else cream
	var wing_root_in := pos + Vector2(-s * 0.12, -s * 0.02)
	var wing_notch_in := pos + Vector2(-s * 0.32, -s * 0.48)
	draw_colored_polygon(PackedVector2Array([
		wing_root_in,
		pos + Vector2(-s * 0.92, -s * 0.72),
		wing_notch_in,
	]), fill)
	draw_colored_polygon(PackedVector2Array([
		wing_root_in,
		wing_notch_in,
		pos + Vector2(-s * 0.98, -s * 0.22),
		pos + Vector2(-s * 0.16, s * 0.06),
	]), fill)
	var sole := PackedVector2Array([
		pos + Vector2(-s * 0.45, s * 0.08),
		pos + Vector2(s * 0.70, -s * 0.02),
		pos + Vector2(s * 0.62, s * 0.42),
		pos + Vector2(-s * 0.38, s * 0.48),
	])
	draw_colored_polygon(sole, ink)
	var sole_in := PackedVector2Array([
		pos + Vector2(-s * 0.35, s * 0.14),
		pos + Vector2(s * 0.58, s * 0.04),
		pos + Vector2(s * 0.52, s * 0.34),
		pos + Vector2(-s * 0.28, s * 0.38),
	])
	draw_colored_polygon(sole_in, leather)
	draw_line(pos + Vector2(-s * 0.10, s * 0.16), pos + Vector2(s * 0.40, s * 0.10), cream, 1.2, false)


func _draw_hub_pip(pos: Vector2, sz: Vector2, live: bool, soon: bool, tint: Color = Color.WHITE, slot: int = -1) -> void:
	var pulse: float = 0.55 + 0.45 * sin(_glow_t * 14.0)
	var draw_sz: Vector2 = sz
	if soon:
		draw_sz *= 1.0 + 0.16 * pulse
	# Heart break/refill frames are 24 native (heart ~20). Draw at 4× (96px) and
	# center on the pip; −8/−8 lines the 24-canvas heart up with the 20px art.
	if slot >= 0 and _heart_slot_fx.has(slot):
		var fx: Dictionary = _heart_slot_fx[slot]
		var kind: String = str(fx.get("kind", ""))
		var frames: Array = _heart_break_frames if kind == "break" else _heart_refill_frames
		if not frames.is_empty():
			var life: float = maxf(0.001, float(fx.get("life", 0.4)))
			var t: float = clampf(float(fx.get("t", 0.0)) / life, 0.0, 0.999)
			## Refill: bias past the dark f0 silhouette so the pink frames dominate.
			if kind == "refill":
				t = clampf(0.22 + t * 0.78, 0.0, 0.999)
			var fi: int = clampi(int(floor(t * float(frames.size()))), 0, frames.size() - 1)
			var ftex: Texture2D = frames[fi] as Texture2D
			if ftex != null:
				var fsz := Vector2(float(ftex.get_width()), float(ftex.get_height())) * 4.0
				## Keep at least ~1.8× the hub pip so refill stays readable even when
				## hub hearts are drawn small (hs ~20–32).
				var min_edge: float = maxf(sz.x, sz.y) * 1.8
				if fsz.x < min_edge:
					var grow: float = min_edge / maxf(fsz.x, 1.0)
					fsz *= grow
				var origin: Vector2 = pos - fsz * 0.5 + Vector2(-8.0, -8.0)
				var fx_tint: Color = tint
				if kind == "refill":
					fx_tint = Color(1.0, 0.92, 0.92, maxf(tint.a, 0.95))
				draw_texture_rect(ftex, Rect2(origin, fsz), false, fx_tint)
				return
	var tex: Texture2D = tex_heart_full if live else tex_heart_empty
	if soon and pulse > 0.55:
		tex = tex_heart_empty
	if tex != null:
		var col: Color = tint
		if soon:
			col = tint.lerp(Color("f0e6d8"), pulse * 0.35)
		draw_texture_rect(tex, Rect2(pos - draw_sz * 0.5, draw_sz), false, col)
		return
	var hcol := HP_FILL if live else Color(0.28, 0.18, 0.16, 0.9)
	if soon:
		hcol = hcol.lerp(Color("f0e6d8"), 0.35 + 0.35 * pulse)
	_draw_heart_shape(pos, draw_sz.x * 0.72, hcol, Color("1c120c"))


func _draw_mini_heart(pos: Vector2, hs: float, col: Color) -> void:
	_draw_heart_shape(pos, hs, col, Color("1c120c"))


func _draw_threat(c: Vector2, radius: float) -> void:
	if threat_t <= 0.02 or facing_index < 0 or facing_index >= slices.size():
		return
	if str(slices[facing_index].get("kind", "")) != "monster":
		return
	var grow: float = clampf(threat_t / 0.38, 0.0, 1.0)
	grow = grow * grow * (3.0 - 2.0 * grow)
	var fade: float = 1.0 if threat_t < 0.58 else clampf(1.0 - (threat_t - 0.58) / 0.42, 0.0, 1.0)
	var from: Vector2 = _spoke(facing_index)["port"]
	var dir: Vector2 = (c - from)
	if dir.length() < 4.0:
		return
	dir = dir.normalized()
	var to: Vector2 = from + (c - from) * (0.18 + 0.62 * grow)
	var col := Color(0.92, 0.18, 0.12, 0.88 * fade)
	var hot := Color(0.98, 0.72, 0.22, 0.75 * fade)
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var pts := PackedVector2Array()
	pts.append(from + perp * 3.0)
	var segs: int = 8
	for k in range(1, segs):
		var t: float = float(k) / float(segs)
		var wob: float = (1.0 if k % 2 == 0 else -1.0) * (7.0 + float(k % 3) * 5.0) * grow
		pts.append(from.lerp(to, t) + perp * wob)
	pts.append(to)
	draw_polyline(pts, col, 6.0 * grow, true)
	draw_polyline(pts, hot, 2.2, true)
	var head := PackedVector2Array([
		to,
		to - dir * 16.0 * grow + perp * 10.0 * grow,
		to - dir * 16.0 * grow - perp * 10.0 * grow,
	])
	draw_colored_polygon(head, col)


func _draw_slay(font: Font, c: Vector2, radius: float) -> void:
	if slay_index < 0 or slay_index >= slices.size():
		return
	_ensure_hub_fx_frames()
	var dir: Vector2 = _dir_of(slay_index)
	var pos: Vector2 = c + dir * radius * 0.52 + _slay_push(slay_index)
	var a: float = clampf(slay_t * 1.4, 0.0, 1.0)
	var blocked: bool = slay_kind == "block"
	var escaped: bool = slay_kind == "escape"
	var ink: Color = Color("5aa8e8") if blocked else (Color("e8c36a") if escaped else DOWN_COL)
	var mark_key: String = "block" if blocked else ("escape" if escaped else "slay")
	var frames: Array = _seat_mark_frames.get(mark_key, [])
	if escaped:
		pos.x += lerpf(0.0, -20.0, clampf(slay_t, 0.0, 1.0))
		a = clampf(1.0 - slay_t * 0.9, 0.15, 1.0) * clampf(slay_t * 1.4, 0.0, 1.0)
	if not frames.is_empty():
		var fi: int = clampi(int(floor(clampf(slay_t, 0.0, 0.999) * float(frames.size()))), 0, frames.size() - 1)
		var tex: Texture2D = frames[fi] as Texture2D
		if tex != null:
			var sc: float = 2.5
			var sz: Vector2 = Vector2(float(tex.get_width()), float(tex.get_height())) * sc
			var col := Color(1, 1, 1, a)
			draw_texture_rect(tex, Rect2(pos - sz * 0.5, sz), false, col)
	else:
		var xcol := Color(ink.r, ink.g, ink.b, a)
		var arm: float = lerpf(10.0, 54.0, a)
		if blocked:
			var burst: float = lerpf(18.0, 58.0, a)
			draw_arc(pos, burst, 0.0, TAU, 28, xcol, 7.0, true)
			draw_arc(pos, burst * 0.62, 0.2, TAU + 0.2, 22, Color(ink.r, ink.g, ink.b, a * 0.55), 4.0, true)
			for i in 8:
				var ang: float = float(i) * TAU / 8.0 + slay_t * 0.6
				var inner: Vector2 = pos + Vector2.from_angle(ang) * burst * 0.18
				var outer: Vector2 = pos + Vector2.from_angle(ang) * burst
				draw_line(inner, outer, xcol, 5.0, true)
		elif escaped:
			var arc_r: float = lerpf(14.0, 42.0, a)
			draw_arc(pos, arc_r, -0.6, 0.9, 18, xcol, 6.0, true)
		else:
			draw_line(pos + Vector2(-arm, -arm), pos + Vector2(arm, arm), xcol, 8.0, true)
			draw_line(pos + Vector2(arm, -arm), pos + Vector2(-arm, arm), xcol, 8.0, true)
	if slay_t > 0.18:
		var word: String = COPY.text("combat.blocked", "BLOCKED") if blocked else (COPY.text("combat.escaped", "Escaped") if escaped else COPY.text("combat.slain", "SLAIN"))
		var ta: float = clampf((slay_t - 0.18) / 0.45, 0.0, 1.0)
		var fs: int = 32
		var sz: Vector2 = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var banner := Rect2(pos + Vector2(-sz.x * 0.5 - 12.0, 28.0), Vector2(sz.x + 24.0, 38.0))
		var bg := Color("100e0ce8")
		bg.a *= ta
		var rim: Color = ink if blocked else FACE_RIM
		draw_rect(banner, bg, true)
		draw_rect(banner, Color(rim.r, rim.g, rim.b, ta), false, 2.0)
		draw_string(font, pos + Vector2(-sz.x * 0.5, 56.0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(rim.r, rim.g, rim.b, ta))
