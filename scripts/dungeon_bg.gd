extends Control
## Layered dungeon hall: dark floor, wall band, sparse props, dais under the wheel.

const FX_BUDGET := preload("res://scripts/combat_fx_budget.gd")
const FRAME_METRICS := preload("res://scripts/frame_metrics.gd")
const FLICKER_STEP := 0.125
## Quiet biome glow ABOVE floor tiles (fix 2026-10-29).
## Root cause of invisible tint: opaque floor blit hid anything drawn under it,
## and the strips were near-clear-colour so even gaps read as black.
## Choice: TextureRect child + CanvasItemMaterial ADD at low alpha, after the
## parent's floor/wall/_draw (children paint on top). Wheel/Sprout/cards are
## separate higher-z nodes and stay untouched. Strips re-baked brighter, Nearest.
## Full-art plates (2026-10-30): prefer biome_full/bg_wheel_bN.png when present.
## Those use MIX @ ~1.0 (ADD washes poster art). Quiet strips stay ADD @ 0.50.
const BIOME_BG_ALPHA := 0.50
const BIOME_FULL_ALPHA := 1.0
const BIOME_BG_DIR := "res://assets/ui/biome_bg/%s.png"
const BIOME_FULL_DIR := "res://assets/ui/biome_full/bg_wheel_%s.png"
const PREVIEW_PARALLAX := [
	"res://assets/ui/mj_preview/parallax/parallax_l0_far.png",
	"res://assets/ui/mj_preview/parallax/parallax_l1_mid.png",
	"res://assets/ui/mj_preview/parallax/parallax_l2_near.png",
	"res://assets/ui/mj_preview/parallax/parallax_l3_fore.png",
]
const PREVIEW_PARALLAX_AMP := [2.0, 4.0, 8.0, 12.0]
const PREVIEW_BOSS_FULL := "res://assets/ui/mj_preview/boss/bg_boss_full.png"
const PREVIEW_PARALLAX_PERIOD := 20.0
const PREVIEW_LAYER_OVERSCAN := 12.0

var art
var _t: float = 0.0
var hall: int = 0
var _pan: float = 0.0
var _flick_wait: float = 0.0
var _biome_id: String = ""
var _biome_tex: Texture2D = null
var _biome_full: bool = false
var _biome_rect: TextureRect = null
var _facing_boss: bool = false
var _parallax_root: Control = null
var _parallax_layers: Array = [] ## TextureRect
var _boss_tex: Texture2D = null
var _reduce_motion: bool = false
var pan: float:
	get:
		return _pan
	set(v):
		_pan = v
		queue_redraw()


func setup(p_art) -> void:
	art = p_art
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	z_index = -8
	texture_filter = TEXTURE_FILTER_NEAREST
	_ensure_biome_rect()
	set_process(true)


func set_reduce_motion(on: bool) -> void:
	_reduce_motion = on


func set_boss_facing(is_boss: bool) -> void:
	## I02: Cinder Boss-rank full backdrop. Texture only — never moves the wheel.
	if _facing_boss == is_boss:
		return
	_facing_boss = is_boss
	_apply_biome_rect()


func facing_boss() -> bool:
	return _facing_boss


func _ensure_biome_rect() -> void:
	if _biome_rect != null and is_instance_valid(_biome_rect):
		return
	_biome_rect = TextureRect.new()
	_biome_rect.name = "BiomeTint"
	_biome_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_biome_rect.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_biome_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_biome_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_biome_rect.texture_filter = TEXTURE_FILTER_NEAREST
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_biome_rect.material = mat
	_biome_rect.modulate = Color(1.0, 1.0, 1.0, BIOME_BG_ALPHA)
	_biome_rect.visible = false
	add_child(_biome_rect)


