extends Control
## End-of-dungeon victory seal face (own node — not baked into the wheel atlas).
## Flow-tracked outro: front wood + etchings flip to the dungeon seal plate, rise,
## slam, stone FX, then a gold glint. Outro only — never drives the fight wheel.

const SEAL_NATIVE := 297.0
const SEAL_DRAW := 594.0
const RING_R := 221.0
const BAND_INNER_R := 178.0
const BAND_OUTER_R := 262.0
const ICON_BOX := 48.0
const GLINT := Color("FFD678")
const RELIEF_DIR := "res://assets/ui/wheel/victory_seal/relief/"
const STONE_FX_DIR := "res://assets/fx/wheel/victory_seal/"
const MOTION_KEYS_PATH := "res://data/victory_seal_motion_keys.json"
## Viewport fit: tracked hover ~107 px; only ~16 px of headroom → scale ups by 12/107.
const FIT_RISE_PX := 12.0
const FIT_TRACKED_RISE_PX := 107.0
const FACE_SWAP_T := 1.458
const IMPACT_T := 2.5833
const SHAKE_DUR := 0.38
const SHAKE_AMP := 7.0
const GLINT_START_T := 3.375
const GLINT_END_T := 3.958
const DURATION_S := 4.0

var seed_ids: Array = []
var plate_tex: Texture2D = null
var front_tex: Texture2D = null

var pivot: Node2D
var front_spr: Sprite2D
var plate_spr: Sprite2D
var icon_root: Node2D
var icons: Array = [] ## Sprite2D
var _icon_base_mod: Array = []
var glint_band: ColorRect
var glint_host: Control
var _keys: Array = []
var _fx_fired := false
var _dust_frames: Array = []
var _chip_tex: Array = []
var _chip_nodes: Array = []
var _dust_nodes: Array = []


func setup(plate: Texture2D, seeds: Array, wood_front: Texture2D = null) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plate_tex = plate
	front_tex = wood_front
	seed_ids = seeds.duplicate()
	_fx_fired = false
	_load_motion_keys()
	_ensure_stone_fx_frames()
	_clear_kids()

	pivot = Node2D.new()
	pivot.name = "VictorySealPivot"
	add_child(pivot)
	## Pivot at hub center (control center = wheel center when sized to wheel rect).
	var c: Vector2 = size * 0.5
	if size.x < 8.0:
		c = Vector2(SEAL_DRAW * 0.5, SEAL_DRAW * 0.5)
	pivot.position = c

	front_spr = Sprite2D.new()
	front_spr.name = "VictorySealFront"
	front_spr.texture_filter = TEXTURE_FILTER_NEAREST
	front_spr.centered = true
	front_spr.texture = front_tex
	if front_tex != null:
		## Fit whatever atlas size we captured into the 594 disc.
		var fw: float = float(front_tex.get_width())
		var fh: float = float(front_tex.get_height())
		var side: float = maxf(fw, fh)
		if side < 1.0:
			side = SEAL_DRAW
		var fsc: float = SEAL_DRAW / side
		front_spr.scale = Vector2(fsc, fsc)
	front_spr.visible = front_tex != null
	pivot.add_child(front_spr)

	plate_spr = Sprite2D.new()
	plate_spr.name = "VictorySealPlate"
	plate_spr.texture_filter = TEXTURE_FILTER_NEAREST
	plate_spr.centered = true
	plate_spr.texture = plate_tex
	## Plates are authored 297×297 native; always draw at exactly 2× (594).
	plate_spr.scale = Vector2(SEAL_DRAW / SEAL_NATIVE, SEAL_DRAW / SEAL_NATIVE)
	plate_spr.visible = false
	pivot.add_child(plate_spr)

	icon_root = Node2D.new()
	icon_root.name = "VictorySealIcons"
	pivot.add_child(icon_root)
	_build_icons()

	## Clipped additive gold band for the late glint sweep.
	glint_host = Control.new()
	glint_host.name = "VictorySealGlintHost"
	glint_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glint_host.clip_contents = true
	glint_host.size = Vector2(SEAL_DRAW, SEAL_DRAW)
	glint_host.position = Vector2(-SEAL_DRAW * 0.5, -SEAL_DRAW * 0.5)
	glint_host.visible = false
	pivot.add_child(glint_host)
	glint_band = ColorRect.new()
	glint_band.name = "VictorySealGlint"
	glint_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glint_band.color = Color(GLINT.r, GLINT.g, GLINT.b, 0.55)
	glint_band.size = Vector2(90.0, SEAL_DRAW * 1.6)
	glint_band.pivot_offset = glint_band.size * 0.5
	glint_band.rotation = deg_to_rad(-38.0)
	var gmat := CanvasItemMaterial.new()
	gmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glint_band.material = gmat
	glint_host.add_child(glint_band)

	## Start on front face at key 0.
	_show_front(true)
	_show_all_icons(true)
	apply_t(0.0)


