extends Control
## "Who is waiting below": the next dungeon's Bosses, hung over the portal in the rest
## room. Wooden shield trophy mounts on the stone wall (Wave 1.5). Hover a mount for
## name + ability. Fed by main.campaign_next_bosses(); knows nothing about dealing itself.

const COPY := preload("res://scripts/player_copy.gd")
const KIT := preload("res://scripts/cabin/cabin_kit.gd")

const WIDTH := 400.0
const MOUNT := Vector2(128, 160)
const MOUNT_GAP := 8.0
const SPRITE_2X := Vector2(128, 128)
const CREAM := Color("f0e6d8")
const TITLE_CREAM := Color("fff3d6")
const TIP_INK := Color("f0e6d8")
## At most this many Bosses get a full mount, so the row still ends above the portal.
## Deep Endless can deal up to 5; the rest go in the "And {n} more Bosses" line.
const MAX_NAMED := 3
const MOUNT_DIR := "res://assets/dungeon/home/"
const WHEEL_IDLE := "res://assets/dungeon/anim/wheel/%s_wheel_idle_f0.png"

var _col: VBoxContainer
var _panel: PanelContainer
var _row: HBoxContainer
var _tip: FitLabelBox
## What is on screen, for tests: [{name, line}] plus the count of unknown rows.
var shown_rows: Array = []
var shown_more: int = 0
var shown_area: String = ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_build()


func _build() -> void:
	if _panel != null:
		return
	_panel = PanelContainer.new()
	## Transparent host — mounts hang on the cavern wall, no parchment board.
	var sb := StyleBoxEmpty.new()
	sb.set_content_margin_all(0.0)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.custom_minimum_size = Vector2(WIDTH, 0)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_panel)
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 6)
	_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_col)
	_tip = FitLabelBox.new()
	_tip.name = "BossMountTip"
	_tip.visible = false
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.z_index = 20
	_tip.grow_to_text = true
	_tip.grow_tall = true
	_tip.max_width = 360
	_tip.padding = 8
	_tip.show_frame = true
	_tip.frame_texture = KIT.load_tex("ui/tooltip_parchment_9.png")
	_tip.patch_margin_left = 32
	_tip.patch_margin_right = 32
	_tip.patch_margin_top = 16
	_tip.patch_margin_bottom = 16
	_tip.font_color = TIP_INK
	add_child(_tip)


## rows: [{id, name, line, tex: Texture2D or null}]. more: Bosses that
## will be there but cannot be named yet. Hides itself when there is nothing to say.
func show_bosses(area: String, rows: Array, more: int = 0) -> void:
	_build()
	for c in _col.get_children():
		_col.remove_child(c)
		c.queue_free()
	_hide_tip()
	shown_rows = []
	shown_more = maxi(0, more)
	shown_area = area
	if rows.is_empty() and shown_more <= 0:
		visible = false
		return
	visible = true
	if area != "":
		var head := _label(COPY.fill("pack.bosses.title", {"area": area}, "Waiting in {area}"), 18, TITLE_CREAM)
		_col.add_child(head)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", int(MOUNT_GAP))
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col.add_child(_row)
	for raw in rows:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = raw
		var nm: String = str(row.get("name", "")).strip_edges()
		if nm == "":
			continue
		if shown_rows.size() >= MAX_NAMED:
			shown_more += 1
			continue
		var line: String = str(row.get("line", "")).strip_edges()
		var id: String = str(row.get("id", "")).strip_edges()
		shown_rows.append({"name": nm, "line": line, "id": id})
		_row.add_child(_boss_mount(id, nm, line, row.get("tex", null)))
	if shown_more > 0:
		var key := "pack.bosses.more_one" if shown_more == 1 else "pack.bosses.more_many"
		var fb := "And one more Boss. No telling who." if shown_more == 1 else "And {n} more Bosses. No telling who."
		_col.add_child(_label(COPY.fill(key, {"n": shown_more}, fb), 16, CREAM))


func _boss_mount(id: String, nm: String, line: String, tex: Variant) -> Control:
	var wrap := Control.new()
	wrap.custom_minimum_size = MOUNT
	wrap.size = MOUNT
	wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	wrap.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	wrap.focus_mode = Control.FOCUS_ALL
	wrap.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wrap.name = "BossMount_%s" % (id if id != "" else nm)

	var composed: Texture2D = _mount_tex(id)
	var mount := TextureRect.new()
	mount.name = "Plate"
	mount.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mount.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mount.stretch_mode = TextureRect.STRETCH_SCALE
	mount.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mount.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if composed != null:
		mount.texture = composed
		wrap.add_child(mount)
		_wire_hover(wrap, nm, line)
		return wrap
	## Blank plate + live wheel idle (or portrait) at 2× Nearest.
	var plate: Texture2D = KIT.load_tex("boss_trophy_mount_plate.png")
	mount.texture = plate
	var face := TextureRect.new()
	face.name = "Face"
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.size = SPRITE_2X
	## Optical center of the shield well (slightly above mid).
	face.position = Vector2((MOUNT.x - SPRITE_2X.x) * 0.5, 12.0)
	var face_tex: Texture2D = _wheel_idle_tex(id)
	if face_tex == null and tex is Texture2D:
		face_tex = tex
	face.texture = face_tex
	wrap.add_child(mount)
	wrap.add_child(face)
	_wire_hover(wrap, nm, line)
	return wrap


func _wire_hover(wrap: Control, nm: String, line: String) -> void:
	var tip_text := nm if line == "" else "%s\n%s" % [nm, line]
	wrap.mouse_entered.connect(func() -> void:
		_show_tip(tip_text, wrap)
	)
	wrap.mouse_exited.connect(func() -> void:
		if not wrap.has_focus():
			_hide_tip()
	)
	wrap.focus_entered.connect(func() -> void:
		_show_tip(tip_text, wrap)
	)
	wrap.focus_exited.connect(func() -> void:
		if not wrap.get_global_rect().has_point(wrap.get_global_mouse_position()):
			_hide_tip()
	)


func _show_tip(plain: String, host: Control) -> void:
	if _tip == null or host == null or plain.strip_edges() == "":
		return
	_tip.set_plain(plain)
	if _tip.has_method("fit"):
		_tip.fit()
	var tip_sz: Vector2 = _tip.size
	if tip_sz.x <= 1.0 or tip_sz.y <= 1.0:
		tip_sz = Vector2(280, 64)
	var g: Rect2 = host.get_global_rect()
	var x: float = g.position.x + g.size.x * 0.5 - tip_sz.x * 0.5
	x = clampf(x, 8.0, 1680.0 - tip_sz.x - 8.0)
	var y: float = g.position.y - tip_sz.y - 8.0
	if y < 8.0:
		y = g.end.y + 8.0
	_tip.global_position = Vector2(x, y)
	_tip.visible = true


func _hide_tip() -> void:
	if _tip:
		_tip.visible = false


func _mount_tex(id: String) -> Texture2D:
	if id == "":
		return null
	var path := MOUNT_DIR + "boss_trophy_mount_%s.png" % id
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _wheel_idle_tex(id: String) -> Texture2D:
	if id == "":
		return null
	var path := WHEEL_IDLE % id
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _label(text: String, px: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(40, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
