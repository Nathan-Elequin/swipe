extends "res://scripts/ui/parchment_card.gd"
## Wave 2 postcard: biome landscape on top, Dungeon Delve Score prominent, Left Behind as
## gray slashed item sprites, Bosses beaten as trophy mounts, Highlights as glowing capsules.
## Copy / Save picture stay. Grandpa's Will clutter and the old footer are gone.

signal copied(text: String)
signal picture_saved(where: String)

const COPY := preload("res://scripts/player_copy.gd")
const RECORD := preload("res://scripts/run_record.gd")
const PICTURE := preload("res://scripts/ui/postcard_picture.gd")
const BESTS := preload("res://scripts/run_bests.gd")
const CARD_SIZE := Vector2(920, 860)

var _btn_copy: Button
var _btn_picture: Button
var _saving: bool = false
var _btn_close: Button
var _rec: Dictionary = {}
var _visual: Control
var _score_lbl: Label
var _left_row: HBoxContainer
var _boss_row: HBoxContainer
var _hi_row: HBoxContainer
var _signoff: Label
var _route: Label


func setup() -> void:
	if _built:
		return
	build_card("PostcardCard", CARD_SIZE)
	_body.visible = false
	_build_visual()
	_btn_copy = add_button("", _on_copy)
	_btn_picture = add_button("", _on_picture)
	_btn_close = add_button("", close_card)


func _build_visual() -> void:
	_visual = VBoxContainer.new()
	_visual.name = "VisualPostcard"
	_visual.add_theme_constant_override("separation", 12)
	_visual.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_visual.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.get_parent().add_child(_visual)
	_body.get_parent().move_child(_visual, _body.get_index())

	var landscape := TextureRect.new()
	landscape.name = "BiomeLandscape"
	landscape.custom_minimum_size = Vector2(820, 220)
	landscape.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	landscape.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	landscape.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	landscape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual.add_child(landscape)
	_visual.set_meta("landscape", landscape)

	_score_lbl = Label.new()
	_score_lbl.name = "DelveScore"
	_score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score_lbl.add_theme_font_size_override("font_size", 36)
	_score_lbl.add_theme_color_override("font_color", Color("6e4a12"))
	_score_lbl.add_theme_color_override("font_outline_color", Color("f4ede3"))
	_score_lbl.add_theme_constant_override("outline_size", 4)
	_visual.add_child(_score_lbl)

	_route = Label.new()
	_route.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_route.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_route.add_theme_font_size_override("font_size", 18)
	_route.add_theme_color_override("font_color", Color("3a2414"))
	_visual.add_child(_route)

	_visual.add_child(_section_label(COPY.text("postcard.left_behind", "Left Behind")))
	_left_row = HBoxContainer.new()
	_left_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_left_row.add_theme_constant_override("separation", 10)
	_visual.add_child(_left_row)

	_visual.add_child(_section_label(COPY.text("postcard.bosses_title", "Bosses beaten")))
	_boss_row = HBoxContainer.new()
	_boss_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_boss_row.add_theme_constant_override("separation", 12)
	_visual.add_child(_boss_row)

	_visual.add_child(_section_label(COPY.text("postcard.highlights", "Highlights")))
	_hi_row = HBoxContainer.new()
	_hi_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_hi_row.add_theme_constant_override("separation", 10)
	_visual.add_child(_hi_row)

	_signoff = Label.new()
	_signoff.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_signoff.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_signoff.add_theme_font_size_override("font_size", 20)
	_signoff.add_theme_color_override("font_color", Color("5a3a22"))
	_visual.add_child(_signoff)


func _section_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", Color("8a6a3a"))
	return l


func open_postcard(rec: Dictionary) -> void:
	setup()
	if rec.is_empty():
		return
	_rec = rec
	_title.text = RECORD.title(rec)
	_fill_visual(rec)
	set_foot(str(rec.get("when", "")))
	_btn_copy.text = COPY.text("postcard.copy", "Copy to share")
	_btn_picture.text = COPY.text("postcard.picture", "Save picture")
	_btn_close.text = COPY.text("postcard.close", "Close")
	show_card()


func _fill_visual(rec: Dictionary) -> void:
	var landscape: TextureRect = _visual.get_meta("landscape") as TextureRect
	var slug := _biome_slug(rec)
	var splash_path := "res://assets/ui/biome_splash/bg_%s.png" % slug
	if ResourceLoader.exists(splash_path):
		landscape.texture = load(splash_path) as Texture2D
	_score_lbl.text = RECORD.score_line(rec)
	_score_lbl.tooltip_text = RECORD.score_breakdown(rec)
	var rows: Array[String] = RECORD.lines(rec)
	_route.text = rows[0] if not rows.is_empty() else ""
	if rows.size() > 1 and rows[1].find("Beaten") >= 0:
		_route.text += "\n" + rows[1]
	_signoff.text = COPY.text("postcard.signoff", "Missing you already. Come back soon.")
	_fill_left_behind(rec)
	_fill_bosses(rec)
	_fill_highlights(rec)


func _biome_slug(rec: Dictionary) -> String:
	var area: String = str(rec.get("area", "")).to_lower()
	for slug in ["verdant", "crystal", "ashen", "cinder", "shadow"]:
		if area.find(slug) >= 0:
			return slug
	var start: String = str(rec.get("start", "")).to_lower()
	for slug2 in ["verdant", "crystal", "ashen", "cinder", "shadow"]:
		if start.find(slug2) >= 0:
			return slug2
	return "verdant"


