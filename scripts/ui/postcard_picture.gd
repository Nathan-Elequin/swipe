extends RefCounted
## The outing postcard as a picture: dark-oak & brass keepsake frame, panoramic biome
## vista, gold score plaque, core route/score lines, and the playtest address along the
## bottom. Silly flavor (wish-you-were-here / sign-off) is tabled — not drawn.
## Drawn off screen in a SubViewport and saved as a PNG (download in browser, Pictures
## on desktop). Stand-in look from existing art; a painted postcard is briefed separately.

const COPY := preload("res://scripts/player_copy.gd")
const RECORD := preload("res://scripts/run_record.gd")
const WILL := preload("res://scripts/will_tally.gd")
const HAUL := preload("res://scripts/haul_score.gd")

const SIZE := Vector2i(1200, 630)
const LOGO_PATH := "res://assets/dungeon/title/logo.png"
const FONT_TITLE := "res://assets/ui/fonts/Nunito-Bold.ttf"
const FONT_BODY := "res://assets/ui/fonts/Nunito-Regular.ttf"
const FONT_EXTRA := "res://assets/ui/fonts/Nunito-ExtraBold.ttf"
const OAK := Color("24180f")
const OAK_DEEP := Color("1a120c")
const BRASS := Color("c9a45c")
const GOLD := Color("ffd84a")
const CREAM := Color("f4ede3")
const MAX_LINES := 6


## The file name a saved picture gets, e.g. spinheritance-postcard-2026-12-20-1830.png.
static func file_name(dt: Dictionary) -> String:
	return "spinheritance-postcard-%04d-%02d-%02d-%02d%02d.png" % [
		int(dt.get("year", 0)), int(dt.get("month", 0)), int(dt.get("day", 0)),
		int(dt.get("hour", 0)), int(dt.get("minute", 0)),
	]


## The postcard lines that fit on the picture: core route + score only (no sign-off).
static func picture_lines(rec: Dictionary) -> Array[String]:
	var rows: Array[String] = RECORD.lines(rec)
	if rows.size() <= MAX_LINES:
		return rows
	var out: Array[String] = []
	for i in MAX_LINES:
		out.append(rows[i])
	return out


## True when a line is silly / tabled flavor (sign-off, wish-you-were-here).
static func is_flavor_line(text: String) -> bool:
	var t: String = text.strip_edges().to_lower()
	if t == "":
		return false
	if t.find("wish you were here") >= 0:
		return true
	if t.find("missing you already") >= 0:
		return true
	if t.find("come back soon") >= 0:
		return true
	return false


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


static func _biome_slug(rec: Dictionary) -> String:
	var area: String = str(rec.get("area", "")).to_lower()
	for slug in ["verdant", "crystal", "ashen", "cinder", "shadow"]:
		if area.find(slug) >= 0:
			return slug
	var start: String = str(rec.get("start", "")).to_lower()
	for slug2 in ["verdant", "crystal", "ashen", "cinder", "shadow"]:
		if start.find(slug2) >= 0:
			return slug2
	return "verdant"


static func _build(root: Control, rec: Dictionary) -> void:
	## Dark-oak ground.
	var ground := ColorRect.new()
	ground.color = OAK
	ground.size = Vector2(SIZE)
	root.add_child(ground)

	## Brass outer rim.
	var frame := Panel.new()
	frame.position = Vector2(18, 18)
	frame.size = Vector2(SIZE.x - 36, SIZE.y - 36)
	var frame_sb := StyleBoxFlat.new()
	frame_sb.bg_color = OAK_DEEP
	frame_sb.border_color = BRASS
	frame_sb.set_border_width_all(5)
	frame_sb.set_corner_radius_all(8)
	frame.add_theme_stylebox_override("panel", frame_sb)
	root.add_child(frame)

	## Panoramic biome vista across the top half.
	var slug := _biome_slug(rec)
	var splash_path := "res://assets/ui/biome_splash/bg_%s.png" % slug
	var vista := TextureRect.new()
	vista.name = "BiomeVista"
	vista.position = Vector2(36, 36)
	vista.size = Vector2(SIZE.x - 72, 280)
	vista.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vista.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	vista.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists(splash_path):
		vista.texture = load(splash_path)
	root.add_child(vista)

	## Gold score plaque centered on the vista seam.
	var n: int = WILL.total(rec) if WILL.has(rec) else HAUL.total(rec)
	var plaque := PanelContainer.new()
	plaque.name = "ScorePlaque"
	plaque.position = Vector2((SIZE.x - 360) * 0.5, 260)
	plaque.size = Vector2(360, 100)
	var plaque_sb := StyleBoxFlat.new()
	plaque_sb.bg_color = Color("2a1c14f5")
	plaque_sb.border_color = GOLD
	plaque_sb.set_border_width_all(4)
	plaque_sb.set_corner_radius_all(12)
	plaque_sb.content_margin_left = 16
	plaque_sb.content_margin_right = 16
	plaque_sb.content_margin_top = 10
	plaque_sb.content_margin_bottom = 10
	plaque.add_theme_stylebox_override("panel", plaque_sb)
	root.add_child(plaque)
	var score_col := VBoxContainer.new()
	score_col.add_theme_constant_override("separation", 2)
	plaque.add_child(score_col)
	var cap_line: String = RECORD.score_line(rec)
	var cap_cut: int = cap_line.find(":")
	var cap_text: String = cap_line.substr(0, cap_cut).strip_edges() if cap_cut > 0 else COPY.text("postcard.score", "Haul score: {n}").split(":")[0].strip_edges()
	score_col.add_child(_label(cap_text, FONT_TITLE, 18, CREAM))
	score_col.add_child(_label(str(n), FONT_EXTRA, 44, GOLD))

	## Game name (logo or Spinheritance).
	if ResourceLoader.exists(LOGO_PATH):
		var logo := TextureRect.new()
		logo.texture = load(LOGO_PATH)
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		logo.position = Vector2(40, 44)
		logo.size = Vector2(200, 56)
		root.add_child(logo)
	else:
		var name_lbl := _label(COPY.text("postcard.picture.name", "Spinheritance"), FONT_TITLE, 28, GOLD)
		name_lbl.position = Vector2(40, 48)
		name_lbl.size = Vector2(280, 40)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		root.add_child(name_lbl)

	## Core lines under the plaque (no flavor).
	var body_lines: Array[String] = []
	for row in picture_lines(rec):
		if is_flavor_line(row):
			continue
		body_lines.append(row)
	var body := _label("\n".join(PackedStringArray(body_lines)), FONT_BODY, 20, CREAM)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.position = Vector2(56, 380)
	body.size = Vector2(SIZE.x - 112, 160)
	root.add_child(body)

	## Where to find the game, along the bottom.
	var addr := _label(COPY.text("postcard.picture.address", "nathan-elequin.itch.io/spinheritance-playtest"), FONT_BODY, 22, GOLD)
	addr.position = Vector2(0, 560)
	addr.size = Vector2(SIZE.x, 40)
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
