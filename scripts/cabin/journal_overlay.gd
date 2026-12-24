extends Control
## Grandpa's Journal — Wave 2 Batch B.
## Tabs: Bestiary / Curiosities / Memories / Outings / Designed with Friends.
## Monsters & Items open on a tier→A–Z index; click a sprite to flip to its entry.
## Entry spreads: left = one card, right = next. Big sprite + large text.
## Never prints the word Tier. Never preloads scripts/dev/*.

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
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const PX := 4.0
## Tab hit boxes must not overlap (old 40×40 on 36 pitch ate clicks).
const TAB_HIT_NATIVE := Vector2(28, 30)
const TAB_PITCH_Y := 34.0

var cabin
var extra: Dictionary = {}
var lore: Dictionary = {}
var catalog: Dictionary = {}
var art
var tab: String = "bestiary"
var page: int = 0
## index = sprite grid; entry = two-up spreads. Friends uses categories.
var mode: String = "index"
var focus_id: String = ""
var _book: TextureRect
var _left_name
var _left_grade
var _left_ability
var _left_body: RichTextLabel
var _portrait: TextureRect
var _right_portrait: TextureRect
var _right_name
var _right_grade
var _right_body: RichTextLabel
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
var _index_grid: Control
var _friends_root: Control
var _turn_l: ColorRect
var _turn_r: ColorRect
var _close_btn: Button
var _veil: CanvasItem
var _closing: bool = false
var _turning: bool = false
var _book_base_y: float = 0.0
## Kept for typing() / API compat — search UI removed in Wave 2.
var _search: LineEdit = null
var _sort_btn: Button = null
var query: String = ""
var sort: String = "rank"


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
	_build_tabs()
	var lp: Array = extra.get("journal_pages", {}).get("left", [22, 18, 166, 204])
	var rp: Array = extra.get("journal_pages", {}).get("right", [196, 18, 166, 204])
	_portrait = _make_portrait("LeftPortrait")
	_portrait.position = _book.position + Vector2(float(lp[0]) + 30.0, float(lp[1]) + 8.0) * PX
	_portrait.size = Vector2(96, 96) * PX
	add_child(_portrait)
	_right_portrait = _make_portrait("RightPortrait")
	_right_portrait.position = _book.position + Vector2(float(rp[0]) + 30.0, float(rp[1]) + 8.0) * PX
	_right_portrait.size = Vector2(96, 96) * PX
	add_child(_right_portrait)
	_left_name = KIT.raw_label("", 28, KIT.INK)
	_left_name.position = Vector2(_portrait.position.x - 16.0, _portrait.position.y + _portrait.size.y + 6.0)
	_left_name.size = Vector2(float(lp[2]) * PX, 28)
	_left_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_left_name)
	_left_grade = KIT.raw_label("", 18, KIT.MUTED_INK)
	_left_grade.position = _left_name.position + Vector2(0, 30)
	_left_grade.size = _left_name.size
	_left_grade.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_left_grade)
	_left_ability = KIT.raw_label("", 18, KIT.MUTED_INK)
	_left_ability.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_left_ability.position = _left_grade.position + Vector2(0, 24)
	_left_ability.size = Vector2(float(lp[2]), 28) * PX
	add_child(_left_ability)
	_left_body = _page_text(
		Vector2(_book.position.x + float(lp[0]) * PX, _left_ability.position.y + 36.0),
		Vector2(float(lp[2]) * PX, _book.position.y + (float(lp[1]) + float(lp[3])) * PX - (_left_ability.position.y + 36.0)),
		22
	)
	_right_name = KIT.raw_label("", 28, KIT.INK)
	_right_name.position = Vector2(_right_portrait.position.x - 16.0, _right_portrait.position.y + _right_portrait.size.y + 6.0)
	_right_name.size = Vector2(float(rp[2]) * PX, 28)
	_right_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_right_name)
	_right_grade = KIT.raw_label("", 18, KIT.MUTED_INK)
	_right_grade.position = _right_name.position + Vector2(0, 30)
	_right_grade.size = _right_name.size
	_right_grade.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_right_grade)
	_right_body = _page_text(
		Vector2(_book.position.x + float(rp[0]) * PX, _right_grade.position.y + 28.0),
		Vector2((float(rp[2]) - 12.0) * PX, _book.position.y + (float(rp[1]) + float(rp[3])) * PX - (_right_grade.position.y + 28.0)),
		22
	)
	## Legacy single right lore panel (memories / fallback).
	_right = _page_text(_book.position + Vector2(float(rp[0]), float(rp[1])) * PX, Vector2((float(rp[2]) - 12.0) * PX, float(rp[3]) * PX), 20)
	_out_left = _page_text(_book.position + Vector2(float(lp[0]), float(lp[1])) * PX, Vector2(float(lp[2]) * PX, float(lp[3]) * PX), 20)
	_out_right = _page_text(_book.position + Vector2(float(rp[0]), float(rp[1])) * PX, Vector2((float(rp[2]) - 12.0) * PX, float(rp[3]) * PX), 20)
	_scribble = TextureRect.new()
	_scribble.name = "journal_scribble"
	_scribble.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_scribble.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_scribble.stretch_mode = TextureRect.STRETCH_KEEP
	_scribble.texture = KIT.load_tex("overlays/journal_scribble.png")
	_scribble.position = _right.position
	_scribble.size = Vector2(166, 80) * PX
	_scribble.visible = false
	_scribble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_scribble)
	## Index spans both pages but layout math keeps sprites inside left/right page
	## bounds with a clear gutter (see _refresh_index). Never one 6-col row across the fold.
	var lp0: Array = extra.get("journal_pages", {}).get("left", [22, 18, 166, 204])
	_index_grid = Control.new()
	_index_grid.name = "IndexGrid"
	_index_grid.position = _book.position + Vector2(float(lp0[0]), float(lp0[1])) * PX
	_index_grid.size = Vector2(340, float(lp0[3])) * PX
	_index_grid.visible = false
	_index_grid.mouse_filter = Control.MOUSE_FILTER_PASS
	_index_grid.clip_contents = true
	add_child(_index_grid)
	_friends_root = Control.new()
	_friends_root.name = "FriendsRoot"
	_friends_root.position = _index_grid.position
	_friends_root.size = _index_grid.size
	_friends_root.visible = false
	_friends_root.mouse_filter = Control.MOUSE_FILTER_PASS
	_friends_root.clip_contents = true
	add_child(_friends_root)
	## Memories: left photo on left page, right photo on right page (off the crease).
	var memory_shots := ["cutscenes/intro_p1.png", "cutscenes/intro_p2.png"]
	var photo_slots := [
		_book.position + Vector2(48.0, 48.0) * PX,
		_book.position + Vector2(210.0, 48.0) * PX,
	]
	for w in 2:
		var stem := "a" if w == 0 else "b"
		var well_pos: Vector2 = photo_slots[w]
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
	_turn_l.color = Color("e8c36a22")
	_turn_l.position = _book.position
	_turn_l.size = Vector2(_book.size.x * 0.18, _book.size.y)
	_turn_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_turn_l.z_index = 1
	add_child(_turn_l)
	_turn_r = ColorRect.new()
	_turn_r.color = Color("e8c36a22")
	_turn_r.position = Vector2(_book.position.x + _book.size.x * 0.82, _book.position.y)
	_turn_r.size = Vector2(_book.size.x * 0.18, _book.size.y)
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
	_close_btn = KIT.choice_tag("journal.close", Vector2(80, 16))
	_close_btn.position = KIT.pt(170, 232)
	_close_btn.z_index = 2
	_close_btn.pressed.connect(close)
	add_child(_close_btn)
	_book.gui_input.connect(_on_book)


