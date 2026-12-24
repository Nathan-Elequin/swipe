extends "res://scripts/ui/parchment_card.gd"
## New Unlocks — Visual Picker (locked Dec 24 2026).
## Items & Monsters: 2-panel split — Heirloom Trunk (left) + Looming Spotlight Stage (right).
## Biomes: Portal Ignition Cinemascope with a "Stirring Next" forecast strip.
## Mechanics / unlock math stay in will_rules + main. This screen draws.
##
## Click / Space / Enter first hurries the current page, then advances, then closes.

const COPY := preload("res://scripts/player_copy.gd")
const JUICE := preload("res://scripts/fx/juice_ui.gd")
const VIS := preload("res://scripts/cabin/portal_visuals.gd")
const STRIP := preload("res://scripts/ui/will_strip.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const RANKS := preload("res://scripts/ui/rank_colors.gd")
const HEARTS := preload("res://scripts/ui/hearts.gd")
const STYLE := preload("res://scripts/ui/unlock_reveal_style.gd")
const STAR := "res://assets/ui/hud/new_star.png"
const BURST := "res://assets/ui/icons/atk_burst_single_s24_2x.png"

const VIEW := Vector2(1680, 1040)
## Compact relic / stage cards inside each half.
const TILE := Vector2(300, 420)
const GAP := 18.0
const PANEL_Y := 210.0
const SWELL_S := 0.55
const REST_S := 0.45
const FLIP_S := 0.12
const HEAD_PX := 42

var _back: Backdrop
var _row: Control
var _heads: Control
var _fx: BurstFx
var _banner: TextureRect
var _seal: TextureRect
var _btn: Button
var _trunk_panel: PanelContainer
var _stage_panel: PanelContainer
var _stirring: Control
var _portal_frame: Control
var _showing: int = 0
var _revealing: bool = false
var _slots: Array = []
var _pages: Array = []
var _page_i: int = 0
var _awaiting_next: bool = false
var _want_next: bool = false
var _cue: Callable = Callable()
var _area: Dictionary = {}
var _where: String = ""
var _progress: Dictionary = {}
var _page_cards: Array = []
var _stirring_cards: Array = []


func setup() -> void:
	if _built:
		return
	build_card("WillRevealCard", VIEW)
	add_to_group("key_modal")
	_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.get_child(0).visible = false
	_back = Backdrop.new()
	_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_back.mouse_filter = Control.MOUSE_FILTER_STOP
	_back.gui_input.connect(_on_dim_input)
	add_child(_back)
	move_child(_back, 1)
	var stage := Control.new()
	stage.name = "Stage"
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(stage)
	_banner = TextureRect.new()
	_banner.name = "AreaPicture"
	_banner.position = Vector2(140, 120)
	_banner.size = Vector2(1400, 520)
	_banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.modulate = Color(0.85, 0.85, 0.85)
	stage.add_child(_banner)
	_portal_frame = PortalFrame.new()
	_portal_frame.name = "PortalFrame"
	_portal_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_portal_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portal_frame.visible = false
	stage.add_child(_portal_frame)
	_title.get_parent().remove_child(_title)
	stage.add_child(_title)
	GAME_FONTS.dress_card_title(_title, 58)
	_title.add_theme_color_override("font_color", Color("ffe2a0"))
	_title.add_theme_color_override("font_outline_color", Color("1a0c06"))
	_title.add_theme_constant_override("outline_size", 12)
	_title.position = Vector2(90, 48)
	_title.size = Vector2(1500, 88)
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_heads = Control.new()
	_heads.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_heads)
	_row = Control.new()
	_row.name = "Cards"
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_row)
	_stirring = Control.new()
	_stirring.name = "StirringNext"
	_stirring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stirring.visible = false
	stage.add_child(_stirring)
	_seal = TextureRect.new()
	_seal.texture = STRIP.gold_seal()
	_seal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_seal.size = Vector2(132, 132)
	_seal.pivot_offset = _seal.size * 0.5
	_seal.position = Vector2(VIEW.x * 0.5 - 66, 150)
	_seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_seal)
	_fx = BurstFx.new()
	_fx.size = VIEW
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_fx)
	_foot.get_parent().remove_child(_foot)
	stage.add_child(_foot)
	GAME_FONTS.dress_body(_foot, 22, true)
	_foot.add_theme_color_override("font_color", LEG.LIGHT_INK)
	_foot.position = Vector2(140, 820)
	_foot.size = Vector2(1400, 72)
	_foot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn = Button.new()
	_btn.focus_mode = Control.FOCUS_NONE
	dress_button(_btn, 260.0, true, 26)
	_btn.pressed.connect(_hurry_or_close)
	_btn.position = Vector2((VIEW.x - 260.0) * 0.5, 910)
	_btn.size = Vector2(260, 64)
	stage.add_child(_btn)


