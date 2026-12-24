extends "res://scripts/ui/parchment_card.gd"
## The unlock screen: one notch of Grandpa's Will, shown as pages.
## Items first, then monsters, then a Locations celebration on a gold notch.
## Each card starts as a dark shape that swells, bursts, flips open and shines.
## A gold notch's last page fills the back with the area picture, stamps a gold seal,
## plays a music cue and throws particles.
##
## It has its own solid back, so nothing from the fight or the rest room shows through.
## A click, Space or Enter first hurries the current page, then goes to the next page,
## then closes it. Pointing at a monster (or Tab) reads its ability.

const COPY := preload("res://scripts/player_copy.gd")
const JUICE := preload("res://scripts/fx/juice_ui.gd")
const VIS := preload("res://scripts/cabin/portal_visuals.gd")
const STRIP := preload("res://scripts/ui/will_strip.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const RANKS := preload("res://scripts/ui/rank_colors.gd")
const HEARTS := preload("res://scripts/ui/hearts.gd")
const STAR := "res://assets/ui/hud/new_star.png"
const BURST := "res://assets/ui/icons/atk_burst_single_s24_2x.png"

const VIEW := Vector2(1680, 1040)
## Item cards are the draft's own plate; monster cards stand the same size beside them.
const TILE := Vector2(236, 400)
const GAP := 24.0
const CARDS_Y := 306.0
## A few cards stand larger; a full table of six is shown at its own size.
const FEW := 4
const FEW_SCALE := 1.2
## One card's swell, burst and rest, in seconds.
const SWELL_S := 0.62
const REST_S := 0.55
const FLIP_S := 0.13
## Items / Monsters headings: larger than the old 46 px combined row.
const HEAD_PX := 60

var _back: Backdrop
var _row: Control
var _heads: Control
var _fx: BurstFx
var _banner: TextureRect
var _seal: TextureRect
var _btn: Button
## Counts the notches shown, so a closed one stops playing.
var _showing: int = 0
var _revealing: bool = false
var _slots: Array = [] ## the holders in _row, in the order they open
var _pages: Array = [] ## [{kind, cards}]
var _page_i: int = 0
var _awaiting_next: bool = false
var _want_next: bool = false
var _cue: Callable = Callable()
var _area: Dictionary = {}
var _where: String = ""
var _progress: Dictionary = {}
var _page_cards: Array = []


func setup() -> void:
	if _built:
		return
	build_card("WillRevealCard", VIEW)
	## Opt-in for key_scan.blocking_root() — Grandpa's Will notch reveal is a real modal.
	add_to_group("key_modal")
	## The parchment's paper is not used here: this screen has its own back.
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
	_banner.position = Vector2(140, 0)
	_banner.size = Vector2(1400, 250)
	_banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.modulate = Color(0.62, 0.62, 0.62)
	stage.add_child(_banner)
	## The parchment's title and foot, moved onto this stage at this screen's size.
	_title.get_parent().remove_child(_title)
	stage.add_child(_title)
	## Key unlock title — Crimson Pro Bold.
	GAME_FONTS.dress_card_title(_title, 64)
	_title.add_theme_color_override("font_color", Color("ffe2a0"))
	_title.add_theme_color_override("font_outline_color", Color("1a0c06"))
	_title.add_theme_constant_override("outline_size", 12)
	_title.position = Vector2(90, 66)
	_title.size = Vector2(1500, 96)
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_heads = Control.new()
	_heads.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_heads)
	_row = Control.new()
	_row.name = "Cards"
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_row)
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
	GAME_FONTS.dress_body(_foot, 24, true)
	_foot.add_theme_color_override("font_color", LEG.LIGHT_INK)
	_foot.position = Vector2(140, 790)
	_foot.size = Vector2(1400, 96)
	_foot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn = Button.new()
	_btn.focus_mode = Control.FOCUS_NONE
	dress_button(_btn, 260.0, true, 26)
	_btn.pressed.connect(_hurry_or_close)
	_btn.position = Vector2((VIEW.x - 260.0) * 0.5, 900)
	_btn.size = Vector2(260, 64)
	stage.add_child(_btn)