func _build_tabs() -> void:
	var tabs: Dictionary = extra.get("journal_tabs", {})
	## Art stems vs runtime keys. Friends reuses the will-tab plate (no friends PNG yet).
	## Tab X must keep the full hit box inside 1680 with margin (old 366 + wide friends tag clipped).
	var tab_ids := ["bestiary", "items", "will", "outings", "friends"]
	var tab_keys := ["bestiary", "items", "memories", "outings", "friends"]
	## Book right + tab protrusion stays ≤ VIEW − 24px. Origin ~20, book 380 → max tab x ≈ 358.
	const TAB_X_NATIVE := 352.0
	for i in tab_ids.size():
		var t: String = str(tab_ids[i])
		var tt: String = str(tab_keys[i])
		var pos: Array = tabs.get(t, [TAB_X_NATIVE, 30 + int(i * TAB_PITCH_Y)])
		if t == "outings" and not tabs.has("outings"):
			pos = [TAB_X_NATIVE, 30 + int(3 * TAB_PITCH_Y)]
		if t == "friends":
			pos = [TAB_X_NATIVE, 30 + int(4 * TAB_PITCH_Y)]
		else:
			## Force shared X even if layout JSON still has the old 366.
			pos = [TAB_X_NATIVE, float(pos[1])]
		var b: Control
		var tb := TextureButton.new()
		## Friends has no dedicated tab art yet — reuse Memories/will plate so size matches.
		var art_stem: String = "will" if t == "friends" else t
		tb.texture_normal = KIT.load_tex("overlays/journal_tab_%s.png" % art_stem)
		tb.texture_hover = KIT.load_tex("overlays/journal_tab_%s_hover.png" % art_stem)
		tb.ignore_texture_size = true
		tb.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		tb.position = _book.position + Vector2(float(pos[0]) - 4.0, float(pos[1])) * PX
		tb.size = TAB_HIT_NATIVE * PX
		tb.clip_contents = true
		b = tb
		b.z_index = 5
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		_tab_buttons.append(b)
		if b is BaseButton:
			(b as BaseButton).pressed.connect(func() -> void:
				_select_tab(tt)
			)
		b.mouse_entered.connect(func() -> void:
			if cabin == null:
				return
			var tip_key := "journal.tab.%s" % tt
			var fallback := ""
			match tt:
				"outings":
					fallback = "Outings"
				"friends":
					fallback = COPY.text("cabin.hot.designed_with", "Designed with Friends")
				"memories":
					fallback = COPY.text("journal.tab.memories", "Memories")
			cabin.show_hover_tag_left(tip_key, b, {}, fallback)
		)
		b.mouse_exited.connect(func() -> void:
			if cabin:
				cabin.hide_hover_tag()
		)
		add_child(b)