func _load_motion_keys() -> void:
	_keys.clear()
	if not FileAccess.file_exists(MOTION_KEYS_PATH):
		push_warning("victory seal motion keys missing: %s" % MOTION_KEYS_PATH)
		return
	var raw: String = FileAccess.get_file_as_string(MOTION_KEYS_PATH)
	var parsed = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var arr: Variant = parsed.get("keys", [])
	if typeof(arr) != TYPE_ARRAY:
		return
	for row in arr:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		_keys.append(row)


func _clear_kids() -> void:
	for c in get_children():
		c.queue_free()
	icons.clear()
	_icon_base_mod.clear()
	_chip_nodes.clear()
	_dust_nodes.clear()
	pivot = null
	front_spr = null
	plate_spr = null
	icon_root = null
	glint_band = null
	glint_host = null


func _build_icons() -> void:
	icons.clear()
	_icon_base_mod.clear()
	var n: int = seed_ids.size()
	if n <= 0:
		return
	for i in n:
		var mid: String = str(seed_ids[i]).strip_edges()
		var spr := Sprite2D.new()
		spr.name = "Relief_%s" % mid
		spr.texture_filter = TEXTURE_FILTER_NEAREST
		spr.centered = true
		spr.texture = _load_relief(mid)
		## Upright — never rotate to the tangent.
		var ang: float = -PI * 0.5 + float(i) * TAU / float(n)
		spr.position = Vector2.from_angle(ang) * RING_R
		spr.modulate = Color(1, 1, 1, 1)
		spr.visible = true
		icon_root.add_child(spr)
		icons.append(spr)
		_icon_base_mod.append(Color(1, 1, 1, 1))


func _load_relief(mid: String) -> Texture2D:
	if mid == "":
		return null
	var path: String = RELIEF_DIR + "relief_%s.png" % mid
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _ensure_stone_fx_frames() -> void:
	_dust_frames.clear()
	_chip_tex.clear()
	for i in 6:
		var dp: String = STONE_FX_DIR + "stone_dust_puff_%d.png" % i
		if ResourceLoader.exists(dp):
			_dust_frames.append(load(dp) as Texture2D)
		var cp: String = STONE_FX_DIR + "stone_chip_%d.png" % i
		if ResourceLoader.exists(cp):
			_chip_tex.append(load(cp) as Texture2D)


func _show_front(front: bool) -> void:
	if front_spr != null:
		front_spr.visible = front and front_spr.texture != null
	if plate_spr != null:
		plate_spr.visible = (not front) and plate_tex != null
		if plate_spr.visible and plate_spr.texture == null and plate_tex != null:
			plate_spr.texture = plate_tex
	## Etchings stay on whichever face is up (shared IconRoot under the pivot).
	if icon_root != null:
		icon_root.visible = true


func _show_all_icons(on: bool) -> void:
	for spr in icons:
		if spr == null or not is_instance_valid(spr):
			continue
		spr.visible = on
		spr.modulate = Color(1, 1, 1, 1.0 if on else 0.0)


## Fit upward (negative) offsets so the hover stays on screen; keep slam overshoot absolute.
func _fit_offset_y(tracked_y: float) -> float:
	if tracked_y >= 0.0:
		return tracked_y
	return tracked_y * (FIT_RISE_PX / FIT_TRACKED_RISE_PX)


func _ease_u(u: float, ease_name: String, trans_name: String) -> float:
	u = clampf(u, 0.0, 1.0)
	var ease_l: String = ease_name.to_lower()
	var trans_l: String = trans_name.to_lower()
	if ease_l == "linear" or ease_l == "" or ease_l == "hold":
		return u
	## Godot-style easing curves for the segment that ends at the key.
	if trans_l == "sine":
		if ease_l.find("in") >= 0 and ease_l.find("out") < 0:
			return 1.0 - cos(u * PI * 0.5)
		if ease_l.find("out") >= 0 and ease_l.find("in") < 0:
			return sin(u * PI * 0.5)
		## in-out
		return 0.5 - 0.5 * cos(u * PI)
	## quad default
	if ease_l.find("in") >= 0 and ease_l.find("out") < 0:
		return u * u
	if ease_l.find("out") >= 0 and ease_l.find("in") < 0:
		return 1.0 - (1.0 - u) * (1.0 - u)
	## in-out quad
	if u < 0.5:
		return 2.0 * u * u
	return 1.0 - pow(-2.0 * u + 2.0, 2.0) / 2.0


