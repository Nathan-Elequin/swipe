extends Control
## Editor-only F5 hub notes. Loaded by path from playtest_hub.gd. Never web.
## Data: scripts/dev/f5-test-board.json (Cursor / Spin / Pixel append newest first).
## Staged tests are live Review Reel STOPS, not a second list to keep in sync.

const DATA_PATH := "res://scripts/dev/f5-test-board.json"
const NODE_NAME := "F5TestBoard"

const PLAYLISTS := [
	{
		"chord": "F9",
		"label": "F9  Review Reel",
		"paths": ["res://scripts/dev/review_reel_playlist.gd"],
	},
	{
		"chord": "Ctrl+F9",
		"label": "Ctrl+F9  Will / slices",
		"paths": [
			"res://scripts/dev/review_reel_will_unlock_playlist.gd",
			"res://scripts/dev/review_reel_causal_clarity_playlist.gd",
			"res://scripts/dev/review_reel_slice7_playlist.gd",
			"res://scripts/dev/review_reel_domino_beat_playlist.gd",
			"res://scripts/dev/review_reel_smooth_easing_playlist.gd",
			"res://scripts/dev/review_reel_laws_playlist.gd",
			"res://scripts/dev/review_reel_matchup_playlist.gd",
		],
	},
	{
		"chord": "Ctrl+Shift+F9",
		"label": "Ctrl+Shift+F9  Tutorial reel",
		"paths": ["res://scripts/dev/review_reel_tutorial_playlist.gd"],
	},
]

const KINDS := {
	"outstanding": {"label": "OPEN", "color": Color("ff9d7a")},
	"content": {"label": "NEW", "color": Color("e8c36a")},
	"change": {"label": "CHANGE", "color": Color("7eb6ff")},
	"feel": {"label": "FEEL", "color": Color("5ec8b0")},
	"fix": {"label": "FIX", "color": Color("7dce7a")},
	"copy": {"label": "COPY", "color": Color("e2d4bc")},
	"staged": {"label": "STAGED", "color": Color("b79be8")},
}

const FILTERS := ["all", "outstanding", "content", "change", "feel", "fix", "staged"]

const PANEL_POS := Vector2(28, 132)
const PANEL_SIZE := Vector2(612, 868)
const OAK := Color("1a120c")
const CREAM := Color("ead9b5")
const MUTED := Color("c4b49a")
const GILT := Color("e8c36a")
const INK := Color("100e0c")

var _filter: String = "all"
var _hidden: bool = false
var _panel: PanelContainer
var _scroll_box: VBoxContainer
var _sha_label: Label
var _tab: Button
var _filter_row: HBoxContainer


static func attach(hub: Node) -> Node:
	if hub == null:
		return null
	if not OS.has_feature("editor"):
		return null
	var existing: Node = hub.get_node_or_null(NODE_NAME)
	if existing != null:
		return existing
	var board := new()
	board.name = NODE_NAME
	hub.add_child(board)
	board._build()
	return board


func _build() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 20
	process_mode = Node.PROCESS_MODE_ALWAYS

	_panel = PanelContainer.new()
	_panel.name = "NotesPanel"
	_panel.position = PANEL_POS
	_panel.size = PANEL_SIZE
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(OAK, 0.94)
	sb.border_color = Color("8a693e")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)

	var root := VBoxContainer.new()
	root.name = "Root"
	root.add_theme_constant_override("separation", 8)
	_panel.add_child(root)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	root.add_child(head)
	var title := Label.new()
	title.text = "THIS F5"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_font(title, true, 22, GILT)
	head.add_child(title)
	var hide_btn := Button.new()
	hide_btn.text = "Hide"
	hide_btn.focus_mode = Control.FOCUS_NONE
	hide_btn.custom_minimum_size = Vector2(72, 28)
	_dress_small_btn(hide_btn)
	hide_btn.pressed.connect(_set_hidden.bind(true))
	head.add_child(hide_btn)

	_sha_label = Label.new()
	_sha_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_font(_sha_label, false, 13, MUTED)
	root.add_child(_sha_label)

	var hint := Label.new()
	hint.text = "Dev notes. Not Nib. F9 = staged fights. F12 = mill filter."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_font(hint, false, 13, MUTED)
	root.add_child(hint)

	_filter_row = HBoxContainer.new()
	_filter_row.add_theme_constant_override("separation", 4)
	root.add_child(_filter_row)
	for fid in FILTERS:
		var chip := Button.new()
		chip.name = "Filter_%s" % fid
		chip.text = _filter_label(fid)
		chip.toggle_mode = true
		chip.focus_mode = Control.FOCUS_NONE
		chip.custom_minimum_size = Vector2(0, 26)
		_dress_chip(chip, fid == _filter)
		chip.pressed.connect(_on_filter.bind(fid))
		_filter_row.add_child(chip)

	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_scroll_box = VBoxContainer.new()
	_scroll_box.name = "Rows"
	_scroll_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll_box.add_theme_constant_override("separation", 10)
	scroll.add_child(_scroll_box)

	_tab = Button.new()
	_tab.name = "NotesTab"
	_tab.text = "TEST\nNOTES"
	_tab.position = Vector2(8, 360)
	_tab.size = Vector2(44, 120)
	_tab.focus_mode = Control.FOCUS_NONE
	_tab.visible = false
	_tab.mouse_filter = Control.MOUSE_FILTER_STOP
	_dress_small_btn(_tab)
	_tab.pressed.connect(_set_hidden.bind(false))
	add_child(_tab)

	reload()