func _make_portrait(p_name: String) -> TextureRect:
	var p := TextureRect.new()
	p.name = p_name
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p.visible = false
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _select_tab(tt: String) -> void:
	tab = tt
	page = 0
	focus_id = ""
	mode = "index"
	_refresh()


## True while the player is typing in a focused field (search removed — always false).
func typing() -> bool:
	return false


func shown_rows(kind: String) -> Array:
	var order: Array = []
	if cabin != null:
		order = cabin.met_monsters.keys() if kind == "bestiary" else cabin.seen.keys()
	## Wave 2 index: tier, then alphabetical (FILTER sort "rank").
	return FILTER.apply(_ids(kind), "", "rank", order)


func open_journal(start_tab: String = "bestiary") -> void:
	if _closing:
		return
	tab = "memories" if start_tab == "will" else start_tab
	page = 0
	focus_id = ""
	mode = "index"
	query = ""
	visible = true
	KIT.cue(cabin.sfx if cabin else null, &"cabin.book_open")
	_play_open_anim()
	if _cover != null and _cover.texture != null:
		_present_cover()
	else:
		_refresh()


## Trophy Wall / deep-link: open straight to this card's entry spread.
func open_entry(start_tab: String, card_id: String) -> void:
	if _closing:
		return
	tab = "memories" if start_tab == "will" else start_tab
	focus_id = card_id
	mode = "entry"
	page = 0
	visible = true
	KIT.cue(cabin.sfx if cabin else null, &"cabin.book_open")
	_play_open_anim()
	if _cover != null and _cover.texture != null:
		_present_cover()
	else:
		_jump_to_entry(card_id)
		_refresh()


