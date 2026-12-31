extends Control
## Persistent playtest goal ring + progress ticker (Living trophy room visuals).
## Keeps apply_state / victory_code_wanted / tip keys. Lives on CanvasLayer 220.

signal victory_code_wanted

const COPY := preload("res://scripts/player_copy.gd")
const C := preload("res://scripts/playtest_commitment.gd")
const BIOME := preload("res://scripts/ui/biome_progress.gd")

const RING_SIZE := Vector2(78, 78)
## Words beside the ring: the goal the player picked on the New Game goal cards.
## B1-02: ring-only by default; "Your goal: …" reveals on hover.
const WORDS_W := 250.0
const WORDS_GAP := 8.0
const SIZE := Vector2(78.0, 78.0)
const SIZE_HOVER := Vector2(WORDS_W + WORDS_GAP + 78.0, 78.0)
## Docked in the top-left corner (freed the Slain badge; top-right is for Will / callouts).
const CORNER_MARGIN := 16.0
const CLEAR_TOP := 16.0
## In Endless the floor plaque sits top-right; goal stays top-left.
const CLEAR_TOP_ENDLESS := 16.0
const TICKER_SIZE := Vector2(436, 100)
const COL_GOLD := Color("e8c36a")
const COL_PANEL := Color("1a1410f5")
const COL_BODY := Color("f4ede3")
const FONT_SEMI := "res://assets/ui/fonts/Nunito-SemiBold.ttf"

var _tier: int = C.TIER_NONE
var _done: bool = false
var _progress: String = ""
var _offramp_shown_big: bool = false
var _ring: TextureRect
var _words_panel: PanelContainer
var _words: Label
var _endless_clear: bool = false
var _tip: PanelContainer
var _tip_body: Label
var _ticker: PanelContainer
var _ticker_icons: Array = []
var _ticker_pcts: Array = []
var _hover: bool = false
var _grace_left: float = 0.0
var _pulse_t: float = 0.0
var reduce_motion: bool = false
var _audio = null
var _last_ticker_sfx_ms: int = -999999


func setup() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	name = "playtest_goal_icon"
	z_index = 1
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = SIZE
	size = SIZE
	layout_corner()
	## Lives on CanvasLayer 220 (above default-canvas modals). ModalDim modulates this
	## while any `key_modal` is open so the goal box does not sit bright over the pop-up.
	add_to_group("modal_dim_bg")
	_build()


## B1-02: flush top-left. Circle only at rest; hover grows for the goal words.
func layout_corner() -> void:
	set_anchors_preset(PRESET_TOP_LEFT)
	grow_horizontal = Control.GROW_DIRECTION_END
	var top: float = CLEAR_TOP_ENDLESS if _endless_clear else CLEAR_TOP
	var w: float = SIZE_HOVER.x if _hover else SIZE.x
	offset_left = CORNER_MARGIN
	offset_right = CORNER_MARGIN + w
	offset_top = top
	offset_bottom = top + SIZE.y
	custom_minimum_size = Vector2(w, SIZE.y)
	size = Vector2(w, SIZE.y)
	_layout_ring_and_words()


## Endless shows its floor plaque in the same corner. Main calls this as it shows or hides it.
func set_endless_clear(on: bool) -> void:
	if _endless_clear == on:
		return
	_endless_clear = on
	layout_corner()


func apply_state(
	tier: int,
	reached_quick: bool,
	reached_deeper: bool,
	reached_big: bool,
	offramp_shown_big: bool = false
) -> void:
	_tier = clampi(int(tier), C.TIER_NONE, C.TIER_BIG)
	_offramp_shown_big = bool(offramp_shown_big)
	match _tier:
		C.TIER_QUICK:
			_done = reached_quick
			_progress = "✓" if _done else "·"
		C.TIER_DEEPER:
			_done = reached_deeper
			_progress = "✓" if _done else "·"
		C.TIER_BIG:
			_done = reached_big
			_progress = "✓" if _done else "·"
		_:
			_done = false
			_progress = ""
	visible = _tier > C.TIER_NONE
	_paint_ticker(BIOME.snapshot())
	_refresh()


func icon_global_center() -> Vector2:
	if _ring:
		return _ring.global_position + _ring.size * 0.5
	return global_position + size * 0.5


## Ring-only rect (not the hover words panel). Combat chrome docks the biome strip beside this.
func ring_global_rect() -> Rect2:
	if _ring != null and is_instance_valid(_ring):
		return _ring.get_global_rect()
	return Rect2(global_position, RING_SIZE)


