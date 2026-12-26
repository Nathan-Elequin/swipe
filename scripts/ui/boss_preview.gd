extends Control
## "Who is waiting below": the next dungeon's Bosses, hung over the portal in the rest
## room. Wave 2 Batch D: horizontal rows — boss portrait on the left, ability on the right.
## Fed by main.campaign_next_bosses(); knows nothing about dealing itself.
##
## The whole stack lives in the strip of wall ABOVE the hanging area sign (Nathan F5,
## 2026-12-26: the second card sat on top of the sign). It is never taller than
## MAX_STACK_H: rows are fixed-height boxes that get shorter as more Bosses are named,
## and a rule line that does not fit its box shrinks before it would push the stack down.

const COPY := preload("res://scripts/player_copy.gd")
const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const FONTS := preload("res://scripts/ui/game_fonts.gd")

const WIDTH := 500.0
## Tallest a row may be (one or two Bosses). The portrait is a square of the row height.
const ROW_H := 96.0
const FACE := Vector2(ROW_H, ROW_H)
## Shortest a row may get before the text would be too small to read.
const ROW_H_MIN := 48.0
const ROW_GAP := 4.0
## Heading and "and N more" line heights, used to share out the height.
const HEAD_H := 26.0
const MORE_H := 24.0
## Tallest the whole block may be: from the top of the screen down to just above the
## hanging sign (see rope_exit.BIOME_SIGN and soup_pot.BOSSES_AT).
const MAX_STACK_H := 229.0
## Rule-line text: starts at the card-rules size and may shrink this far to fit its box.
const LINE_PX := 16
const LINE_PX_MIN := 12
const CREAM := Color("f0e6d8")
const TITLE_CREAM := Color("fff3d6")
const TIP_INK := Color("f0e6d8")
const INK := Color("1c120c")
## At most this many Bosses get a full row, so the block still ends above the portal.
## Deep Endless can deal up to 5; the rest go in the "And {n} more Bosses" line.
const MAX_NAMED := 3
const MOUNT_DIR := "res://assets/dungeon/home/"
const WHEEL_IDLE := "res://assets/dungeon/anim/wheel/%s_wheel_idle_f0.png"

var _col: VBoxContainer
var _panel: PanelContainer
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
	## Transparent host — rows hang on the cavern wall, no parchment board.
	var sb := StyleBoxEmpty.new()
	sb.set_content_margin_all(0.0)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.custom_minimum_size = Vector2(WIDTH, 0)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_panel)
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", int(ROW_GAP))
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
	## Who gets a full row is settled first, so the rows can share the height.
	var named: Array = []
	for raw in rows:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = raw
		var nm: String = str(row.get("name", "")).strip_edges()
		if nm == "":
			continue
		if named.size() >= MAX_NAMED:
			shown_more += 1
			continue
		named.append(row)
		shown_rows.append({
			"name": nm,
			"line": str(row.get("line", "")).strip_edges(),
			"id": str(row.get("id", "")).strip_edges(),
		})
	var row_h: float = row_height_for(named.size(), shown_more > 0)
	if area != "":
		var head := _label(COPY.fill("pack.bosses.title", {"area": area}, "Waiting in {area}"), 18, TITLE_CREAM)
		head.name = "Heading"
		head.autowrap_mode = TextServer.AUTOWRAP_OFF
		head.custom_minimum_size = Vector2(40, HEAD_H)
		head.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		head.add_theme_color_override("font_outline_color", INK)
		head.add_theme_constant_override("outline_size", 4)
		_col.add_child(head)
	for i in shown_rows.size():
		var shown: Dictionary = shown_rows[i]
		var src: Dictionary = named[i]
		_col.add_child(_boss_row(str(shown.id), str(shown.name), str(shown.line), src.get("tex", null), row_h))
	if shown_more > 0:
		var key := "pack.bosses.more_one" if shown_more == 1 else "pack.bosses.more_many"
		var fb := "And one more Boss. No telling who." if shown_more == 1 else "And {n} more Bosses. No telling who."
		var more_l := _label(COPY.fill(key, {"n": shown_more}, fb), 16, CREAM)
		more_l.name = "MoreLine"
		more_l.autowrap_mode = TextServer.AUTOWRAP_OFF
		more_l.custom_minimum_size = Vector2(40, MORE_H)
		more_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		more_l.add_theme_color_override("font_outline_color", INK)
		more_l.add_theme_constant_override("outline_size", 4)
		_col.add_child(more_l)