## `cards`: [{kind, name, line, tex, rank, hp, atk, node}], items first; `node` is the
## item's own draft card. `area` is {name, slug} on a gold notch, else {}. `where` says
## where to meet them. `cue` plays a sound by name. `progress` is optional:
## {n, total, left, area, gold_now}.
func play(cards: Array, area: Dictionary, where: String, cue: Callable, progress: Dictionary = {}) -> void:
	setup()
	_showing += 1
	var mine: int = _showing
	_area = area
	_where = where
	_cue = cue
	_progress = progress
	_pages = _pages_of(cards, area)
	_page_i = 0
	_want_next = false
	_awaiting_next = false
	var gold: bool = not area.is_empty()
	_back.gold = gold
	if gold:
		var look: Dictionary = VIS.resolve(str(area.get("slug", "")))
		var path := str(look.get("path", ""))
		_banner.texture = load(path) as Texture2D if ResourceLoader.exists(path) else null
		_banner.self_modulate = look.get("tint", Color.WHITE)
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
	if not items.is_empty():
		pages.append({"kind": "item", "cards": items})
	if not monsters.is_empty():
		pages.append({"kind": "monster", "cards": monsters})
	if not area.is_empty():
		pages.append({"kind": "locations", "cards": []})
	if pages.is_empty():
		pages.append({"kind": "item", "cards": []})
	return pages


func page_kind() -> String:
	if _pages.is_empty() or _page_i < 0 or _page_i >= _pages.size():
		return ""
	return str(_pages[_page_i].get("kind", ""))


func page_count() -> int:
	return _pages.size()


func awaiting_next() -> bool:
	return _awaiting_next and is_open()


## Tests and click-through: finish this page, then go on, then close.
func next_page() -> void:
	if revealing():
		_finish_reveal()
		return
	## More pages wait on `_want_next` once `_awaiting_next` is set; if the click lands
	## in the gap before that flag rises, still advance instead of closing.
	if _page_i < _pages.size() - 1:
		_want_next = true
		return
	_hurry_or_close()


func _play_page(page: Dictionary, still: bool, cue: Callable, mine: int, later: bool) -> void:
	var kind: String = str(page.get("kind", "item"))
	_page_cards = page.get("cards", [])
	var gold_page: bool = kind == "locations"
	_banner.visible = gold_page
	_seal.visible = false
	_back.gold = gold_page or not _area.is_empty()
	if gold_page:
		_title.text = COPY.fill("will.reveal.area", {"area": str(_area.get("name", ""))}, "{area} is open!")
	else:
		_title.text = COPY.text("will.reveal.title", "The dungeon grows more dangerous")
	_set_progress_foot()
	_lay_out(_page_cards, kind)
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
	await _wait(0.45)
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


