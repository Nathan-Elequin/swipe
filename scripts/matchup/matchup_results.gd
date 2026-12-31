extends Control
## Matchup Mode — results screen (Your picks + Vs everyone).
## Contract API:
##   signal play_again ; signal back
##   show_results(kind, picks, catalog, community_by_group, fx)
##   update_community(group, community)
## fx may be null — fall back to plain controls. Never preload scripts/dev/*.

signal play_again
signal back

const COPY := preload("res://scripts/player_copy.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const Live := preload("res://scripts/matchup/matchup_live.gd")

## Crowd data below this many total picks is treated as too thin to compare.
const MIN_CROWD_PICKS := 5
## A single card needs at least this many games before its overall win rate counts.
const MIN_CARD_GAMES := 3
## Head-to-head pair needs at least this many decisions.
const MIN_PAIR_GAMES := 3

const _INK := Color("e8c36a")
const _INK_SOFT := Color("f0e6d8")
const _INK_MUTED := Color("e0d2b8")
const _OK := Color("8dcb8d")
const _WARN := Color("e07a3d")
const _WOOD := Color("1c1814")
const _WOOD_EDGE := Color("3a322b")

var _kind: String = "item"
var _picks: Array = []
var _catalog = null
var _community_by_group: Dictionary = {}
var _fx = null

var _root_col: VBoxContainer
var _tab_yours: Button
var _tab_crowd: Button
var _scroll: ScrollContainer
var _list: GridContainer
var _summary: Label
var _empty: Label
var _btn_again: Button
var _btn_back: Button
var _active_tab: String = "yours"
var _reveal_token: int = 0
var _built: bool = false


func _ready() -> void:
	if not _built:
		_build()


func show_results(
	kind: String,
	picks: Array,
	catalog,
	community_by_group: Dictionary,
	fx
) -> void:
	if not _built:
		_build()
	_kind = str(kind).strip_edges().to_lower()
	if _kind != "monster":
		_kind = "item"
	_picks = picks.duplicate(true) if picks != null else []
	_catalog = catalog
	_community_by_group = community_by_group.duplicate(true) if community_by_group != null else {}
	_fx = fx
	_active_tab = "yours"
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	move_to_front()
	_ensure_backdrop()
	_paint_tabs()
	_rebuild_list()
	if _fx != null and _fx.has_method("celebrate"):
		_fx.celebrate(self)
	if _fx != null and _fx.has_method("sfx"):
		_fx.sfx("done")


func update_community(group: int, community: Dictionary) -> void:
	var g: int = clampi(int(group), 1, 3)
	_community_by_group[g] = community.duplicate(true) if community != null else {}
	if not visible or not _built:
		return
	if _active_tab == "crowd":
		_rebuild_list()


func _build() -> void:
	_built = true
	name = "matchup_results"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 140
	visible = false
	add_to_group("key_modal")

	var dim := ColorRect.new()
	dim.name = "ResultsDim"
	dim.color = Color(0.05, 0.04, 0.03, 0.72)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var margin := MarginContainer.new()
	margin.name = "ResultsMargin"
	margin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	var panel := PanelContainer.new()
	panel.name = "ResultsPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_style_host_panel(panel)
	margin.add_child(panel)

	_root_col = VBoxContainer.new()
	_root_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_col.add_theme_constant_override("separation", 12)
	panel.add_child(_root_col)

	var title := Label.new()
	title.name = "ResultsTitle"
	title.text = COPY.text("matchup.results.title", "Your picks")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", _INK)
	title.add_theme_color_override("font_outline_color", Color("100e0c"))
	title.add_theme_constant_override("outline_size", 3)
	_root_col.add_child(title)

	var blurb := Label.new()
	blurb.name = "ResultsBlurb"
	blurb.text = COPY.text(
		"matchup.results.blurb",
		"Ten rounds done. See who you picked — then check how that lines up with everyone else."
	)
	blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.add_theme_font_size_override("font_size", 17)
	blurb.add_theme_color_override("font_color", _INK_SOFT)
	_root_col.add_child(blurb)

	var tabs := HBoxContainer.new()
	tabs.name = "ResultsTabs"
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 12)
	_root_col.add_child(tabs)

	_tab_yours = _make_tab(
		COPY.text("matchup.results.tab_yours", "Your picks"),
		func() -> void: _set_tab("yours")
	)
	_tab_crowd = _make_tab(
		COPY.text("matchup.results.tab_crowd", "Vs everyone"),
		func() -> void: _set_tab("crowd")
	)
	tabs.add_child(_tab_yours)
	tabs.add_child(_tab_crowd)

	_empty = Label.new()
	_empty.name = "ResultsEmpty"
	_empty.visible = false
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty.add_theme_font_size_override("font_size", 18)
	_empty.add_theme_color_override("font_color", _WARN)
	_root_col.add_child(_empty)

	_scroll = ScrollContainer.new()
	_scroll.name = "ResultsScroll"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_root_col.add_child(_scroll)

	## Grid hosts up to 10 winners on one screen; crowd tab may still scroll.
	_list = GridContainer.new()
	_list.name = "ResultsList"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.columns = 5
	_list.add_theme_constant_override("h_separation", 12)
	_list.add_theme_constant_override("v_separation", 12)
	_scroll.add_child(_list)

	_summary = Label.new()
	_summary.name = "ResultsSummary"
	_summary.visible = false
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary.add_theme_font_size_override("font_size", 16)
	_summary.add_theme_color_override("font_color", _OK)
	_root_col.add_child(_summary)

	var actions := HBoxContainer.new()
	actions.name = "ResultsActions"
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 16)
	_root_col.add_child(actions)

	_btn_again = _make_action(
		COPY.text("matchup.results.play_again", "Play again"),
		true,
		func() -> void: play_again.emit()
	)
	_btn_back = _make_action(
		COPY.text("matchup.results.back", "Back"),
		false,
		func() -> void: back.emit()
	)
	actions.add_child(_btn_again)
	actions.add_child(_btn_back)