func show_tip_for_shot() -> void:
	_hover = true
	_grace_left = 0.0
	layout_corner()
	_paint_ticker(BIOME.snapshot())
	if _words_panel:
		_words_panel.visible = visible and _tier > C.TIER_NONE and words_text() != ""
		_words_panel.modulate.a = 1.0
	## Instant final pose for screenshots / selftests (no open tween).
	if _ticker:
		_ticker.visible = visible and _tier > C.TIER_NONE
		_ticker.modulate.a = 1.0
		_ticker.size = TICKER_SIZE
		_ticker.position = _ticker_pos()
	_place_tip(true)


func hide_tip() -> void:
	_hover = false
	if _tip:
		_tip.visible = false
	if _ticker:
		_ticker.visible = false
	if _words_panel:
		_words_panel.visible = false
		_words_panel.modulate.a = 0.0
	layout_corner()


func set_progress_snapshot(p: Dictionary) -> void:
	_paint_ticker(p)


func _build() -> void:
	_words_panel = PanelContainer.new()
	_words_panel.name = "GoalWords"
	_words_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words_panel.visible = false
	_words_panel.modulate.a = 0.0
	_words_panel.position = Vector2(RING_SIZE.x + WORDS_GAP, 8.0)
	_words_panel.size = Vector2(WORDS_W, SIZE.y - 16.0)
	_words_panel.custom_minimum_size = _words_panel.size
	var wsb := StyleBoxFlat.new()
	wsb.bg_color = COL_PANEL
	wsb.border_color = COL_GOLD
	wsb.set_border_width_all(2)
	wsb.set_corner_radius_all(8)
	wsb.content_margin_left = 12
	wsb.content_margin_right = 12
	wsb.content_margin_top = 4
	wsb.content_margin_bottom = 4
	_words_panel.add_theme_stylebox_override("panel", _paper_or(wsb))
	_words_panel.texture_filter = TEXTURE_FILTER_NEAREST
	add_child(_words_panel)
	_words = Label.new()
	_words.name = "GoalWordsLabel"
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_words.max_lines_visible = 2
	_words.clip_text = false
	_words.add_theme_font_size_override("font_size", 14)
	_words.add_theme_color_override("font_color", _ink_or(COL_BODY))
	_words.add_theme_constant_override("line_spacing", 2)
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(FONT_SEMI):
		_words.add_theme_font_override("font", load(FONT_SEMI) as Font)
	_words_panel.add_child(_words)

	_ring = TextureRect.new()
	_ring.name = "GoalRing"
	_ring.position = Vector2.ZERO
	_ring.size = RING_SIZE
	_ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ring.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ring.texture_filter = TEXTURE_FILTER_NEAREST
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ring)
	_layout_ring_and_words()

	_ticker = PanelContainer.new()
	_ticker.name = "ProgressTicker"
	_ticker.visible = false
	_ticker.z_index = 2
	_ticker.top_level = true
	_ticker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ticker.position = _ticker_pos()
	_ticker.size = TICKER_SIZE
	_ticker.custom_minimum_size = TICKER_SIZE
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = COL_PANEL
	tsb.border_color = COL_GOLD
	tsb.set_border_width_all(2)
	tsb.set_corner_radius_all(8)
	tsb.content_margin_left = 18
	tsb.content_margin_right = 18
	tsb.content_margin_top = 14
	tsb.content_margin_bottom = 14
	_ticker.add_theme_stylebox_override("panel", _paper_or(tsb))
	_ticker.texture_filter = TEXTURE_FILTER_NEAREST
	add_child(_ticker)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ticker.add_child(hbox)
	var font := load(FONT_SEMI) as Font if ResourceLoader.exists(FONT_SEMI) else ThemeDB.fallback_font
	for i in range(5):
		var wrap := Control.new()
		wrap.custom_minimum_size = Vector2(72, 72)
		wrap.size = Vector2(72, 72)
		wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_child(wrap)
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_SCALE
		icon.texture_filter = TEXTURE_FILTER_NEAREST
		icon.position = Vector2.ZERO
		icon.size = Vector2(72, 72)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wrap.add_child(icon)
		_ticker_icons.append(icon)
		var pct := Label.new()
		pct.position = Vector2(16, 46)
		pct.size = Vector2(40, 14)
		pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pct.add_theme_font_override("font", font)
		pct.add_theme_font_size_override("font_size", 13)
		pct.add_theme_color_override("font_color", COL_GOLD)
		pct.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pct.visible = false
		wrap.add_child(pct)
		_ticker_pcts.append(pct)

	_tip = PanelContainer.new()
	_tip.visible = false
	_tip.z_index = 2
	_tip.top_level = true
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tip_sb := StyleBoxFlat.new()
	tip_sb.bg_color = COL_PANEL
	tip_sb.border_color = COL_GOLD
	tip_sb.set_border_width_all(2)
	tip_sb.set_corner_radius_all(8)
	tip_sb.content_margin_left = 12
	tip_sb.content_margin_right = 12
	tip_sb.content_margin_top = 8
	tip_sb.content_margin_bottom = 8
	_tip.add_theme_stylebox_override("panel", _paper_or(tip_sb))
	add_child(_tip)
	_tip_body = Label.new()
	_tip_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_body.custom_minimum_size = Vector2(412, 0)
	_tip_body.add_theme_font_size_override("font_size", 14)
	_tip_body.add_theme_color_override("font_color", _ink_or(COL_BODY))
	_tip_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.add_child(_tip_body)

	mouse_entered.connect(func() -> void:
		_hover = true
		_grace_left = 0.0
		layout_corner()
		_reveal_goal_words(true)
		_place_ticker(true)
		_place_tip(true)
	)
	mouse_exited.connect(func() -> void:
		_hover = false
		_grace_left = 0.12
		_reveal_goal_words(false)
		layout_corner()
	)
	gui_input.connect(_on_gui_input)
	_paint_ticker(BIOME.snapshot())