func _play_open_anim() -> void:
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
	_select_tab("memories" if which == "will" else which)


func _present_cover() -> void:
	for b in _tab_buttons:
		if b is CanvasItem:
			b.visible = false
	_hide_all_pages()
	_cover.visible = true
	_cover.mouse_filter = Control.MOUSE_FILTER_STOP
	_cover.z_index = 6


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


func _hide_all_pages() -> void:
	for n in [_portrait, _right_portrait, _left_name, _left_grade, _left_ability, _left_body,
			_right_name, _right_grade, _right_body, _right, _out_left, _out_right, _scribble,
			_index_grid, _friends_root, _replay]:
		if n != null:
			n.visible = false
	for well in _wells:
		well.visible = false
	for photo in _photos:
		photo.visible = false
	if _index_grid:
		for c in _index_grid.get_children():
			c.queue_free()
	if _friends_root:
		for c in _friends_root.get_children():
			c.queue_free()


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
	_hide_all_pages()
	match tab:
		"outings":
			_refresh_outings()
		"memories":
			_refresh_memories()
		"friends":
			_refresh_friends()
		"bestiary", "items":
			if mode == "entry":
				_refresh_entry_spread()
			else:
				_refresh_index()
		_:
			_footer.text = ""


func _refresh_memories() -> void:
	for i in _wells.size():
		_wells[i].visible = true
		if i < _photos.size():
			_photos[i].visible = true
	_replay.visible = true
	_footer.text = KIT.copy_text("journal.tab.memories")


