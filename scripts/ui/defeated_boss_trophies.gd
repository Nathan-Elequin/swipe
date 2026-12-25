extends Control
## Batch 5 Visual Picker Option A — Carved Wooden-Shield Boss Wall Mounts.
## Defeated bosses from this outing stack left-to-right on carved wooden-shield mounts
## along the Rest Area stone wall. Crisp Nearest-filtered boss pixel sprites + Crimson Pro
## Bold nameplates. Hover uses Main's standard dark-oak monster callout (signal).

signal monster_hovered(row: Dictionary, host: Control)
signal monster_unhovered

const FONTS := preload("res://scripts/ui/game_fonts.gd")

## Top-left / middle stone wall, under BiomeChain and clear of Nib's talk bar.
const BOX := Rect2(120, 152, 780, 148)
const SLOT := Vector2(104, 128)
const GAP := 12.0
const FACE := Vector2(80, 80)
const MOUNT_DIR := "res://assets/dungeon/home/"
const MOUNT_PATH := "res://assets/dungeon/home/boss_trophy_mount_%s.png"
const PLATE_PATH := "res://assets/dungeon/home/boss_trophy_mount_plate.png"
const WHEEL_IDLE := "res://assets/dungeon/anim/wheel/%s_wheel_idle_f0.png"
const CREAM := Color("fff3d6")
const INK := Color("1c120c")
const OAK := Color("3a2414")
const OAK_DEEP := Color("2a1a10")
const BRASS := Color("c9a45c")
const BRASS_DIM := Color("8a693e")

var shown_rows: Array = []


func _ready() -> void:
	name = "DefeatedBossTrophies"
	position = BOX.position
	size = BOX.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	## Above biome_chain (12) and clear of soup — carved mounts stay readable on stone.
	z_index = 16
	visible = false


## rows: [{id, name, line, tex, hp, atk, rank}] left-to-right accumulate order.
func show_trophies(rows: Array) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	shown_rows = []
	if rows.is_empty():
		visible = false
		return
	visible = true
	var x := 0.0
	for raw in rows:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = raw
		var id: String = str(row.get("id", "")).strip_edges()
		var nm: String = str(row.get("name", "")).strip_edges()
		if nm == "":
			continue
		shown_rows.append(row)
		var wrap := _make_mount(id, nm, row, x)
		add_child(wrap)
		x += SLOT.x + GAP


func mount_count() -> int:
	return shown_rows.size()


func mount_ids_left_to_right() -> Array:
	var out: Array = []
	for r in shown_rows:
		out.append(str(r.get("id", "")))
	return out


func _make_mount(id: String, nm: String, row: Dictionary, x: float) -> Control:
	var wrap := Control.new()
	wrap.name = "Trophy_%s" % (id if id != "" else str(shown_rows.size()))
	wrap.position = Vector2(x, 0.0)
	wrap.size = SLOT
	wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	wrap.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	wrap.focus_mode = Control.FOCUS_ALL
	wrap.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wrap.set_meta("boss_id", id)

	## Carved wooden shield backplate (dark oak + brass rim).
	var shield := Panel.new()
	shield.name = "Shield"
	shield.position = Vector2(4, 0)
	shield.size = Vector2(SLOT.x - 8, FACE.y + 12)
	shield.add_theme_stylebox_override("panel", _shield_style())
	shield.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(shield)

	## Prefer staged boss_trophy_mount_<id>.png; else blank plate + wheel idle; else row tex.
	var face := TextureRect.new()
	face.name = "Face"
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.position = Vector2((SLOT.x - FACE.x) * 0.5, 6)
	face.size = FACE
	face.texture = _mount_tex(id, row.get("tex", null))
	wrap.add_child(face)

	## Crimson Pro Bold nameplate under the shield.
	var plate := Panel.new()
	plate.name = "Nameplate"
	plate.position = Vector2(2, FACE.y + 14)
	plate.size = Vector2(SLOT.x - 4, 28)
	plate.add_theme_stylebox_override("panel", _nameplate_style())
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(plate)

	var lab := Label.new()
	lab.name = "Name"
	lab.text = nm
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	lab.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	## Locked font rule: boss names use Crimson Pro Bold (card titles), not Nunito.
	FONTS.dress_card_title(lab, 13)
	lab.add_theme_color_override("font_color", CREAM)
	lab.add_theme_color_override("font_outline_color", INK)
	lab.add_theme_constant_override("outline_size", 3)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(lab)

	wrap.mouse_entered.connect(func() -> void:
		monster_hovered.emit(row, wrap)
	)
	wrap.mouse_exited.connect(func() -> void:
		if not wrap.has_focus():
			monster_unhovered.emit()
	)
	wrap.focus_entered.connect(func() -> void:
		monster_hovered.emit(row, wrap)
	)
	wrap.focus_exited.connect(func() -> void:
		if not wrap.get_global_rect().has_point(wrap.get_global_mouse_position()):
			monster_unhovered.emit()
	)
	return wrap


func _shield_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = OAK
	sb.border_color = BRASS
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0.02, 0.01, 0.0, 0.45)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 2)
	return sb


func _nameplate_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = OAK_DEEP
	sb.border_color = BRASS_DIM
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	return sb


func _mount_tex(id: String, fallback: Variant) -> Texture2D:
	if id != "":
		var carved := MOUNT_PATH % id
		if ResourceLoader.exists(carved):
			return load(carved) as Texture2D
	if fallback is Texture2D:
		## Composite: blank plate behind wheel idle when no carved mount exists.
		var plate: Texture2D = null
		if ResourceLoader.exists(PLATE_PATH):
			plate = load(PLATE_PATH) as Texture2D
		var idle: Texture2D = null
		if id != "" and ResourceLoader.exists(WHEEL_IDLE % id):
			idle = load(WHEEL_IDLE % id) as Texture2D
		if idle != null:
			return idle
		if plate != null:
			return plate
		return fallback
	if id != "" and ResourceLoader.exists(WHEEL_IDLE % id):
		return load(WHEEL_IDLE % id) as Texture2D
	if ResourceLoader.exists(PLATE_PATH):
		return load(PLATE_PATH) as Texture2D
	return null