func _ensure_backdrop() -> void:
	var existing: Node = get_node_or_null("MatchupBackdrop")
	if existing != null:
		existing.queue_free()
	if _fx != null and _fx.has_method("backdrop"):
		var bg: Control = _fx.backdrop()
		if bg != null and is_instance_valid(bg):
			bg.name = "MatchupBackdrop"
			bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
			bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(bg)
			move_child(bg, 0)


func _style_host_panel(panel: Variant) -> void:
	panel = Live.control(panel)
	if panel == null:
		return
	if _fx != null and _fx.has_method("style_panel"):
		_fx.style_panel(panel)
		return
	## Host panel stays a wood plate. Tab chrome belongs on the tab buttons only.
	var sb := StyleBoxFlat.new()
	sb.bg_color = _WOOD
	sb.border_color = Color("c4a574")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", sb)


func _make_tab(label: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.text = label
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	## Native tab.png is 192x64; keep height so the 9-slice does not squash.
	b.custom_minimum_size = Vector2(168, 64)
	_dress_tab(b)
	b.pressed.connect(on_press)
	return b


func _make_action(label: String, primary: bool, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = label
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(168, 52)
	_dress_button(b, primary)
	b.pressed.connect(on_press)
	return b


## tab.png: 192x64 blank tab, dark interior, 9-slice L/R 20 · T/B 16. Light text. Nearest.
func _dress_tab(b: Variant) -> void:
	b = Live.button(b)
	if b == null:
		return
	var tab_tex := _optional_tex("res://assets/matchup/tab.png")
	if tab_tex != null:
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var base := _tab_stylebox(tab_tex)
		for state in ["normal", "hover", "pressed", "disabled"]:
			var copy := base.duplicate() as StyleBoxTexture
			b.add_theme_stylebox_override(state, copy)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.add_theme_font_size_override("font_size", 18)
		## Dark interior → light ink.
		var light := Color("f0e6d8")
		b.add_theme_color_override("font_color", light)
		b.add_theme_color_override("font_hover_color", Color("e8c36a"))
		b.add_theme_color_override("font_pressed_color", Color("e8c36a"))
		b.add_theme_color_override("font_focus_color", light)
		b.add_theme_color_override("font_disabled_color", Color("9a8f7e"))
		return
	## No tab art yet — plain / fx fallback.
	_dress_button(b, false)


func _tab_stylebox(tex: Texture2D) -> StyleBoxTexture:
	var wb := StyleBoxTexture.new()
	wb.texture = tex
	wb.texture_margin_left = 20
	wb.texture_margin_right = 20
	wb.texture_margin_top = 16
	wb.texture_margin_bottom = 16
	wb.content_margin_left = 20
	wb.content_margin_right = 20
	wb.content_margin_top = 16
	wb.content_margin_bottom = 16
	return wb


func _dress_button(b: Variant, primary: bool) -> void:
	b = Live.button(b)
	if b == null:
		return
	if _fx != null and _fx.has_method("style_button"):
		_fx.style_button(b, primary)
		return
	## Plain controls when fx is missing — no plank textures required.
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("5a3a24") if primary else Color("2a2218")
	sb.border_color = Color("e8c36a") if primary else Color("c4a574")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	for state in ["normal", "hover", "pressed", "disabled"]:
		var copy := sb.duplicate() as StyleBoxFlat
		if state == "hover":
			copy.bg_color = copy.bg_color.lightened(0.08)
		elif state == "pressed":
			copy.bg_color = copy.bg_color.darkened(0.1)
		elif state == "disabled":
			copy.bg_color = Color("1a1612")
			copy.border_color = Color("3a322b")
		b.add_theme_stylebox_override(state, copy)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", Color("e8c36a") if primary else Color("d8cbb8"))


func _set_tab(which: String) -> void:
	_active_tab = which
	_paint_tabs()
	_rebuild_list()
	if _fx != null and _fx.has_method("sfx"):
		_fx.sfx("whoosh")


func _paint_tabs() -> void:
	_mark_tab(_tab_yours, _active_tab == "yours")
	_mark_tab(_tab_crowd, _active_tab == "crowd")


func _mark_tab(b: Variant, on: bool) -> void:
	b = Live.button(b)
	if b == null:
		return
	b.set_pressed_no_signal(on)
	b.modulate = Color(1, 1, 1, 1) if on else Color(0.82, 0.78, 0.72, 1)


func _rebuild_list() -> void:
	_reveal_token += 1
	var token: int = _reveal_token
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_empty.visible = false
	_summary.visible = false
	_scroll.visible = true

	if _picks.is_empty():
		_show_empty(COPY.text(
			"matchup.results.no_picks",
			"No picks in this run yet. Play a quick run, then come back."
		))
		return

	if _active_tab == "yours":
		_fill_yours(token)
	else:
		_fill_crowd(token)


func _show_empty(msg: String) -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_scroll.visible = false
	_empty.visible = true
	_empty.text = msg
	_summary.visible = false


func _fill_yours(token: int) -> void:
	## 5×2 grid so all 10 winners fit one screen, each showing who they beat.
	if _list is GridContainer:
		(_list as GridContainer).columns = 5
	var rows: Array = []
	var n: int = _picks.size()
	for i in range(n):
		var pick: Dictionary = _as_dict(_picks[i])
		if pick.is_empty():
			continue
		var row := _winner_row(pick, i + 1, n)
		row.modulate.a = 0.0
		_list.add_child(row)
		rows.append(row)
	if rows.is_empty():
		_show_empty(COPY.text(
			"matchup.results.no_picks",
			"No picks in this run yet. Play a quick run, then come back."
		))
		return
	_stagger_reveal(rows, token)


func _fill_crowd(token: int) -> void:
	if not _crowd_has_any_signal():
		_show_empty(COPY.text(
			"matchup.results.not_enough",
			"Not enough picks yet from everyone else. Check back after more people play."
		))
		return

	## Crowd rows are taller — use fewer columns so text stays readable.
	if _list is GridContainer:
		(_list as GridContainer).columns = 2

	## Score first so a fully-thin set can show the honest empty state without building rows.
	var scored: Array = []
	var agreed := 0
	var compared := 0
	var n: int = _picks.size()
	for i in range(n):
		var pick: Dictionary = _as_dict(_picks[i])
		if pick.is_empty():
			continue
		var cmp: Dictionary = _compare_pick(pick)
		scored.append({"pick": pick, "cmp": cmp, "i": i + 1})
		if bool(cmp.get("comparable", false)) and not bool(cmp.get("thin", true)):
			compared += 1
			if bool(cmp.get("agreed", false)):
				agreed += 1

	if scored.is_empty() or compared == 0:
		_show_empty(COPY.text(
			"matchup.results.not_enough",
			"Not enough picks yet from everyone else. Check back after more people play."
		))
		return

	var rows: Array = []
	for entry in scored:
		var row := _crowd_row(entry["pick"], entry["cmp"], int(entry["i"]), n)
		row.modulate.a = 0.0
		_list.add_child(row)
		rows.append(row)

	_summary.visible = true
	_summary.add_theme_color_override("font_color", _OK)
	var pct: int = int(round(100.0 * float(agreed) / float(compared)))
	_summary.text = COPY.text(
		"matchup.results.agreement",
		"You matched the crowd on %d of %d comparable picks (%d%%)."
	) % [agreed, compared, pct]
	_stagger_reveal(rows, token)


func _stagger_reveal(rows: Array, token: int) -> void:
	var reduce: bool = JuiceUi.reduce_motion_enabled(self)
	if reduce or rows.is_empty():
		for r in rows:
			var item := Live.canvas_item(r)
			if item != null:
				item.modulate.a = 1.0
		return
	## Quick stagger: ~0.05s between cards, short fade.
	for i in range(rows.size()):
		var row := Live.canvas_item(rows[i])
		if row == null:
			continue
		var delay: float = 0.05 * float(i)
		var tw: Tween = JuiceUi.process_tween(self)
		if tw == null:
			row.modulate.a = 1.0
			continue
		tw.tween_interval(delay)
		tw.tween_property(row, "modulate:a", 1.0, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		## If a rebuild started mid-reveal, stop applying further tweens.
		if token != _reveal_token:
			break


func _winner_row(pick: Dictionary, round_i: int, total: int) -> Control:
	## Compact cell: winner chip + "beat" + loser name. No duplicate labels.
	var host := _row_shell()
	host.custom_minimum_size = Vector2(300, 236)
	var col: VBoxContainer = host.get_node("Col")
	var head := Label.new()
	head.text = COPY.text("matchup.results.round", "Round %d of %d") % [round_i, total]
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_size_override("font_size", 16)
	head.add_theme_color_override("font_color", _INK_SOFT)
	col.add_child(head)

	var winner_id: String = str(pick.get("winner", ""))
	var loser_id: String = str(pick.get("loser", ""))
	var group: int = clampi(int(pick.get("group", 1)), 1, 3)
	var mid := CenterContainer.new()
	col.add_child(mid)
	mid.add_child(_card_slot(winner_id, group, true))

	var beat := Label.new()
	beat.text = COPY.text("matchup.results.beat_line", "beat %s") % _card_name(loser_id)
	beat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	beat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	beat.add_theme_font_size_override("font_size", 18)
	beat.add_theme_color_override("font_color", Color("f4ede3"))
	col.add_child(beat)

	if bool(pick.get("close", false)):
		var close_lab := Label.new()
		close_lab.text = COPY.text("matchup.results.close_mark", "Close win")
		close_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		close_lab.add_theme_font_size_override("font_size", 13)
		close_lab.add_theme_color_override("font_color", Color("7ec8d4"))
		col.add_child(close_lab)

	var gname := Label.new()
	gname.text = _group_label(group)
	gname.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gname.add_theme_font_size_override("font_size", 16)
	gname.add_theme_color_override("font_color", _INK_SOFT)
	col.add_child(gname)
	return host


func _crowd_row(pick: Dictionary, cmp: Dictionary, round_i: int, total: int) -> Control:
	var host := _row_shell()
	var col: VBoxContainer = host.get_node("Col")
	var head := Label.new()
	head.text = COPY.text("matchup.results.round", "Round %d of %d") % [round_i, total]
	head.add_theme_font_size_override("font_size", 13)
	head.add_theme_color_override("font_color", _INK_MUTED)
	col.add_child(head)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	col.add_child(body)

	var winner_id: String = str(pick.get("winner", ""))
	var loser_id: String = str(pick.get("loser", ""))
	var group: int = clampi(int(pick.get("group", 1)), 1, 3)
	body.add_child(_card_slot(winner_id, group, true))
	var vs := Label.new()
	vs.text = COPY.text("matchup.results.vs", "beat")
	vs.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	vs.add_theme_font_size_override("font_size", 14)
	vs.add_theme_color_override("font_color", _INK_MUTED)
	body.add_child(vs)
	body.add_child(_card_slot(loser_id, group, false))

	var detail := VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 2)
	body.add_child(detail)

	var verdict := Label.new()
	verdict.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	verdict.add_theme_font_size_override("font_size", 15)
	detail.add_child(verdict)

	var source := Label.new()
	source.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	source.add_theme_font_size_override("font_size", 12)
	source.add_theme_color_override("font_color", _INK_MUTED)
	detail.add_child(source)

	if bool(cmp.get("thin", true)):
		verdict.add_theme_color_override("font_color", _WARN)
		verdict.text = COPY.text(
			"matchup.results.row_thin",
			"Not enough picks yet for this pair."
		)
		source.text = ""
	elif bool(cmp.get("agreed", false)):
		verdict.add_theme_color_override("font_color", _OK)
		verdict.text = COPY.text(
			"matchup.results.row_agree",
			"Crowd agrees — most picks went your way."
		)
		source.text = str(cmp.get("source_label", ""))
	else:
		verdict.add_theme_color_override("font_color", _WARN)
		var crowd_id: String = str(cmp.get("crowd_winner", loser_id))
		verdict.text = COPY.text(
			"matchup.results.row_disagree",
			"Crowd leans %s."
		) % _card_name(crowd_id)
		source.text = str(cmp.get("source_label", ""))
	return host


func _row_shell() -> PanelContainer:
	var pan := PanelContainer.new()
	pan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _fx != null and _fx.has_method("style_panel"):
		_fx.style_panel(pan)
	else:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("14110e")
		sb.border_color = _WOOD_EDGE
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(8)
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		sb.content_margin_top = 10
		sb.content_margin_bottom = 10
		pan.add_theme_stylebox_override("panel", sb)
	var col := VBoxContainer.new()
	col.name = "Col"
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	pan.add_child(col)
	return pan


func _card_slot(card_id: String, group: int, winner: bool) -> Control:
	var card: Dictionary = _lookup_card(card_id, group)
	## One clean chip (icon + single name) — no nested duplicate labels.
	if _fx != null and _fx.has_method("card_chip"):
		## Wide enough for most names without heavy ellipsis; tooltip still has the full name.
		var chip: Control = _fx.card_chip(card, true, 156.0, 64.0)
		if chip != null and is_instance_valid(chip):
			if not winner:
				chip.modulate = Color(0.72, 0.7, 0.68, 1)
			return chip
	if _fx != null and _fx.has_method("card_view"):
		var view: Control = _fx.card_view(card, true)
		if view != null and is_instance_valid(view):
			if not winner:
				view.modulate = Color(0.72, 0.7, 0.68, 1)
			return view
	## Plain fallback: name plate (optional frame texture).
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(112, 120)
	var frame := _optional_tex("res://assets/matchup/card_frame.png")
	if frame != null:
		var wb := StyleBoxTexture.new()
		wb.texture = frame
		wb.texture_margin_left = 30
		wb.texture_margin_top = 30
		wb.texture_margin_right = 30
		wb.texture_margin_bottom = 30
		wb.set_content_margin_all(8)
		box.add_theme_stylebox_override("panel", wb)
		box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	else:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("2a2218") if winner else Color("1a1612")
		sb.border_color = Color("e8c36a") if winner else Color("5a4a38")
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(6)
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		sb.content_margin_top = 8
		sb.content_margin_bottom = 8
		box.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	box.add_child(v)
	var tex: Texture2D = card.get("tex", null) as Texture2D
	if tex != null:
		var icon := TextureRect.new()
		icon.texture = tex
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(64, 64)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		v.add_child(icon)
	var lab := Label.new()
	lab.text = str(card.get("name", card_id))
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.add_theme_font_size_override("font_size", 12)
	lab.add_theme_color_override("font_color", _INK_SOFT if winner else _INK_MUTED)
	v.add_child(lab)
	if not winner:
		box.modulate = Color(0.78, 0.76, 0.74, 1)
	return box


func _lookup_card(card_id: String, group: int) -> Dictionary:
	if _catalog != null and _catalog.has_method("card"):
		var c = _catalog.card(_kind, card_id)
		if typeof(c) == TYPE_DICTIONARY and not c.is_empty():
			return c
	return {
		"id": card_id,
		"kind": _kind,
		"group": group,
		"name": card_id.capitalize().replace("_", " "),
		"text": "",
		"stats": "",
		"tex": null,
	}


func _card_name(card_id: String) -> String:
	if card_id.strip_edges() == "":
		return "?"
	var c: Dictionary = _lookup_card(card_id, 1)
	return str(c.get("name", card_id))


func _group_label(group: int) -> String:
	if _catalog != null and _catalog.has_method("group_name"):
		var named = _catalog.group_name(_kind, group)
		if str(named).strip_edges() != "":
			return str(named)
	return COPY.rank_name(group, _kind)


func _as_dict(raw) -> Dictionary:
	if typeof(raw) == TYPE_DICTIONARY:
		return raw
	return {}


func _community_for(group: int) -> Dictionary:
	var g: int = clampi(int(group), 1, 3)
	var raw = _community_by_group.get(g, {})
	if typeof(raw) != TYPE_DICTIONARY:
		return {}
	return raw


func _crowd_has_any_signal() -> bool:
	for g in [1, 2, 3]:
		var com: Dictionary = _community_for(g)
		if com.is_empty():
			continue
		if int(com.get("total_picks", 0)) >= MIN_CROWD_PICKS:
			return true
		var cards = com.get("cards", {})
		if typeof(cards) == TYPE_DICTIONARY:
			for cid in cards.keys():
				var row = cards[cid]
				if typeof(row) == TYPE_DICTIONARY and int(row.get("games", 0)) >= MIN_CARD_GAMES:
					return true
		var pairs = com.get("pairs", {})
		if typeof(pairs) == TYPE_DICTIONARY:
			for key in pairs.keys():
				var arr = pairs[key]
				if typeof(arr) == TYPE_ARRAY and arr.size() >= 2:
					if int(arr[0]) + int(arr[1]) >= MIN_PAIR_GAMES:
						return true
	return false


## Returns {thin, comparable, agreed, crowd_winner, source_label, source}.
func _compare_pick(pick: Dictionary) -> Dictionary:
	var winner: String = str(pick.get("winner", ""))
	var loser: String = str(pick.get("loser", ""))
	var group: int = clampi(int(pick.get("group", 1)), 1, 3)
	var com: Dictionary = _community_for(group)
	if com.is_empty() or winner == "" or loser == "":
		return {"thin": true, "comparable": false, "agreed": false, "crowd_winner": "", "source_label": "", "source": ""}

	var pair_key: String = _pair_key(winner, loser)
	var pairs = com.get("pairs", {})
	if typeof(pairs) == TYPE_DICTIONARY and pairs.has(pair_key):
		var arr = pairs[pair_key]
		if typeof(arr) == TYPE_ARRAY and arr.size() >= 2:
			var a_id: String = pair_key.get_slice("|", 0)
			var b_id: String = pair_key.get_slice("|", 1)
			var a_wins: int = int(arr[0])
			var b_wins: int = int(arr[1])
			var games: int = a_wins + b_wins
			if games >= MIN_PAIR_GAMES:
				var crowd_w: String = a_id if a_wins >= b_wins else b_id
				## Exact tie → treat as thin / not comparable rather than inventing a lean.
				if a_wins == b_wins:
					return {
						"thin": true,
						"comparable": false,
						"agreed": false,
						"crowd_winner": "",
						"source_label": COPY.text(
							"matchup.results.source_h2h_tie",
							"Head-to-head: tied so far (%d–%d)."
						) % [a_wins, b_wins],
						"source": "h2h",
					}
				var label: String = COPY.text(
					"matchup.results.source_h2h",
					"From head-to-head picks (%d–%d)."
				) % [a_wins if crowd_w == a_id else b_wins, b_wins if crowd_w == a_id else a_wins]
				return {
					"thin": false,
					"comparable": true,
					"agreed": crowd_w == winner,
					"crowd_winner": crowd_w,
					"source_label": label,
					"source": "h2h",
				}

	## Fallback: overall win rates for each card, clearly labeled.
	var cards = com.get("cards", {})
	if typeof(cards) != TYPE_DICTIONARY:
		return {"thin": true, "comparable": false, "agreed": false, "crowd_winner": "", "source_label": "", "source": ""}
	var w_row = cards.get(winner, {})
	var l_row = cards.get(loser, {})
	if typeof(w_row) != TYPE_DICTIONARY or typeof(l_row) != TYPE_DICTIONARY:
		return {"thin": true, "comparable": false, "agreed": false, "crowd_winner": "", "source_label": "", "source": ""}
	var w_games: int = int(w_row.get("games", 0))
	var l_games: int = int(l_row.get("games", 0))
	if w_games < MIN_CARD_GAMES or l_games < MIN_CARD_GAMES:
		return {"thin": true, "comparable": false, "agreed": false, "crowd_winner": "", "source_label": "", "source": ""}
	var w_rate: float = _win_rate(w_row)
	var l_rate: float = _win_rate(l_row)
	if is_equal_approx(w_rate, l_rate):
		return {
			"thin": true,
			"comparable": false,
			"agreed": false,
			"crowd_winner": "",
			"source_label": COPY.text(
				"matchup.results.source_overall_tie",
				"Overall win rates are tied so far — not enough to lean."
			),
			"source": "overall",
		}
	var crowd_w2: String = winner if w_rate > l_rate else loser
	var label2: String = COPY.text(
		"matchup.results.source_overall",
		"From overall win rates (not this exact pair): %s %d%% · %s %d%%."
	) % [
		_card_name(winner), int(round(w_rate * 100.0)),
		_card_name(loser), int(round(l_rate * 100.0)),
	]
	return {
		"thin": false,
		"comparable": true,
		"agreed": crowd_w2 == winner,
		"crowd_winner": crowd_w2,
		"source_label": label2,
		"source": "overall",
	}


func _win_rate(row: Dictionary) -> float:
	var games: int = int(row.get("games", 0))
	if games <= 0:
		return 0.0
	if row.has("rating") and typeof(row.get("rating")) in [TYPE_FLOAT, TYPE_INT]:
		## rating may already be a strength score; prefer wins/games when present.
		pass
	var wins: int = int(row.get("wins", 0))
	return float(wins) / float(games)


func _pair_key(a: String, b: String) -> String:
	if a < b:
		return "%s|%s" % [a, b]
	return "%s|%s" % [b, a]


func _optional_tex(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	var res = load(path)
	return res as Texture2D
