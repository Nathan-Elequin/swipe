extends Control
## The rules card: one page on how a fight works, plus the keyword list.
## Opened from the "?" beside the Log button or from "How to play" in the pause menu.
## It pauses the game while open and puts it back the way it found it.
##
## Every line here must be true of the game. New text has fallbacks in code under
## rules.* keys, so it can be reworded in the copy file without touching this script.
##
## B1-46 (Dec 2026): shorter basics with keyword icons; Keywords split into Core /
## Items / Monsters (A→Z inside each), plus a pure A→Z toggle; token words
## (Marble, Curse, Toll, …) glow and preview the real card on hover.

signal closed

const COPY := preload("res://scripts/player_copy.gd")
const KEYWORD_DEFS := preload("res://scripts/keyword_defs.gd")
const SCREEN_FADE := preload("res://scripts/fx/screen_fade.gd")
## The shared pop-up look: paper in a wooden frame, plank buttons.
const PARCHMENT := preload("res://scripts/ui/parchment_card.gd")
const UX := preload("res://scripts/ux_style.gd")
const DUNGEON_ART := preload("res://scripts/dungeon_art.gd")
const KEYWORD_TIP := preload("res://scripts/keyword_tip.gd")

const CARD_SIZE := Vector2(940.0, 836.0)
const PARCH := Color("e9dcc0")
const PARCH_EDGE := Color("5a4a32")
const INK := Color("3a2414")
const INK_SOFT := Color("6b5334")

## Category colors (icons + headers).
const CAT_CORE := Color("8a5a18")
const CAT_ITEMS := Color("2a6a6a")
const CAT_MONSTERS := Color("6a2a5a")
const CAT_AZ := Color("3a2414")
const TOKEN_GLOW := Color("c9a227")

## Keyword id → real catalog card for the glowing token capsule hover.
const TOKEN_CARDS := {
	"marble": {"kind": "item", "id": "marble"},
	"toll": {"kind": "item", "id": "toll"},
	"curse": {"kind": "item", "id": "exhaustion"},
	"hex": {"kind": "item", "id": "hex"},
	"rust": {"kind": "item", "id": "rust"},
	"exhaustion": {"kind": "item", "id": "exhaustion"},
	"bounty": {"kind": "item", "id": "bounty"},
	"bear_trap": {"kind": "monster", "id": "bear_trap"},
}

## [copy key, fallback]. Cut ~half vs the old page; keyword words get icons at paint time.
const BASICS: Array = [
	["rules.spin", "Spin the wheel. Fight who it lands on."],
	["rules.items", "Use items freely. Used items Discard unless Keep."],
	["rules.done", "Done: take the hit. Block soaks Attack."],
	["rules.block", "Block clears on your next Spin."],
	["rules.leave", "After a monster Attacks, it is Defeated and leaves."],
	["rules.next_spin", "A Defeat Spins again right away."],
	["rules.moves", "4 Moves. A Move steps to a Neighbor (no Spin)."],
	["rules.keep", "Kept items return after your next Spin."],
	["rules.hand", "Your hand holds 10 items."],
	["rules.undo", "Undo undoes this turn's items until a Defeat."],
	["rules.loot", "Entering monsters bring loot."],
	["rules.hover", "Hover anything to read it."],
	["rules.home", "Climb home: keep your hand."],
	["rules.deeper", "Go deeper: hand goes in the soup. Lantern stays."],
	["rules.fall", "Fall: lose your hand."],
]

var _dim: ColorRect
var _panel: PanelContainer
var _title: Label
var _body: RichTextLabel
var _scroll: ScrollContainer
var _tab_basics: Button
var _tab_keywords: Button
var _btn_close: Button
var _kw_filters: HBoxContainer
var _btn_cat_core: Button
var _btn_cat_items: Button
var _btn_cat_monsters: Button
var _btn_cat_az: Button
var _page: String = "basics"
## keywords filter: "core" | "items" | "monsters" | "az" (default shows all three cats).
var _kw_mode: String = "cats"
## The house rule of the area you are in ("" when there is none): shown first.
var house_rule: String = ""
var _was_paused: bool = false
var _built: bool = false
## True from the moment it is asked to close until the close tween hides it.
var _closing: bool = false
var _kw_tip: PanelContainer
var _token_preview: PanelContainer
var _art: Node = null


static func basics_lines() -> Array[String]:
	var out: Array[String] = []
	for row in BASICS:
		var line: String = COPY.text(str(row[0]), str(row[1])).strip_edges()
		if line != "":
			out.append(line)
	return out


