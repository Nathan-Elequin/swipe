extends "res://scripts/ui/parchment_card.gd"
## One notch of Grandpa's Will: the new item and the new monster, flipped up side by side.
## A gold notch also opens an area: the same card with its picture and a stamped seal.
## One click, Space or Enter closes it.

const COPY := preload("res://scripts/player_copy.gd")
const JUICE := preload("res://scripts/fx/juice_ui.gd")
const VIS := preload("res://scripts/cabin/portal_visuals.gd")
## LEG / TextLegibility comes from parchment_card.gd (parent).
const CARD_SIZE := Vector2(1180, 600)
const STRIP := preload("res://scripts/ui/will_strip.gd")
const STAR := "res://assets/ui/hud/new_star.png"
const PIC := Vector2(190, 150)
## Cause 9: taller tile so boosted rules text wraps without clipping the rim.
const TILE := Vector2(228, 320)
const RANK_EDGE := {1: Color("a4683a"), 2: Color("b9c2cc"), 3: Color("e8c36a")}

var _row: HBoxContainer
var _banner: TextureRect
var _seal: TextureRect
## Counts the notches shown, so a closed one stops playing.
var _showing: int = 0
var _btn: Button


func setup() -> void:
	if _built:
		return
	build_card("WillRevealCard", CARD_SIZE)
	## Opt-in for key_scan.blocking_root() — Grandpa's Will notch reveal is a real modal.
	add_to_group("key_modal")
	_body.get_parent().visible = false
	var col: Node = _title.get_parent()
	_banner = TextureRect.new()
	_banner.custom_minimum_size = Vector2(0, 210)
	_banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_banner.clip_contents = true
	col.add_child(_banner)
	col.move_child(_banner, 1)
	_seal = TextureRect.new()
	_seal.texture = STRIP.gold_seal()
	_seal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_seal.size = Vector2(132, 132)
	_seal.pivot_offset = _seal.size * 0.5
	_banner.add_child(_seal)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	_row.add_theme_constant_override("separation", 18)
	col.add_child(_row)
	col.move_child(_row, 2)
	_btn = add_button("", close_card)
	dress_button(_btn, 220.0, true)


## `cards`: [{name, line, tex, rank, stats}], items first. `area` is {name, slug} on a gold
## notch, else {}. `where` says where to meet them. `cue` plays a sound by name.
func play(cards: Array, area: Dictionary, where: String, cue: Callable) -> void:
	setup()
	_showing += 1
	var mine: int = _showing
	var gold: bool = not area.is_empty()
	_title.text = COPY.fill("will.reveal.area", {"area": str(area.get("name", ""))}, "The {area} is open!") if gold else COPY.text("will.reveal.title", "Something new in the mountain")
	_banner.visible = gold
	_seal.visible = false
	var tall: float = CARD_SIZE.y + (224.0 if gold else 0.0)
	var wide: float = maxf(CARD_SIZE.x, cards.size() * (TILE.x + 18.0) + 130.0)
	_panel.custom_minimum_size = Vector2(wide, tall)
	_panel.offset_left = -wide * 0.5
	_panel.offset_right = wide * 0.5
	_panel.offset_top = -tall * 0.5
	_panel.offset_bottom = tall * 0.5
	if gold:
		var look: Dictionary = VIS.resolve(str(area.get("slug", "")))
		var path := str(look.get("path", ""))
		_banner.texture = load(path) as Texture2D if ResourceLoader.exists(path) else null
		_banner.self_modulate = look.get("tint", Color.WHITE)
	set_foot(where)
	_foot.add_theme_font_size_override("font_size", LEG.FLOOR_BUTTON_PRIMARY)
	_foot.add_theme_color_override("font_color", LEG.DARK_INK_SOFT)
	_btn.text = COPY.text("will.reveal.close", "Got it")
	for c in _row.get_children():
		_row.remove_child(c)
		c.queue_free()
	var tiles: Array = []
	for c in cards:
		var t: Control = _tile(c)
		_row.add_child(t)
		tiles.append(t)
	var still: bool = JUICE.reduce_motion_enabled(self)
	for t in tiles:
		t.modulate.a = 1.0 if still else 0.0
	show_card()
	cue.call("cab_scroll")
	if gold:
		await _stamp(still, cue, mine)
	for i in tiles.size():
		## Closed early, and maybe already showing the next notch.
		if not is_open() or mine != _showing:
			return
		if still:
			continue
		_flip(tiles[i])
		cue.call("board_light_chime_%d" % clampi(i + 1, 1, 5))
		await _wait(0.16)


func _stamp(still: bool, cue: Callable, mine: int) -> void:
	if not still:
		await _wait(0.35)
	if not is_open() or mine != _showing:
		return
	_seal.position = Vector2(_banner.size.x * 0.5, 105.0) - _seal.size * 0.5
	_seal.visible = true
	cue.call("board_lever_clunk")
	if still:
		return
	_seal.scale = Vector2(2.4, 2.4)
	_seal.modulate.a = 0.0
	var tw: Tween = _tween()
	tw.tween_property(_seal, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_seal, "modulate:a", 1.0, 0.12)
	await _wait(0.22)
	if not is_open() or mine != _showing:
		return
	cue.call("cab_seal_stamp")
	JUICE.shake_offset(self, _panel)
	await _wait(0.4)


func _flip(t: Control) -> void:
	t.pivot_offset = TILE * 0.5
	t.scale = Vector2(0.05, 1.0)
	t.modulate.a = 1.0
	var tw: Tween = _tween()
	tw.tween_property(t, "scale:x", 1.0, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _tween() -> Tween:
	var tw: Tween = create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_ignore_time_scale(true)
	return tw


func _wait(s: float) -> void:
	if is_inside_tree():
		await get_tree().create_timer(s, true, false, true).timeout


func _tile(c: Dictionary) -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = TILE
	p.size_flags_vertical = Control.SIZE_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("241a14")
	sb.border_color = RANK_EDGE.get(int(c.get("rank", 1)), RANK_EDGE[1])
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(12)
	p.add_theme_stylebox_override("panel", sb)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	p.add_child(col)
	col.add_child(_line(str(c.get("name", "")), 22, LEG.LIGHT_INK))
	var pic := TextureRect.new()
	pic.texture = c.get("tex", null)
	pic.custom_minimum_size = Vector2(0, PIC.y)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	col.add_child(pic)
	if str(c.get("stats", "")) != "":
		col.add_child(_line(str(c["stats"]), LEG.FLOOR_CARD_RULES, LEG.LIGHT_INK_GOLD))
	## Cause 9: rules line was 16 / #d8c9ae — boost size + warm light ink.
	col.add_child(_line(str(c.get("line", "")), LEG.FLOOR_CARD_RULES, LEG.LIGHT_INK_SOFT))
	if ResourceLoader.exists(STAR):
		var star := TextureRect.new()
		star.texture = load(STAR) as Texture2D
		star.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.size = Vector2(32, 32)
		## On the corner of the frame, clear of the name.
		star.position = Vector2(TILE.x - 34.0, -26.0)
		var corner := Control.new()
		corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		corner.add_child(star)
		p.add_child(corner)
	return p


func _line(text: String, px: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	return l