func set_biome(id: String) -> void:
	var want := str(id).strip_edges()
	if want == _biome_id and (_biome_tex != null or want == ""):
		_apply_biome_rect()
		return
	_biome_id = want
	_biome_tex = null
	_biome_full = false
	if want != "":
		var full_path := BIOME_FULL_DIR % want
		if ResourceLoader.exists(full_path):
			var full_loaded: Variant = load(full_path)
			if full_loaded is Texture2D:
				_biome_tex = full_loaded
				_biome_full = true
		if _biome_tex == null and ResourceLoader.exists(BIOME_BG_DIR % want):
			var quiet_loaded: Variant = load(BIOME_BG_DIR % want)
			if quiet_loaded is Texture2D:
				_biome_tex = quiet_loaded
	_apply_biome_rect()
	queue_redraw()


func _apply_biome_rect() -> void:
	_ensure_biome_rect()
	if _biome_rect == null:
		return
	var use_parallax: bool = (
		ArtPreviewFlags.on("i01_parallax")
		and _biome_id == "b1"
		and _biome_tex != null
	)
	var use_boss: bool = (
		ArtPreviewFlags.on("i02_boss_full")
		and _biome_id == "b4"
		and _facing_boss
	)
	if use_parallax:
		_ensure_parallax()
		_biome_rect.visible = false
		if _parallax_root != null:
			_parallax_root.visible = true
	else:
		_hide_parallax()
		var show_tex: Texture2D = _biome_tex
		if use_boss:
			if _boss_tex == null and ResourceLoader.exists(PREVIEW_BOSS_FULL):
				_boss_tex = load(PREVIEW_BOSS_FULL) as Texture2D
			if _boss_tex != null:
				show_tex = _boss_tex
		_biome_rect.texture = show_tex
		_biome_rect.visible = show_tex != null
		var mat: CanvasItemMaterial = _biome_rect.material as CanvasItemMaterial
		if mat == null:
			mat = CanvasItemMaterial.new()
			_biome_rect.material = mat
		if _biome_full or use_boss:
			mat.blend_mode = CanvasItemMaterial.BLEND_MODE_MIX
			_biome_rect.modulate = Color(1.0, 1.0, 1.0, BIOME_FULL_ALPHA)
		else:
			mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			_biome_rect.modulate = Color(1.0, 1.0, 1.0, BIOME_BG_ALPHA)


func _ensure_parallax() -> void:
	if _parallax_root != null and is_instance_valid(_parallax_root):
		return
	_parallax_root = Control.new()
	_parallax_root.name = "ParallaxLayers"
	_parallax_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_parallax_root.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_parallax_root.z_index = 0 ## same layer as BiomeTint; -8 hid it under the opaque floor fill
	_parallax_layers.clear()
	for i in range(PREVIEW_PARALLAX.size()):
		var path: String = str(PREVIEW_PARALLAX[i])
		var layer := TextureRect.new()
		layer.name = "L%d" % i
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.texture_filter = TEXTURE_FILTER_NEAREST
		layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		layer.stretch_mode = TextureRect.STRETCH_SCALE
		if ResourceLoader.exists(path):
			layer.texture = load(path) as Texture2D
		## Under-fill by 12 px so ±amp drift never shows holes.
		layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		layer.offset_left = -PREVIEW_LAYER_OVERSCAN
		layer.offset_top = -PREVIEW_LAYER_OVERSCAN
		layer.offset_right = PREVIEW_LAYER_OVERSCAN
		layer.offset_bottom = PREVIEW_LAYER_OVERSCAN
		_parallax_root.add_child(layer)
		_parallax_layers.append(layer)
	add_child(_parallax_root)


func _hide_parallax() -> void:
	if _parallax_root != null and is_instance_valid(_parallax_root):
		_parallax_root.visible = false


func _parallax_active() -> bool:
	return (
		_parallax_root != null
		and is_instance_valid(_parallax_root)
		and _parallax_root.visible
	)