## [[title, body, id], ...] for every keyword players are shown, A to Z.
static func keyword_rows() -> Array:
	var rows: Array = []
	for id in KEYWORD_DEFS.all_ids():
		if not KEYWORD_DEFS.player_shows(id):
			continue
		var body: String = KEYWORD_DEFS.def_of(id).strip_edges()
		if body == "":
			continue
		rows.append([KEYWORD_DEFS.title_of(id), body, str(id)])
	rows.sort_custom(func(a, b) -> bool: return str(a[0]).naturalnocasecmp_to(str(b[0])) < 0)
	return rows


static func keyword_category(id: String) -> String:
	return KEYWORD_DEFS.category_of(id)


func setup() -> void:
	if _built:
		return
	_built = true
	name = "RulesCard"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 300
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_art = DUNGEON_ART.new()
	if _art.has_method("setup"):
		_art.setup()

	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.62)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.gui_input.connect(_on_dim_input)
	add_child(_dim)

	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", PARCHMENT.paper_style())
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = CARD_SIZE
	_panel.offset_left = -CARD_SIZE.x * 0.5
	_panel.offset_right = CARD_SIZE.x * 0.5
	_panel.offset_top = -CARD_SIZE.y * 0.5
	_panel.offset_bottom = CARD_SIZE.y * 0.5
	add_child(_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	_panel.add_child(col)

	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 34)
	## Polish: pop-up title in EB Garamond SemiBold.
	const TITLE_FONT := "res://assets/ui/fonts/eb_garamond/EBGaramond-SemiBold.ttf"
	if ResourceLoader.exists(TITLE_FONT):
		_title.add_theme_font_override("font", load(TITLE_FONT) as Font)
	_title.add_theme_color_override("font_color", INK)
	col.add_child(_title)

	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 12)
	col.add_child(tabs)
	_tab_basics = _make_button()
	_tab_basics.pressed.connect(show_page.bind("basics"))
	tabs.add_child(_tab_basics)
	_tab_keywords = _make_button()
	_tab_keywords.pressed.connect(show_page.bind("keywords"))
	tabs.add_child(_tab_keywords)

	_kw_filters = HBoxContainer.new()
	_kw_filters.alignment = BoxContainer.ALIGNMENT_CENTER
	_kw_filters.add_theme_constant_override("separation", 8)
	_kw_filters.visible = false
	col.add_child(_kw_filters)
	_btn_cat_core = _make_filter_button(COPY.text("rules.kw.core", "Core"), CAT_CORE)
	_btn_cat_core.pressed.connect(_set_kw_mode.bind("core"))
	_kw_filters.add_child(_btn_cat_core)
	_btn_cat_items = _make_filter_button(COPY.text("rules.kw.items", "Items"), CAT_ITEMS)
	_btn_cat_items.pressed.connect(_set_kw_mode.bind("items"))
	_kw_filters.add_child(_btn_cat_items)
	_btn_cat_monsters = _make_filter_button(COPY.text("rules.kw.monsters", "Monsters"), CAT_MONSTERS)
	_btn_cat_monsters.pressed.connect(_set_kw_mode.bind("monsters"))
	_kw_filters.add_child(_btn_cat_monsters)
	_btn_cat_az = _make_filter_button(COPY.text("rules.kw.az", "A→Z"), CAT_AZ)
	_btn_cat_az.pressed.connect(_set_kw_mode.bind("az"))
	_kw_filters.add_child(_btn_cat_az)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_scroll)

	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.fit_content = true
	_body.scroll_active = false
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.mouse_filter = Control.MOUSE_FILTER_PASS
	_body.meta_underlined = false
	_body.add_theme_font_size_override("normal_font_size", 22)
	_body.add_theme_font_size_override("bold_font_size", 22)
	_body.add_theme_color_override("default_color", INK)
	_body.add_theme_constant_override("line_separation", 6)
	_body.meta_hover_started.connect(_on_meta_hover)
	_body.meta_hover_ended.connect(_on_meta_unhover)
	_scroll.add_child(_body)

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(foot)
	_btn_close = _make_button()
	_btn_close.pressed.connect(close_card)
	foot.add_child(_btn_close)

	_kw_tip = KEYWORD_TIP.new()
	add_child(_kw_tip)
	if _kw_tip.has_method("setup"):
		_kw_tip.setup()

	_token_preview = _build_token_preview()
	add_child(_token_preview)


func _make_button() -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	## The tab you are on is disabled: the plank shows pressed in.
	PARCHMENT.dress_button(b, 200.0)
	return b


func _make_filter_button(label: String, tint: Color) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.text = label
	PARCHMENT.dress_button(b, 140.0)
	b.add_theme_color_override("font_color", tint)
	b.add_theme_color_override("font_hover_color", tint.lightened(0.15))
	b.add_theme_color_override("font_pressed_color", tint.darkened(0.1))
	return b