func reload() -> void:
	if _sha_label:
		_sha_label.text = "build  %s" % BuildStamp.cached_text()
	_rebuild_rows()


func show_board() -> void:
	visible = true
	reload()
	_apply_hidden()


func hide_board() -> void:
	visible = false


func _set_hidden(on: bool) -> void:
	_hidden = on
	_apply_hidden()


func _apply_hidden() -> void:
	if _panel:
		_panel.visible = not _hidden
	if _tab:
		_tab.visible = _hidden


func _on_filter(fid: String) -> void:
	_filter = fid
	for child in _filter_row.get_children():
		var b := child as Button
		if b == null:
			continue
		var id: String = String(b.name).trim_prefix("Filter_")
		_dress_chip(b, id == _filter)
	_rebuild_rows()


func _rebuild_rows() -> void:
	if _scroll_box == null:
		return
	for child in _scroll_box.get_children():
		child.queue_free()
	var data: Dictionary = _load_json()
	var entries: Array = data.get("entries", [])
	var want_open: bool = _filter == "outstanding" or _filter == "all"
	var want_log: bool = _filter != "staged" and _filter != "outstanding"
	var want_staged: bool = _filter == "all" or _filter == "staged"

	if want_open:
		var open_rows: Array = []
		for raw in entries:
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			var e: Dictionary = raw
			if str(e.get("status", "")) != "outstanding":
				continue
			if _filter == "outstanding" or _kind_ok(str(e.get("kind", "change"))):
				open_rows.append(e)
		if not open_rows.is_empty():
			_scroll_box.add_child(_section_label("OUTSTANDING"))
			for e2 in open_rows:
				_scroll_box.add_child(_entry_card(e2))

	if want_log:
		var by_date: Dictionary = {}
		var dates: Array[String] = []
		for raw2 in entries:
			if typeof(raw2) != TYPE_DICTIONARY:
				continue
			var e3: Dictionary = raw2
			if str(e3.get("status", "in_f5")) == "outstanding":
				continue
			var kind: String = str(e3.get("kind", "change"))
			if not _kind_ok(kind):
				continue
			var d: String = str(e3.get("date", ""))
			if d == "":
				d = "undated"
			if not by_date.has(d):
				by_date[d] = []
				dates.append(d)
			(by_date[d] as Array).append(e3)
		for d2 in dates:
			_scroll_box.add_child(_section_label(d2))
			for e4 in by_date[d2]:
				_scroll_box.add_child(_entry_card(e4))

	if want_staged:
		_scroll_box.add_child(_section_label("STAGED TESTS"))
		for pack in PLAYLISTS:
			var stops: Array = _stops_for(pack)
			if stops.is_empty():
				continue
			var sub := Label.new()
			sub.text = "%s  ·  %d" % [str(pack.get("label", "")), stops.size()]
			sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_font(sub, true, 15, GILT)
			_scroll_box.add_child(sub)
			for stop in stops:
				_scroll_box.add_child(_stop_card(str(pack.get("chord", "F9")), stop))


func _kind_ok(kind: String) -> bool:
	if _filter == "all" or _filter == "outstanding":
		return true
	return kind == _filter


func _section_label(text: String) -> Label:
	var lab := Label.new()
	lab.text = text
	_font(lab, true, 14, GILT)
	return lab