func _tick_parallax() -> void:
	if not _parallax_active():
		return
	var dx := 0.0
	if not (_reduce_motion or _motion_frozen()):
		var phase: float = _t * TAU / PREVIEW_PARALLAX_PERIOD
		## Amplitudes applied per layer below; phase shared.
		dx = sin(phase)
	for i in range(_parallax_layers.size()):
		var layer: TextureRect = _parallax_layers[i] as TextureRect
		if layer == null:
			continue
		var amp: float = 0.0
		if dx != 0.0:
			amp = float(PREVIEW_PARALLAX_AMP[mini(i, PREVIEW_PARALLAX_AMP.size() - 1)])
		var shift: float = dx * amp
		layer.offset_left = -PREVIEW_LAYER_OVERSCAN + shift
		layer.offset_right = PREVIEW_LAYER_OVERSCAN + shift
		layer.offset_top = -PREVIEW_LAYER_OVERSCAN
		layer.offset_bottom = PREVIEW_LAYER_OVERSCAN


func _motion_frozen() -> bool:
	if _reduce_motion:
		return true
	var p: Node = get_parent()
	while p != null:
		if p.get("settings_ui") != null:
			var s = p.get("settings_ui")
			if s != null and "reduce_motion" in s:
				return bool(s.reduce_motion)
		if "reduce_motion" in p:
			return bool(p.reduce_motion)
		p = p.get_parent()
	return false


func bump_hall() -> void:
	hall += 1
	queue_redraw()


func reset_hall() -> void:
	hall = 0
	_pan = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	## I01: drift background layers only — never the wheel.
	_tick_parallax()
	# Attack/slash heavy: freeze hall torch flicker (already gated; keep it).
	if FX_BUDGET.hold_low_priority_idles():
		return
	# Mid-spin: freeze hall flicker so tiled hall redraw does not couple with
	# wheel spin frames (Mac spin_x5 spikes often showed d_hall+d_wheel).
	if FX_BUDGET.is_spinning():
		return
	_flick_wait -= delta
	if _flick_wait > 0.0:
		return
	# Stay at most ~8 fps torch flicker; also respect decorative ceiling (#131)
	# so heavy frames do not queue a second hall redraw via a shorter step.
	var step: float = FLICKER_STEP
	var decor: float = FX_BUDGET.decor_step()
	if decor > step:
		step = decor
	_flick_wait = step
	queue_redraw()