## Row height so heading + n rows (+ the "more" line) never pass MAX_STACK_H.
static func row_height_for(n: int, has_more: bool) -> float:
	if n <= 0:
		return ROW_H
	var left: float = MAX_STACK_H - HEAD_H - ROW_GAP * float(n)
	if has_more:
		left -= MORE_H + ROW_GAP
	return clampf(floorf(left / float(n)), ROW_H_MIN, ROW_H)


## Height of the whole block as built (heading + rows + "more" line).
func stack_height() -> float:
	if _panel == null:
		return 0.0
	return _panel.get_combined_minimum_size().y


## Boss left, ability description right (Wave 2 Batch D horizontal layout).
## The row is exactly row_h tall: the name box and the rule-line box share that height.
func _boss_row(id: String, nm: String, line: String, tex: Variant, row_h: float = ROW_H) -> Control:
	var face_sz := Vector2(row_h, row_h)
	var big: bool = row_h >= 88.0
	var name_h: float = 28.0 if big else 24.0
	var text_w: float = WIDTH - row_h - 12.0
	var wrap := HBoxContainer.new()
	wrap.name = "BossRow_%s" % (id if id != "" else nm)
	wrap.custom_minimum_size = Vector2(WIDTH, row_h)
	wrap.add_theme_constant_override("separation", 12)
	wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	wrap.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	wrap.focus_mode = Control.FOCUS_ALL
	wrap.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var face_host := Control.new()
	face_host.name = "FaceHost"
	face_host.custom_minimum_size = face_sz
	face_host.size = face_sz
	face_host.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	face_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	## Carved wooden-shield mount — distinct from item icons / winged boots.
	var shield := Panel.new()
	shield.name = "Shield"
	shield.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	shield.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color("2a1a10")
	ssb.border_color = Color("c9a45c")
	ssb.set_border_width_all(3)
	ssb.set_corner_radius_all(10)
	shield.add_theme_stylebox_override("panel", ssb)
	face_host.add_child(shield)
	var face := TextureRect.new()
	face.name = "Face"
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inset: float = 8.0 if big else 5.0
	face.position = Vector2(inset, inset)
	face.size = face_sz - Vector2(inset * 2.0, inset * 2.0)
	var face_tex: Texture2D = _mount_tex(id)
	if face_tex == null:
		face_tex = _wheel_idle_tex(id)
	if face_tex == null and tex is Texture2D:
		face_tex = tex
	face.texture = face_tex
	face_host.add_child(face)
	wrap.add_child(face_host)

	var words := VBoxContainer.new()
	words.name = "Words"
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	## Name: one line in a fixed-height box so the row height never depends on the font.
	var name_l := Label.new()
	name_l.name = "BossName"
	name_l.text = nm
	## Locked font rule: boss names use Crimson Pro Bold (card titles), not Nunito.
	FONTS.dress_card_title(name_l, 20 if big else 18)
	name_l.add_theme_color_override("font_color", TITLE_CREAM)
	name_l.add_theme_color_override("font_outline_color", INK)
	name_l.add_theme_constant_override("outline_size", 4)
	name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_box := Control.new()
	name_box.name = "NameBox"
	name_box.custom_minimum_size = Vector2(text_w, name_h)
	name_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_l.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	name_box.add_child(name_l)
	words.add_child(name_box)
	## Rule line: wraps inside its box and shrinks (16 down to 12) before it would
	## overflow; the hover card always has the whole line at full size.
	var abl := FitLabelBox.new()
	abl.name = "BossLine"
	abl.show_frame = false
	abl.padding = 0
	abl.max_font_size = LINE_PX
	abl.min_font_size = LINE_PX_MIN
	abl.max_lines = 6
	abl.font_color = CREAM
	abl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	abl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	abl.custom_minimum_size = Vector2(text_w, maxf(16.0, row_h - name_h))
	abl.size = abl.custom_minimum_size
	abl.set_outline(INK, 4)
	abl.set_plain(line)
	abl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(abl)
	wrap.add_child(words)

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
