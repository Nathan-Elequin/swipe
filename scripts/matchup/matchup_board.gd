extends Control
## Matchup ranking board (BOARD). Prefills S–F from engine rows, drag between/within
## rows, hover details, screenshot of just the board, Done → finished.
## fx may be null. Sibling modules load at runtime only when present.

signal board_changed(rows: Dictionary)
signal finished(rows: Dictionary)
signal back

const Live := preload("res://scripts/matchup/matchup_live.gd")
const HOVER_PANEL_PATH := "res://scripts/hover_panel.gd"
const ROW_KEYS: PackedStringArray = ["S", "A", "B", "C", "D", "F"]
const MATCHUP_ART := "res://assets/matchup/"
const BOARD_TEX := "res://assets/ui/trophy_board/rank_board_9.png"
const DRAG_META := "matchup_rank"

## Short side-by-side chips so six rows + buttons fit one screen (~39 cards).
const CHIP_W := 72.0
const CHIP_H := 56.0
const ICON_PX := 36.0
const BADGE_PX := 48.0

var _kind: String = "item"
var _group: int = 1
var _rows: Dictionary = {}
var _catalog = null
var _fx = null

var _built: bool = false
var _title: Label
var _subtitle: Label
var _status: Label
var _board_root: PanelContainer
var _rows_box: VBoxContainer
var _row_hosts: Dictionary = {} ## row_id -> MatchupBoardRow
var _hover_panel: Control
var _hover_name: Label
var _hover_stats: Label
var _hover_text: Label
var _capture_busy: bool = false
var _chrome: Array = [] ## Controls hidden during capture


func _ready() -> void:
	if not _built:
		_matchup_board_build_ui()


func open_board(kind: String, group: int, rows: Dictionary, catalog, fx) -> void:
	if not _built:
		_matchup_board_build_ui()
	_kind = kind
	_group = clampi(group, 1, 3)
	_catalog = catalog
	_fx = fx
	_rows = matchup_board_normalize_rows(rows)
	_status.text = ""
	_paint_header()
	_apply_fx_chrome()
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	move_to_front()
	## Wait for layout so _board_root.width is real before sizing chips to fill it.
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(self):
		return
	_rebuild_chips()
	if _fx != null and _fx.has_method("sfx"):
		_fx.sfx("whoosh")


func _apply_fx_chrome() -> void:
	if _fx == null:
		return
	if _fx.has_method("style_panel") and _board_root != null:
		_fx.style_panel(_board_root)
	if _fx.has_method("backdrop"):
		var existing := get_node_or_null("FxBackdrop")
		if existing == null:
			var bg: Control = _fx.backdrop()
			if bg != null:
				bg.name = "FxBackdrop"
				bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
				bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
				add_child(bg)
				move_child(bg, 0)
		## Table already covers the screen — drop the extra dim so chrome stays opaque table.
		var dim := get_node_or_null("BoardDim")
		if dim is CanvasItem:
			(dim as CanvasItem).visible = false
	if _fx.has_method("style_button"):
		for c in _chrome:
			if c is HBoxContainer:
				for b in (c as HBoxContainer).get_children():
					if b is Button:
						_fx.style_button(b, str((b as Button).text) == "Done")


func current_rows() -> Dictionary:
	return matchup_board_normalize_rows(_rows)


## --- UI -----------------------------------------------------------------