func _build_token_preview() -> PanelContainer:
	var p := PanelContainer.new()
	p.name = "TokenCardPreview"
	p.visible = false
	p.z_index = 320
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.custom_minimum_size = Vector2(220, 280)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("f4ead2")
	style.border_color = TOKEN_GLOW
	style.set_border_width_all(3)
	style.set_corner_radius_all(6)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	p.add_child(col)
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(96, 96)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(icon)
	var title := Label.new()
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", INK)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(title)
	var body := RichTextLabel.new()
	body.name = "Body"
	body.bbcode_enabled = true
	body.fit_content = true
	body.scroll_active = false
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_font_size_override("normal_font_size", 16)
	body.add_theme_color_override("default_color", INK_SOFT)
	body.custom_minimum_size = Vector2(196, 0)
	col.add_child(body)
	return p


func is_open() -> bool:
	return visible and not _closing


func page() -> String:
	return _page


func body_text() -> String:
	return _body.get_parsed_text() if _body != null else ""


func kw_mode() -> String:
	return _kw_mode


func open_card(start_page: String = "basics") -> void:
	setup()
	if visible and not _closing:
		return
	if not _closing:
		_was_paused = get_tree().paused
	_closing = false
	get_tree().paused = true
	visible = true
	move_to_front()
	show_page(start_page)
	SCREEN_FADE.pop_open(self, self, _panel)


func close_card() -> void:
	if not visible or _closing:
		return
	_closing = true
	_hide_token_preview()
	if _kw_tip != null and _kw_tip.has_method("hide_def"):
		_kw_tip.set("_pinned", false)
		_kw_tip.hide_def()
	SCREEN_FADE.pop_close(self, self, _panel, func() -> void:
		_closing = false
	)
	get_tree().paused = _was_paused
	closed.emit()


func _set_kw_mode(mode: String) -> void:
	## Clicking the active filter again returns to all three categories.
	if _kw_mode == mode:
		_kw_mode = "cats"
	else:
		_kw_mode = mode
	if _page == "keywords":
		show_page("keywords")


func show_page(which: String) -> void:
	_page = "keywords" if which == "keywords" else "basics"
	_title.text = COPY.text("rules.title", "How a fight works") if _page == "basics" else COPY.text("rules.keywords_title", "Keywords")
	_tab_basics.text = COPY.text("rules.tab_basics", "The basics")
	_tab_keywords.text = COPY.text("rules.tab_keywords", "Keywords")
	_btn_close.text = COPY.text("rules.close", "Close")
	## The tab you are on is the one you cannot press.
	_tab_basics.disabled = _page == "basics"
	_tab_keywords.disabled = _page == "keywords"
	_kw_filters.visible = _page == "keywords"
	_sync_filter_buttons()
	_hide_token_preview()
	var soft: String = INK_SOFT.to_html(false)
	var out: PackedStringArray = []
	if _page == "basics":
		if house_rule.strip_edges() != "":
			out.append("[b]%s[/b]  %s" % [COPY.text("rules.house_rule", "Here:"), house_rule])
		var n := 1
		for ln in basics_lines():
			out.append("[color=#%s]%d.[/color]  %s" % [soft, n, _paint_line(ln)])
			n += 1
	else:
		out.append_array(_keywords_bbcode(soft))
	_body.text = "\n".join(out)
	_scroll.scroll_vertical = 0


func _sync_filter_buttons() -> void:
	if _btn_cat_core == null:
		return
	## Default "cats" = all three categories shown; individual filters narrow; az is pure A→Z.
	_btn_cat_core.disabled = _kw_mode == "core"
	_btn_cat_items.disabled = _kw_mode == "items"
	_btn_cat_monsters.disabled = _kw_mode == "monsters"
	_btn_cat_az.disabled = _kw_mode == "az"
	## Clicking a disabled-looking active filter again returns to all cats.
	if _kw_mode == "cats":
		_btn_cat_core.disabled = false
		_btn_cat_items.disabled = false
		_btn_cat_monsters.disabled = false
		_btn_cat_az.disabled = false