func _layout_ring_and_words() -> void:
	if _ring:
		_ring.position = Vector2.ZERO
		_ring.size = RING_SIZE
	if _words_panel:
		_words_panel.position = Vector2(RING_SIZE.x + WORDS_GAP, 8.0)


func _reveal_goal_words(show: bool) -> void:
	if _words_panel == null:
		return
	_words_panel.visible = show and visible and _tier > C.TIER_NONE and words_text() != ""
	if not _words_panel.visible:
		_words_panel.modulate.a = 0.0
		return
	if reduce_motion:
		_words_panel.modulate.a = 1.0
		return
	_words_panel.modulate.a = 0.0
	var tw := create_tween().bind_node(self)
	tw.tween_property(_words_panel, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if show and _audio and _audio.has_method("play_event"):
		var now := Time.get_ticks_msec()
		if now - _last_ticker_sfx_ms >= 280:
			_last_ticker_sfx_ms = now
			_audio.play_event(&"ui.ticker_open")


func _refresh() -> void:
	if _ring:
		_ring.texture = _ring_tex_for(_tier)
	if _words:
		_words.text = words_text()
	if _words_panel:
		## Rest: circle only. Hover owns the reveal.
		if not _hover:
			_words_panel.visible = false
			_words_panel.modulate.a = 0.0
	if _tip_body:
		_tip_body.text = _tip_text()
	if _hover:
		_reveal_goal_words(true)
		_place_ticker(true)
		_place_tip(true)
	layout_corner()


func _ring_tex_for(tier: int) -> Texture2D:
	var stem := ""
	match tier:
		C.TIER_QUICK:
			stem = "quick"
		C.TIER_DEEPER:
			stem = "deeper"
		C.TIER_BIG:
			stem = "big"
		_:
			return null
	var path := "res://assets/ui/title/goal/goal_ring_%s.png" % stem
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _paint_ticker(p: Dictionary) -> void:
	var slugs: Array = BIOME.SLUGS
	for i in range(mini(5, slugs.size())):
		var slug: String = str(slugs[i])
		var row: Dictionary = p.get(slug, {"state": &"gray", "pct": 0})
		if typeof(row) != TYPE_DICTIONARY:
			row = {"state": &"gray", "pct": 0}
		var state := StringName(str(row.get("state", "gray")))
		var pct := int(row.get("pct", 0))
		var full := BIOME.full_slug(slug)
		var stem := "gray"
		match state:
			&"cleared":
				stem = "cleared"
			&"entered":
				stem = "entered"
			_:
				stem = "gray"
		var path := "res://assets/ui/title/progress/biome_%s_%s.png" % [full, stem]
		if i < _ticker_icons.size() and ResourceLoader.exists(path):
			_ticker_icons[i].texture = load(path) as Texture2D
			_ticker_icons[i].expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_ticker_icons[i].size = Vector2(72, 72)
		if i < _ticker_pcts.size():
			var show_pct := state == &"entered"
			_ticker_pcts[i].visible = show_pct
			if show_pct:
				_ticker_pcts[i].text = "%d%%" % pct


## The goal in words, beside the ring. Same words as the goal card the player picked.
func words_text() -> String:
	if _done:
		return COPY.text("playtest.goal.badge_done", "Goal done!")
	var key := ""
	match _tier:
		C.TIER_QUICK:
			key = "playtest.tier.quick.goal"
		C.TIER_DEEPER:
			key = "playtest.tier.deeper.goal"
		C.TIER_BIG:
			key = "playtest.tier.big.goal"
		_:
			return ""
	## The card's first line is the goal; its second line is the time it takes.
	var goal: String = COPY.text(key, "").split("\n")[0].strip_edges()
	if goal == "":
		return ""
	goal = goal.substr(0, 1).to_lower() + goal.substr(1)
	return COPY.fill("playtest.goal.ticker_line", {"goal": goal}, "Your goal: %s" % goal)


func _tip_text() -> String:
	if _done and _tier >= C.TIER_BIG and _offramp_shown_big:
		return COPY.text(
			"playtest.goal.done_big",
			"playtest.goal.done_big"
		)
	if _done:
		return COPY.text("playtest.goal.done", "playtest.goal.done")
	match _tier:
		C.TIER_QUICK:
			return COPY.text("playtest.goal.quick", "playtest.goal.quick")
		C.TIER_DEEPER:
			var key := "playtest.goal.deeper.will" if BIOME.will_on() else "playtest.goal.deeper"
			return COPY.text(key, key)
		C.TIER_BIG:
			return COPY.text("playtest.goal.big", "playtest.goal.big")
	return ""


func _on_gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if not (_done and _tier >= C.TIER_BIG and _offramp_shown_big):
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		victory_code_wanted.emit()
		accept_event()


## Hover rail is top_level — positions are viewport-absolute.
## Opens to the RIGHT of the top-left chip.
func _ticker_pos() -> Vector2:
	var gap := 8.0
	var chip := get_global_rect()
	var x: float = chip.end.x + gap
	var y: float = maxf(8.0, chip.position.y)
	if is_inside_tree():
		var vp_w: float = get_viewport().get_visible_rect().size.x
		if vp_w > 1.0 and x + TICKER_SIZE.x > vp_w - 8.0:
			x = maxf(8.0, vp_w - 8.0 - TICKER_SIZE.x)
		if x < 8.0:
			x = 8.0
	return Vector2(x, y)


func _place_ticker(show: bool) -> void:
	if _ticker == null:
		return
	if show:
		_paint_ticker(BIOME.snapshot())
	var was := _ticker.visible
	_ticker.visible = show and visible and _tier > C.TIER_NONE
	_ticker.size = TICKER_SIZE
	var dest := _ticker_pos()
	_ticker.position = dest
	if _ticker.visible and not was:
		var now := Time.get_ticks_msec()
		if now - _last_ticker_sfx_ms >= 500:
			_last_ticker_sfx_ms = now
			if _audio and _audio.has_method("play_event"):
				_audio.play_event(&"ui.ticker_open")
		if not reduce_motion:
			_ticker.modulate.a = 0.0
			_ticker.position.y = dest.y - 6.0
			var tw := create_tween().bind_node(self)
			tw.tween_property(_ticker, "modulate:a", 1.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(_ticker, "position:y", dest.y, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _place_tip(show: bool) -> void:
	if _tip == null or _tip_body == null:
		return
	_tip_body.text = _tip_text()
	_tip.visible = show and visible and _tier > C.TIER_NONE
	if not _tip.visible:
		return
	_tip.reset_size()
	var tip_sz: Vector2 = _tip.get_combined_minimum_size()
	_tip.size = Vector2(TICKER_SIZE.x, maxf(tip_sz.y, 40.0))
	## Under the ticker, same left edge.
	var tick := _ticker_pos()
	_tip.position = Vector2(tick.x, tick.y + TICKER_SIZE.y + 8.0)


func _process(delta: float) -> void:
	if _grace_left > 0.0 and not _hover:
		_grace_left -= delta
		if _grace_left <= 0.0:
			if _ticker:
				_ticker.visible = false
			if _tip:
				_tip.visible = false
	if _done and _ring and visible and not reduce_motion:
		_pulse_t += delta
		var a: float = 1.0 + 0.15 * (0.5 + 0.5 * sin(_pulse_t * (TAU / 1.6)))
		_ring.modulate = Color(a, a, a, 1.0)
	elif _ring:
		_ring.modulate = Color.WHITE


## Polish (batch 4): goal words plate and progress ticker on the shared wood-framed parchment.
## Same rects. Look only.
const GOAL_PAPER := "res://assets/dungeon/home/ui/tooltip_parchment_9.png"

func _paper_or(flat: StyleBox) -> StyleBox:
	if not ResourceLoader.exists(GOAL_PAPER):
		return flat
	var sb := StyleBoxTexture.new()
	sb.texture = load(GOAL_PAPER) as Texture2D
	sb.texture_margin_left = 12
	sb.texture_margin_right = 12
	sb.texture_margin_top = 12
	sb.texture_margin_bottom = 12
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb

func _ink_or(c: Color) -> Color:
	return Color("3a2414") if ResourceLoader.exists(GOAL_PAPER) else c