func _draw() -> void:
	# Count real draws — queue_redraw in _process was inflating hall spike tags.
	FRAME_METRICS.note_hall()
	# Biome plate is a child TextureRect painted after this _draw (ADD quiet tint
	# or MIX full-art). Wheel/Sprout sit on higher-z nodes above this Control.
	if art == null or not art.ready_ok:
		draw_rect(Rect2(Vector2.ZERO, size), Color("0a0807"), true)
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("0a0807"), true)
	# Full-art plates already carry floor/wall/dais scenery — skip opaque blit
	# so the plate reads (quiet center under the wheel is fine).
	if _biome_full:
		return
	var ts: float = 48.0
	var cols: int = int(ceil(size.x / ts)) + 2
	var rows: int = int(ceil(size.y / ts)) + 1
	var floors: Array = ["floor_1", "floor_2", "floor_3", "floor_4", "floor_5", "floor_6", "floor_7", "floor_8"]
	var room: float = 1.0 - 0.06 * float(hall % 4)
	var floor_mod := Color(0.38 * room, 0.34 * room, 0.30 * room, 1.0)
	if hall % 3 == 1:
		floor_mod = Color(0.32 * room, 0.30 * room, 0.36 * room, 1.0)
	elif hall % 3 == 2:
		floor_mod = Color(0.36 * room, 0.28 * room, 0.26 * room, 1.0)
	var ox: float = fmod(pan, ts)
	if ox < 0.0:
		ox += ts
	var shift: int = hall * 5 + int(floor(pan / ts))
	for y in range(2, rows):
		for x in range(-1, cols):
			var n: String = str(floors[((x + shift) * 3 + y * 7) % floors.size()])
			_blit(n, Vector2(float(x) * ts - ox, y * ts), Vector2(ts, ts), floor_mod)
	var wall_mod := Color(0.55 * room, 0.50 * room, 0.44 * room, 1.0)
	for x in range(-1, cols):
		var cap: String = "wall_top_mid"
		if x + shift == 0:
			cap = "wall_top_left"
		_blit(cap, Vector2(float(x) * ts - ox, 0.0), Vector2(ts, ts), wall_mod)
		_blit("wall_mid", Vector2(float(x) * ts - ox, ts), Vector2(ts, ts), wall_mod)
	_blit("wall_banner_red", Vector2(ts * 1.0 - ox, ts), Vector2(ts, ts), Color(0.7, 0.55, 0.5, 1.0))
	_blit("wall_banner_yellow", Vector2(size.x - ts * 2.0 - ox, ts), Vector2(ts, ts), Color(0.7, 0.62, 0.45, 1.0))
	var flicker: float = 0.32 + 0.12 * sin(_t * 5.2)
	_glow(Vector2(ts * 1.5, ts * 1.35), flicker)
	_glow(Vector2(size.x - ts * 1.5, ts * 1.35), flicker * 0.9)
	_blit("column", Vector2(10.0, size.y * 0.18), Vector2(40, 128), Color(0.5, 0.46, 0.4, 1.0))
	_blit("column", Vector2(size.x - 50.0, size.y * 0.18), Vector2(40, 128), Color(0.5, 0.46, 0.4, 1.0))
	_blit("chest_full_open_anim_f0", Vector2(18.0, size.y - 72.0), Vector2(44, 44), Color(0.55, 0.5, 0.42, 1.0))
	_blit("skull", Vector2(size.x - 64.0, size.y - 64.0), Vector2(36, 36), Color(0.6, 0.55, 0.48, 1.0))
	_blit("crate", Vector2(size.x - 118.0, size.y - 80.0), Vector2(40, 56), Color(0.5, 0.46, 0.4, 1.0))
	var dais: Vector2 = size * 0.5 + Vector2(0.0, 18.0)
	var dais_r: float = minf(size.x, size.y) * 0.28
	draw_circle(dais, dais_r, Color(0.04, 0.03, 0.02, 0.78))
	draw_arc(dais, dais_r, 0.0, TAU, 48, Color(0.12, 0.09, 0.07, 0.55), 6.0, true)
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, 130.0)), Color(0.03, 0.02, 0.015, 0.55), true)
	draw_rect(Rect2(Vector2(0.0, size.y - 150.0), Vector2(size.x, 150.0)), Color(0.03, 0.02, 0.015, 0.62), true)
	draw_rect(Rect2(Vector2.ZERO, Vector2(110.0, size.y)), Color(0.03, 0.02, 0.015, 0.58), true)
	draw_rect(Rect2(Vector2(size.x - 110.0, 0.0), Vector2(110.0, size.y)), Color(0.03, 0.02, 0.015, 0.58), true)


func _blit(name: String, pos: Vector2, sz: Vector2, modulate: Color = Color.WHITE) -> void:
	var t: Texture2D = art.tile(name)
	if t == null:
		return
	draw_texture_rect(t, Rect2(pos, sz), false, modulate)


func _glow(pos: Vector2, a: float) -> void:
	var fire: Texture2D = art.vfx.get("flame", null)
	if fire != null:
		var c := Color(1.0, 0.5, 0.18, 0.28 * a)
		draw_texture_rect(fire, Rect2(pos - Vector2(22, 30), Vector2(44, 58)), false, c)
	_blit("wall_fountain_mid_red_anim_f%d" % (int(_t * 6.0) % 3), pos - Vector2(16, 16), Vector2(32, 32), Color(1.0, 0.7, 0.4, 0.45 * a))