func _refresh_index() -> void:
	var kind := "bestiary" if tab == "bestiary" else "items"
	var rows: Array = shown_rows(kind)
	_index_grid.visible = true
	if rows.is_empty():
		_footer.text = KIT.copy_text("journal.search.none") if kind == "bestiary" else KIT.fill_text("cabin.hall.gauge", {"n": 0, "total": 0})
		return
	## Two pages × 3 cols. Skip the book gutter so sprites never sit on the fold.
	## Page bounds match journal_pages left/right relative to the index grid origin.
	var lp: Array = extra.get("journal_pages", {}).get("left", [22, 18, 166, 204])
	var rp: Array = extra.get("journal_pages", {}).get("right", [196, 18, 166, 204])
	var left_w: float = float(lp[2]) * PX
	var right_x0: float = (float(rp[0]) - float(lp[0])) * PX
	var right_w: float = float(rp[2]) * PX
	var cols_per_page := 3
	## 46×3 + 6×2 gaps + 6×2 pad = 162 ≤ 166 page width (native).
	var cell := Vector2(46, 46) * PX
	var gap := Vector2(6, 8) * PX
	var pad := 6.0 * PX
	var y := 4.0 * PX
	var last_tier := -999
	var page_col := 0 ## 0..5 across left then right; 0..2 left, 3..5 right
	for row in rows:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var t: int = FILTER.tier(row)
		if t != last_tier:
			## New rarity band: always start on the left page, label attached to that page.
			if page_col != 0:
				y += cell.y + gap.y
				page_col = 0
			last_tier = t
			var band_txt: String = _band_label(kind, t)
			if band_txt != "":
				var band := KIT.raw_label(band_txt, 16, KIT.MUTED_INK)
				band.position = Vector2(pad, y)
				band.size = Vector2(left_w - pad * 2.0, 20)
				band.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
				_index_grid.add_child(band)
				y += 22.0
		var on_right: bool = page_col >= cols_per_page
		var local_col: int = page_col % cols_per_page
		var page_x0: float = right_x0 + pad if on_right else pad
		var page_w: float = right_w if on_right else left_w
		## Keep cell fully inside this page (never into the gutter).
		var max_x: float = page_x0 + page_w - pad - cell.x
		var cell_x: float = mini(page_x0 + float(local_col) * (cell.x + gap.x), max_x)
		var id: String = str(row.get("id", ""))
		var cell_n := TextureRect.new()
		cell_n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		cell_n.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cell_n.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cell_n.size = cell
		cell_n.position = Vector2(cell_x, y)
		if art:
			if kind == "bestiary" and art.has_method("monster_still"):
				cell_n.texture = art.monster_still(id)
			elif art.has_method("item_tex"):
				cell_n.texture = art.item_tex(id)
		cell_n.mouse_filter = Control.MOUSE_FILTER_STOP
		cell_n.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var shown: String = FILTER.shown_name(row)
		cell_n.mouse_entered.connect(func() -> void:
			if cabin:
				cabin.show_hover_tag("", cell_n, {}, shown)
		)
		cell_n.mouse_exited.connect(func() -> void:
			if cabin:
				cabin.hide_hover_tag()
		)
		cell_n.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				_jump_to_entry(id)
				_turn_into_entry()
		)
		_index_grid.add_child(cell_n)
		page_col += 1
		if page_col >= cols_per_page * 2:
			page_col = 0
			y += cell.y + gap.y
	if kind == "bestiary":
		var n: int = cabin.met_monsters.size() if cabin else 0
		_footer.text = KIT.fill_text("journal.met_count", {"n": n, "total": rows.size()})
	elif cabin:
		var p: Vector2i = cabin.cabinet_progress()
		_footer.text = KIT.fill_text("cabin.hall.gauge", {"n": p.x, "total": p.y})


func _band_label(kind: String, t: int) -> String:
	## Player-facing pool names — never "Tier".
	if kind == "bestiary":
		match t:
			1:
				return COPY.text("board.rank1", "Commons")
			2:
				return COPY.text("board.rank2", "Uncommons")
			3:
				return COPY.text("board.rank3", "Rares")
			_:
				return ""
	match t:
		1:
			return COPY.text("board.rank1", "Commons")
		2:
			return COPY.text("board.rank2", "Uncommons")
		3:
			return COPY.text("board.rank3", "Rares")
		_:
			return ""


func _jump_to_entry(card_id: String) -> void:
	focus_id = card_id
	mode = "entry"
	var rows: Array = shown_rows("bestiary" if tab == "bestiary" else "items")
	var idx := 0
	for i in rows.size():
		if typeof(rows[i]) == TYPE_DICTIONARY and str(rows[i].get("id", "")) == card_id:
			idx = i
			break
	## Pair pages: 0-1, 2-3, …
	page = int(idx / 2)


func _turn_into_entry() -> void:
	KIT.cue(cabin.sfx if cabin else null, &"cabin.page_flip")
	_play_page_flip_juice(true)
	_play_page_flip(true)


func _refresh_entry_spread() -> void:
	var kind := "bestiary" if tab == "bestiary" else "items"
	var rows: Array = shown_rows(kind)
	if rows.is_empty():
		mode = "index"
		_refresh_index()
		return
	var spreads: int = maxi(1, int(ceil(float(rows.size()) / 2.0)))
	page = clampi(page, 0, spreads - 1)
	var left_i: int = page * 2
	var right_i: int = left_i + 1
	_fill_entry_page(true, rows[left_i] if left_i < rows.size() else {})
	if right_i < rows.size():
		_fill_entry_page(false, rows[right_i])
	_footer.text = KIT.fill_text("journal.page", {"n": page + 1, "total": spreads})


