extends RefCounted
## The outing postcard as a picture: the game's logo, the postcard's own lines on
## parchment over the title backdrop, and the playtest address along the bottom, so a
## shared picture tells people where to find the game. Drawn off screen in a SubViewport
## and saved as a PNG (a download in the browser, the Pictures folder on desktop).
## Stand-in look built from existing art; a painted postcard is briefed separately.

const COPY := preload("res://scripts/player_copy.gd")
const RECORD := preload("res://scripts/run_record.gd")

const SIZE := Vector2i(1200, 630)
const BG_PATH := "res://assets/ui/mj_v2/title/bg_title.png"
const LOGO_PATH := "res://assets/dungeon/title/logo.png"
const FONT_TITLE := "res://assets/ui/fonts/eb_garamond/EBGaramond-SemiBold.ttf"
const FONT_BODY := "res://assets/ui/fonts/open_sans/OpenSans-Regular.ttf"
const PARCH := Color("e9dcc0")
const PARCH_EDGE := Color("5a3d22")
const INK := Color("3a2414")
const GOLD := Color("e8c36a")
const MAX_LINES := 7


## The file name a saved picture gets, e.g. spinheritance-postcard-2026-12-20-1830.png.
static func file_name(dt: Dictionary) -> String:
	return "spinheritance-postcard-%04d-%02d-%02d-%02d%02d.png" % [
		int(dt.get("year", 0)), int(dt.get("month", 0)), int(dt.get("day", 0)),
		int(dt.get("hour", 0)), int(dt.get("minute", 0)),
	]


## The postcard lines that fit on the picture: the first MAX_LINES - 1 and the parting word.
static func picture_lines(rec: Dictionary) -> Array[String]:
	var rows: Array[String] = RECORD.lines(rec)
	if rows.size() <= MAX_LINES:
		return rows
	var out: Array[String] = []
	for i in MAX_LINES - 1:
		out.append(rows[i])
	out.append(rows[rows.size() - 1])
	return out


## Draws the picture. Returns null where nothing can be drawn (a headless run).
static func render(host: Node, rec: Dictionary) -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	var vp := SubViewport.new()
	vp.name = "PostcardPicture"
	vp.size = SIZE
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.add_child(vp)
	var root := Control.new()
	root.size = Vector2(SIZE)
	vp.add_child(root)
	_build(root, rec)
	## Two frames: one to lay out the labels, one to draw them.
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	vp.queue_free()
	return img


## Saves the picture. Returns where it went ("" when it could not be saved).
static func save(img: Image) -> String:
	if img == null or img.is_empty():
		return ""
	var fname: String = file_name(Time.get_datetime_dict_from_system())
	if OS.has_feature("web") and ClassDB.class_exists("JavaScriptBridge"):
		JavaScriptBridge.download_buffer(img.save_png_to_buffer(), fname, "image/png")
		return fname
	var dir: String = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if dir == "" or not DirAccess.dir_exists_absolute(dir):
		dir = OS.get_user_data_dir()
	var path: String = dir.path_join(fname)
	return path if img.save_png(path) == OK else ""


static func _font(path: String) -> Font:
	return load(path) as Font if ResourceLoader.exists(path) else null


static func _build(root: Control, rec: Dictionary) -> void:
	var bg := TextureRect.new()
	if ResourceLoader.exists(BG_PATH):
		bg.texture = load(BG_PATH)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.size = Vector2(SIZE)
	root.add_child(bg)
	var dim := ColorRect.new()
	dim.color = Color(0.043, 0.035, 0.031, 0.55)
	dim.size = Vector2(SIZE)
	root.add_child(dim)

	## The game's name across the top: the logo, or the name in gold if it is missing.
	if ResourceLoader.exists(LOGO_PATH):
		var logo := TextureRect.new()
		logo.texture = load(LOGO_PATH)
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		logo.position = Vector2(330, 14)
		logo.size = Vector2(540, 120)
		root.add_child(logo)
	else:
		var name_lbl := _label(COPY.text("postcard.picture.name", "Spinheritance"), FONT_TITLE, 56, GOLD)
		name_lbl.position = Vector2(0, 30)
		name_lbl.size = Vector2(SIZE.x, 80)
		root.add_child(name_lbl)

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PARCH
	sb.border_color = PARCH_EDGE
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(110, 140)
	panel.size = Vector2(980, 400)
	panel.custom_minimum_size = Vector2(980, 400)
	panel.clip_contents = true
	root.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	col.add_child(_label(RECORD.title(rec), FONT_TITLE, 34, INK))
	var body := _label("\n".join(PackedStringArray(picture_lines(rec))), FONT_BODY, 19, INK)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(930, 0)
	col.add_child(body)

	## Where to find the game, along the bottom.
	var addr := _label(COPY.text("postcard.picture.address", "nathan-elequin.itch.io/spinheritance-playtest"), FONT_BODY, 26, GOLD)
	addr.position = Vector2(0, 560)
	addr.size = Vector2(SIZE.x, 50)
	root.add_child(addr)


static func _label(text: String, font_path: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var f: Font = _font(font_path)
	if f != null:
		l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