func _sample_pose(t: float) -> Dictionary:
	## Defaults match the seated final frame.
	var pose := {
		"offset_x": 0.0,
		"offset_y": 0.0,
		"scale_x": 1.0,
		"scale_y": 1.0,
		"rotation_deg": 0.0,
		"face": "back",
	}
	if _keys.is_empty():
		pose["face"] = "front" if t < FACE_SWAP_T else "back"
		return pose
	if t <= float(_keys[0].get("t", 0.0)):
		return _pose_from_key(_keys[0])
	if t >= float(_keys[_keys.size() - 1].get("t", DURATION_S)):
		return _pose_from_key(_keys[_keys.size() - 1])
	for i in range(1, _keys.size()):
		var a: Dictionary = _keys[i - 1]
		var b: Dictionary = _keys[i]
		var ta: float = float(a.get("t", 0.0))
		var tb: float = float(b.get("t", ta))
		if t > tb:
			continue
		var span: float = maxf(0.0001, tb - ta)
		var u: float = (t - ta) / span
		## Ease listed on the key that ENDS the segment (b).
		u = _ease_u(u, str(b.get("ease", "linear")), str(b.get("trans", "quad")))
		var pa: Dictionary = _pose_from_key(a)
		var pb: Dictionary = _pose_from_key(b)
		pose["offset_x"] = lerpf(float(pa["offset_x"]), float(pb["offset_x"]), u)
		pose["offset_y"] = lerpf(float(pa["offset_y"]), float(pb["offset_y"]), u)
		pose["scale_x"] = lerpf(float(pa["scale_x"]), float(pb["scale_x"]), u)
		pose["scale_y"] = lerpf(float(pa["scale_y"]), float(pb["scale_y"]), u)
		pose["rotation_deg"] = lerpf(float(pa["rotation_deg"]), float(pb["rotation_deg"]), u)
		## Face swaps at the swap key (first edge-on), not mid-lerp.
		pose["face"] = str(pa["face"]) if t < FACE_SWAP_T else "back"
		return pose
	return _pose_from_key(_keys[_keys.size() - 1])


func _pose_from_key(key: Dictionary) -> Dictionary:
	return {
		"offset_x": float(key.get("offset_x", 0.0)),
		"offset_y": _fit_offset_y(float(key.get("offset_y", 0.0))),
		"scale_x": float(key.get("scale_x", 1.0)),
		"scale_y": float(key.get("scale_y", 1.0)),
		"rotation_deg": float(key.get("rotation_deg", 0.0)),
		"face": str(key.get("face", "front")),
	}


## Drive the seal by absolute time (0..4.0). Returns shake offset for callers.
func apply_t(t: float) -> Vector2:
	if pivot == null or not is_instance_valid(pivot):
		return Vector2.ZERO
	var pose: Dictionary = _sample_pose(t)
	var front: bool = str(pose["face"]) == "front"
	_show_front(front)
	_show_all_icons(true)

	var base: Vector2 = size * 0.5
	if size.x < 8.0:
		base = Vector2(SEAL_DRAW * 0.5, SEAL_DRAW * 0.5)
	var shake: Vector2 = _shake_at(t)
	pivot.position = base + Vector2(float(pose["offset_x"]), float(pose["offset_y"])) + shake
	pivot.scale = Vector2(float(pose["scale_x"]), float(pose["scale_y"]))
	pivot.rotation_degrees = float(pose["rotation_deg"])

	if t >= IMPACT_T and not _fx_fired:
		_fx_fired = true
		_spawn_impact_fx()
	_update_impact_fx_fade(t)
	_update_glint(t)
	return shake


func _shake_at(t: float) -> Vector2:
	if t < IMPACT_T or t > IMPACT_T + SHAKE_DUR:
		return Vector2.ZERO
	var u: float = (t - IMPACT_T) / SHAKE_DUR
	var amp: float = SHAKE_AMP * (1.0 - u) * (1.0 - u)
	## Mostly vertical decaying chatter.
	return Vector2(sin(t * 70.0) * amp * 0.22, cos(t * 55.0) * amp)