func _entry_card(e: Dictionary) -> Control:
	var kind: String = str(e.get("kind", "change"))
	var meta: Dictionary = KINDS.get(kind, KINDS["change"])
	var wrap := PanelContainer.new()
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var body_sb := StyleBoxFlat.new()
	body_sb.bg_color = Color("24180f")
	body_sb.border_color = meta["color"]
	body_sb.border_width_left = 5
	body_sb.set_corner_radius_all(4)
	body_sb.content_margin_left = 10
	body_sb.content_margin_right = 8
	body_sb.content_margin_top = 6
	body_sb.content_margin_bottom = 8
	wrap.add_theme_stylebox_override("panel", body_sb)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	wrap.add_child(col)
	var top := HBoxContainer.new()
	col.add_child(top)
	var chip := Label.new()
	chip.text = str(meta["label"])
	_font(chip, true, 12, meta["color"])
	top.add_child(chip)
	var title := Label.new()
	title.text = str(e.get("title", ""))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_font(title, true, 16, CREAM)
	top.add_child(title)
	var who := Label.new()
	who.text = str(e.get("agent", ""))
	_font(who, false, 12, MUTED)
	top.add_child(who)
	var bullets: Variant = e.get("bullets", [])
	if typeof(bullets) == TYPE_ARRAY:
		for b in bullets:
			var line := Label.new()
			line.text = "•  %s" % str(b)
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_font(line, false, 14, CREAM)
			col.add_child(line)
	var try_s: String = str(e.get("try", "")).strip_edges()
	if try_s != "":
		var t := Label.new()
		t.text = "Try:  %s" % try_s
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_font(t, false, 13, GILT)
		col.add_child(t)
	return wrap


func _stop_card(chord: String, stop: Dictionary) -> Control:
	var wrap := PanelContainer.new()
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var body_sb := StyleBoxFlat.new()
	body_sb.bg_color = Color("1e1612")
	body_sb.border_color = KINDS["staged"]["color"]
	body_sb.border_width_left = 5
	body_sb.set_corner_radius_all(4)
	body_sb.content_margin_left = 10
	body_sb.content_margin_right = 8
	body_sb.content_margin_top = 5
	body_sb.content_margin_bottom = 6
	wrap.add_theme_stylebox_override("panel", body_sb)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	wrap.add_child(col)
	var title := Label.new()
	title.text = "%s   %s" % [chord, str(stop.get("title", stop.get("id", "")))]
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_font(title, true, 14, CREAM)
	col.add_child(title)
	var look: String = str(stop.get("look", "")).strip_edges()
	if look != "":
		var lab := Label.new()
		lab.text = look
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_font(lab, false, 13, MUTED)
		col.add_child(lab)
	return wrap


func _stops_for(pack: Dictionary) -> Array:
	var out: Array = []
	var paths: Variant = pack.get("paths", [])
	if typeof(paths) != TYPE_ARRAY:
		return out
	for p in paths:
		var path := str(p)
		if not ResourceLoader.exists(path):
			continue
		var scr: Script = load(path) as Script
		if scr == null:
			continue
		var cmap: Dictionary = scr.get_script_constant_map()
		var stops: Variant = cmap.get("STOPS", [])
		if typeof(stops) != TYPE_ARRAY:
			continue
		for s in stops:
			if typeof(s) == TYPE_DICTIONARY:
				out.append(s)
	return out


func _load_json() -> Dictionary:
	if not FileAccess.file_exists(DATA_PATH):
		return {"entries": []}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"entries": []}
	return parsed as Dictionary


func _filter_label(fid: String) -> String:
	match fid:
		"all":
			return "All"
		"outstanding":
			return "Open"
		"content":
			return "New"
		"change":
			return "Change"
		"feel":
			return "Feel"
		"fix":
			return "Fix"
		"staged":
			return "Staged"
		_:
			return fid


func _font(lab: Label, bold: bool, px: int, col: Color) -> void:
	lab.add_theme_font_size_override("font_size", px)
	lab.add_theme_color_override("font_color", col)
	var face: Font = GameFonts.body_bold() if bold else GameFonts.body()
	if face != null:
		lab.add_theme_font_override("font", face)


func _dress_small_btn(b: Button) -> void:
	var n := StyleBoxFlat.new()
	n.bg_color = Color("3a2a1c")
	n.set_corner_radius_all(4)
	n.content_margin_left = 8
	n.content_margin_right = 8
	b.add_theme_stylebox_override("normal", n)
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = Color("52402c")
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_font_size_override("font_size", 13)


func _dress_chip(b: Button, on: bool) -> void:
	var n := StyleBoxFlat.new()
	n.bg_color = Color("3a2616") if on else Color("2a1c14")
	n.border_color = GILT if on else Color("5a4030")
	n.set_border_width_all(1)
	n.set_corner_radius_all(10)
	n.content_margin_left = 8
	n.content_margin_right = 8
	n.content_margin_top = 3
	n.content_margin_bottom = 3
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", n)
	b.add_theme_stylebox_override("pressed", n)
	b.add_theme_color_override("font_color", GILT if on else MUTED)
	b.add_theme_font_size_override("font_size", 12)
	b.set_pressed_no_signal(on)