func _clear_row(row: HBoxContainer) -> void:
	for c in row.get_children():
		row.remove_child(c)
		c.queue_free()


func _fill_left_behind(rec: Dictionary) -> void:
	_clear_row(_left_row)
	if RECORD.came_home(rec):
		var none := Label.new()
		none.text = "—"
		none.add_theme_color_override("font_color", Color("8a6a3a"))
		_left_row.add_child(none)
		return
	var items: Array = rec.get("items", []) if typeof(rec.get("items", null)) == TYPE_ARRAY else []
	var n: int = mini(items.size(), 8)
	for i in n:
		var cell := Control.new()
		cell.custom_minimum_size = Vector2(56, 56)
		var icon := ColorRect.new()
		icon.color = Color(0.45, 0.42, 0.4, 0.85)
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(icon)
		var slash := ColorRect.new()
		slash.color = Color(0.7, 0.15, 0.12, 0.95)
		slash.rotation = deg_to_rad(-35)
		slash.position = Vector2(6, 24)
		slash.size = Vector2(48, 4)
		slash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(slash)
		cell.tooltip_text = str(items[i])
		_left_row.add_child(cell)
	if items.is_empty():
		var empty := Label.new()
		empty.text = "—"
		empty.add_theme_color_override("font_color", Color("8a6a3a"))
		_left_row.add_child(empty)


func _fill_bosses(rec: Dictionary) -> void:
	_clear_row(_boss_row)
	var bosses: Array = rec.get("bosses", []) if typeof(rec.get("bosses", null)) == TYPE_ARRAY else []
	if bosses.is_empty():
		var empty := Label.new()
		empty.text = "—"
		empty.add_theme_color_override("font_color", Color("8a6a3a"))
		_boss_row.add_child(empty)
		return
	for i in mini(bosses.size(), 6):
		var mount := Panel.new()
		mount.custom_minimum_size = Vector2(64, 64)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("2a1c14")
		sb.border_color = Color("e8c36a")
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(6)
		mount.add_theme_stylebox_override("panel", sb)
		mount.tooltip_text = str(bosses[i])
		var lab := Label.new()
		lab.text = str(bosses[i]).left(1).to_upper()
		lab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lab.add_theme_font_size_override("font_size", 22)
		lab.add_theme_color_override("font_color", Color("e8c36a"))
		lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mount.add_child(lab)
		_boss_row.add_child(mount)


func _fill_highlights(rec: Dictionary) -> void:
	_clear_row(_hi_row)
	var caps: Array = []
	var mt: String = RECORD.moment_text(str(rec.get("moment", "")))
	if mt != "":
		caps.append(mt)
	var best: String = BESTS.postcard_line(rec.get("bests", []))
	if best != "":
		caps.append(best)
	if caps.is_empty():
		var empty := Label.new()
		empty.text = "—"
		empty.add_theme_color_override("font_color", Color("8a6a3a"))
		_hi_row.add_child(empty)
		return
	for text in caps:
		var pill := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.91, 0.76, 0.42, 0.22)
		sb.border_color = Color("e8c36a")
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(999)
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		sb.content_margin_top = 8
		sb.content_margin_bottom = 8
		pill.add_theme_stylebox_override("panel", sb)
		pill.tooltip_text = str(text)
		var lab := Label.new()
		lab.text = str(text)
		lab.add_theme_font_size_override("font_size", 16)
		lab.add_theme_color_override("font_color", Color("fff6df"))
		lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.add_child(lab)
		_hi_row.add_child(pill)


## The score line, underlined, with how it adds up as its hover text.
static func score_hint(rec: Dictionary) -> String:
	var how: String = COPY.text("postcard.score.how", "How it adds up:") + "\n" + RECORD.score_breakdown(rec)
	how = how.replace("\"", "'").replace("]", ")").replace("[", "(")
	return "[hint=\"%s\"][u]%s[/u][/hint]" % [how, RECORD.score_line(rec)]


func share_text() -> String:
	return RECORD.share_text(_rec)


func _on_copy() -> void:
	var text: String = share_text()
	put_on_clipboard(text)
	_btn_copy.text = COPY.text("postcard.copied", "Copied!")
	copied.emit(text)


func _on_picture() -> void:
	if _saving or _rec.is_empty():
		return
	_saving = true
	var img: Image = await PICTURE.render(self, _rec)
	var where: String = PICTURE.save(img)
	_saving = false
	if where == "":
		_btn_picture.text = COPY.text("postcard.picture.failed", "Could not save it")
		return
	if OS.has_feature("web"):
		_btn_picture.text = COPY.text("postcard.picture.downloaded", "Saved to downloads")
	else:
		_btn_picture.text = COPY.text("postcard.picture.saved", "Saved to Pictures")
	picture_saved.emit(where)


## Works in the desktop build and in a browser tab (where the page must do the copy).
static func put_on_clipboard(text: String) -> void:
	DisplayServer.clipboard_set(text)
	if OS.has_feature("web") and ClassDB.class_exists("JavaScriptBridge"):
		var lit: String = JSON.stringify(text)
		JavaScriptBridge.eval("(function(t){try{if(navigator.clipboard&&navigator.clipboard.writeText){navigator.clipboard.writeText(t);return;}}catch(e){}try{var a=document.createElement('textarea');a.value=t;a.style.position='fixed';a.style.opacity='0';document.body.appendChild(a);a.select();document.execCommand('copy');document.body.removeChild(a);}catch(e){}})(%s);" % lit, true)