## The dark shape swells and rattles, bursts, then the card flips open and shines.
func _open_slot(s: Slot, i: int, cue: Callable, mine: int) -> void:
	var rank: int = s.rank
	cue.call("cab_sack_shake")
	var tw: Tween = _tween()
	tw.tween_method(s.swell, 0.0, 1.0, SWELL_S)
	await _wait(SWELL_S)
	if not _live(mine):
		return
	s.shown(true)
	var spot := Rect2(_row.position + s.position * _row.scale, TILE * _row.scale)
	_fx.burst(spot.get_center(), RANKS.metal(rank), 26 + rank * 14)
	_fx.slash(spot)
	cue.call("cab_item_burst")
	cue.call("atk_slash" if s.kind == "monster" else "board_light_chime_%d" % clampi(i + 1, 1, 5))
	if rank >= 3:
		cue.call("board_land_gold")
	## Turn over: thin to an edge, then widen, same as the mid-run Will flip.
	s.scale = Vector2(0.04, 1.0)
	var flip: Tween = _tween()
	flip.tween_property(s, "scale:x", 1.12, FLIP_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	flip.tween_callback(func() -> void:
		cue.call("card_place_1")
		s.shine()
		_fx.burst(spot.get_center(), Color("fff3d0"), 10)
	)
	flip.tween_property(s, "scale", Vector2.ONE, 0.10)
	JUICE.shake_offset(self, _row, 7.0 + 3.0 * rank, 0.2)
	JUICE.shake_offset(self, _heads, 5.0, 0.2)
	await _wait(REST_S)


## Everything open on this page, the words and the button up. Also what a click during the reveal does.
func _finish_reveal() -> void:
	_revealing = false
	for s in _slots:
		s.shown(true)
		s.scale = Vector2.ONE
		s.shine_off()
	if page_kind() == "locations":
		_banner.visible = true
		_seal.visible = true
	elif not _banner.visible:
		_seal.visible = false
	_btn.visible = true
	_tween().tween_property(_foot, "modulate:a", 1.0, 0.25)


func revealing() -> bool:
	return _revealing and is_open()


## One click hurries; the next one goes to the next page, then closes.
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
	_fx.burst(Vector2(VIEW.x * 0.35, 420), Color("e8b84a"), 28)
	_fx.burst(Vector2(VIEW.x * 0.65, 420), Color("fff3d0"), 28)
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


## One group, centred, under its own heading. `kind` is item, monster or locations.
## cause9 still calls this with a card list and no kind.
func _lay_out(cards: Array, kind: String = "") -> void:
	for host in [_row, _heads]:
		for c in host.get_children():
			host.remove_child(c)
			c.queue_free()
	_slots = []
	if kind == "":
		if not cards.is_empty() and str(cards[0].get("kind", "item")) == "monster":
			kind = "monster"
		else:
			kind = "item"
	if kind == "locations":
		_row.scale = Vector2.ONE
		_row.position = Vector2.ZERO
		var head := Label.new()
		## Key page header — Crimson Pro Bold (Nunito stays on body / buttons).
		GAME_FONTS.dress_card_title(head, HEAD_PX)
		head.text = COPY.text("will.reveal.locations", "Locations")
		head.add_theme_color_override("font_color", LEG.LIGHT_INK)
		head.add_theme_color_override("font_outline_color", Color("1a0c06"))
		head.add_theme_constant_override("outline_size", 8)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		head.position = Vector2(VIEW.x * 0.5 - 280.0, CARDS_Y - 76.0)
		head.size = Vector2(560, 72)
		_heads.add_child(head)
		return
	var n: int = cards.size()
	var k_size: float = FEW_SCALE if n <= FEW else 1.0
	_row.scale = Vector2(k_size, k_size)
	_row.position = Vector2(VIEW.x * 0.5 * (1.0 - k_size), CARDS_Y * (1.0 - k_size))
	var group_w: float = n * (TILE.x + GAP) - GAP if n > 0 else 0.0
	var x: float = (VIEW.x - group_w) * 0.5
	var head := Label.new()
	## Key page header — Crimson Pro Bold (Nunito stays on body / buttons).
	GAME_FONTS.dress_card_title(head, HEAD_PX)
	head.text = COPY.text("will.reveal.items" if kind == "item" else "will.reveal.monsters", "Items" if kind == "item" else "Monsters")
	head.add_theme_color_override("font_color", LEG.LIGHT_INK)
	head.add_theme_color_override("font_outline_color", Color("1a0c06"))
	head.add_theme_constant_override("outline_size", 8)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.position = Vector2(_row.position.x + (x + group_w * 0.5) * k_size - 280.0, CARDS_Y - 84.0)
	head.size = Vector2(560, 72)
	_heads.add_child(head)
	for c in cards:
		var s := Slot.new()
		_row.add_child(s)
		s.build(c, kind)
		s.position = Vector2(x, CARDS_Y)
		_slots.append(s)
		x += TILE.x + GAP


## One card's place: a dark shape in a crate until it opens, then the card itself.
class Slot extends Control:
	var kind: String = "item"
	var rank: int = 1
	var _crate: Control
	var _shape: TextureRect
	var _face: Control
	var _ability: PanelContainer
	var _picture: Control
	var _shine: ColorRect

	func build(c: Dictionary, p_kind: String) -> void:
		kind = p_kind
		rank = clampi(int(c.get("rank", 1)), 1, 3)
		size = TILE
		pivot_offset = TILE * 0.5
		mouse_filter = Control.MOUSE_FILTER_PASS
		_crate = Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("1a1218")
		sb.border_color = RANKS.metal(rank).darkened(0.45)
		sb.set_border_width_all(5)
		sb.set_corner_radius_all(8)
		_crate.add_theme_stylebox_override("panel", sb)
		_crate.size = TILE
		_crate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_crate)
		_shape = _pic(c.get("tex", null), Rect2(28, 90, 180, 180))
		## Black through its own outline, on a faint glow, so its shape can be guessed at.
		_shape.modulate = Color(0.0, 0.0, 0.0, 1.0)
		_crate.add_child(_glow(RANKS.metal(rank)))
		_crate.add_child(_shape)
		var node: Variant = c.get("node", null)
		if kind == "item" and node is Control:
			_face = node
			_face.position = Vector2.ZERO
		else:
			_face = _portrait_card(c)
		add_child(_face)
		_shine = ColorRect.new()
		_shine.color = Color(1, 0.97, 0.82, 0.0)
		_shine.size = TILE
		_shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_shine)
		if ResourceLoader.exists(STAR):
			var star := _pic(load(STAR), Rect2(TILE.x - 26.0, -18.0, 40, 40))
			star.name = "Star"
			_face.add_child(star) if _face is Panel else add_child(star)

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
		var t := _pic(gt, Rect2(8, 70, 220, 220))
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		return t

	func _words(text: String, px: int, r: Rect2, col: Color, titled: bool = false) -> Label:
		var l := Label.new()
		if titled:
			GAME_FONTS.dress_title(l, px)
		else:
			GAME_FONTS.dress_body(l, px, true)
		l.text = text
		l.add_theme_color_override("font_color", col)
		l.add_theme_color_override("font_outline_color", Color("140a06"))
		l.add_theme_constant_override("outline_size", 5)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.position = r.position
		l.size = r.size
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return l

	## A tall monster card: name, a big portrait, Attack and HP; its ability on pointing.
	func _portrait_card(c: Dictionary) -> Control:
		var p := Panel.new()
		p.size = TILE
		p.clip_contents = false
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		var metal: Color = RANKS.metal(rank)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("2a1620")
		sb.border_color = metal
		sb.set_border_width_all(6)
		sb.set_corner_radius_all(8)
		p.add_theme_stylebox_override("panel", sb)
		var plate := ColorRect.new()
		plate.color = metal.darkened(0.62)
		plate.position = Vector2(12, 62)
		plate.size = Vector2(TILE.x - 24, 226)
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(plate)
		_picture = _pic(c.get("tex", null), Rect2(20, 68, TILE.x - 40, 214))
		p.add_child(_picture)
		p.add_child(_words(str(c.get("name", "")), 25, Rect2(8, 8, TILE.x - 16, 52), LEG.LIGHT_INK, true))
		if str(c.get("atk", "")) != "":
			p.add_child(_pic(load(BURST), Rect2(18, 302, 80, 80)))
			p.add_child(_words(str(c["atk"]), 34, Rect2(18, 302, 80, 80), Color.WHITE))
			p.add_child(_pic(HEARTS.full(), Rect2(138, 302, 80, 80)))
			p.add_child(_words(str(c["hp"]), 34, Rect2(138, 300, 80, 80), Color.WHITE))
		var line := str(c.get("line", "")).strip_edges()
		if line != "":
			_ability = PanelContainer.new()
			var paper := StyleBoxFlat.new()
			paper.bg_color = Color("f1e4c6")
			paper.border_color = Color("5a3d22")
			paper.set_border_width_all(4)
			paper.set_content_margin_all(12)
			_ability.add_theme_stylebox_override("panel", paper)
			_ability.position = Vector2(8, 66)
			_ability.size = Vector2(TILE.x - 16, 226)
			_ability.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_ability.visible = false
			var l := _words(line, LEG.FLOOR_CARD_RULES + 2, Rect2(), LEG.DARK_INK)
			l.add_theme_constant_override("outline_size", 0)
			_ability.add_child(l)
			p.add_child(_ability)
			p.mouse_entered.connect(read.bind(true))
			p.mouse_exited.connect(read.bind(false))
			## Touch: a tap turns it over and back, and does not close the screen.
			p.gui_input.connect(func(e: InputEvent) -> void:
				if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _face.visible:
					if DisplayServer.is_touchscreen_available():
						read(not reading())
					p.accept_event()
			)
		return p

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

	## 0 to 1: grow and rattle harder and harder.
	func swell(t: float) -> void:
		var k: float = 1.0 + 0.22 * t * t
		_crate.pivot_offset = TILE * 0.5
		_crate.scale = Vector2(k, k)
		_crate.rotation = sin(t * 46.0) * 0.055 * t
		_shape.modulate = Color(0, 0, 0).lerp(Color(0.35, 0.28, 0.2), t * t)


## The screen's own back: solid, with slow rays behind the cards.
class Backdrop extends Control:
	var gold: bool = false
	var _clock: float = 0.0

	func _process(delta: float) -> void:
		if is_visible_in_tree() and not JUICE.reduce_motion_enabled(self):
			_clock += delta
			queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("150d14"))
		var c := Vector2(size.x * 0.5, 500)
		var ray: Color = Color("e8b84a") if gold else Color("8a3a2c")
		for i in 14:
			var a: float = _clock * 0.05 + float(i) * TAU / 14.0
			draw_colored_polygon(PackedVector2Array([
				c, c + Vector2.RIGHT.rotated(a) * 1300.0, c + Vector2.RIGHT.rotated(a + 0.2) * 1300.0
			]), Color(ray, 0.10))
		for i in 6:
			draw_circle(c, 640.0 - i * 90.0, Color(ray, 0.03))
		## A plain dark floor for the words and the button.
		draw_rect(Rect2(0, size.y - 250.0, size.x, 250.0), Color(0.05, 0.03, 0.05, 0.75))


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