func _fill_entry_page(is_left: bool, row: Dictionary) -> void:
	if row.is_empty():
		return
	var id: String = str(row.get("id", ""))
	var shown: String = FILTER.shown_name(row)
	var port: TextureRect = _portrait if is_left else _right_portrait
	var name_l = _left_name if is_left else _right_name
	var grade_l = _left_grade if is_left else _right_grade
	var body: RichTextLabel = _left_body if is_left else _right_body
	port.visible = true
	name_l.visible = true
	grade_l.visible = true
	body.visible = true
	if art:
		if tab == "bestiary" and art.has_method("monster_still"):
			port.texture = art.monster_still(id)
		elif art.has_method("item_tex"):
			port.texture = art.item_tex(id)
	port.modulate = Color.WHITE
	name_l.text = shown
	## Journal card names are key item/monster titles → Crimson Pro Bold serif.
	GAME_FONTS.dress_card_title(name_l, 28)
	if tab == "bestiary":
		if cabin:
			cabin.mark_bestiary_read(id)
		grade_l.text = cabin.monster_record_line(id) if cabin != null and cabin.has_method("monster_record_line") else ""
		var entry: Dictionary = lore.get("monsters", {}).get(id, {})
		var lore_txt: String = KIT.named(str(entry.get("entry", "")))
		var ability: String = str(row.get("ability", "")).strip_edges()
		var bits: PackedStringArray = []
		if ability != "":
			bits.append(ability)
		if lore_txt != "":
			bits.append("[i]%s[/i]" % lore_txt)
		var dw: String = DESIGNED_WITH.journal_line(row)
		if dw != "":
			bits.append(dw.replace("[", "[lb]"))
		body.bbcode_enabled = true
		body.text = "\n\n".join(bits)
	else:
		grade_l.text = cabin.item_record_line(id) if cabin != null and cabin.has_method("item_record_line") else ""
		var ability_i: String = str(row.get("ability", "")).strip_edges()
		var expl: String = str(row.get("explainer", "")).strip_edges()
		var entry_i: Dictionary = lore.get("items", {}).get(id, {})
		var lore_i: String = KIT.named(str(entry_i.get("journal", entry_i.get("entry", ""))))
		var bits_i: PackedStringArray = []
		if ability_i != "":
			bits_i.append(ability_i)
		if expl != "":
			bits_i.append(expl)
		if lore_i != "":
			bits_i.append("[i]%s[/i]" % lore_i)
		var dw_i: String = DESIGNED_WITH.journal_line(row)
		if dw_i != "":
			bits_i.append(dw_i.replace("[", "[lb]"))
		body.bbcode_enabled = true
		body.text = "\n\n".join(bits_i)


