extends Control
## Batch 5 Visual Picker Option A — Carved Wooden-Shield Boss Wall Mounts.
## Defeated bosses from this outing stack left-to-right on carved wooden-shield mounts
## along the Rest Area stone wall: the shield placard only, no box and no nameplate
## (Wave 3 Batch 4). Hover uses Main's standard dark-oak monster callout (signal).

signal monster_hovered(row: Dictionary, host: Control)
signal monster_unhovered

## Top-left stone wall, right under the compass rail and above the HP / Moves board.
const BOX := Rect2(120, 136, 584, 80)
## Wave 3 Batch 4 (#29): a mount is the carved shield placard and nothing else. The art
## is 128x160 and already holds the Boss on its shield, so it is drawn at half size with
## no box behind it and no name under it (the hover card names the Boss).
const SLOT := Vector2(64, 80)
const GAP := 8.0
const MOUNT_DIR := "res://assets/dungeon/home/"
const MOUNT_PATH := "res://assets/dungeon/home/boss_trophy_mount_%s.png"
const PLATE_PATH := "res://assets/dungeon/home/boss_trophy_mount_plate.png"
const WHEEL_IDLE := "res://assets/dungeon/anim/wheel/%s_wheel_idle_f0.png"

var shown_rows: Array = []
var _shown_sig: String = ""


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
	## The room redraws often: the same mounts are left hanging, so the one under the
	## mouse keeps its pop-up.
	var ids: Array = []
	for raw in rows:
		if typeof(raw) == TYPE_DICTIONARY:
			ids.append("%s|%s" % [str((raw as Dictionary).get("id", "")), str((raw as Dictionary).get("name", ""))])
	var sig: String = ",".join(ids)
	if visible and sig == _shown_sig and get_child_count() > 0:
		return
	_shown_sig = sig
	for c in get_children():
		remove_child(c)
		c.queue_free()
	shown_rows = []
	if rows.is_empty():
		visible = false
		return
	visible = true
	var named := 0
	for raw in rows:
		if typeof(raw) == TYPE_DICTIONARY and str((raw as Dictionary).get("name", "")).strip_edges() != "":
			named += 1
	## One row, always clear of the ladder: a long outing's mounts sit closer together.
	var pitch: float = SLOT.x + GAP
	if named > 1:
		pitch = minf(pitch, (BOX.size.x - SLOT.x) / float(named - 1))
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
		x += pitch


func mount_count() -> int:
	return shown_rows.size()


func mount_ids_left_to_right() -> Array:
	var out: Array = []
	for r in shown_rows:
		out.append(str(r.get("id", "")))
	return out


func _make_mount(id: String, _nm: String, row: Dictionary, x: float) -> Control:
	var wrap := Control.new()
	wrap.name = "Trophy_%s" % (id if id != "" else str(shown_rows.size()))
	wrap.position = Vector2(x, 0.0)
	wrap.size = SLOT
	wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	wrap.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	wrap.focus_mode = Control.FOCUS_ALL
	wrap.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wrap.set_meta("boss_id", id)

	## The shield placard: the staged boss_trophy_mount_<id>.png when there is one.
	var placard := TextureRect.new()
	placard.name = "ShieldPlacard"
	placard.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	placard.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	placard.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	placard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placard.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var carved: Texture2D = _carved_tex(id)
	placard.texture = carved if carved != null else _plate_tex()
	wrap.add_child(placard)
	wrap.set_meta("carved", carved != null)
	if carved == null:
		## No carved mount drawn yet for this Boss: its own picture on the blank shield.
		var face_tex: Texture2D = _face_tex(id, row.get("tex", null))
		if face_tex != null:
			var face := TextureRect.new()
			face.name = "Face"
			face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			face.mouse_filter = Control.MOUSE_FILTER_IGNORE
			face.position = Vector2(12, 12)
			face.size = Vector2(SLOT.x - 24.0, SLOT.x - 24.0)
			face.texture = face_tex
			wrap.add_child(face)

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


func _carved_tex(id: String) -> Texture2D:
	if id == "":
		return null
	var carved := MOUNT_PATH % id
	if ResourceLoader.exists(carved):
		return load(carved) as Texture2D
	return null


func _plate_tex() -> Texture2D:
	if ResourceLoader.exists(PLATE_PATH):
		return load(PLATE_PATH) as Texture2D
	return null


func _face_tex(id: String, fallback: Variant) -> Texture2D:
	if id != "" and ResourceLoader.exists(WHEEL_IDLE % id):
		return load(WHEEL_IDLE % id) as Texture2D
	if fallback is Texture2D:
		return fallback
	return null