## `cards`: [{kind, name, line, tex, rank, hp, atk, node, call}].
## `area` is {name, slug} on a gold notch. `progress` may include `stirring`: upcoming monsters.
func play(cards: Array, area: Dictionary, where: String, cue: Callable, progress: Dictionary = {}) -> void:
	setup()
	_showing += 1
	var mine: int = _showing
	_area = area
	_where = where
	_cue = cue
	_progress = progress
	_stirring_cards = progress.get("stirring", []) if typeof(progress.get("stirring", null)) == TYPE_ARRAY else []
	_pages = _pages_of(cards, area)
	_page_i = 0
	_want_next = false
	_awaiting_next = false
	var gold: bool = not area.is_empty()
	_back.gold = gold
	_back.portal = false
	if gold:
		var look: Dictionary = VIS.resolve(str(area.get("slug", "")))
		var path := str(look.get("path", ""))
		_banner.texture = load(path) as Texture2D if ResourceLoader.exists(path) else null
		_banner.self_modulate = look.get("tint", Color.WHITE)
		if _portal_frame is PortalFrame:
			(_portal_frame as PortalFrame).tint = look.get("tint", Color("e8b84a"))
	_btn.text = COPY.text("will.reveal.close", "Got it")
	var still: bool = JUICE.reduce_motion_enabled(self)
	show_card()
	cue.call("cab_scroll")
	for i in _pages.size():
		if not is_open() or mine != _showing:
			return
		_page_i = i
		await _play_page(_pages[i], still, cue, mine, i > 0)
		if not is_open() or mine != _showing:
			return
		if i < _pages.size() - 1:
			if still:
				continue
			_awaiting_next = true
			_want_next = false
			_btn.visible = true
			_btn.text = COPY.text("will.reveal.next", "Next")
			_tween().tween_property(_foot, "modulate:a", 1.0, 0.25)
			while is_open() and mine == _showing and not _want_next:
				await get_tree().process_frame
			_awaiting_next = false
			if not is_open() or mine != _showing:
				return
	_btn.text = COPY.text("will.reveal.close", "Got it")
	_btn.visible = true
	_revealing = false


func _pages_of(cards: Array, area: Dictionary) -> Array:
	var items: Array = []
	var monsters: Array = []
	for c in cards:
		if str(c.get("kind", "item")) == "monster":
			monsters.append(c)
		else:
			items.append(c)
	var pages: Array = []
	## Locked Visual Picker: one 2-panel unlocks page (items + monsters together).
	if not items.is_empty() or not monsters.is_empty():
		pages.append({"kind": "unlocks", "items": items, "monsters": monsters, "cards": items + monsters})
	if not area.is_empty():
		pages.append({"kind": "locations", "cards": [], "items": [], "monsters": []})
	if pages.is_empty():
		pages.append({"kind": "unlocks", "items": [], "monsters": [], "cards": []})
	return pages


func page_kind() -> String:
	if _pages.is_empty() or _page_i < 0 or _page_i >= _pages.size():
		return ""
	return str(_pages[_page_i].get("kind", ""))


func page_count() -> int:
	return _pages.size()


func awaiting_next() -> bool:
	return _awaiting_next and is_open()


func next_page() -> void:
	if revealing():
		_finish_reveal()
		return
	if _page_i < _pages.size() - 1:
		_want_next = true
		return
	_hurry_or_close()


func _play_page(page: Dictionary, still: bool, cue: Callable, mine: int, later: bool) -> void:
	var kind: String = str(page.get("kind", "unlocks"))
	_page_cards = page.get("cards", [])
	var gold_page: bool = kind == "locations"
	_banner.visible = gold_page
	_seal.visible = false
	_stirring.visible = false
	_portal_frame.visible = gold_page
	_back.gold = gold_page or not _area.is_empty()
	_back.portal = gold_page
	if gold_page:
		_title.text = COPY.fill("will.reveal.area", {"area": str(_area.get("name", ""))}, "{area} is open!")
	else:
		_title.text = COPY.text("will.reveal.title", "The dungeon grows more dangerous")
	_set_progress_foot()
	_lay_out(page)
	_revealing = not still
	_foot.modulate.a = 1.0 if still else 0.0
	_btn.visible = still
	_btn.text = COPY.text("will.reveal.close", "Got it") if _page_i >= _pages.size() - 1 else COPY.text("will.reveal.next", "Next")
	for s in _slots:
		s.shown(still)
		if still:
			s.scale = Vector2.ONE
	if later:
		cue.call("cab_item_whoosh")
		cue.call("cab_scroll")
	if gold_page:
		await _celebrate_area(still, cue, mine)
		if still:
			_finish_reveal()
		return
	if still:
		_finish_reveal()
		return
	await _wait(0.35)
	for i in _slots.size():
		if not _live(mine):
			return
		await _open_slot(_slots[i], i, cue, mine)
	if _live(mine):
		_finish_reveal()