func _refresh_friends() -> void:
	_friends_root.visible = true
	var list: Array = DESIGNED_WITH.cards(catalog)
	var soft: String = KIT.MUTED_INK.to_html(false)
	var title := KIT.raw_label(COPY.text("cabin.hot.designed_with", "Designed with Friends"), 26, KIT.INK)
	title.position = Vector2(8, 4) * PX
	title.size = Vector2(320, 24) * PX
	_friends_root.add_child(title)
	var y: float = 36.0 * PX
	for kind in ["item", "monster"]:
		var head := "Items" if kind == "item" else "Monsters"
		var hlab := KIT.raw_label(head, 20, KIT.MUTED_INK)
		hlab.position = Vector2(8 * PX, y)
		hlab.size = Vector2(320 * PX, 22)
		_friends_root.add_child(hlab)
		y += 26.0 * PX
		var any := false
		for c in list:
			if str(c.get("kind", "")) != kind:
				continue
			any = true
			var id: String = str(c.get("id", ""))
			var shown: String = str(c.get("name", id))
			var with_n: String = str(c.get("with", ""))
			## Figurine under a glass dome — Control stack with texture hooks for Pixel.
			var dome := Control.new()
			dome.name = "FriendDome_%s" % id
			dome.position = Vector2(16 * PX, y)
			dome.size = Vector2(72, 88) * PX
			dome.mouse_filter = Control.MOUSE_FILTER_STOP
			dome.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			dome.set_meta("glass_dome", true)
			dome.set_meta("designed_by", with_n)
			var jar := Panel.new()
			jar.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
			jar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.75, 0.85, 0.9, 0.22)
			sb.border_color = Color(0.85, 0.92, 0.95, 0.85)
			sb.set_border_width_all(3)
			sb.corner_radius_top_left = 40
			sb.corner_radius_top_right = 40
			sb.corner_radius_bottom_left = 8
			sb.corner_radius_bottom_right = 8
			jar.add_theme_stylebox_override("panel", sb)
			dome.add_child(jar)
			var fig := TextureRect.new()
			fig.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			fig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			fig.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			fig.position = Vector2(12, 10) * PX
			fig.size = Vector2(48, 48) * PX
			fig.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if art:
				if kind == "monster" and art.has_method("monster_still"):
					fig.texture = art.monster_still(id)
				elif art.has_method("item_tex"):
					fig.texture = art.item_tex(id)
			dome.add_child(fig)
			var by := KIT.raw_label("by %s" % with_n, 14, KIT.INK)
			by.position = Vector2(4 * PX, 62 * PX)
			by.size = Vector2(64 * PX, 18)
			by.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			dome.add_child(by)
			var tip := "%s, designed by %s" % [shown, with_n]
			dome.mouse_entered.connect(func() -> void:
				if cabin:
					cabin.show_hover_tag("", dome, {}, tip)
			)
			dome.mouse_exited.connect(func() -> void:
				if cabin:
					cabin.hide_hover_tag()
			)
			dome.gui_input.connect(func(ev: InputEvent) -> void:
				if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
					tab = "bestiary" if kind == "monster" else "items"
					_jump_to_entry(id)
					_refresh()
			)
			_friends_root.add_child(dome)
			y += 96.0 * PX
		if not any:
			var empty := KIT.raw_label(COPY.text("cabin.designed_with.empty", "Nothing on these shelves yet."), 16, KIT.MUTED_INK)
			empty.position = Vector2(16 * PX, y)
			empty.size = Vector2(300 * PX, 40)
			_friends_root.add_child(empty)
			y += 44.0 * PX
	_footer.text = COPY.text("cabin.hot.designed_with", "Designed with Friends")


## Outings: one timestamped postcard per page (run history), then dares, then Bests.
func outing_pages() -> int:
	var n: int = cabin.run_history.size() if cabin else 0
	var extra_n: int = 1
	if RUN_DARES.shown:
		extra_n += 1
	return maxi(1, n + extra_n)