func _matchup_board_build_ui() -> void:
	_built = true
	name = "matchup_board"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 140
	visible = false
	add_to_group("key_modal")

	## fx backdrop is optional and applied in open_board when present.
	var dim := ColorRect.new()
	dim.name = "BoardDim"
	dim.color = Color("0c0a08f0")
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	_chrome.append(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)

	var col := VBoxContainer.new()
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	margin.add_child(col)

	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 24)
	_title.add_theme_color_override("font_color", Color("e8c36a"))
	_title.add_theme_color_override("font_outline_color", Color("100e0c"))
	_title.add_theme_constant_override("outline_size", 3)
	_title.text = "Your ranking"
	col.add_child(_title)
	_chrome.append(_title)

	_subtitle = Label.new()
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle.add_theme_font_size_override("font_size", 14)
	_subtitle.add_theme_color_override("font_color", Color("d8cbb8"))
	_subtitle.text = "Drag cards between rows. Strongest at the top."
	col.add_child(_subtitle)
	_chrome.append(_subtitle)

	_board_root = PanelContainer.new()
	_board_root.name = "RankingBoard"
	_board_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_root.custom_minimum_size = Vector2(0, 0)
	_style_board_panel(_board_root)
	col.add_child(_board_root)

	var board_pad := MarginContainer.new()
	board_pad.add_theme_constant_override("margin_left", 8)
	board_pad.add_theme_constant_override("margin_right", 8)
	board_pad.add_theme_constant_override("margin_top", 6)
	board_pad.add_theme_constant_override("margin_bottom", 6)
	_board_root.add_child(board_pad)

	_rows_box = VBoxContainer.new()
	_rows_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows_box.add_theme_constant_override("separation", 4)
	board_pad.add_child(_rows_box)

	for key in ROW_KEYS:
		var strip := _make_row_strip(key)
		_rows_box.add_child(strip)

	## Overlay, not a VBox child — showing Ability must not shrink the board.
	_hover_panel = _make_hover_panel()
	add_child(_hover_panel)
	_chrome.append(_hover_panel)

	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 13)
	_status.add_theme_color_override("font_color", Color("8dcb8d"))
	_status.text = ""
	_status.custom_minimum_size = Vector2(0, 18)
	col.add_child(_status)
	_chrome.append(_status)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	col.add_child(actions)
	_chrome.append(actions)

	actions.add_child(_make_btn("Copy image", false, _on_capture_pressed))
	actions.add_child(_make_btn("Done", true, _on_done_pressed))
	actions.add_child(_make_btn("Back", false, _on_back_pressed))


func _style_board_panel(pan: Variant) -> void:
	pan = Live.control(pan)
	if pan == null:
		return
	var tex: Texture2D = null
	if ResourceLoader.exists(BOARD_TEX):
		var loaded = load(BOARD_TEX)
		if loaded is Texture2D:
			tex = loaded
	if tex != null:
		var wb := StyleBoxTexture.new()
		wb.texture = tex
		for side in ["texture_margin_left", "texture_margin_right", "texture_margin_top", "texture_margin_bottom"]:
			wb.set(side, 16)
		wb.set_content_margin_all(8)
		wb.modulate_color = Color(0.9, 0.88, 0.84)
		pan.add_theme_stylebox_override("panel", wb)
		pan.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	else:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("1c1814")
		sb.border_color = Color("3a322b")
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		sb.set_content_margin_all(8)
		pan.add_theme_stylebox_override("panel", sb)
	if _fx != null and _fx.has_method("style_panel"):
		_fx.style_panel(pan)


func _make_row_strip(row_id: String) -> PanelContainer:
	var pan := PanelContainer.new()
	pan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pan.size_flags_vertical = Control.SIZE_EXPAND_FILL
	## Short strip: side-by-side chips + compact badge so S–F fit with buttons.
	pan.custom_minimum_size = Vector2(0, CHIP_H + 12.0)
	## Always keep the row's own tinted background — never stretch row_*.png across it.
	var sb := StyleBoxFlat.new()
	sb.bg_color = _row_tint(row_id)
	sb.border_color = Color("c4a57466")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	pan.add_theme_stylebox_override("panel", sb)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	pan.add_child(row)

	var badge: Control = matchup_board_row_badge(row_id)
	row.add_child(badge)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	## Horizontal scroll when a player piles many cards into one row.
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	row.add_child(scroll)

	var flow := MatchupBoardRow.new()
	flow.row_id = row_id
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	flow.custom_minimum_size = Vector2(200, CHIP_H)
	flow.add_theme_constant_override("separation", 6)
	flow.dropped.connect(_on_chip_dropped)
	scroll.add_child(flow)
	_row_hosts[row_id] = flow
	return pan


