extends Control
## Bestiary / Curiosities / Will / Outings. Never prints the word Tier.
## Outings: the last ten trips, one per page turn, then the sheet of Grandpa's dares,
## then the Bests page (personal bests, kept for good).

signal closed
signal replay_intro

const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const COPY := preload("res://scripts/player_copy.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const AwaitUtil := preload("res://scripts/await_util.gd")
const RUN_RECORD := preload("res://scripts/run_record.gd")
const RUN_DARES := preload("res://scripts/run_dares.gd")
const RUN_BESTS := preload("res://scripts/run_bests.gd")
const DESIGNED_WITH := preload("res://scripts/designed_with.gd")
const FILTER := preload("res://scripts/cabin/journal_filter.gd")
const PX := 4.0

var cabin
var extra: Dictionary = {}
var lore: Dictionary = {}
var catalog: Dictionary = {}
var art
var tab: String = "bestiary"
var page: int = 0
var _book: TextureRect
var _left_name
var _left_grade
var _left_ability
var _portrait: TextureRect
var _right: RichTextLabel
var _out_left: RichTextLabel
var _out_right: RichTextLabel
var _footer
var _replay: Button
var _scribble: TextureRect
var _cover: TextureRect
var _wells: Array = []
var _photos: Array = []
var _tab_buttons: Array = []
var _item_grid: Control
var _turn_l: ColorRect
var _turn_r: ColorRect
var _close_btn: Button
var _veil: CanvasItem
var _closing: bool = false
var _turning: bool = false
var _book_base_y: float = 0.0
## Search and sort on the monster and item pages (scripts/cabin/journal_filter.gd).
var _search: LineEdit
var _sort_btn: Button
var query: String = ""
var sort: String = "book"


func setup(p_cabin, p_extra: Dictionary, p_lore: Dictionary, p_catalog: Dictionary, p_art) -> void:
	cabin = p_cabin
	extra = p_extra
	lore = p_lore
	catalog = p_catalog
	art = p_art
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	## Opt-in so KeyPlay scopes Esc / Tab / letter keys to the journal while it is open.
	add_to_group("key_modal")
	set_process_unhandled_input(true)
	visible = false
	var v := KIT.veil()
	_veil = v
	v.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			close()
	)
	add_child(v)
	var origin: Array = extra.get("overlay_origins", {}).get("overlays/journal_spread.png", [20, 10])
	_book = KIT.tex_rect("overlays/journal_spread.png", Vector2(float(origin[0]), float(origin[1])), Vector2(380, 240), 0)
	_book.mouse_filter = Control.MOUSE_FILTER_STOP
	_book.pivot_offset = _book.size * 0.5
	_book_base_y = _book.position.y
	add_child(_book)
	_cover = KIT.tex_rect("overlays/journal_cover.png", Vector2(float(origin[0]), float(origin[1])), Vector2(380, 240), 6)
	_cover.name = "journal_cover"
	_cover.set_meta("key_space", true)
	_cover.visible = false
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.gui_input.connect(_on_cover)
	add_child(_cover)
	var tabs: Dictionary = extra.get("journal_tabs", {})
	var tab_ids := ["bestiary", "items", "will", "outings"]
	var tab_keys := ["bestiary", "items", "memories", "outings"]
	for i in tab_ids.size():
		var t: String = str(tab_ids[i])
		var pos: Array = tabs.get(t, [366, 30 + i * 36])
		var b := TextureButton.new()
		b.texture_normal = KIT.load_tex("overlays/journal_tab_%s.png" % t)
		b.texture_hover = KIT.load_tex("overlays/journal_tab_%s_hover.png" % t)
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_KEEP
		b.position = _book.position + Vector2(float(pos[0]) - 8.0, float(pos[1])) * PX
		b.size = Vector2(40, 40) * PX
		b.z_index = 3
		var tt: String = str(tab_keys[i])
		_tab_buttons.append(b)
		b.pressed.connect(func() -> void:
			tab = tt
			page = 0
			_refresh()
		)
		b.mouse_entered.connect(func() -> void:
			if cabin:
				cabin.show_hover_tag_left("journal.tab.%s" % tt, b, {}, "Outings" if tt == "outings" else "")
		)
		b.mouse_exited.connect(func() -> void:
			if cabin:
				cabin.hide_hover_tag()
		)
		add_child(b)
	var lp: Array = extra.get("journal_pages", {}).get("left", [22, 18, 166, 204])
	var rp: Array = extra.get("journal_pages", {}).get("right", [196, 18, 166, 204])
	var port: Array = extra.get("journal_portrait", [62, 34, 64, 64])
	_portrait = TextureRect.new()
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.position = _book.position + Vector2(float(port[0]), float(port[1])) * PX
	_portrait.size = Vector2(float(port[2]), float(port[3])) * PX
	add_child(_portrait)
	_left_name = KIT.raw_label("", 26, KIT.INK)
	_left_name.position = Vector2(_portrait.position.x - 48.0, _portrait.position.y + _portrait.size.y + 8.0)
	_left_name.size = Vector2(float(lp[2]), 22) * PX
	_left_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_left_name)
	_left_grade = KIT.raw_label("", 18, KIT.MUTED_INK)
	_left_grade.position = _left_name.position + Vector2(0, 28)
	_left_grade.size = _left_name.size
	_left_grade.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_left_grade)
	_left_ability = KIT.raw_label("", 16, KIT.MUTED_INK)
	_left_ability.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_left_ability.position = _left_grade.position + Vector2(0, 24)
	_left_ability.size = Vector2(float(lp[2]), 40) * PX
	add_child(_left_ability)
	_right = RichTextLabel.new()
	_right.fit_content = false
	_right.scroll_active = true
	_right.position = _book.position + Vector2(float(rp[0]), float(rp[1])) * PX
	## Stops short of the tabs, which lie over the page's right edge.
	_right.size = Vector2(float(rp[2]) - 12.0, float(rp[3])) * PX
	_right.add_theme_font_size_override("normal_font_size", 20)
	_right.add_theme_color_override("default_color", KIT.INK)
	add_child(_right)
	## The list sits under the picture frame printed on the left page.
	var list_top: float = _portrait.position.y + _portrait.size.y + 10.0 * PX
	_out_left = _page_text(Vector2(_book.position.x + float(lp[0]) * PX, list_top), Vector2(float(lp[2]) * PX, _book.position.y + (float(lp[1]) + float(lp[3])) * PX - list_top), 19)
	_out_right = _page_text(_right.position, _right.size, 20)
	_scribble = TextureRect.new()
	_scribble.name = "journal_scribble"
	_scribble.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_scribble.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_scribble.stretch_mode = TextureRect.STRETCH_KEEP
	_scribble.texture = KIT.load_tex("overlays/journal_scribble.png")
	_scribble.position = _right.position
	var lore_native := Vector2(float(rp[2]), float(rp[3]))
	var scrib_native := Vector2(166, 80)
	scrib_native.x = minf(scrib_native.x, lore_native.x)
	scrib_native.y = minf(scrib_native.y, lore_native.y)
	_scribble.size = scrib_native * PX
	_scribble.visible = false
	_scribble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_scribble)
	_item_grid = Control.new()
	_item_grid.position = _book.position + Vector2(22, 18) * PX
	_item_grid.size = Vector2(340, 204) * PX
	_item_grid.visible = false
	_item_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_item_grid)
	## Direction A stills already include characters — no cs_sprites_* overlay on thumbs.
	var memory_shots := ["cutscenes/intro_p1.png", "cutscenes/intro_p2.png"]
	for w in 2:
		var stem := "a" if w == 0 else "b"
		var well_pos := _book.position + Vector2(48.0 + float(w) * 130.0, 48.0) * PX
		var photo := TextureRect.new()
		photo.name = "journal_memory_%s" % stem
		photo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		photo.texture = KIT.load_tex(memory_shots[w])
		photo.position = well_pos + Vector2(10, 5) * PX
		photo.size = Vector2(100, 62) * PX
		photo.z_index = 2
		photo.visible = false
		photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(photo)
		_photos.append(photo)
		var well := TextureRect.new()
		well.name = "journal_photo_tape_%s" % stem
		well.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		well.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		well.stretch_mode = TextureRect.STRETCH_KEEP
		well.texture = KIT.load_tex("overlays/journal_photo_tape_%s.png" % stem)
		well.position = well_pos
		well.size = Vector2(120, 72) * PX
		well.z_index = 3
		well.visible = false
		well.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(well)
		_wells.append(well)
	_turn_l = ColorRect.new()
	_turn_l.color = Color("e8c36a33")
	_turn_l.position = _book.position
	_turn_l.size = Vector2(_book.size.x * 0.22, _book.size.y)
	_turn_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_turn_l.z_index = 1
	add_child(_turn_l)
	_turn_r = ColorRect.new()
	_turn_r.color = Color("e8c36a33")
	_turn_r.position = Vector2(_book.position.x + _book.size.x * 0.55, _book.position.y)
	_turn_r.size = Vector2(_book.size.x * 0.45, _book.size.y)
	_turn_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_turn_r.z_index = 1
	add_child(_turn_r)
	_footer = KIT.raw_label("", 16, KIT.MUTED)
	_footer.position = Vector2(80, 232 * PX)
	_footer.size = Vector2(1520, 28)
	_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_footer)
	_replay = KIT.choice_tag("journal.will.replay", Vector2(120, 16))
	_replay.position = _book.position + Vector2(48, 140) * PX
	_replay.z_index = 2
	_replay.visible = false
	_replay.pressed.connect(func() -> void:
		close()
		replay_intro.emit()
	)
	add_child(_replay)
	_build_search()
	_close_btn = KIT.choice_tag("journal.close", Vector2(80, 16))
	_close_btn.position = KIT.pt(170, 232)
	_close_btn.z_index = 2
	_close_btn.pressed.connect(close)
	add_child(_close_btn)
	_book.gui_input.connect(_on_book)


