extends Control
## The rules card: a right-side quick-reference drawer with the basics and the keyword list.
## Opened from the "?" beside the Log button or from "How to play" in the pause menu.
## It pauses the game while open and puts it back the way it found it. The fight stays
## visible to the left, under a soft dim.
##
## Every line here must be true of the game. New text has fallbacks in code under
## rules.* keys, so it can be reworded in the copy file without touching this script.
##
## B1-46 (Dec 2026): shorter basics with keyword icons; Keywords split into Core /
## Items / Monsters (A→Z inside each), plus a pure A→Z toggle; token words
## (Marble, Curse, Toll, …) preview the real card on hover.

signal closed

const COPY := preload("res://scripts/player_copy.gd")
const KEYWORD_DEFS := preload("res://scripts/keyword_defs.gd")
const UX := preload("res://scripts/ux_style.gd")
const DUNGEON_ART := preload("res://scripts/dungeon_art.gd")
const KEYWORD_TIP := preload("res://scripts/keyword_tip.gd")
## The shared pop-up look: paper in a wooden frame, plank buttons.
const PARCHMENT := preload("res://scripts/ui/parchment_card.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const LEG := preload("res://scripts/ui/text_legibility.gd")
const JUICE_UI := preload("res://scripts/fx/juice_ui.gd")

const DRAWER_W := 420.0
const DRAWER_MARGIN_Y := 20.0
const DRAWER_SLIDE_S := 0.18
const DIM_ALPHA := 0.28
## Tighter than the pop-up default so the text column is not squeezed by the wood frame.
const DRAWER_PAD := 36
const TOKEN_PREVIEW_W := 240.0

const PARCH := Color("e9dcc0")
const BRASS := Color("a8843a")
const INK := Color("3a2414")
const INK_SOFT := Color("5a3a22")

## Category colors (accent borders + headers).
const CAT_CORE := Color("8a5a18")
const CAT_ITEMS := Color("2a6a6a")
const CAT_MONSTERS := Color("6a2a5a")
const CAT_AZ := Color("3a2414")
const TOKEN_GLOW := Color("c9a227")

## Keyword id → real catalog card for the token chip hover.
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

## Tiny resolution-order card at the top of The basics (Dec 28: 3 Laws of the Wheel).
## Verified against combat: On Spin stack finishes before bonus Spin; a full Block
## still Defeats on Take/Done; Lose HP goes through `_bleed` / `_apply_hp_damage`
## and never through `_swing` Block math. Wording matches card-text-style (On Spin,
## Lose HP, Defeat, Block) — "On-Spin" hyphen dropped on purpose.
const LAWS_TITLE_KEY := "rules.laws_title"
const LAWS_TITLE_FALLBACK := "3 Laws of the Wheel"
const LAWS: Array = [
	["rules.law_1", "All On Spin effects finish before any bonus Spin."],
	["rules.law_2", "Full Block = Defeat."],
	["rules.law_3", "Lose HP bypasses Block."],
]
const LAWS_ACCENT := Color("8a5a18")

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
var _laws_panel: PanelContainer
var _laws_body: RichTextLabel
var _body: RichTextLabel
var _kw_box: VBoxContainer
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
## keywords filter: "core" | "items" | "monsters" | "az" (default "cats" shows all three).
var _kw_mode: String = "cats"
## Plain text of the page on screen (the keyword page is many labels, not one).
var _body_plain: String = ""
## Plain text of the Laws card alone (basics page).
var _laws_plain: String = ""
## The house rule of the area you are in ("" when there is none): shown first.
var house_rule: String = ""
var _was_paused: bool = false
var _built: bool = false
## True from the moment it is asked to close until the slide-out hides it.
var _closing: bool = false
var _slide_tw: Tween
var _kw_tip: PanelContainer
var _token_preview: PanelContainer
var _token_icon: TextureRect
var _token_title: Label
var _token_body: RichTextLabel
var _art: Node = null


static func basics_lines() -> Array[String]:
	var out: Array[String] = []
	for row in BASICS:
		var line: String = COPY.text(str(row[0]), str(row[1])).strip_edges()
		if line != "":
			out.append(line)
	return out


static func laws_lines() -> Array[String]:
	var out: Array[String] = []
	for row in LAWS:
		var line: String = COPY.text(str(row[0]), str(row[1])).strip_edges()
		if line != "":
			out.append(line)
	return out


static func laws_title() -> String:
	return COPY.text(LAWS_TITLE_KEY, LAWS_TITLE_FALLBACK).strip_edges()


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
	add_to_group("key_modal")
	_art = DUNGEON_ART.new()
	if _art.has_method("setup"):
		_art.setup()

	_dim = ColorRect.new()
	_dim.name = "Dim"
	_dim.color = Color(0, 0, 0, DIM_ALPHA)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.gui_input.connect(_on_dim_input)
	add_child(_dim)

	_panel = PanelContainer.new()
	_panel.name = "Drawer"
	_panel.add_theme_stylebox_override("panel", _drawer_style())
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 0.0
	_panel.anchor_bottom = 1.0
	_panel.offset_top = DRAWER_MARGIN_Y
	_panel.offset_bottom = -DRAWER_MARGIN_Y
	_place_drawer(false)
	add_child(_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_panel.add_child(col)

	_title = Label.new()
	_title.name = "Title"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	GAME_FONTS.dress_card_title(_title, 30)
	_title.add_theme_color_override("font_color", INK)
	col.add_child(_title)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	col.add_child(tabs)
	_tab_basics = _make_button()
	_tab_basics.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_basics.pressed.connect(show_page.bind("basics"))
	tabs.add_child(_tab_basics)
	_tab_keywords = _make_button()
	_tab_keywords.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_keywords.pressed.connect(show_page.bind("keywords"))
	tabs.add_child(_tab_keywords)

	_kw_filters = HBoxContainer.new()
	_kw_filters.add_theme_constant_override("separation", 4)
	_kw_filters.visible = false
	col.add_child(_kw_filters)
	_btn_cat_core = _make_filter_button(COPY.text("rules.kw.core", "Core"), CAT_CORE, "core")
	_btn_cat_items = _make_filter_button(COPY.text("rules.kw.items", "Items"), CAT_ITEMS, "items")
	_btn_cat_monsters = _make_filter_button(COPY.text("rules.kw.monsters", "Monsters"), CAT_MONSTERS, "monsters")
	_btn_cat_az = _make_filter_button(COPY.text("rules.kw.az", "A→Z"), CAT_AZ, "az")

	_scroll = ScrollContainer.new()
	_scroll.name = "KeywordScroll"
	## Min height 0 so EXPAND_FILL actually shrinks — otherwise the Core list
	## grows the scroll under Close and paints Spin on top of the footer.
	_scroll.custom_minimum_size = Vector2(0, 0)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	## Clip keyword rows so they never paint under the Close footer (Dec 25 audit screen 16).
	_scroll.clip_contents = true
	col.add_child(_scroll)

	var content := VBoxContainer.new()
	content.name = "ScrollContent"
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	content.add_theme_constant_override("separation", 12)
	_scroll.add_child(content)

	_laws_panel = _make_laws_panel()
	content.add_child(_laws_panel)

	_body = _make_rtl(19)
	_body.name = "Basics"
	_body.meta_hover_started.connect(_on_meta_hover.bind(_body))
	_body.meta_hover_ended.connect(_on_meta_unhover)
	content.add_child(_body)

	_kw_box = VBoxContainer.new()
	_kw_box.name = "Keywords"
	_kw_box.add_theme_constant_override("separation", 10)
	_kw_box.visible = false
	content.add_child(_kw_box)
	## Sibling of Keywords (not a child) so A→Z / category child-count checks stay stable.
	## Lets the last keyword (Spin) sit fully above Close / the scroll clip edge.
	var kw_pad := Control.new()
	kw_pad.name = "KwCloseClearance"
	kw_pad.custom_minimum_size = Vector2(0, 72.0)
	kw_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kw_pad.visible = false
	content.add_child(kw_pad)

	## Dedicated footer BELOW the scroll — Close can never overlap the keyword list / Spin.
	var foot := HBoxContainer.new()
	foot.name = "CloseFooter"
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.size_flags_vertical = Control.SIZE_SHRINK_END
	foot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.custom_minimum_size = Vector2(0, 64.0)
	col.add_child(foot)
	_btn_close = _make_button()
	_btn_close.name = "Close"
	_btn_close.custom_minimum_size = Vector2(180.0, 48.0)
	_btn_close.pressed.connect(close_card)
	foot.add_child(_btn_close)

	_kw_tip = KEYWORD_TIP.new()
	add_child(_kw_tip)
	if _kw_tip.has_method("setup"):
		_kw_tip.setup()

	_token_preview = _build_token_preview()
	add_child(_token_preview)


func _drawer_style() -> StyleBox:
	var paper: StyleBox = PARCHMENT.paper_style()
	if paper is StyleBoxTexture:
		paper.set_content_margin_all(DRAWER_PAD)
		return paper
	var flat := StyleBoxFlat.new()
	flat.bg_color = PARCH
	flat.border_color = BRASS
	flat.set_border_width_all(4)
	flat.set_corner_radius_all(10)
	flat.set_content_margin_all(DRAWER_PAD)
	return flat


func _make_button() -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	## The tab you are on is disabled: the plank shows pressed in.
	PARCHMENT.dress_button(b)
	return b


func _make_filter_button(label: String, tint: Color, mode: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.text = label
	b.toggle_mode = true
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	PARCHMENT.dress_button(b, 0.0, false, LEG.FLOOR_BUTTON)
	## Four planks share one narrow row, so their side padding is trimmed.
	for state in ["normal", "hover", "pressed", "disabled"]:
		var sb: StyleBox = b.get_theme_stylebox(state).duplicate()
		sb.content_margin_left = 6
		sb.content_margin_right = 6
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_color_override("font_color", tint)
	b.add_theme_color_override("font_hover_color", tint.lightened(0.15))
	b.add_theme_color_override("font_pressed_color", tint.darkened(0.1))
	b.add_theme_color_override("font_hover_pressed_color", tint.darkened(0.1))
	b.pressed.connect(_set_kw_mode.bind(mode))
	_kw_filters.add_child(b)
	return b


func _make_rtl(px: int) -> RichTextLabel:
	var rtl := RichTextLabel.new()
	rtl.bbcode_enabled = true
	rtl.fit_content = true
	rtl.scroll_active = false
	rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rtl.mouse_filter = Control.MOUSE_FILTER_PASS
	rtl.meta_underlined = false
	GAME_FONTS.dress_rtl(rtl, px)
	rtl.add_theme_color_override("default_color", INK)
	rtl.add_theme_constant_override("line_separation", 5)
	return rtl


## Compact parchment capsule for the three Laws — stays readable when the drawer is short.
func _make_laws_panel() -> PanelContainer:
	var capsule := PanelContainer.new()
	capsule.name = "LawsCard"
	capsule.mouse_filter = Control.MOUSE_FILTER_PASS
	capsule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 0.96, 0.88, 0.72)
	style.border_color = LAWS_ACCENT
	style.set_border_width_all(1)
	style.border_width_left = 6
	style.set_corner_radius_all(8)
	style.content_margin_left = 12
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	capsule.add_theme_stylebox_override("panel", style)
	_laws_body = _make_rtl(LEG.FLOOR_CARD_RULES)
	_laws_body.name = "LawsBody"
	_laws_body.add_theme_constant_override("line_separation", 4)
	_laws_body.meta_hover_started.connect(_on_meta_hover.bind(_laws_body))
	_laws_body.meta_hover_ended.connect(_on_meta_unhover)
	capsule.add_child(_laws_body)
	return capsule


func _build_token_preview() -> PanelContainer:
	var p := PanelContainer.new()
	p.name = "TokenCardPreview"
	p.visible = false
	p.z_index = 320
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.custom_minimum_size = Vector2(TOKEN_PREVIEW_W, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("f4ead2")
	style.border_color = TOKEN_GLOW
	style.set_border_width_all(3)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(12)
	p.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	p.add_child(col)
	_token_icon = TextureRect.new()
	_token_icon.name = "Icon"
	_token_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_token_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_token_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_token_icon.custom_minimum_size = Vector2(96, 96)
	_token_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_token_icon)
	_token_title = Label.new()
	_token_title.name = "Title"
	_token_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	GAME_FONTS.dress_card_title(_token_title, 22)
	_token_title.add_theme_color_override("font_color", INK)
	_token_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_token_title.custom_minimum_size = Vector2(TOKEN_PREVIEW_W - 24.0, 0)
	col.add_child(_token_title)
	_token_body = _make_rtl(LEG.FLOOR_BODY)
	_token_body.name = "Body"
	_token_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_token_body.add_theme_color_override("default_color", INK_SOFT)
	_token_body.custom_minimum_size = Vector2(TOKEN_PREVIEW_W - 24.0, 0)
	col.add_child(_token_body)
	return p


func is_open() -> bool:
	return visible and not _closing


func page() -> String:
	return _page


func body_text() -> String:
	return _body_plain


## Plain Laws card text (title + three lines). Empty when the Keywords page is up.
func laws_text() -> String:
	return _laws_plain


func kw_mode() -> String:
	return _kw_mode


func drawer_width() -> float:
	return DRAWER_W


func is_right_drawer() -> bool:
	return _panel != null and is_equal_approx(_panel.anchor_left, 1.0) and is_equal_approx(_panel.anchor_right, 1.0)


## Asking to open while it is already open closes it, so "?" works as a toggle.
func open_card(start_page: String = "basics") -> void:
	setup()
	if is_open():
		close_card()
		return
	if not _closing:
		_place_drawer(false)
		_dim.modulate.a = 0.0
	_was_paused = get_tree().paused
	_closing = false
	get_tree().paused = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	visible = true
	move_to_front()
	show_page(start_page)
	_slide(true)


func close_card() -> void:
	if not visible or _closing:
		return
	_closing = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hide_tips()
	get_tree().paused = _was_paused
	_slide(false)
	closed.emit()


func _place_drawer(docked: bool) -> void:
	_panel.offset_left = -DRAWER_W if docked else 0.0
	_panel.offset_right = 0.0 if docked else DRAWER_W


func _slide(opening: bool) -> void:
	if _slide_tw != null and _slide_tw.is_valid():
		_slide_tw.kill()
	_slide_tw = null
	if JUICE_UI.reduce_motion_enabled(self):
		_slide_done(opening)
		return
	_slide_tw = create_tween()
	_slide_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_slide_tw.set_parallel(true)
	_slide_tw.set_trans(Tween.TRANS_QUAD)
	_slide_tw.set_ease(Tween.EASE_OUT if opening else Tween.EASE_IN)
	_slide_tw.tween_property(_panel, "offset_left", -DRAWER_W if opening else 0.0, DRAWER_SLIDE_S)
	_slide_tw.tween_property(_panel, "offset_right", 0.0 if opening else DRAWER_W, DRAWER_SLIDE_S)
	_slide_tw.tween_property(_dim, "modulate:a", 1.0 if opening else 0.0, DRAWER_SLIDE_S)
	_slide_tw.chain().tween_callback(_slide_done.bind(opening))


func _slide_done(opening: bool) -> void:
	_place_drawer(opening)
	_dim.modulate.a = 1.0 if opening else 0.0
	if not opening:
		visible = false
		_closing = false


func _set_kw_mode(mode: String) -> void:
	## Clicking the active filter again returns to all three categories.
	_kw_mode = "cats" if _kw_mode == mode else mode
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
	_body.visible = _page == "basics"
	if _laws_panel != null:
		_laws_panel.visible = _page == "basics"
	_kw_box.visible = _page == "keywords"
	var kw_pad: Control = _scroll.get_node_or_null("ScrollContent/KwCloseClearance") as Control
	if kw_pad != null:
		kw_pad.visible = _page == "keywords"
	_sync_filter_buttons()
	_hide_tips()
	for c in _kw_box.get_children():
		_kw_box.remove_child(c)
		c.queue_free()
	if _page == "basics":
		_fill_basics()
	else:
		_laws_plain = ""
		_fill_keywords()
	_scroll.scroll_vertical = 0


func _sync_filter_buttons() -> void:
	_btn_cat_core.set_pressed_no_signal(_kw_mode == "core")
	_btn_cat_items.set_pressed_no_signal(_kw_mode == "items")
	_btn_cat_monsters.set_pressed_no_signal(_kw_mode == "monsters")
	_btn_cat_az.set_pressed_no_signal(_kw_mode == "az")


func _fill_basics() -> void:
	_fill_laws()
	var soft: String = INK_SOFT.to_html(false)
	var out: PackedStringArray = []
	if house_rule.strip_edges() != "":
		out.append("[b]%s[/b]  %s" % [COPY.text("rules.house_rule", "Here:"), house_rule])
	var n := 1
	for ln in basics_lines():
		out.append("[color=#%s]%d.[/color]  %s" % [soft, n, _paint_line(ln)])
		n += 1
	_body.text = "\n".join(out)
	## body_text() includes the Laws so hover / search / selftests see one page.
	var plain_parts: PackedStringArray = []
	if _laws_plain != "":
		plain_parts.append(_laws_plain)
	plain_parts.append(_body.get_parsed_text())
	_body_plain = "\n".join(plain_parts)


func _fill_laws() -> void:
	if _laws_body == null:
		_laws_plain = ""
		return
	var soft: String = INK_SOFT.to_html(false)
	var accent: String = LAWS_ACCENT.to_html(false)
	var out: PackedStringArray = []
	var title: String = laws_title()
	out.append("[color=#%s][b]%s[/b][/color]" % [accent, title])
	var n := 1
	var plain: PackedStringArray = [title]
	for ln in laws_lines():
		out.append("[color=#%s]%d.[/color]  %s" % [soft, n, _paint_line(ln)])
		plain.append("%d. %s" % [n, ln])
		n += 1
	_laws_body.text = "\n".join(out)
	_laws_plain = "\n".join(plain)


func _fill_keywords() -> void:
	var rows: Array = keyword_rows()
	var labels := {
		"core": COPY.text("rules.kw.core", "Core"),
		"items": COPY.text("rules.kw.items", "Items"),
		"monsters": COPY.text("rules.kw.monsters", "Monsters"),
		"az": COPY.text("rules.kw.az", "A→Z"),
	}
	var colors := {"core": CAT_CORE, "items": CAT_ITEMS, "monsters": CAT_MONSTERS, "az": CAT_AZ}
	var order: Array[String] = ["core", "items", "monsters"]
	if _kw_mode != "cats":
		order = [_kw_mode]
	var plain: PackedStringArray = []
	for cat in order:
		var bucket: Array = []
		for row in rows:
			if cat == "az" or keyword_category(str(row[2])) == cat:
				bucket.append(row)
		if bucket.is_empty():
			continue
		var list: VBoxContainer = _add_capsule(cat, str(labels[cat]), colors[cat])
		plain.append(str(labels[cat]))
		for row in bucket:
			var rtl: RichTextLabel = _make_rtl(LEG.FLOOR_CARD_RULES)
			rtl.text = _keyword_line(str(row[2]), str(row[0]), str(row[1]), colors[cat])
			rtl.meta_hover_started.connect(_on_meta_hover.bind(rtl))
			rtl.meta_hover_ended.connect(_on_meta_unhover)
			list.add_child(rtl)
			plain.append("%s  %s" % [row[0], row[1]])
	_body_plain = "\n".join(plain)


func _add_capsule(cat: String, label: String, accent: Color) -> VBoxContainer:
	var capsule := PanelContainer.new()
	capsule.name = "Cat_%s" % cat
	capsule.mouse_filter = Control.MOUSE_FILTER_PASS
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 0.97, 0.9, 0.5)
	style.border_color = accent
	style.border_width_left = 6
	style.set_corner_radius_all(8)
	style.content_margin_left = 14
	style.content_margin_right = 8
	style.content_margin_top = 8
	style.content_margin_bottom = 10
	capsule.add_theme_stylebox_override("panel", style)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	capsule.add_child(list)
	var head := Label.new()
	head.text = label
	head.add_theme_font_override("font", GAME_FONTS.body_bold())
	head.add_theme_font_size_override("font_size", 20)
	head.add_theme_color_override("font_color", accent)
	list.add_child(head)
	_kw_box.add_child(capsule)
	return list


func _keyword_line(id: String, title: String, body: String, _accent: Color) -> String:
	## Option B chip ink from the keyword itself (Attack orange, Block blue, …),
	## not the category capsule accent — icons + colours must match the rest of the game.
	## paper=false keeps those inks; parchment paper_ink_for would flatten them to brown.
	var ink: String = UX._stem_hex(title.strip_edges().to_lower(), UX.ALWAYS, UX.HP, UX.ATK, UX.VAR, UX.BLK)
	if ink == "":
		ink = UX._stem_hex(id.strip_edges().to_lower().replace("_", " "), UX.ALWAYS, UX.HP, UX.ATK, UX.VAR, UX.BLK)
	if ink == "":
		ink = UX.ALWAYS
	var head: String = UX.chip_bbcode(title, id, ink, false, true)
	if TOKEN_CARDS.has(id):
		head = head.replace("[url=kw:%s" % id, "[url=token:%s" % id)
	return "%s  [color=#%s]%s[/color]" % [head, INK_SOFT.to_html(false), body]


func _paint_line(plain: String) -> String:
	## Colored inline keyword chips for fast scanning on the basics page.
	return UX.paint(plain, true, "#E07A7A", "", false, false, false, PackedStringArray(), PackedStringArray(), true)


func _on_meta_hover(meta: Variant, source: RichTextLabel) -> void:
	var raw: String = str(meta)
	if raw.begins_with("token:"):
		_show_token_preview(raw.trim_prefix("token:").strip_edges().to_lower())
		return
	## On the keyword page the definition is already beside the chip.
	if raw.begins_with("kw:") and _page == "basics":
		var kid: String = raw.trim_prefix("kw:").strip_edges().to_lower()
		if _kw_tip != null and _kw_tip.has_method("show_def_hover"):
			_kw_tip.show_def_hover(KEYWORD_DEFS.def_of(kid), source, kid, "rules")


func _on_meta_unhover(_meta: Variant) -> void:
	_hide_tips()


func _hide_tips() -> void:
	_hide_token_preview()
	if _kw_tip != null and _kw_tip.has_method("hide_def"):
		_kw_tip.set("_pinned", false)
		_kw_tip.hide_def()


func _show_token_preview(kid: String) -> void:
	if _token_preview == null or not TOKEN_CARDS.has(kid):
		return
	var spec: Dictionary = TOKEN_CARDS[kid]
	var card_id: String = str(spec.get("id", ""))
	var kind: String = str(spec.get("kind", "item"))
	var cat: Dictionary = _catalog_row(kind, card_id)
	_token_title.text = str(cat.get("name", KEYWORD_DEFS.title_of(kid)))
	_token_body.text = str(cat.get("ability", KEYWORD_DEFS.def_of(kid)))
	var tex: Texture2D = null
	if _art != null:
		if kind == "monster" and _art.has_method("monster_still"):
			tex = _art.monster_still(card_id)
		elif _art.has_method("item_tex"):
			tex = _art.item_tex(card_id)
	if tex == null:
		## Fallback: keyword card icon.
		var path: String = KEYWORD_DEFS.card_icon_path(kid)
		if ResourceLoader.exists(path):
			tex = load(path) as Texture2D
	_token_icon.texture = tex
	## Dock left of the drawer, level with the pointer, clamped on screen.
	_token_preview.reset_size()
	var view: Vector2 = get_viewport_rect().size
	var tall: float = _token_preview.get_combined_minimum_size().y
	_token_preview.global_position = Vector2(
		maxf(8.0, _panel.global_position.x - TOKEN_PREVIEW_W - 12.0),
		clampf(get_global_mouse_position().y - 80.0, 8.0, maxf(8.0, view.y - tall - 8.0))
	)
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
