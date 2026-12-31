extends Control
## End-of-dungeon victory seal face (own node — not baked into the wheel atlas).
## Plate is 297 native drawn at 2× (594). Relief icons are 48×48 at 1× on the flat stone band.

const SEAL_NATIVE := 297.0
const SEAL_DRAW := 594.0
const RING_R := 221.0
const BAND_INNER_R := 178.0
const BAND_OUTER_R := 262.0
const ICON_BOX := 48.0
const GLINT := Color("FFD678")
const RELIEF_DIR := "res://assets/ui/wheel/victory_seal/relief/"

var seed_ids: Array = []
var plate_tex: Texture2D = null
var front_tex: Texture2D = null

var flip_root: Node2D
var front_spr: Sprite2D
var plate_spr: Sprite2D
var icon_root: Node2D
var icons: Array = [] ## Sprite2D
var _icon_base_mod: Array = []


func setup(plate: Texture2D, seeds: Array, wood_front: Texture2D = null) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plate_tex = plate
	front_tex = wood_front
	seed_ids = seeds.duplicate()
	_clear_kids()
	flip_root = Node2D.new()
	flip_root.name = "VictorySealFlip"
	add_child(flip_root)
	## Pivot at hub center (control center).
	var c: Vector2 = size * 0.5
	if size.x < 8.0:
		c = Vector2(SEAL_DRAW * 0.5, SEAL_DRAW * 0.5)
	flip_root.position = c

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
	flip_root.add_child(front_spr)

	plate_spr = Sprite2D.new()
	plate_spr.name = "VictorySealPlate"
	plate_spr.texture_filter = TEXTURE_FILTER_NEAREST
	plate_spr.centered = true
	plate_spr.texture = plate_tex
	## Plates are authored 297×297 native; always draw at exactly 2× (594).
	## Do not trust get_width() before the importer finishes — hard-scale from native.
	plate_spr.scale = Vector2(SEAL_DRAW / SEAL_NATIVE, SEAL_DRAW / SEAL_NATIVE)
	plate_spr.visible = false
	flip_root.add_child(plate_spr)

	icon_root = Node2D.new()
	icon_root.name = "VictorySealIcons"
	flip_root.add_child(icon_root)
	_build_icons()
	## Start closed front face.
	flip_root.scale = Vector2(1.0, 1.0)
	_show_front(true)


func _clear_kids() -> void:
	for c in get_children():
		c.queue_free()
	icons.clear()
	_icon_base_mod.clear()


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
		spr.modulate = Color(1, 1, 1, 0)
		spr.visible = false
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


func _show_front(front: bool) -> void:
	if front_spr != null:
		front_spr.visible = front and front_spr.texture != null
	if plate_spr != null:
		## Plate must show whenever we are on the seal side, even if texture
		## load reported null size earlier — scale is hard-set to 2×.
		plate_spr.visible = (not front) and plate_tex != null
		if plate_spr.visible and plate_spr.texture == null and plate_tex != null:
			plate_spr.texture = plate_tex
	if icon_root != null:
		icon_root.visible = not front
	## Once the seal face is open, drop the wood-atlas hold so empty seats
	## cannot peek through any transparent plate pixels.
	var host = get_parent()
	if host != null and not front and host.has_method("clear_wood_atlas_hold"):
		## Only clear after the open completes (caller drives via apply_t).
		pass


## Drive the seal by absolute time (0..2.20). Returns grind offset for shake callers.
func apply_t(t: float) -> Vector2:
	## Hold 0–0.10: front intact.
	if t < 0.10:
		_show_front(true)
		flip_root.scale = Vector2(1.0, 1.0)
		flip_root.position.y = size.y * 0.5
		_hide_all_icons()
		return Vector2.ZERO
	## Flip closed 0.10–0.25 (scale.x 1→0, SINE IN).
	if t < 0.25:
		var u: float = clampf((t - 0.10) / 0.15, 0.0, 1.0)
		u = sin(u * PI * 0.5) ## ease-in sine via half-sine? use 1-cos
		u = 1.0 - cos(u * PI * 0.5)
		_show_front(true)
		flip_root.scale = Vector2(lerpf(1.0, 0.0, u), 1.0)
		_hide_all_icons()
		return Vector2.ZERO
	## Seal opens 0.25–0.40 (scale.x 0→1, SINE OUT).
	if t < 0.40:
		var u2: float = clampf((t - 0.25) / 0.15, 0.0, 1.0)
		u2 = sin(u2 * PI * 0.5)
		_show_front(false)
		flip_root.scale = Vector2(lerpf(0.0, 1.0, u2), 1.0)
		_hide_all_icons()
		return Vector2.ZERO
	## Icons 0.40–0.94 then hold to 1.54.
	flip_root.scale = Vector2(1.0, 1.0)
	_show_front(false)
	_apply_icons(t)
	## Grind 1.54–2.20: slide down off the bottom.
	if t >= 1.54:
		var gu: float = clampf((t - 1.54) / 0.66, 0.0, 1.0)
		## Ease-in drop.
		gu = gu * gu
		var drop: float = lerpf(0.0, SEAL_DRAW + 80.0, gu)
		## Small shake while grinding.
		var shake := Vector2(sin(t * 55.0) * 2.5, cos(t * 41.0) * 1.5) * (1.0 - gu)
		flip_root.position = Vector2(size.x * 0.5, size.y * 0.5 + drop) + shake
		return shake
	flip_root.position = Vector2(size.x * 0.5, size.y * 0.5)
	return Vector2.ZERO


func _hide_all_icons() -> void:
	for spr in icons:
		if spr != null and is_instance_valid(spr):
			spr.visible = false
			spr.modulate = Color(1, 1, 1, 0)


func _apply_icons(t: float) -> void:
	var n: int = icons.size()
	for i in n:
		var appear: float = 0.40 + float(i) * 0.06
		var spr: Sprite2D = icons[i]
		if spr == null or not is_instance_valid(spr):
			continue
		if t < appear:
			spr.visible = false
			spr.modulate = Color(1, 1, 1, 0)
			continue
		spr.visible = true
		var age: float = t - appear
		## Faint gold glint ~0.12s then settle.
		var glint_u: float = 0.0
		if age < 0.12:
			glint_u = 1.0 - (age / 0.12)
		var base := Color(1, 1, 1, 1)
		spr.modulate = base.lerp(GLINT, glint_u * 0.55)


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