func _set_progress_foot() -> void:
	var bits: PackedStringArray = []
	if _where.strip_edges() != "":
		bits.append(_where)
	var n: int = int(_progress.get("n", 0))
	var total: int = int(_progress.get("total", 0))
	if total > 0:
		bits.append(COPY.fill("will.reveal.progress", {"n": n, "total": total}, "Unlock {n} of {total}."))
	var area_name: String = str(_progress.get("area", ""))
	var left: int = int(_progress.get("left", -1))
	if area_name != "" and left == 0:
		bits.append(COPY.fill("will.reveal.next_biome", {"n": 0, "area": area_name}, "{area} is open."))
	elif area_name != "" and left == 1:
		bits.append(COPY.fill("will.reveal.next_biome", {"n": 1, "area": area_name}, "1 more unlock until {area}."))
	elif area_name != "" and left > 1:
		bits.append(COPY.fill("will.reveal.next_biome", {"n": left, "area": area_name}, "{n} more unlocks until {area}."))
	elif total > 0 and n >= total:
		bits.append(COPY.text("will.reveal.next_biome_done", "Every area is open."))
	set_foot("  ".join(bits))


func _live(mine: int) -> bool:
	return is_open() and mine == _showing and _revealing


func _open_slot(s: Slot, i: int, cue: Callable, mine: int) -> void:
	var rank: int = s.rank
	cue.call("cab_sack_shake")
	var tw: Tween = _tween()
	tw.tween_method(s.swell, 0.0, 1.0, SWELL_S)
	await _wait(SWELL_S)
	if not _live(mine):
		return
	s.shown(true)
	var spot := Rect2(_row.position + s.position * _row.scale, s.size * _row.scale)
	_fx.burst(spot.get_center(), RANKS.metal(rank), 22 + rank * 12)
	_fx.slash(spot)
	cue.call("cab_item_burst")
	cue.call("atk_slash" if s.kind == "monster" else "board_light_chime_%d" % clampi(i + 1, 1, 5))
	if rank >= 3:
		cue.call("board_land_gold")
	s.scale = Vector2(0.04, 1.0)
	var flip: Tween = _tween()
	flip.tween_property(s, "scale:x", 1.10, FLIP_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	flip.tween_callback(func() -> void:
		cue.call("card_place_1")
		s.shine()
		_fx.burst(spot.get_center(), Color("fff3d0"), 10)
	)
	flip.tween_property(s, "scale", Vector2.ONE, 0.10)
	JUICE.shake_offset(self, _row, 6.0 + 2.0 * rank, 0.18)
	await _wait(REST_S)


func _finish_reveal() -> void:
	_revealing = false
	for s in _slots:
		s.shown(true)
		s.scale = Vector2.ONE
		s.shine_off()
	if page_kind() == "locations":
		_banner.visible = true
		_seal.visible = true
		_stirring.visible = not _stirring_cards.is_empty()
		_portal_frame.visible = true
	elif not _banner.visible:
		_seal.visible = false
	_btn.visible = true
	_tween().tween_property(_foot, "modulate:a", 1.0, 0.25)


func revealing() -> bool:
	return _revealing and is_open()


func _hurry_or_close() -> void:
	if revealing():
		_finish_reveal()
	elif _awaiting_next:
		_want_next = true
	else:
		close_card()


func close_card() -> void:
	_revealing = false
	_awaiting_next = false
	_want_next = true
	super.close_card()


func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_hurry_or_close()


func _input(event: InputEvent) -> void:
	if not visible or _closing or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	if event.keycode == KEY_TAB:
		var on := false
		for s in _slots:
			on = on or (s.kind == "monster" and not s.reading())
		for s in _slots:
			s.read(on)
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept") or event.keycode == KEY_SPACE:
		_hurry_or_close()


func _celebrate_area(still: bool, cue: Callable, mine: int) -> void:
	var slug: String = str(_area.get("slug", ""))
	if slug != "":
		cue.call("music:%s_victory" % slug)
	else:
		cue.call("music:between_dungeons")
	cue.call("board_land_gold")
	_fx.burst(VIEW * 0.5, RANKS.BOSS, 56)
	_fx.burst(Vector2(VIEW.x * 0.35, 380), Color("e8b84a"), 28)
	_fx.burst(Vector2(VIEW.x * 0.65, 380), Color("fff3d0"), 28)
	await _stamp(still, cue, mine)
	if _live(mine) or still:
		_finish_reveal()


func _stamp(still: bool, cue: Callable, mine: int) -> void:
	if still:
		_seal.visible = true
		cue.call("board_lever_clunk")
		return
	await _wait(0.35)
	if not is_open() or mine != _showing:
		return
	_seal.visible = true
	cue.call("board_lever_clunk")
	_seal.scale = Vector2(2.4, 2.4)
	_seal.modulate.a = 0.0
	var tw: Tween = _tween()
	tw.tween_property(_seal, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_seal, "modulate:a", 1.0, 0.12)
	await _wait(0.22)
	if not is_open() or mine != _showing:
		return
	cue.call("cab_seal_stamp")
	_fx.burst(_seal.position + _seal.size * 0.5, RANKS.BOSS, 40)
	await _wait(0.4)


func _tween() -> Tween:
	var tw: Tween = create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_ignore_time_scale(true)
	return tw


func _wait(s: float) -> void:
	if is_inside_tree():
		await get_tree().create_timer(s, true, false, true).timeout


## Build either the 2-panel unlocks page or the Portal Ignition biome page.
func _lay_out(page: Dictionary) -> void:
	for host in [_row, _heads, _stirring]:
		for c in host.get_children():
			host.remove_child(c)
			c.queue_free()
	_slots = []
	_trunk_panel = null
	_stage_panel = null
	var kind: String = str(page.get("kind", "unlocks"))
	if kind == "locations":
		_lay_biome()
		return
	_lay_unlocks(page.get("items", []), page.get("monsters", []))


func _lay_biome() -> void:
	_row.scale = Vector2.ONE
	_row.position = Vector2.ZERO
	_banner.visible = true
	_banner.position = Vector2(140, 130)
	_banner.size = Vector2(1400, 500)
	_portal_frame.visible = true
	_seal.position = Vector2(VIEW.x * 0.5 - 66, 160)
	## Stirring Next — honest global unlock-track forecast (not biome-local).
	_stirring.visible = true
	_stirring.position = Vector2(120, 660)
	_stirring.size = Vector2(1440, 140)
	var head := Label.new()
	GAME_FONTS.dress_card_title(head, 32)
	head.text = STYLE.stirring_title()
	head.add_theme_color_override("font_color", Color("ffe2a0"))
	head.add_theme_color_override("font_outline_color", Color("1a0c06"))
	head.add_theme_constant_override("outline_size", 8)
	head.position = Vector2(0, 0)
	head.size = Vector2(400, 40)
	_stirring.add_child(head)
	var hint := Label.new()
	GAME_FONTS.dress_body(hint, 16, true)
	hint.text = STYLE.stirring_hint()
	hint.add_theme_color_override("font_color", STYLE.STIRRING_INK)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.position = Vector2(420, 6)
	hint.size = Vector2(1000, 36)
	_stirring.add_child(hint)
	var row := HBoxContainer.new()
	row.position = Vector2(0, 48)
	row.size = Vector2(1440, 88)
	row.add_theme_constant_override("separation", 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_stirring.add_child(row)
	if _stirring_cards.is_empty():
		var empty := Label.new()
		GAME_FONTS.dress_body(empty, 18, true)
		empty.text = COPY.text("will.reveal.stirring_empty", "Nothing stirring yet.")
		empty.add_theme_color_override("font_color", STYLE.STIRRING_INK)
		row.add_child(empty)
	else:
		for c in _stirring_cards:
			row.add_child(_stirring_chip(c))


func _stirring_chip(c: Dictionary) -> Control:
	var wrap := PanelContainer.new()
	wrap.custom_minimum_size = Vector2(120, 84)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("1a1218")
	sb.border_color = RANKS.metal(clampi(int(c.get("rank", 1)), 1, 3))
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	wrap.add_theme_stylebox_override("panel", sb)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 2)
	wrap.add_child(col)
	var pic := TextureRect.new()
	pic.texture = c.get("tex", null) as Texture2D
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.custom_minimum_size = Vector2(48, 48)
	pic.modulate = Color(0.15, 0.12, 0.1, 1.0) ## silhouette — upcoming, not revealed
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(pic)
	var nm := Label.new()
	nm.text = str(c.get("name", "?"))
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.clip_text = true
	GAME_FONTS.dress_body(nm, 12, true)
	nm.add_theme_color_override("font_color", Color("e6d7c4"))
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(nm)
	return wrap


func _lay_unlocks(items: Array, monsters: Array) -> void:
	_row.scale = Vector2.ONE
	_row.position = Vector2.ZERO
	_banner.visible = false
	_portal_frame.visible = false
	var halves := HBoxContainer.new()
	halves.position = Vector2(60, PANEL_Y)
	halves.size = Vector2(1560, 580)
	halves.add_theme_constant_override("separation", 28)
	_row.add_child(halves)
	## Left — Heirloom Trunk.
	_trunk_panel = _half_shell(true)
	halves.add_child(_trunk_panel)
	var trunk_inner: VBoxContainer = _trunk_panel.get_node("Inner")
	var loot_head := _section_head(COPY.text("will.reveal.items", "Items"), true)
	trunk_inner.add_child(loot_head)
	var trunk_art := TextureRect.new()
	trunk_art.texture = STYLE.trunk_texture()
	trunk_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	trunk_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	trunk_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	trunk_art.custom_minimum_size = Vector2(120, 72)
	trunk_art.modulate = Color(1, 1, 1, 0.85)
	trunk_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trunk_inner.add_child(trunk_art)
	var loot_row := HBoxContainer.new()
	loot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	loot_row.add_theme_constant_override("separation", int(GAP))
	loot_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	trunk_inner.add_child(loot_row)
	if items.is_empty():
		loot_row.add_child(_empty_note(COPY.text("will.reveal.no_items", "No new heirlooms."), true))
	else:
		for c in items:
			var s := Slot.new()
			loot_row.add_child(s)
			s.build(c, "item")
			_slots.append(s)
	## Right — Looming Spotlight Stage.
	_stage_panel = _half_shell(false)
	halves.add_child(_stage_panel)
	var stage_inner: VBoxContainer = _stage_panel.get_node("Inner")
	var foe_head := _section_head(COPY.text("will.reveal.monsters", "Monsters"), false)
	stage_inner.add_child(foe_head)
	var foe_row := HBoxContainer.new()
	foe_row.alignment = BoxContainer.ALIGNMENT_CENTER
	foe_row.add_theme_constant_override("separation", int(GAP))
	foe_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_inner.add_child(foe_row)
	if monsters.is_empty():
		foe_row.add_child(_empty_note(COPY.text("will.reveal.no_monsters", "No new threats."), false))
	else:
		for c2 in monsters:
			var s2 := Slot.new()
			foe_row.add_child(s2)
			s2.build(c2, "monster")
			_slots.append(s2)
	## Hide empty half so one-sided reveals stay clean.
	_trunk_panel.visible = not items.is_empty() or monsters.is_empty()
	_stage_panel.visible = not monsters.is_empty() or items.is_empty()
	if items.is_empty() and not monsters.is_empty():
		_trunk_panel.visible = false
	if monsters.is_empty() and not items.is_empty():
		_stage_panel.visible = false


func _half_shell(trunk: bool) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	if trunk:
		sb.bg_color = Color("241810")
		sb.border_color = Color("8a5a28")
	else:
		sb.bg_color = Color("100e16")
		sb.border_color = Color("6a3038")
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	p.add_theme_stylebox_override("panel", sb)
	var inner := VBoxContainer.new()
	inner.name = "Inner"
	inner.add_theme_constant_override("separation", 10)
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.add_child(inner)
	if not trunk:
		## Soft spotlight wash behind monster cards.
		var wash := ColorRect.new()
		wash.color = Color(0.95, 0.82, 0.45, 0.06)
		wash.custom_minimum_size = Vector2(0, 8)
		wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(wash)
	return p


func _section_head(text: String, trunk: bool) -> Label:
	var head := Label.new()
	GAME_FONTS.dress_card_title(head, HEAD_PX)
	head.text = text
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_color_override("font_color", Color("ffe2a0") if trunk else Color("f0d0c8"))
	head.add_theme_color_override("font_outline_color", Color("1a0c06"))
	head.add_theme_constant_override("outline_size", 8)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return head


func _empty_note(text: String, trunk: bool) -> Label:
	var lab := Label.new()
	GAME_FONTS.dress_body(lab, 18, true)
	lab.text = text
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.add_theme_color_override("font_color", STYLE.TRUNK_MUTED if trunk else STYLE.STAGE_MUTED)
	lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return lab


## One unlock card: Heirloom Trunk relic or Spotlight Stage plaque.
class Slot extends Control:
	var kind: String = "item"
	var rank: int = 1
	var _crate: Control
	var _shape: TextureRect
	var _face: Control
	var _ability: PanelContainer
	var _picture: Control
	var _shine: ColorRect
	var _card_id: String = ""

	func build(c: Dictionary, p_kind: String) -> void:
		kind = p_kind
		rank = clampi(int(c.get("rank", 1)), 1, 3)
		_card_id = str(c.get("id", ""))
		## Fit 1–3 cards per half at 1680.
		size = TILE
		custom_minimum_size = TILE
		pivot_offset = TILE * 0.5
		mouse_filter = Control.MOUSE_FILTER_PASS
		_crate = Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("1a1218")
		sb.border_color = RANKS.metal(rank).darkened(0.45)
		sb.set_border_width_all(5)
		sb.set_corner_radius_all(10)
		_crate.add_theme_stylebox_override("panel", sb)
		_crate.size = TILE
		_crate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_crate)
		_shape = _pic(c.get("tex", null), Rect2(50, 100, 200, 200))
		_shape.modulate = Color(0.0, 0.0, 0.0, 1.0)
		_crate.add_child(_glow(RANKS.metal(rank)))
		_crate.add_child(_shape)
		var node: Variant = c.get("node", null)
		if kind == "item" and node is Control:
			## Prefer the redesign face so ability + chips always show; stash draft for hover.
			_face = _relic_card(c)
			_face.set_meta("draft_node", node)
		else:
			_face = _spotlight_card(c) if kind == "monster" else _relic_card(c)
		add_child(_face)
		_shine = ColorRect.new()
		_shine.color = Color(1, 0.97, 0.82, 0.0)
		_shine.size = TILE
		_shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_shine)
		if ResourceLoader.exists(STAR):
			var star := _pic(load(STAR), Rect2(TILE.x - 26.0, -18.0, 40, 40))
			star.name = "Star"
			_face.add_child(star)

	func _pic(tex: Variant, r: Rect2) -> TextureRect:
		var t := TextureRect.new()
		t.texture = tex as Texture2D
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.position = r.position
		t.size = r.size
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return t

	func _glow(col: Color) -> TextureRect:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(col, 0.75), Color(col, 0.0)])
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		var t := _pic(gt, Rect2(20, 80, 260, 260))
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		return t

	## Heirloom Trunk relic: rarity border, Crimson title, chips + ability.
	func _relic_card(c: Dictionary) -> Control:
		var p := PanelContainer.new()
		p.size = TILE
		p.custom_minimum_size = TILE
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		p.add_theme_stylebox_override("panel", STYLE.trunk_panel_style(rank))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 6)
		col.alignment = BoxContainer.ALIGNMENT_BEGIN
		p.add_child(col)
		col.add_child(STYLE.rarity_badge("item", rank))
		var title := Label.new()
		title.text = str(c.get("name", ""))
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		GAME_FONTS.dress_card_title(title, 26)
		title.add_theme_color_override("font_color", Color("f4ede3"))
		title.add_theme_color_override("font_outline_color", Color("100e0c"))
		title.add_theme_constant_override("outline_size", 5)
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(title)
		_picture = _pic(c.get("tex", null), Rect2())
		_picture.custom_minimum_size = Vector2(140, 140)
		_picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(_picture)
		var chips := STYLE.make_ability_rtl(15, Color("f0e6d8"))
		chips.custom_minimum_size = Vector2(TILE.x - 36, 28)
		col.add_child(chips)
		var body := STYLE.make_ability_rtl(15, Color("e6d7c4"))
		body.custom_minimum_size = Vector2(TILE.x - 36, 80)
		body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(body)
		STYLE.fill_ability_block(body, str(c.get("line", "")), true, chips)
		return p

	## Spotlight Stage plaque: badge, large portrait, call header, chips, body, HP/ATK.
	func _spotlight_card(c: Dictionary) -> Control:
		var p := PanelContainer.new()
		p.size = TILE
		p.custom_minimum_size = TILE
		p.clip_contents = false
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		var boss: bool = STYLE.is_boss_id(_card_id, rank)
		p.add_theme_stylebox_override("panel", STYLE.stage_panel_style(rank, boss))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 5)
		p.add_child(col)
		col.add_child(STYLE.rarity_badge("monster", rank))
		var title := Label.new()
		title.text = str(c.get("name", ""))
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		GAME_FONTS.dress_card_title(title, 28)
		title.add_theme_color_override("font_color", Color("f4ede3"))
		title.add_theme_color_override("font_outline_color", Color("100e0c"))
		title.add_theme_constant_override("outline_size", 6)
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(title)
		var call := str(c.get("call", "")).strip_edges()
		if call != "":
			var call_lab := Label.new()
			call_lab.text = call
			call_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			GAME_FONTS.dress_body(call_lab, 16, true)
			call_lab.add_theme_color_override("font_color", Color("e8c36a"))
			call_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.add_child(call_lab)
		var plate := PanelContainer.new()
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var plate_sb := StyleBoxFlat.new()
		plate_sb.bg_color = Color(0.08, 0.06, 0.12, 1.0)
		plate_sb.set_corner_radius_all(8)
		plate.add_theme_stylebox_override("panel", plate_sb)
		col.add_child(plate)
		_picture = _pic(c.get("tex", null), Rect2())
		_picture.custom_minimum_size = Vector2(160, 150)
		_picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		plate.add_child(_picture)
		var chips := STYLE.make_ability_rtl(15, Color("f0e6d8"))
		chips.custom_minimum_size = Vector2(TILE.x - 36, 28)
		col.add_child(chips)
		var body := STYLE.make_ability_rtl(15, Color("e6d7c4"))
		body.custom_minimum_size = Vector2(TILE.x - 36, 72)
		body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(body)
		STYLE.fill_ability_block(body, str(c.get("line", "")), false, chips)
		var stats := HBoxContainer.new()
		stats.alignment = BoxContainer.ALIGNMENT_CENTER
		stats.add_theme_constant_override("separation", 18)
		stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(stats)
		if str(c.get("hp", "")) != "":
			stats.add_child(_stat(true, str(c.get("hp", "—"))))
		if str(c.get("atk", "")) != "":
			stats.add_child(_stat(false, str(c.get("atk", "—"))))
		## Ability overlay still available on Tab / long look.
		var line := str(c.get("line", "")).strip_edges()
		if line != "":
			_ability = PanelContainer.new()
			var paper := StyleBoxFlat.new()
			paper.bg_color = Color("f1e4c6")
			paper.border_color = Color("5a3d22")
			paper.set_border_width_all(4)
			paper.set_content_margin_all(12)
			_ability.add_theme_stylebox_override("panel", paper)
			_ability.position = Vector2(8, 70)
			_ability.size = Vector2(TILE.x - 16, 220)
			_ability.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_ability.visible = false
			var l := STYLE.make_ability_rtl(LEG.FLOOR_CARD_RULES + 2, LEG.DARK_INK)
			l.add_theme_constant_override("outline_size", 0)
			STYLE.fill_ability_block(l, line, false)
			_ability.add_child(l)
			p.add_child(_ability)
			p.mouse_entered.connect(read.bind(true))
			p.mouse_exited.connect(read.bind(false))
			p.gui_input.connect(func(e: InputEvent) -> void:
				if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _face.visible:
					if DisplayServer.is_touchscreen_available():
						read(not reading())
					p.accept_event()
			)
		return p

	func _stat(is_hp: bool, value: String) -> Control:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.custom_minimum_size = Vector2(28, 28)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if is_hp:
			icon.texture = HEARTS.full()
		elif ResourceLoader.exists(BURST):
			icon.texture = load(BURST) as Texture2D
		row.add_child(icon)
		var lab := Label.new()
		lab.text = value
		GAME_FONTS.dress_body(lab, 22, true)
		lab.add_theme_color_override("font_color", Color.WHITE)
		lab.add_theme_color_override("font_outline_color", Color("100e0c"))
		lab.add_theme_constant_override("outline_size", 4)
		lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(lab)
		return row

	func reading() -> bool:
		return _ability != null and _ability.visible

	func read(on: bool) -> void:
		if _ability != null:
			_ability.visible = on

	func shown(on: bool) -> void:
		_face.visible = on
		_crate.visible = not on
		var star := get_node_or_null("Star")
		if star != null:
			star.visible = on
		if _shine != null:
			_shine.visible = on
		if not on:
			swell(0.0)
			shine_off()

	func shine() -> void:
		if _shine == null:
			return
		_shine.color = Color(1, 0.97, 0.82, 0.72)
		var tw: Tween = create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.set_ignore_time_scale(true)
		tw.tween_property(_shine, "color:a", 0.0, 0.28)

	func shine_off() -> void:
		if _shine != null:
			_shine.color.a = 0.0

	func swell(t: float) -> void:
		var k: float = 1.0 + 0.22 * t * t
		_crate.pivot_offset = TILE * 0.5
		_crate.scale = Vector2(k, k)
		_crate.rotation = sin(t * 46.0) * 0.055 * t
		_shape.modulate = Color(0, 0, 0).lerp(Color(0.35, 0.28, 0.2), t * t)


