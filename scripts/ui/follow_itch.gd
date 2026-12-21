extends RefCounted
## "Follow on itch to hear when there is more." The line and button on the goodbye screens
## (the thank-you after "I'm done for now", on the first-run, deeper and victory panels).
## The address is "itch_url" in data/playtest-links.json; empty hides the row.

const COPY := preload("res://scripts/player_copy.gd")
const UX := preload("res://scripts/ux_style.gd")
const LINKS_PATH := "res://data/playtest-links.json"


static func url(path: String = LINKS_PATH) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return ""
	var u: String = str((parsed as Dictionary).get("itch_url", "")).strip_edges()
	return u if u.begins_with("https://") else ""


## Opens the page in a new tab (browser) or the default browser (desktop).
static func open(u: String = "") -> void:
	var to: String = u if u != "" else url()
	if to == "":
		return
	if OS.has_feature("web") and ClassDB.class_exists("JavaScriptBridge"):
		JavaScriptBridge.eval("(function(){try{window.open(%s,'_blank','noopener');}catch(e){}})();" % JSON.stringify(to), true)
	else:
		OS.shell_open(to)


## The reminder line and its button, ready to add under a thank-you. `on_open` runs after
## the page is opened (for the playtest numbers). Returns null when there is no address.
static func make_row(width: float, line_color: Color, on_open: Callable = Callable()) -> VBoxContainer:
	if url() == "":
		return null
	var box := VBoxContainer.new()
	box.name = "FollowItch"
	box.add_theme_constant_override("separation", 8)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line := Label.new()
	line.text = COPY.text("playtest.follow.line", "Follow on itch to hear when there is more.")
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_theme_font_size_override("font_size", 16)
	line.add_theme_color_override("font_color", line_color)
	line.custom_minimum_size = Vector2(width, 0)
	box.add_child(line)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	var b := Button.new()
	b.text = COPY.text("playtest.follow.button", "Follow on itch")
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UX.dress_small_button(b, 180)
	## Polish: Follow button on the shared plank (half size for the 32 px row) instead of the dark rounded button.
	const PLANK_CARD := preload("res://scripts/ui/parchment_card.gd")
	PLANK_CARD.dress_button(b, 180.0, false, 15)
	b.custom_minimum_size = Vector2(180, 32)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var sb := b.get_theme_stylebox(state)
		if sb is StyleBoxTexture:
			var hp: String = (sb.texture.resource_path as String).replace(".png", "_half.png")
			if ResourceLoader.exists(hp):
				sb.texture = load(hp) as Texture2D
				sb.texture_margin_left = 8
				sb.texture_margin_right = 8
				sb.texture_margin_top = 8
				sb.texture_margin_bottom = 10
			sb.content_margin_left = 10
			sb.content_margin_right = 10
			sb.content_margin_top = 4
			sb.content_margin_bottom = 6
	b.add_theme_constant_override("outline_size", 0)
	b.pressed.connect(func() -> void:
		open()
		if on_open.is_valid():
			on_open.call()
	)
	row.add_child(b)
	return box