## A search box and a sort button along the foot of the left page.
func _build_search() -> void:
	_search = LineEdit.new()
	_search.name = "journal_search"
	_search.placeholder_text = KIT.copy_text("journal.search")
	_search.clear_button_enabled = true
	_search.position = _book.position + Vector2(22, 196) * PX
	_search.size = Vector2(95, 13) * PX
	_search.z_index = 2
	_search.add_theme_font_size_override("font_size", 20)
	_search.add_theme_color_override("font_color", KIT.INK)
	_search.add_theme_color_override("font_placeholder_color", KIT.MUTED_INK)
	_search.add_theme_color_override("caret_color", KIT.INK)
	for state in ["normal", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("f3e6c8")
		sb.border_color = KIT.MUTED_INK if state == "normal" else Color("8a5a2e")
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(0)  # polish batch 4: square ink corners like the journal's plank tags
		sb.content_margin_left = 12
		sb.content_margin_right = 8
		_search.add_theme_stylebox_override(state, sb)
	_search.text_changed.connect(func(t: String) -> void:
		query = t
		page = 0
		_refresh()
	)
	_search.visible = false
	add_child(_search)
	_sort_btn = KIT.choice_tag("journal.sort.book", Vector2(64, 13))
	_sort_btn.name = "journal_sort"
	_sort_btn.position = _search.position + Vector2(_search.size.x + 12.0, 0)
	_sort_btn.z_index = 2
	_sort_btn.pressed.connect(func() -> void:
		sort = FILTER.next_sort(sort)
		page = 0
		_refresh()
	)
	_sort_btn.visible = false
	add_child(_sort_btn)


## True while the player is typing in the search box, so the cabin leaves the keys alone.
func typing() -> bool:
	return visible and _search != null and _search.has_focus()


func _sync_search() -> void:
	var on: bool = (tab == "bestiary" or tab == "items") and (_cover == null or not _cover.visible)
	_search.visible = on
	_sort_btn.visible = on
	_sort_btn.text = KIT.copy_text("journal.sort." + sort)
	if not on and _search.has_focus():
		_search.release_focus()


## The rows for this tab after the search and the sort.
func shown_rows(kind: String) -> Array:
	var order: Array = []
	if cabin != null:
		order = cabin.met_monsters.keys() if kind == "bestiary" else cabin.seen.keys()
	return FILTER.apply(_ids(kind), query, sort, order)


func open_journal(start_tab: String = "bestiary") -> void:
	if _closing:
		return
	tab = "memories" if start_tab == "will" else start_tab
	page = 0
	query = ""
	if _search:
		_search.text = ""
	visible = true
	KIT.cue(cabin.sfx if cabin else null, &"cabin.book_open")
	_play_open_anim()
	if _cover != null and _cover.texture != null:
		_present_cover()
	else:
		_refresh()


func _play_open_anim() -> void:
	## Scrim alpha 0→0.15; book y +40→0 + scale 0.94→1.0, 0.22 BACK. RM: 0.1 fade.
	if _veil != null:
		_veil.modulate.a = 0.0
	_book.modulate.a = 0.0
	_book.scale = Vector2.ONE
	_book.position.y = _book_base_y
	if JuiceUi.reduce_motion_enabled(self) or (cabin != null and bool(cabin.get("reduce_motion"))):
		var tw_rm := JuiceUi.process_tween(self)
		if tw_rm != null:
			tw_rm.set_parallel(true)
			tw_rm.tween_property(_book, "modulate:a", 1.0, 0.1)
			if _veil != null:
				tw_rm.tween_property(_veil, "modulate:a", 0.15, 0.1)
		return
	_book.position.y = _book_base_y + 40.0
	_book.scale = Vector2.ONE * 0.94
	_book.pivot_offset = _book.size * 0.5
	var tw := JuiceUi.process_tween(self)
	if tw == null:
		return
	tw.set_parallel(true)
	if _veil != null:
		tw.tween_property(_veil, "modulate:a", 0.15, 0.22)
	tw.tween_property(_book, "modulate:a", 1.0, 0.22)
	tw.tween_property(_book, "position:y", _book_base_y, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_book, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func open_spread() -> void:
	_refresh()


func show_tab(which: String) -> void:
	tab = "memories" if which == "will" else which
	page = 0
	open_spread()


func _present_cover() -> void:
	for b in _tab_buttons:
		if b is CanvasItem:
			b.visible = false
	if _portrait:
		_portrait.visible = false
	if _left_name:
		_left_name.visible = false
	if _left_grade:
		_left_grade.visible = false
	if _left_ability:
		_left_ability.visible = false
	if _right:
		_right.visible = false
	if _scribble:
		_scribble.visible = false
	if _item_grid:
		_item_grid.visible = false
	for well in _wells:
		well.visible = false
	for photo in _photos:
		photo.visible = false
	if _replay:
		_replay.visible = false
	if _turn_l:
		_turn_l.visible = false
	if _turn_r:
		_turn_r.visible = false
	if _footer:
		_footer.visible = false
	if _close_btn:
		_close_btn.visible = false
	_cover.visible = true
	_cover.mouse_filter = Control.MOUSE_FILTER_STOP
	_cover.z_index = 6
	_sync_search()


func _on_cover(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		open_spread()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _closing:
		return
	if typing():
		## Esc leaves the search box; a second Esc closes the journal.
		if event.is_action_pressed("ui_cancel"):
			if _search != null and _search.has_focus():
				_search.release_focus()
				get_viewport().set_input_as_handled()
			else:
				close()
				get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var ke := event as InputEventKey
	if ke.keycode == KEY_ESCAPE or event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
		return
	## Cover is a click-to-open page; Space / Enter opens the spread.
	if _cover != null and _cover.visible:
		if ke.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER] or event.is_action_pressed("ui_accept"):
			open_spread()
			get_viewport().set_input_as_handled()
		return
	## Left / Right turn the page (same path as a click on the page edge).
	if ke.keycode == KEY_LEFT or event.is_action_pressed("ui_left"):
		_turn(-1)
		get_viewport().set_input_as_handled()
		return
	if ke.keycode == KEY_RIGHT or event.is_action_pressed("ui_right"):
		_turn(1)
		get_viewport().set_input_as_handled()
		return
	if ke.keycode >= KEY_1 and ke.keycode <= KEY_4:
		var tab_ids := ["bestiary", "items", "memories", "outings"]
		var idx: int = ke.keycode - KEY_1
		if idx >= 0 and idx < tab_ids.size():
			tab = tab_ids[idx]
			page = 0
			_refresh()
			get_viewport().set_input_as_handled()


func close() -> void:
	if not visible or _closing:
		return
	_closing = true
	if _search and _search.has_focus():
		_search.release_focus()
	KIT.cue(cabin.sfx if cabin else null, &"cabin.book_close")
	var tw: Tween
	if JuiceUi.reduce_motion_enabled(self) or (cabin != null and bool(cabin.get("reduce_motion"))):
		tw = JuiceUi.pulse_out(self, _book, 0.1)
		if _veil != null and tw != null:
			tw.parallel().tween_property(_veil, "modulate:a", 0.0, 0.1)
	else:
		tw = JuiceUi.process_tween(self)
		if tw != null:
			tw.set_parallel(true)
			tw.tween_property(_book, "position:y", _book_base_y + 40.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(_book, "scale", Vector2.ONE * 0.94, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(_book, "modulate:a", 0.0, 0.14)
			if _veil != null:
				tw.tween_property(_veil, "modulate:a", 0.0, 0.14)
	if tw != null:
		await AwaitUtil.bound_tween(self, tw)
	visible = false
	_closing = false
	_book.position.y = _book_base_y
	_book.scale = Vector2.ONE
	_book.modulate.a = 1.0
	closed.emit()


func _ids(kind: String) -> Array:
	var out: Array = []
	if kind == "bestiary":
		var mons: Variant = catalog.get("monsters", [])
		if typeof(mons) != TYPE_ARRAY:
			return out
		for raw in mons:
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			var mid: String = str((raw as Dictionary).get("id", ""))
			if cabin != null and bool(cabin.met_monsters.get(mid, false)):
				out.append(raw)
		return out
	for it in catalog.get("items", []):
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str(it.get("status", "live")) != "live":
			continue
		if BucketRules.of_card(it) == -1:
			continue
		var iid: String = str(it.get("id", ""))
		if cabin != null and (bool(cabin.seen.get(iid, false)) or cabin.is_swiped(iid)):
			out.append(it)
	return out


func _refresh() -> void:
	if _cover:
		_cover.visible = false
		_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for b in _tab_buttons:
		if b is CanvasItem:
			b.visible = true
	if _turn_l:
		_turn_l.visible = true
	if _turn_r:
		_turn_r.visible = true
	if _footer:
		_footer.visible = true
	if _close_btn:
		_close_btn.visible = true
	if _item_grid:
		_item_grid.visible = false
		for c in _item_grid.get_children():
			c.queue_free()
	for i in _wells.size():
		_wells[i].visible = tab == "memories"
		if i < _photos.size():
			_photos[i].visible = tab == "memories"
	if _scribble:
		_scribble.visible = false
	_replay.visible = tab == "memories"
	_portrait.visible = tab == "bestiary"
	_left_name.visible = tab != "items"
	_left_grade.visible = tab == "bestiary"
	_left_ability.visible = false
	_right.visible = tab == "bestiary"
	_out_left.visible = tab == "outings"
	_out_right.visible = tab == "outings"
	_sync_search()
	if tab == "outings":
		_left_name.visible = false
		_refresh_outings()
		return
	if tab == "memories":
		_left_name.text = ""
		_left_grade.text = ""
		_left_ability.text = ""
		_right.text = ""
		_footer.text = KIT.copy_text("journal.tab.memories")
		return
	var all: Array = _ids("bestiary" if tab == "bestiary" else "items")
	var rows: Array = shown_rows("bestiary" if tab == "bestiary" else "items")
	if rows.is_empty() and not all.is_empty():
		_left_name.text = ""
		_left_grade.text = ""
		_left_ability.text = ""
		_right.text = ""
		_right.visible = false
		_portrait.texture = null
		if _scribble:
			_scribble.visible = false
		_footer.text = KIT.copy_text("journal.search.none")
		return
	if rows.is_empty():
		_left_name.text = ""
		_left_grade.text = ""
		_left_ability.text = ""
		_right.text = ""
		_portrait.texture = null
		if _scribble:
			_scribble.visible = false
		if tab == "bestiary":
			_footer.text = KIT.fill_text("journal.met_count", {"n": 0, "total": 0})
		elif cabin:
			var empty_p: Vector2i = cabin.cabinet_progress()
			_footer.text = KIT.fill_text("cabin.hall.gauge", {"n": empty_p.x, "total": empty_p.y})
		return
	if tab == "bestiary":
		page = clampi(page, 0, rows.size() - 1)
		var row: Dictionary = rows[page] if typeof(rows[page]) == TYPE_DICTIONARY else {}
		var id: String = str(row.get("id", ""))
		var met: bool = cabin != null and bool(cabin.met_monsters.get(id, false))
		if cabin:
			cabin.mark_bestiary_read(id)
		var shown: String = str(row.get("call_name", "")).strip_edges()
		if shown == "":
			shown = str(row.get("name", id))
		_left_name.text = shown if met else ""
		## Your record against it: met, beaten, beat you.
		_left_grade.text = cabin.monster_record_line(id) if met and cabin.has_method("monster_record_line") else ""
		_left_ability.text = ""
		var entry: Dictionary = lore.get("monsters", {}).get(id, {})
		_right.bbcode_enabled = true
		_right.text = "[i]%s[/i]" % KIT.named(str(entry.get("entry", ""))) if met else ""
		## B04: a monster made with a playtester says so under its entry.
		var dw: String = DESIGNED_WITH.journal_line(row)
		if met and dw != "":
			_right.text += ("\n\n" if _right.text != "" else "") + dw.replace("[", "[lb]")
		_right.visible = met and _right.text != ""
		if _scribble:
			_scribble.visible = not met and _scribble.texture != null
		if art and art.has_method("monster_still"):
			_portrait.texture = art.monster_still(id)
		_portrait.modulate = Color.WHITE if met else Color("100e0c")
		var n: int = cabin.met_monsters.size() if cabin else 0
		_footer.text = KIT.fill_text("journal.met_count", {"n": n, "total": all.size()})
		_footer.text += "  " + KIT.fill_text("journal.page", {"n": page + 1, "total": rows.size()})
		return
	var per := 6
	var pages: int = maxi(1, int(ceil(float(rows.size()) / float(per))))
	page = clampi(page, 0, pages - 1)
	_item_grid.visible = true
	var start: int = page * per
	for i in per:
		var idx: int = start + i
		if idx >= rows.size():
			break
		var it: Dictionary = rows[idx] if typeof(rows[idx]) == TYPE_DICTIONARY else {}
		var iid: String = str(it.get("id", ""))
		var seen: bool = cabin != null and (bool(cabin.seen.get(iid, false)) or cabin.is_swiped(iid))
		var cell := TextureRect.new()
		cell.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		cell.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cell.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cell.size = Vector2(48, 48) * PX
		## Rows leave room for the name and, under it, your history with the item.
		cell.position = Vector2(float(i % 3) * 56.0, float(int(i / 3)) * 76.0) * PX
		if art and art.has_method("item_tex"):
			cell.texture = art.item_tex(iid)
		cell.modulate = Color.WHITE if seen else Color("100e0c")
		_item_grid.add_child(cell)
		if seen:
			var lab = KIT.raw_label(str(it.get("name", iid)), 14, KIT.INK)
			lab.position = cell.position + Vector2(0, 50) * PX
			lab.size = Vector2(48, 12) * PX
			lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_item_grid.add_child(lab)
			if cabin != null and cabin.has_method("item_record_line"):
				var hist = KIT.raw_label(cabin.item_record_line(iid), 12, KIT.MUTED_INK)
				hist.position = cell.position + Vector2(-4, 61) * PX
				hist.size = Vector2(56, 10) * PX
				hist.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				_item_grid.add_child(hist)
	if cabin:
		var p: Vector2i = cabin.cabinet_progress()
		_footer.text = KIT.fill_text("cabin.hall.gauge", {"n": p.x, "total": p.y})
	_footer.text += "  " + KIT.fill_text("journal.page", {"n": page + 1, "total": pages})


func _on_book(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			_turn(-1 if not _scroll_inverted() else 1)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_turn(1 if not _scroll_inverted() else -1)
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			var local: Vector2 = ev.position - _book.position
			if local.x > _book.size.x * 0.55:
				_turn(1)
			elif local.x < _book.size.x * 0.2:
				_turn(-1)


func _page_text(pos: Vector2, sz: Vector2, px: int) -> RichTextLabel:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = false
	l.scroll_active = true
	l.position = pos
	l.size = sz
	l.visible = false
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("normal_font_size", px)
	l.add_theme_font_size_override("bold_font_size", px)
	l.add_theme_font_size_override("italics_font_size", px)
	l.add_theme_color_override("default_color", KIT.INK)
	l.add_theme_constant_override("line_separation", 4)
	add_child(l)
	return l


## How many pages the Outings tab has: one per outing kept, the dare sheet when
## dares are shown, then the Bests (never fewer than one, so an empty journal still opens).
func outing_pages() -> int:
	var n: int = cabin.run_history.size() if cabin else 0
	var extra: int = 1  ## Bests page
	if RUN_DARES.shown:
		extra += 1
	return maxi(1, n + extra)


## The Outings tab. Left page: the list, with the open one marked. Right page: that
## outing as its postcard reads, then the dare sheet when shown, then the Bests.
func _refresh_outings() -> void:
	var history: Array = cabin.run_history if cabin else []
	var stamps: Dictionary = cabin.dare_stamps if cabin else {}
	var pages: int = outing_pages()
	page = clampi(page, 0, pages - 1)
	var soft: String = KIT.MUTED_INK.to_html(false)
	var left: PackedStringArray = []
	if history.is_empty():
		left.append("[color=#%s]%s[/color]" % [soft, COPY.text("journal.outings.none", "No outings written down yet. Go and come back.")])
	for i in history.size():
		var head: String = "%d. %s" % [i + 1, RUN_RECORD.headline(history[i])]
		left.append("[b]%s[/b]" % head if i == page else "[color=#%s]%s[/color]" % [soft, head])
	if RUN_DARES.shown:
		var done: int = 0
		for id in RUN_DARES.all_ids():
			if int(stamps.get(id, 0)) > 0:
				done += 1
		var dare_head: String = COPY.fill("journal.outings.dares", {"n": done, "total": RUN_DARES.all_ids().size()}, "Grandpa's dares: {n} of {total} stamped")
		left.append("")
		left.append("[b]%s[/b]" % dare_head if page == history.size() else "[color=#%s]%s[/color]" % [soft, dare_head])
	var bests_head: String = COPY.text("journal.bests.title", "")
	left.append("[b]%s[/b]" % bests_head if page == pages - 1 else "[color=#%s]%s[/color]" % [soft, bests_head])
	_out_left.text = "\n".join(left)
	## The list can run past the page now that thirty outings are kept: keep the open one
	## in view (each outing is one paragraph, the dare sheet comes after a blank one).
	_out_left.scroll_to_paragraph.call_deferred(maxi(0, mini(page, history.size() + 1) - 4))
	## The picture in the frame: who beat you, the last Boss you beat, or a find.
	_portrait.visible = false
	if page < history.size():
		var face: String = str(history[page].get("face", ""))
		var tex: Texture2D = null
		if face != "" and art != null:
			if str(history[page].get("face_kind", "")) == "item":
				tex = art.item_tex(face) if art.has_method("item_tex") else null
			elif art.has_method("monster_still"):
				tex = art.monster_still(face)
		_portrait.texture = tex
		_portrait.modulate = Color.WHITE
		_portrait.visible = tex != null
	var right: PackedStringArray = []
	if page < history.size():
		var rec: Dictionary = history[page]
		var when: String = str(rec.get("when", ""))
		if when != "":
			right.append("[color=#%s]%s[/color]" % [soft, when])
		var rows: Array[String] = RUN_RECORD.lines(rec)
		for i in rows.size():
			right.append("[i]%s[/i]" % rows[i] if i == rows.size() - 1 else rows[i])
		_out_right.text = "\n\n".join(right)
	elif page == pages - 1:
		right.append("[b]%s[/b]" % bests_head)
		right.append("[color=#%s]%s[/color]" % [soft, COPY.text("journal.bests.about", "")])
		right.append("")
		var brows: Array[String] = RUN_BESTS.all_lines(cabin.bests if cabin else {}, cabin.area_order() if cabin else [])
		if brows.is_empty():
			right.append("[color=#%s]%s[/color]" % [soft, COPY.text("journal.bests.none", "")])
		right.append_array(PackedStringArray(brows))
		_out_right.text = "\n".join(right)
	elif RUN_DARES.shown:
		right.append("[b]%s[/b]" % COPY.text("journal.dares.title", "Grandpa's dares"))
		right.append("[color=#%s]%s[/color]" % [soft, COPY.text("journal.dares.about", "One is pinned to the map each outing. They pay in bragging rights only.")])
		right.append("")
		for id in RUN_DARES.all_ids():
			var n: int = int(stamps.get(id, 0))
			if n > 0:
				right.append(COPY.fill("journal.dares.done", {"dare": RUN_DARES.text_of(id)}, "[b]Stamped:[/b] {dare}"))
			else:
				right.append("[color=#%s]%s[/color]" % [soft, RUN_DARES.text_of(id)])
		_out_right.text = "\n".join(right)
	else:
		_out_right.text = ""
	_footer.text = KIT.fill_text("journal.page", {"n": page + 1, "total": pages})


func outings_left_text() -> String:
	return _out_left.get_parsed_text() if _out_left else ""


func outings_right_text() -> String:
	return _out_right.get_parsed_text() if _out_right else ""


func _scroll_inverted() -> bool:
	return cabin != null and bool(cabin.get("invert_scroll"))


func _turn(delta: int) -> void:
	if tab == "memories" or _turning:
		return
	page += delta
	KIT.cue(cabin.sfx if cabin else null, &"cabin.page_flip")
	_play_page_flip_juice(delta > 0)
	_play_page_flip(delta > 0)


func _play_page_flip_juice(right_to_left: bool) -> void:
	## #67 — turning half scale.x 1→0 → refresh → 0→1 + paper shade.
	_turning = true
	var half: Control = _right if right_to_left and _right is Control else _book
	if JuiceUi.reduce_motion_enabled(self) or (cabin != null and bool(cabin.get("reduce_motion"))):
		var tw_rm := JuiceUi.process_tween(self)
		if tw_rm != null:
			_book.modulate.a = 0.5
			tw_rm.tween_property(_book, "modulate:a", 1.0, 0.1)
			tw_rm.tween_callback(func() -> void:
				_refresh()
				_turning = false
			)
		else:
			_refresh()
			_turning = false
		return
	var spine_x: float = 0.0 if not right_to_left else half.size.x
	if half is Control:
		(half as Control).pivot_offset = Vector2(spine_x if half == _book else 0.0, half.size.y * 0.5)
	var shade := ColorRect.new()
	shade.name = "PageShade"
	shade.color = Color(0.1, 0.08, 0.06, 0.25)
	shade.position = _book.position if not right_to_left else Vector2(_book.position.x + _book.size.x * 0.5, _book.position.y)
	shade.size = Vector2(_book.size.x * 0.5, _book.size.y)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.z_index = 9
	add_child(shade)
	var tw := JuiceUi.process_tween(self)
	if tw == null:
		_refresh()
		_turning = false
		shade.queue_free()
		return
	if half is Control and half != _book:
		tw.tween_property(half, "scale:x", 0.0, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	else:
		tw.tween_property(_book, "modulate:a", 0.55, 0.08)
	tw.tween_callback(func() -> void:
		_refresh()
	)
	if half is Control and half != _book:
		tw.tween_property(half, "scale:x", 1.0, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		tw.tween_property(_book, "modulate:a", 1.0, 0.10)
	tw.parallel().tween_property(shade, "modulate:a", 0.0, 0.18)
	tw.tween_callback(func() -> void:
		if is_instance_valid(shade):
			shade.queue_free()
		_turning = false
	)


func _play_page_flip(right_to_left: bool) -> void:
	var rels := ["overlays/page_flip_f0.png", "overlays/page_flip_f1.png", "overlays/page_flip_f2.png"]
	if KIT.load_tex(rels[0]) == null:
		return
	var flip := KIT.anim_sprite(rels, "flip", 1000.0 / 70.0, false, Vector2.ZERO)
	flip.z_index = 10
	flip.flip_h = not right_to_left
	# Right page origin ≈ book + (196, 18); left page ≈ book + (22, 18). Canvas 180x224.
	var local := Vector2(196, 18) if right_to_left else Vector2(22, 18)
	flip.position = _book.position + local * PX
	add_child(flip)
	if flip.sprite_frames:
		flip.play("flip")
		flip.animation_finished.connect(func() -> void:
			flip.queue_free()
		, CONNECT_ONE_SHOT)
	else:
		flip.queue_free()


func handle_page(delta: int) -> bool:
	if not visible or tab == "memories":
		return false
	_turn(delta)
	return true
