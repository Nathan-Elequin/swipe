extends Control
## Defeated bosses from completed biomes, stacked left-to-right on the Rest Area stone wall.
## Hover uses Main's standard monster callout capsule (signal), not a plain parchment box.

signal monster_hovered(row: Dictionary, host: Control)
signal monster_unhovered

const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const FONTS := preload("res://scripts/ui/game_fonts.gd")

## Top-left / middle stone wall, under BiomeChain and clear of Nib's talk bar.
const BOX := Rect2(120, 168, 720, 120)
const SLOT := Vector2(88, 96)
const GAP := 10.0
const WHEEL_IDLE := "res://assets/dungeon/anim/wheel/%s_wheel_idle_f0.png"
const CREAM := Color("fff3d6")
const INK := Color("1c120c")

var shown_rows: Array = []


func _ready() -> void:
	name = "DefeatedBossTrophies"
	position = BOX.position
	size = BOX.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 13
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
		var wrap := Control.new()
		wrap.name = "Trophy_%s" % (id if id != "" else str(shown_rows.size()))
		wrap.position = Vector2(x, 8.0)
		wrap.size = SLOT
		wrap.mouse_filter = Control.MOUSE_FILTER_STOP
		wrap.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		wrap.focus_mode = Control.FOCUS_ALL
		var plate := ColorRect.new()
		plate.color = Color("3a2a1c")
		plate.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.add_child(plate)
		var rim := ColorRect.new()
		rim.color = Color("ffd84a")
		rim.position = Vector2(2, 2)
		rim.size = SLOT - Vector2(4, 4)
		rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		## Thin gold rim via modulate on a slightly inset dark face instead.
		rim.visible = false
		wrap.add_child(rim)
		var face := TextureRect.new()
		face.name = "Face"
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.position = Vector2(8, 4)
		face.size = Vector2(72, 72)
		var tex: Texture2D = null
		if row.get("tex") is Texture2D:
			tex = row.get("tex")
		if tex == null and id != "" and ResourceLoader.exists(WHEEL_IDLE % id):
			tex = load(WHEEL_IDLE % id) as Texture2D
		face.texture = tex
		wrap.add_child(face)
		var lab := Label.new()
		lab.text = nm
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lab.add_theme_font_override("font", FONTS.body_semi())
		lab.add_theme_font_size_override("font_size", 12)
		lab.add_theme_color_override("font_color", CREAM)
		lab.add_theme_color_override("font_outline_color", INK)
		lab.add_theme_constant_override("outline_size", 4)
		lab.position = Vector2(0, 76)
		lab.size = Vector2(SLOT.x, 20)
		lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lab.visible = false ## hover callout owns the name
		wrap.add_child(lab)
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
		add_child(wrap)
		x += SLOT.x + GAP