func _refresh_outings() -> void:
	var history: Array = cabin.run_history if cabin else []
	var stamps: Dictionary = cabin.dare_stamps if cabin else {}
	var pages: int = outing_pages()
	page = clampi(page, 0, pages - 1)
	var soft: String = KIT.MUTED_INK.to_html(false)
	_out_left.visible = true
	_out_right.visible = true
	_portrait.visible = false
	if page < history.size():
		## One postcard per page: date + lines fill both pages like a stamped card.
		var rec: Dictionary = history[page]
		var when: String = str(rec.get("when", ""))
		var head: String = RUN_RECORD.headline(rec)
		var left_bits: PackedStringArray = []
		if when != "":
			left_bits.append("[b]%s[/b]" % when)
		left_bits.append(head)
		var face: String = str(rec.get("face", ""))
		if face != "" and art != null:
			var tex: Texture2D = null
			if str(rec.get("face_kind", "")) == "item":
				tex = art.item_tex(face) if art.has_method("item_tex") else null
			elif art.has_method("monster_still"):
				tex = art.monster_still(face)
			_portrait.texture = tex
			_portrait.modulate = Color.WHITE
			_portrait.visible = tex != null
			_portrait.position = _book.position + Vector2(60, 40) * PX
			_portrait.size = Vector2(80, 80) * PX
		_out_left.text = "\n\n".join(left_bits)
		var rows: Array[String] = RUN_RECORD.lines(rec)
		var right: PackedStringArray = []
		for i in rows.size():
			right.append("[i]%s[/i]" % rows[i] if i == rows.size() - 1 else rows[i])
		_out_right.text = "\n\n".join(right)
	elif page == pages - 1:
		var bests_head: String = COPY.text("journal.bests.title", "")
		_out_left.text = "[b]%s[/b]\n\n[color=#%s]%s[/color]" % [
			bests_head, soft, COPY.text("journal.bests.about", "")
		]
		var brows: Array[String] = RUN_BESTS.all_lines(cabin.bests if cabin else {}, cabin.area_order() if cabin else [])
		if brows.is_empty():
			_out_right.text = "[color=#%s]%s[/color]" % [soft, COPY.text("journal.bests.none", "")]
		else:
			_out_right.text = "\n".join(PackedStringArray(brows))
	elif RUN_DARES.shown:
		_out_left.text = "[b]%s[/b]\n\n[color=#%s]%s[/color]" % [
			COPY.text("journal.dares.title", "Grandpa's dares"),
			soft,
			COPY.text("journal.dares.about", "One is pinned to the map each outing. They pay in bragging rights only.")
		]
		var right_d: PackedStringArray = []
		for id in RUN_DARES.all_ids():
			var n: int = int(stamps.get(id, 0))
			if n > 0:
				right_d.append(COPY.fill("journal.dares.done", {"dare": RUN_DARES.text_of(id)}, "[b]Stamped:[/b] {dare}"))
			else:
				right_d.append("[color=#%s]%s[/color]" % [soft, RUN_DARES.text_of(id)])
		_out_right.text = "\n".join(right_d)
	else:
		_out_left.text = "[color=#%s]%s[/color]" % [soft, COPY.text("journal.outings.none", "No outings written down yet. Go and come back.")]
		_out_right.text = ""
	_footer.text = KIT.fill_text("journal.page", {"n": page + 1, "total": pages})


func outings_left_text() -> String:
	return _out_left.get_parsed_text() if _out_left else ""


func outings_right_text() -> String:
	return _out_right.get_parsed_text() if _out_right else ""


func _on_book(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			_turn(-1 if not _scroll_inverted() else 1)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_turn(1 if not _scroll_inverted() else -1)
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			var local: Vector2 = ev.position - _book.position
			## Narrow edge strips so tabs on the right stay clickable.
			if local.x > _book.size.x * 0.82:
				_turn(1)
			elif local.x < _book.size.x * 0.18:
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


func _scroll_inverted() -> bool:
	return cabin != null and bool(cabin.get("invert_scroll"))


func _turn(delta: int) -> void:
	if tab == "memories" or tab == "friends" or _turning:
		return
	if tab in ["bestiary", "items"] and mode == "index":
		## Index is a single scrollable page — wheel does nothing unless entry.
		return
	page += delta
	KIT.cue(cabin.sfx if cabin else null, &"cabin.page_flip")
	_play_page_flip_juice(delta > 0)
	_play_page_flip(delta > 0)


func _play_page_flip_juice(right_to_left: bool) -> void:
	_turning = true
	var half: Control = _right_body if right_to_left and _right_body is Control else _book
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
	## Animate book modulate (half scale.x on RichTextLabel is unreliable).
	tw.tween_property(_book, "modulate:a", 0.55, 0.08)
	tw.tween_callback(func() -> void:
		_refresh()
	)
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
	if not visible or tab == "memories" or tab == "friends":
		return false
	if tab in ["bestiary", "items"] and mode == "index":
		return false
	_turn(delta)
	return true