func _spawn_impact_fx() -> void:
	## Stone dust along the bottom rim — outro-only frames (not shared wood dust).
	var n_dust: int = 5
	for k in n_dust:
		if _dust_frames.is_empty():
			break
		var ang: float = PI * 0.5 + lerpf(-0.75, 0.75, float(k) / float(maxi(n_dust - 1, 1)))
		var at_local: Vector2 = Vector2.from_angle(ang) * (SEAL_DRAW * 0.46)
		var spr := AnimatedSprite2D.new()
		spr.name = "StoneDust_%d" % k
		spr.texture_filter = TEXTURE_FILTER_NEAREST
		spr.centered = true
		spr.z_index = 20
		var frames := SpriteFrames.new()
		frames.add_animation("puff")
		frames.set_animation_speed("puff", 1.0 / 0.09) ## ~0.09s per frame
		frames.set_animation_loop("puff", false)
		for tex in _dust_frames:
			frames.add_frame("puff", tex)
		spr.sprite_frames = frames
		spr.scale = Vector2(3.0, 3.0) ## preview draws dust at 3× nearest
		spr.position = at_local + Vector2(randf_range(-8.0, 8.0), randf_range(-2.0, 6.0))
		spr.flip_h = (k % 2) == 0
		spr.modulate = Color(1, 1, 1, 1)
		pivot.add_child(spr)
		spr.play("puff")
		_dust_nodes.append(spr)

	## Eight stone chips fly outward and fall (~0.7s).
	for i in 8:
		if _chip_tex.is_empty():
			break
		var chip := Sprite2D.new()
		chip.name = "StoneChip_%d" % i
		chip.texture_filter = TEXTURE_FILTER_NEAREST
		chip.centered = true
		chip.z_index = 21
		chip.texture = _chip_tex[i % _chip_tex.size()]
		chip.scale = Vector2(1.0, 1.0) * randf_range(1.6, 2.4)
		var spread: float = lerpf(-0.95, 0.95, float(i) / 7.0)
		var start: Vector2 = Vector2(spread * SEAL_DRAW * 0.42, SEAL_DRAW * 0.42)
		chip.position = start
		chip.set_meta("base", start)
		chip.set_meta("vx", spread * randf_range(90.0, 180.0))
		chip.set_meta("vy", randf_range(-220.0, -90.0))
		chip.set_meta("spin", randf_range(-6.0, 6.0))
		chip.set_meta("t0", IMPACT_T)
		pivot.add_child(chip)
		_chip_nodes.append(chip)


func _update_impact_fx_fade(t: float) -> void:
	if t < IMPACT_T:
		return
	var age: float = t - IMPACT_T
	## Chips: integrate a simple ballistic from impact.
	for chip in _chip_nodes:
		if chip == null or not is_instance_valid(chip):
			continue
		var t0: float = float(chip.get_meta("t0", IMPACT_T))
		var a: float = maxf(0.0, t - t0)
		var vx: float = float(chip.get_meta("vx", 0.0))
		var vy: float = float(chip.get_meta("vy", 0.0))
		var spin: float = float(chip.get_meta("spin", 0.0))
		## Recompute from spawn each sample so scrubbing apply_t stays deterministic.
		var spread_x: float = vx * a
		var fall_y: float = vy * a + 520.0 * a * a * 0.5
		## Spawn local was stored as current position only on first frame — keep base in meta.
		if not chip.has_meta("base"):
			chip.set_meta("base", chip.position)
		var base: Vector2 = chip.get_meta("base")
		chip.position = base + Vector2(spread_x, fall_y)
		chip.rotation = spin * a
		var fade: float = 1.0
		if a >= 0.85:
			fade = 1.0 - clampf((a - 0.85) / 0.50, 0.0, 1.0)
		if a >= 0.70 and fade > 0.001:
			## Gone by ~0.7s for motion; keep a soft fade to 1.35s per preview.
			pass
		if a >= 1.35:
			fade = 0.0
		elif a >= 0.70:
			fade = minf(fade, 1.0 - clampf((a - 0.70) / 0.65, 0.0, 1.0))
		chip.modulate.a = fade
		chip.visible = fade > 0.01

	for dust in _dust_nodes:
		if dust == null or not is_instance_valid(dust):
			continue
		var fade_d: float = 1.0
		if age >= 0.85:
			fade_d = 1.0 - clampf((age - 0.85) / 0.50, 0.0, 1.0)
		dust.modulate.a = fade_d
		dust.visible = fade_d > 0.01


func _update_glint(t: float) -> void:
	if glint_host == null or glint_band == null:
		return
	if t < GLINT_START_T or t > GLINT_END_T:
		glint_host.visible = false
		return
	glint_host.visible = true
	var u: float = clampf((t - GLINT_START_T) / maxf(0.001, GLINT_END_T - GLINT_START_T), 0.0, 1.0)
	## Sweep diagonally across the seal.
	var x0: float = -120.0
	var x1: float = SEAL_DRAW + 40.0
	var x: float = lerpf(x0, x1, u)
	glint_band.position = Vector2(x - glint_band.size.x * 0.5, -SEAL_DRAW * 0.25)
	var pulse: float = sin(u * PI)
	glint_band.color.a = 0.25 + 0.45 * pulse


func icon_global_positions() -> Array:
	var out: Array = []
	for spr in icons:
		if spr == null or not is_instance_valid(spr):
			continue
		out.append(spr.get_global_transform() * Vector2.ZERO)
	return out


func measured_band_radii() -> Dictionary:
	return {
		"inner": BAND_INNER_R,
		"outer": BAND_OUTER_R,
		"ring": RING_R,
	}