## Screen back: solid with slow rays; portal mode warms the glow.
class Backdrop extends Control:
	var gold: bool = false
	var portal: bool = false
	var _clock: float = 0.0

	func _process(delta: float) -> void:
		if is_visible_in_tree() and not JUICE.reduce_motion_enabled(self):
			_clock += delta
			queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("100a12") if portal else Color("150d14"))
		var c := Vector2(size.x * 0.5, 480.0 if portal else 500.0)
		var ray: Color = Color("e8b84a") if (gold or portal) else Color("8a3a2c")
		for i in 14:
			var a: float = _clock * 0.05 + float(i) * TAU / 14.0
			draw_colored_polygon(PackedVector2Array([
				c, c + Vector2.RIGHT.rotated(a) * 1300.0, c + Vector2.RIGHT.rotated(a + 0.2) * 1300.0
			]), Color(ray, 0.12 if portal else 0.10))
		for i in 6:
			draw_circle(c, 640.0 - i * 90.0, Color(ray, 0.04 if portal else 0.03))
		draw_rect(Rect2(0, size.y - 250.0, size.x, 250.0), Color(0.05, 0.03, 0.05, 0.75))


## Cinemascope letterbox + biome-tinted ember rim over the portal art.
class PortalFrame extends Control:
	var tint: Color = Color("e8b84a")
	var _clock: float = 0.0

	func _process(delta: float) -> void:
		if is_visible_in_tree():
			_clock += delta
			queue_redraw()

	func _draw() -> void:
		var pulse: float = 0.5 + 0.5 * sin(_clock * 1.4)
		var art := Rect2(140, 130, 1400, 500)
		STYLE.draw_portal_glow(self, art, tint, pulse)
		## Ember sparks along the bars.
		for i in range(16):
			var p: float = fmod(_clock * 0.12 + float(i) * 0.17, 1.0)
			var x: float = art.position.x + fmod(float(i) * 97.0 + _clock * 40.0, art.size.x)
			var y: float = art.position.y + 18.0 + sin(p * PI) * 10.0
			draw_circle(Vector2(x, y), 1.8, Color(tint.r, tint.g, tint.b, 0.35 * sin(p * PI)))
			var y2: float = art.end.y - 18.0 - sin(p * PI) * 10.0
			draw_circle(Vector2(x, y2), 1.8, Color(tint.r, tint.g, tint.b, 0.35 * sin(p * PI)))