## Square TextureRect when assets/matchup/row_<id>.png exists; else a letter Label.
static func matchup_board_row_badge(row_id: String) -> Control:
	var path := "%srow_%s.png" % [MATCHUP_ART, row_id]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		var loaded = load(path)
		if loaded is Texture2D:
			tex = loaded
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.custom_minimum_size = Vector2(BADGE_PX, BADGE_PX)
		tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return tr
	var lab := Label.new()
	lab.text = row_id
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.custom_minimum_size = Vector2(BADGE_PX, BADGE_PX)
	lab.add_theme_font_size_override("font_size", 20)
	lab.add_theme_color_override("font_color", Color("e8c36a"))
	lab.add_theme_color_override("font_outline_color", Color("100e0c"))
	lab.add_theme_constant_override("outline_size", 2)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lab


func _row_tint(row_id: String) -> Color:
	match row_id:
		"S":
			return Color("3a2418ee")
		"A":
			return Color("2e2418ee")
		"B":
			return Color("242018ee")
		"C":
			return Color("1e1c18ee")
		"D":
			return Color("1a1816ee")
		_:
			return Color("161412ee")


func _make_hover_panel() -> Control:
	var pan: Control
	if ResourceLoader.exists(HOVER_PANEL_PATH):
		var scr = load(HOVER_PANEL_PATH)
		if scr != null:
			pan = scr.new() as Control
	if pan == null:
		pan = _make_fallback_hover_panel()
	pan.name = "MatchupHoverTip"
	pan.visible = false
	pan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pan.z_index = 24
	pan.set_anchors_preset(Control.PRESET_TOP_LEFT)
	pan.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pan.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if pan.get("keyword_tips_enabled") != null:
		pan.set("keyword_tips_enabled", false)
	if pan.get("accept_clicks") != null:
		pan.set("accept_clicks", false)
	return pan


func _make_fallback_hover_panel() -> PanelContainer:
	var pan := PanelContainer.new()
	pan.custom_minimum_size = Vector2(0, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("1a1410f0")
	sb.border_color = Color("c4a574")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	pan.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 2)
	pan.add_child(v)
	_hover_name = Label.new()
	_hover_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_name.add_theme_font_size_override("font_size", 16)
	_hover_name.add_theme_color_override("font_color", Color("f0e6d8"))
	v.add_child(_hover_name)
	_hover_stats = Label.new()
	_hover_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_stats.add_theme_font_size_override("font_size", 13)
	_hover_stats.add_theme_color_override("font_color", Color("e8c36a"))
	v.add_child(_hover_stats)
	_hover_text = Label.new()
	_hover_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hover_text.add_theme_font_size_override("font_size", 13)
	_hover_text.add_theme_color_override("font_color", Color("d8cbb8"))
	v.add_child(_hover_text)
	return pan