func _keywords_bbcode(soft: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var rows: Array = keyword_rows()
	if _kw_mode == "az":
		for row in rows:
			out.append(_keyword_line(str(row[2]), str(row[0]), str(row[1]), soft))
		return out
	## Grouped by category (default + single-cat filters). Each group is A→Z.
	var order: Array[String] = ["core", "items", "monsters"]
	if _kw_mode in order:
		order = [_kw_mode]
	var labels := {
		"core": COPY.text("rules.kw.core", "Core"),
		"items": COPY.text("rules.kw.items", "Items"),
		"monsters": COPY.text("rules.kw.monsters", "Monsters"),
	}
	var colors := {
		"core": CAT_CORE.to_html(false),
		"items": CAT_ITEMS.to_html(false),
		"monsters": CAT_MONSTERS.to_html(false),
	}
	for cat in order:
		var bucket: Array = []
		for row in rows:
			if keyword_category(str(row[2])) == cat:
				bucket.append(row)
		if bucket.is_empty():
			continue
		out.append("[color=#%s][b]%s[/b][/color]" % [colors[cat], labels[cat]])
		for row in bucket:
			out.append(_keyword_line(str(row[2]), str(row[0]), str(row[1]), soft))
		out.append("")
	return out


func _keyword_line(id: String, title: String, body: String, soft: String) -> String:
	var icon: String = KEYWORD_DEFS.icon_path(id)
	var head: String = title
	if ResourceLoader.exists(icon) and (load(icon) as Texture2D) != null:
		head = "[img=22x22 valign=center,center]%s[/img] %s" % [icon, title]
	if TOKEN_CARDS.has(id):
		## Glowing capsule around token words — hover shows the real card.
		var glow: String = TOKEN_GLOW.to_html(false)
		head = "[bgcolor=#%s40][url=token:%s][color=#%s][b]%s[/b][/color][/url][/bgcolor]" % [
			glow, id, glow, head
		]
	else:
		head = "[url=kw:%s][b]%s[/b][/url]" % [id, head]
	return "%s  [color=#%s]%s[/color]" % [head, soft, body]


func _paint_line(plain: String) -> String:
	## Colored inline keyword icons for fast scanning on the basics page.
	return UX.paint(plain, true)


func _on_meta_hover(meta: Variant) -> void:
	var raw: String = str(meta)
	if raw.begins_with("token:"):
		var kid: String = raw.trim_prefix("token:").strip_edges().to_lower()
		_show_token_preview(kid)
		return
	if raw.begins_with("kw:"):
		var kid2: String = raw.trim_prefix("kw:").strip_edges().to_lower()
		if _kw_tip != null and _kw_tip.has_method("show_def_hover"):
			_kw_tip.show_def_hover(KEYWORD_DEFS.def_of(kid2), _body, kid2, "rules")


func _on_meta_unhover(_meta: Variant) -> void:
	_hide_token_preview()
	if _kw_tip != null and _kw_tip.has_method("hide_def"):
		_kw_tip.hide_def()


func _show_token_preview(kid: String) -> void:
	if _token_preview == null or not TOKEN_CARDS.has(kid):
		return
	var spec: Dictionary = TOKEN_CARDS[kid]
	var card_id: String = str(spec.get("id", ""))
	var kind: String = str(spec.get("kind", "item"))
	## Children were added without a named VBox — find by name walk.
	var icon: TextureRect = null
	var title: Label = null
	var body: RichTextLabel = null
	for c in _token_preview.get_children():
		if c is VBoxContainer:
			for ch in c.get_children():
				if ch.name == "Icon":
					icon = ch
				elif ch.name == "Title":
					title = ch
				elif ch.name == "Body":
					body = ch
	var cat: Dictionary = _catalog_row(kind, card_id)
	var shown_name: String = str(cat.get("name", KEYWORD_DEFS.title_of(kid)))
	var ability: String = str(cat.get("ability", KEYWORD_DEFS.def_of(kid)))
	if title != null:
		title.text = shown_name
	if body != null:
		body.text = ability
	if icon != null and _art != null:
		var tex: Texture2D = null
		if kind == "monster" and _art.has_method("monster_still"):
			tex = _art.monster_still(card_id)
		elif _art.has_method("item_tex"):
			tex = _art.item_tex(card_id)
		if tex == null:
			## Fallback: keyword card icon.
			var path: String = KEYWORD_DEFS.card_icon_path(kid)
			if ResourceLoader.exists(path):
				tex = load(path) as Texture2D
		icon.texture = tex
	## Place beside the panel, clamped on screen.
	var view: Vector2 = get_viewport_rect().size
	var pref := Vector2(_panel.global_position.x + _panel.size.x + 12.0, _panel.global_position.y + 80.0)
	if pref.x + 220.0 > view.x:
		pref.x = _panel.global_position.x - 232.0
	_token_preview.global_position = pref
	_token_preview.visible = true
	## Soft glow pulse.
	_token_preview.modulate = Color(1.15, 1.08, 0.85, 1.0)
	var tw := create_tween()
	tw.tween_property(_token_preview, "modulate", Color.WHITE, 0.25)


func _hide_token_preview() -> void:
	if _token_preview != null:
		_token_preview.visible = false


func _catalog_row(kind: String, card_id: String) -> Dictionary:
	var path := "res://data/catalog.json"
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var key: String = "monsters" if kind == "monster" else "items"
	for row in (parsed as Dictionary).get(key, []):
		if typeof(row) == TYPE_DICTIONARY and str(row.get("id", "")) == card_id:
			return row
	return {}


func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		close_card()


func _input(event: InputEvent) -> void:
	if not visible or _closing:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_card()