## Sparks, a flash and a blade's streak over the cards.
class BurstFx extends Control:
	var _bits: Array = []
	var _flash: Array = []
	var _cuts: Array = []

	func burst(at: Vector2, col: Color, n: int) -> void:
		_flash.append({"at": at, "t": 0.0, "col": col})
		for i in n:
			var way := Vector2.RIGHT.rotated(randf() * TAU)
			_bits.append({"at": at + way * 40.0, "v": way * randf_range(320.0, 900.0), "t": 0.0, "life": randf_range(0.4, 0.8), "px": randf_range(8.0, 20.0), "col": col if i % 3 else Color("fff3d0")})
		queue_redraw()

	func slash(over: Rect2) -> void:
		_cuts.append({"r": over, "t": 0.0})
		queue_redraw()

	func _process(delta: float) -> void:
		if _bits.is_empty() and _flash.is_empty() and _cuts.is_empty():
			return
		var step: float = delta / maxf(0.01, Engine.time_scale)
		for b in _bits:
			b.t += step
			b.v = (b.v as Vector2) * (1.0 - 2.2 * step) + Vector2(0, 900.0 * step)
			b.at = (b.at as Vector2) + (b.v as Vector2) * step
		for f in _flash + _cuts:
			f.t += step
		_bits = _bits.filter(func(b): return b.t < b.life)
		_flash = _flash.filter(func(f): return f.t < 0.3)
		_cuts = _cuts.filter(func(f): return f.t < 0.28)
		queue_redraw()

	func _draw() -> void:
		for f in _flash:
			var t: float = f.t / 0.3
			draw_circle(f.at, lerpf(90.0, 330.0, t), Color(f.col, 0.55 * (1.0 - t)))
			draw_circle(f.at, lerpf(60.0, 190.0, t), Color(1, 0.97, 0.85, 0.8 * (1.0 - t)))
		for b in _bits:
			var px: float = b.px * (1.0 - b.t / b.life)
			draw_rect(Rect2((b.at as Vector2) - Vector2(px, px) * 0.5, Vector2(px, px)), b.col)
		for c in _cuts:
			var t: float = clampf(c.t / 0.28, 0.0, 1.0)
			var r: Rect2 = (c.r as Rect2).grow(40.0)
			var a := Vector2(r.end.x, r.position.y)
			var b2 := Vector2(r.position.x, r.end.y)
			var head: Vector2 = a.lerp(b2, minf(1.0, t * 1.8))
			var tail: Vector2 = a.lerp(b2, maxf(0.0, t * 1.8 - 0.8))
			var side: Vector2 = (b2 - a).normalized().orthogonal() * 13.0 * (1.0 - t)
			if head.distance_to(tail) > 2.0 and side.length() > 0.5:
				var mid: Vector2 = head.lerp(tail, 0.4)
				draw_colored_polygon(PackedVector2Array([head, mid + side, tail, mid - side]), Color(1, 1, 1, 0.95 * (1.0 - t * 0.5)))