func _make_btn(text: String, primary: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(140, 40)
	## Prefer fx, then Pixel tab.png (9-slice), else flat cabin button.
	if _fx != null and _fx.has_method("style_button"):
		_fx.style_button(b, primary)
	elif not matchup_board_dress_tab_button(b, primary):
		_matchup_board_flat_button(b, primary)
	b.pressed.connect(cb)
	return b


## tab.png: blank tab, dark interior → light text. 9-slice L20 T16 R20 B16.
static func matchup_board_dress_tab_button(b: Variant, primary: bool) -> bool:
	b = Live.button(b)
	if b == null:
		return false
	var path := "%stab.png" % MATCHUP_ART
	if not ResourceLoader.exists(path):
		return false
	var loaded = load(path)
	if not (loaded is Texture2D):
		return false
	var tex: Texture2D = loaded
	var up := StyleBoxTexture.new()
	up.texture = tex
	up.texture_margin_left = 20
	up.texture_margin_top = 16
	up.texture_margin_right = 20
	up.texture_margin_bottom = 16
	up.set_content_margin_all(10)
	var hover := up.duplicate() as StyleBoxTexture
	hover.modulate_color = Color(1.08, 1.05, 0.95) if primary else Color(1.04, 1.02, 0.98)
	var pressed := up.duplicate() as StyleBoxTexture
	pressed.modulate_color = Color(0.92, 0.9, 0.86)
	b.add_theme_stylebox_override("normal", up)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", up)
	b.add_theme_color_override("font_color", Color("f0e6d8"))
	b.add_theme_color_override("font_hover_color", Color("ffffff"))
	b.add_theme_color_override("font_pressed_color", Color("e8c36a") if primary else Color("f0e6d8"))
	b.add_theme_font_size_override("font_size", 18)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return true


func _matchup_board_flat_button(b: Variant, primary: bool) -> void:
	b = Live.button(b)
	if b == null:
		return
	var up := StyleBoxFlat.new()
	up.bg_color = Color("5a3a24") if primary else Color("2a1c14")
	up.border_color = Color("e8c36a") if primary else Color("c4a574")
	up.set_border_width_all(2)
	up.set_corner_radius_all(6)
	up.set_content_margin_all(10)
	var hover := up.duplicate() as StyleBoxFlat
	hover.bg_color = Color("6a4a30") if primary else Color("3a2c20")
	b.add_theme_stylebox_override("normal", up)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_color_override("font_color", Color("f0e6d8"))
	b.add_theme_font_size_override("font_size", 18)


func _paint_header() -> void:
	var group_label := _group_label()
	var kind_label := "Items" if _kind == "item" else "Monsters"
	_title.text = "Your ranking — %s" % group_label
	_subtitle.text = "%s · drag to rearrange · strongest at the top" % kind_label


func _group_label() -> String:
	if _catalog != null and _catalog.has_method("group_name"):
		var n: String = str(_catalog.group_name(_kind, _group))
		if n != "":
			return n
	if ResourceLoader.exists("res://scripts/player_copy.gd"):
		var copy = load("res://scripts/player_copy.gd")
		if copy != null and copy.has_method("rank_name"):
			return str(copy.rank_name(_group, _kind))
	match _group:
		2:
			return "Uncommon" if _kind == "item" else "Elite"
		3:
			return "Rare" if _kind == "item" else "Boss"
		_:
			return "Common" if _kind == "item" else "Minion"


## --- Rows / chips --------------------------------------------------------


func _rebuild_chips() -> void:
	_hide_hover()
	for key in ROW_KEYS:
		var host: MatchupBoardRow = _row_hosts.get(key)
		if host == null:
			continue
		for c in host.get_children():
			host.remove_child(c)
			c.queue_free()
		var ids: Array = _rows.get(key, [])
		if typeof(ids) != TYPE_ARRAY:
			continue
		for raw in ids:
			var id: String = str(raw)
			if id == "":
				continue
			host.add_child(_make_chip(id))


func _make_chip(card_id: String) -> MatchupBoardChip:
	var card: Dictionary = _lookup_card(card_id)
	var chip := MatchupBoardChip.new()
	## Short side-by-side FX chip (icon | name). Scrolls if a row gets overloaded.
	var chip_w: float = _chip_width()
	var icon_px: float = ICON_PX
	var view: Control = null
	if _fx != null and _fx.has_method("card_chip"):
		view = _fx.card_chip(card, true, chip_w, icon_px, true)
	elif _fx != null and _fx.has_method("card_view"):
		view = _fx.card_view(card, true)
	chip.setup(card_id, card, view, chip_w, icon_px)
	chip.hovered.connect(_on_chip_hovered)
	chip.unhovered.connect(_on_chip_unhovered)
	chip.drag_started.connect(_on_chip_drag_started)
	return chip


func _chip_width() -> float:
	## Prefer filling the densest row; when a row is overloaded, shrink to a floor and scroll.
	var usable: float = 0.0
	for key in ROW_KEYS:
		var host: Control = _row_hosts.get(key)
		if host != null and host.get_parent() is ScrollContainer:
			var sc: ScrollContainer = host.get_parent()
			if sc.size.x > 80.0:
				usable = sc.size.x - 8.0
				break
	if usable <= 0.0 and _board_root != null and _board_root.size.x > 80.0:
		usable = _board_root.size.x - (BADGE_PX + 48.0)
	elif usable <= 0.0 and is_inside_tree():
		usable = get_viewport().get_visible_rect().size.x - 200.0
	elif usable <= 0.0:
		usable = 1400.0
	usable = maxf(400.0, usable)
	var densest := 4
	for key in ROW_KEYS:
		var ids: Array = _rows.get(key, [])
		if typeof(ids) == TYPE_ARRAY:
			densest = maxi(densest, ids.size())
	var gaps: float = 6.0 * float(maxi(0, densest - 1))
	var per: float = (usable - gaps) / float(densest)
	## Floor stays readable; overflow rows scroll horizontally.
	return clampf(per, 110.0, 200.0)


func _lookup_card(card_id: String) -> Dictionary:
	if _catalog != null and _catalog.has_method("card"):
		var c = _catalog.card(_kind, card_id)
		if typeof(c) == TYPE_DICTIONARY and not (c as Dictionary).is_empty():
			return c
	return {
		"id": card_id,
		"kind": _kind,
		"group": _group,
		"name": card_id,
		"text": "",
		"stats": "",
		"tex": null,
	}


func _on_chip_dropped(row_id: String, card_id: String, insert_at: int) -> void:
	if card_id == "" or not ROW_KEYS.has(row_id):
		return
	## Remove from every row, then insert at target index (within-row reorder works).
	var from_row := ""
	var from_idx := -1
	for key in ROW_KEYS:
		var arr: Array = _rows.get(key, [])
		var idx: int = arr.find(card_id)
		if idx >= 0:
			from_row = key
			from_idx = idx
			arr.remove_at(idx)
			_rows[key] = arr
			break
	var dest: Array = _rows.get(row_id, [])
	var at: int = clampi(insert_at, 0, dest.size())
	## Same-row drag past itself: adjust index after removal.
	if from_row == row_id and from_idx >= 0 and from_idx < at:
		at = maxi(0, at - 1)
	dest.insert(at, card_id)
	_rows[row_id] = dest
	_rebuild_chips()
	_pulse_row(row_id)
	if _fx != null and _fx.has_method("sfx"):
		_fx.sfx("drop")
	board_changed.emit(current_rows())


func _pulse_row(row_id: String) -> void:
	var host := Live.control(_row_hosts.get(row_id))
	if host == null:
		return
	if ResourceLoader.exists("res://scripts/fx/juice_ui.gd"):
		var juice = load("res://scripts/fx/juice_ui.gd")
		if juice != null and juice.has_method("reduce_motion_enabled") and juice.reduce_motion_enabled(self):
			return
	host.pivot_offset = host.size * 0.5
	host.scale = Vector2(1.02, 1.02)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(host, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _on_chip_hovered(card_id: String, chip: Variant) -> void:
	chip = Live.control(chip)
	_fill_hover_tip(card_id)
	_place_hover_popup(chip)
	if _fx != null and _fx.has_method("hover"):
		_fx.hover(chip, true)
	if _fx != null and _fx.has_method("sfx"):
		_fx.sfx("hover")


func _fill_hover_tip(card_id: String) -> void:
	var card: Dictionary = _lookup_card(card_id)
	var pan := Live.control(_hover_panel)
	if pan == null:
		return
	var title: String = str(card.get("name", card_id))
	var body: String = str(card.get("text", ""))
	var stats: String = str(card.get("stats", ""))
	var kind: String = str(card.get("kind", _kind))
	var look := {
		"tier": int(card.get("group", _group)),
		"rank": str(card.get("rarity", "")),
		"call_chip": str(card.get("call_name", "")),
	}
	if pan.has_method("show_rule"):
		pan.call(
			"show_rule",
			title,
			stats,
			"",
			body,
			"",
			card.get("tex", null),
			kind,
			card_id,
			look
		)
		_ignore_mouse_tree(pan)
		return
	if _hover_name != null:
		_hover_name.text = title
	if _hover_stats != null:
		_hover_stats.text = stats
		_hover_stats.visible = stats != ""
	if _hover_text != null:
		_hover_text.text = body
		_hover_text.visible = body != ""
	pan.visible = true
	_ignore_mouse_tree(pan)


func _ignore_mouse_tree(n: Node) -> void:
	if n is Control:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		_ignore_mouse_tree(c)


func _place_hover_popup(chip: Variant) -> void:
	var pan := Live.control(_hover_panel)
	if pan == null:
		return
	pan.visible = true
	pan.reset_size()
	var want: Vector2 = pan.get_combined_minimum_size()
	if want.x < 8.0:
		want.x = pan.size.x
	if want.y < 8.0:
		want.y = pan.size.y
	pan.size = want
	var vp: Vector2 = get_viewport_rect().size
	var pos := Vector2(24.0, 24.0)
	var host := Live.control(chip)
	if host != null:
		var r: Rect2 = host.get_global_rect()
		## Prefer under the chip so the rest of the row stays readable.
		pos = Vector2(r.position.x, r.position.y + r.size.y + 8.0)
		if pos.y + want.y > vp.y - 12.0:
			pos.y = r.position.y - want.y - 8.0
		if pos.x + want.x > vp.x - 12.0:
			pos.x = vp.x - want.x - 12.0
		if pos.x < 12.0:
			pos.x = 12.0
		if pos.y < 12.0:
			pos.y = 12.0
		if pos.y + want.y > vp.y - 12.0:
			pos.y = maxf(12.0, vp.y - want.y - 12.0)
	else:
		pos.x = clampf(pos.x, 12.0, maxf(12.0, vp.x - want.x - 12.0))
		pos.y = clampf(pos.y, 12.0, maxf(12.0, vp.y - want.y - 12.0))
	pan.global_position = pos


func _on_chip_unhovered(chip: Variant) -> void:
	_hide_hover()
	if _fx != null and _fx.has_method("hover"):
		_fx.hover(Live.control(chip), false)


func _hide_hover() -> void:
	var hp := Live.control(_hover_panel)
	if hp == null:
		return
	if hp.has_method("hide_plate"):
		hp.call("hide_plate")
	hp.visible = false


func _on_chip_drag_started() -> void:
	_hide_hover()
	if _fx != null and _fx.has_method("sfx"):
		_fx.sfx("whoosh")


## --- Capture / Done / Back ----------------------------------------------


func _on_done_pressed() -> void:
	if _fx != null and _fx.has_method("sfx"):
		_fx.sfx("done")
	finished.emit(current_rows())


func _on_back_pressed() -> void:
	back.emit()


func _on_capture_pressed() -> void:
	if _capture_busy:
		return
	_capture_busy = true
	_status.add_theme_color_override("font_color", Color("d8cbb8"))
	_status.text = "Capturing…"
	await _matchup_board_capture_and_share()
	if is_instance_valid(self):
		_capture_busy = false


func _matchup_board_capture_and_share() -> void:
	## Hide chrome so the image is just the ranking board.
	var prev_vis: Dictionary = {}
	for c in _chrome:
		var item := Live.canvas_item(c)
		if item != null:
			prev_vis[item] = item.visible
			item.visible = false
	## Keep board dim lightly so edges stay readable? Contract: just the board —
	## hide dim too; board panel alone.
	await get_tree().process_frame
	## Headless DisplayServer never emits frame_post_draw.
	if DisplayServer.get_name() == "headless":
		await get_tree().process_frame
	else:
		await RenderingServer.frame_post_draw
	if not is_instance_valid(self):
		return
	var img: Image = matchup_board_grab_control_image(_board_root)
	for c2 in prev_vis.keys():
		var item := Live.canvas_item(c2)
		if item != null:
			item.visible = bool(prev_vis[c2])
	if img == null or img.is_empty():
		_status.add_theme_color_override("font_color", Color("e07a3d"))
		_status.text = "Could not capture the ranking board."
		return
	if _fx != null and _fx.has_method("sfx"):
		_fx.sfx("shutter")
	var shared: String = await matchup_board_share_image(img)
	_status.add_theme_color_override("font_color", Color("8dcb8d"))
	_status.text = shared


## Crop the control's rect from the root viewport image.
static func matchup_board_grab_control_image(ctrl: Variant) -> Image:
	var host := Live.control(ctrl)
	if host == null or not host.is_inside_tree():
		return null
	var vp := host.get_viewport()
	if vp == null:
		return null
	var tex: ViewportTexture = vp.get_texture()
	if tex == null:
		return null
	var full: Image = tex.get_image()
	if full == null or full.is_empty():
		return null
	var vis: Rect2 = vp.get_visible_rect()
	if vis.size.x <= 1.0 or vis.size.y <= 1.0:
		return full
	var gr: Rect2 = host.get_global_rect()
	var sx: float = float(full.get_width()) / vis.size.x
	var sy: float = float(full.get_height()) / vis.size.y
	var region := Rect2i(
		int(floor(gr.position.x * sx)),
		int(floor(gr.position.y * sy)),
		maxi(1, int(ceil(gr.size.x * sx))),
		maxi(1, int(ceil(gr.size.y * sy)))
	)
	region = region.intersection(Rect2i(Vector2i.ZERO, full.get_size()))
	if region.size.x <= 0 or region.size.y <= 0:
		return full
	return full.get_region(region)


## Web: Clipboard API image when possible, else download. Desktop: save PNG + path.
static func matchup_board_share_image(img: Image) -> String:
	if img == null or img.is_empty():
		return "Could not save the image."
	var stamp: Dictionary = Time.get_datetime_dict_from_system()
	var fname: String = "spinheritance-ranking-%04d%02d%02d-%02d%02d%02d.png" % [
		int(stamp.get("year", 0)), int(stamp.get("month", 1)), int(stamp.get("day", 1)),
		int(stamp.get("hour", 0)), int(stamp.get("minute", 0)), int(stamp.get("second", 0)),
	]
	var bytes: PackedByteArray = img.save_png_to_buffer()
	if OS.has_feature("web") and ClassDB.class_exists("JavaScriptBridge"):
		var b64: String = Marshalls.raw_to_base64(bytes)
		## Try image clipboard; fall back to download. Async write — fire and report.
		var js := """
(async function(b64, fname){
  try {
    var bin = atob(b64);
    var arr = new Uint8Array(bin.length);
    for (var i = 0; i < bin.length; i++) arr[i] = bin.charCodeAt(i);
    var blob = new Blob([arr], {type: 'image/png'});
    if (navigator.clipboard && window.ClipboardItem) {
      await navigator.clipboard.write([new ClipboardItem({'image/png': blob})]);
      return 'copied';
    }
  } catch (e) {}
  try {
    var a = document.createElement('a');
    a.href = 'data:image/png;base64,' + b64;
    a.download = fname;
    document.body.appendChild(a);
    a.click();
    document.body.removeChild(a);
    return 'download';
  } catch (e2) { return 'fail'; }
})('%s','%s');
""" % [b64, fname]
		## eval may not await async; also offer download_buffer as belt-and-suspenders.
		JavaScriptBridge.eval(js, true)
		## Always offer a download path too so the player has the file.
		JavaScriptBridge.download_buffer(bytes, fname, "image/png")
		return "Copied the ranking image when the browser allows it. Also downloaded %s." % fname
	## Desktop / editor: Godot cannot put images on the system clipboard reliably.
	var dir: String = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if dir == "" or not DirAccess.dir_exists_absolute(dir):
		dir = OS.get_user_data_dir()
	var path: String = dir.path_join(fname)
	var err: Error = img.save_png(path)
	if err != OK:
		return "Could not save the ranking image."
	return "Saved ranking image to %s (desktop cannot copy images to the clipboard)." % path


## Normalize to {"S":[…],…} with string ids, strongest-first order preserved.
static func matchup_board_normalize_rows(rows: Dictionary) -> Dictionary:
	var out := {}
	var seen: Dictionary = {}
	for key in ROW_KEYS:
		var clean: Array = []
		var raw: Variant = rows.get(key, [])
		if typeof(raw) == TYPE_ARRAY:
			for item in raw:
				var id: String = str(item)
				if id == "" or seen.has(id):
					continue
				seen[id] = true
				clean.append(id)
		out[key] = clean
	return out


## --- Drag helpers (inner types; no global script name) --------------------


class MatchupBoardRow extends HBoxContainer:
	signal dropped(row_id: String, card_id: String, insert_at: int)
	const META := "matchup_rank"
	var row_id: String = ""

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		return typeof(data) == TYPE_DICTIONARY and str(data.get(META, "")) == "1"

	func _drop_data(at: Vector2, data: Variant) -> void:
		if typeof(data) != TYPE_DICTIONARY:
			return
		var insert_at := get_child_count()
		for i in range(get_child_count()):
			var c: Control = get_child(i) as Control
			if c == null:
				continue
			## Left-to-right insert: drop left of a chip's midpoint → that index.
			if at.x < c.position.x + c.size.x * 0.5:
				insert_at = i
				break
		dropped.emit(row_id, str(data.get("id", "")), insert_at)


class MatchupBoardChip extends PanelContainer:
	signal hovered(card_id: String, chip: Control)
	signal unhovered(chip: Control)
	signal drag_started
	const META := "matchup_rank"
	var card_id: String = ""

	func setup(
		p_id: String,
		card: Dictionary,
		fx_chip: Variant = null,
		chip_w: float = 120.0,
		icon_px: float = 72.0
	) -> void:
		card_id = p_id
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		## FX card_chip is already one framed chip — do not nest a second frame/name.
		if typeof(fx_chip) == TYPE_OBJECT and is_instance_valid(fx_chip) and fx_chip is Control:
			var empty := StyleBoxEmpty.new()
			add_theme_stylebox_override("panel", empty)
			fx_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			custom_minimum_size = fx_chip.custom_minimum_size
			add_child(fx_chip)
		else:
			## Local fallback: one frame, icon, single name.
			var chip_h: float = icon_px + 40.0
			custom_minimum_size = Vector2(chip_w, chip_h)
			const FRAME_PATH := "res://assets/matchup/card_frame.png"
			if ResourceLoader.exists(FRAME_PATH):
				var loaded = load(FRAME_PATH)
				if loaded is Texture2D:
					var wb := StyleBoxTexture.new()
					wb.texture = loaded as Texture2D
					wb.texture_margin_left = 30
					wb.texture_margin_top = 30
					wb.texture_margin_right = 30
					wb.texture_margin_bottom = 30
					wb.set_content_margin_all(8)
					add_theme_stylebox_override("panel", wb)
			var col := VBoxContainer.new()
			col.alignment = BoxContainer.ALIGNMENT_CENTER
			col.add_theme_constant_override("separation", 4)
			add_child(col)
			var tex := TextureRect.new()
			tex.texture = card.get("tex", null) as Texture2D
			tex.custom_minimum_size = Vector2(icon_px, icon_px)
			tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.add_child(tex)
			var name_l := Label.new()
			name_l.text = str(card.get("name", p_id))
			name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name_l.autowrap_mode = TextServer.AUTOWRAP_OFF
			name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			name_l.max_lines_visible = 1
			name_l.add_theme_font_size_override("font_size", 14)
			name_l.add_theme_color_override("font_color", Color("f0e6d8"))
			name_l.add_theme_color_override("font_outline_color", Color("100e0c"))
			name_l.add_theme_constant_override("outline_size", 2)
			name_l.custom_minimum_size = Vector2(chip_w - 20.0, 18.0)
			name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.add_child(name_l)
		tooltip_text = ""
		mouse_entered.connect(func() -> void: hovered.emit(card_id, self))
		mouse_exited.connect(func() -> void: unhovered.emit(self))

	func _get_drag_data(_at: Vector2) -> Variant:
		drag_started.emit()
		var preview := duplicate()
		preview.modulate = Color(1, 1, 1, 0.88)
		set_drag_preview(preview)
		return {META: "1", "id": card_id}
