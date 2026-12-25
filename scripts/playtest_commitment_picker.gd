extends ColorRect
## Playtest commitment picker — Living trophy room card visuals.
## Keeps chosen/cancelled signals, open_picker/close_picker, card_icon_center.

signal chosen(tier: int, upgrade: bool)
signal cancelled

const COPY := preload("res://scripts/player_copy.gd")
const C := preload("res://scripts/playtest_commitment.gd")
const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const TELEMETRY := preload("res://scripts/playtest_telemetry.gd")

const FONT_TITLE := "res://assets/ui/fonts/Nunito-Bold.ttf"
const FONT_SEMI := "res://assets/ui/fonts/Nunito-SemiBold.ttf"
const FONT_REG := "res://assets/ui/fonts/Nunito-Regular.ttf"

const COL_BG := Color("100e0c")
const COL_BORDER := Color("6b5235")
const COL_BORDER_HOVER := Color("e8c36a")
const COL_BORDER_PRESS := Color("ffe0a1")
const COL_TITLE := Color("e8c36a")
const COL_BODY := Color("f4ede3")
const COL_MUTED := Color("b6a78e")
const COL_DIM := Color(0.45, 0.4, 0.35, 1.0)
const COL_PRIZE_BG := Color("2a2014")
const COL_PAPER := Color("f0e6d8")
const COL_PAPER_BACK := Color("b89a66")
const COL_INK := Color("3a2414")

## Card box at the 1680x1040 base size. The face holds, top to bottom: picture,
## goal ring, title, area name, goal and time, the designer's line, Pick.
## Dec 25 audit screen 13: Abyss title wrap clears biome; prize never covers goal copy.
## Nib hearthside banner is hidden on open — cards keep their full face band.
const CARD_SIZE := Vector2(440, 756)
const CARD_TOP := 172.0
## Title may wrap to 2 lines (Abyss "Defeat the shadow of…" copy).
## ≥16 px gap under TITLE_H so "Shadow Abyss" never collides with the wrapped title.
const TITLE_Y := 360.0
const TITLE_H := 96.0
const BIOME_Y := 472.0
const BIOME_H := 28.0
const GOAL_Y := 508.0
const GOAL_H := 40.0
## Face / prize band starts below goal with ≥12 px air — mystery card never covers body copy.
## FACE_H ≥110 so Verdant / Crystal keep the 17 px designer line.
const FACE_Y := 560.0
const FACE_H := 110.0
const FACE_W := 380.0
## The Abyss card keeps its line beside the mystery card, so it is narrower.
const PRIZE_TEXT_X := 108.0
const PRIZE_TEXT_W := 298.0
## Largest first. Each card sizes its own line independently.
const FACE_SIZES: Array[int] = [17, 16, 15, 14]
## Footer under the cards: Back (left) + play-data notice (right).
## Gap clears the Pick row and the brief press bounce (+4px).
const FOOTER_GAP := 24.0
const NOTICE_H := 28.0

var _upgrade: bool = false
var _min_enabled: int = C.TIER_QUICK
var _current_tier: int = C.TIER_NONE
var _reached: Dictionary = {}
var _focus_i: int = 0
var _busy: bool = false
var _cards: Array = []
var _card_nodes: Array = []
var _title: Label
var _back: Button
var _notice: Label
var _arm: float = 0.0
var _audio = null
var reduce_motion: bool = false
var _base_ys: Dictionary = {}


func setup() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	color = COL_BG
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 140
	visible = false
	name = "playtest_commitment_picker"
	## Opt-in for key_scan.blocking_root() — commitment picker owns the keyboard.
	add_to_group("key_modal")
	_build()


func open_picker(mode: String = "choose", current_tier: int = C.TIER_NONE, reached: Dictionary = {}) -> void:
	_upgrade = str(mode) == "upgrade"
	_current_tier = clampi(int(current_tier), C.TIER_NONE, C.TIER_BIG)
	_reached = reached.duplicate(true) if typeof(reached) == TYPE_DICTIONARY else {}
	_min_enabled = (_current_tier + 1) if _upgrade else C.TIER_QUICK
	_busy = false
	_arm = 0.2
	_focus_i = _default_focus()
	_refresh_cards()
	visible = true
	move_to_front()
	## Belt-and-suspenders: hide any leftover top_level Nib banners over the cards.
	_hide_stray_nib_banners()
	call_deferred("_grab_focus_card")


func _hide_stray_nib_banners() -> void:
	var tree := get_tree()
	if tree == null:
		return
	for n in tree.get_nodes_in_group("nib_talk"):
		if n is CanvasItem:
			(n as CanvasItem).visible = false
	## Intro HearthsideBanner is top_level and may outlive close_intro visibility.
	var root := tree.root
	if root == null:
		return
	for n in root.find_children("HearthsideBanner", "", true, false):
		if n is CanvasItem and n != self and not is_ancestor_of(n):
			(n as CanvasItem).visible = false


func close_picker() -> void:
	visible = false
	_busy = false


func card_global_rect(tier: int) -> Rect2:
	for n in _card_nodes:
		if int(n.get_meta("tier", 0)) == tier:
			return n.get_global_rect()
	return Rect2()


func card_icon_center(tier: int) -> Vector2:
	var r: Rect2 = card_global_rect(tier)
	if r.size.x < 4.0:
		return get_viewport_rect().size * 0.5
	## GoalMark centre at card-local (181+39, 290+39).
	return r.position + Vector2(220.0, 329.0)


func _default_focus() -> int:
	for i in range(_cards.size()):
		if _tier_enabled(int(_cards[i].get("tier", 0))):
			return i
	return 0


func _font(path: String) -> Font:
	if ResourceLoader.exists(path):
		return load(path) as Font
	return ThemeDB.fallback_font


func _tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _build() -> void:
	## Backdrop — full-rect scaled verdant plate (no solid floor ColorRect band).
	var bg := TextureRect.new()
	bg.name = "Backdrop"
	bg.texture = _tex("res://assets/ui/biome_splash/bg_verdant.png")
	bg.texture_filter = TEXTURE_FILTER_NEAREST
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.043, 0.035, 0.031, 0.68)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	_title = Label.new()
	_title.position = Vector2(80, 46)
	_title.size = Vector2(1520, 72)
	_title.add_theme_font_override("font", _font(FONT_TITLE))
	_title.add_theme_font_size_override("font_size", 64)
	_title.add_theme_color_override("font_color", COL_BODY)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)

	_cards = [
		{
			"tier": C.TIER_QUICK,
			"id": "quick",
			"slug": "verdant",
			"splash": "verdant",
			"monster": "goblin",
			"native": 48,
			"scale": 5.0,
			"title_key": "playtest.tier.quick.title",
			"biome_key": "playtest.tier.quick.biome",
			"goal_key": "playtest.tier.quick.goal",
			"time_key": "playtest.tier.quick.time",
			"line_key": "playtest.tier.quick.line",
			"pick_key": "picker.pick.quick",
		},
		{
			"tier": C.TIER_DEEPER,
			"id": "deeper",
			"slug": "crystal",
			"splash": "crystal",
			"monster": "gargoyle",
			"native": 48,
			"scale": 5.0,
			"title_key": "playtest.tier.deeper.title",
			"biome_key": "playtest.tier.deeper.biome",
			"goal_key": "playtest.tier.deeper.goal",
			"time_key": "playtest.tier.deeper.time",
			"line_key": "playtest.tier.deeper.line.will" if preload("res://scripts/ui/biome_progress.gd").will_on() else "playtest.tier.deeper.line",
			"pick_key": "picker.pick.deeper",
		},
		{
			"tier": C.TIER_BIG,
			"id": "big",
			"slug": "shadow",
			"splash": "shadow",
			"monster": "lich",
			"native": 64,
			"scale": 4.0,
			"title_key": "playtest.tier.big.title",
			"biome_key": "playtest.tier.big.biome",
			"goal_key": "playtest.tier.big.goal",
			"time_key": "playtest.tier.big.time",
			"line_key": "playtest.tier.big.line",
			"pick_key": "picker.pick.big",
		},
	]
	_card_nodes.clear()
	for i in range(_cards.size()):
		var card: PanelContainer = _make_card(_cards[i], i)
		add_child(card)
		_card_nodes.append(card)
		_base_ys[card] = card.position.y

	_back = Button.new()
	_back.name = "Back"
	_back.flat = true
	_back.focus_mode = Control.FOCUS_ALL
	_back.size = Vector2(250, 32)
	_back.add_theme_font_override("font", _font(FONT_REG))
	_back.add_theme_font_size_override("font_size", 18)
	_back.add_theme_color_override("font_color", COL_MUTED)
	_back.add_theme_color_override("font_hover_color", COL_BODY)
	_back.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	_back.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	_back.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	_back.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_back.text = COPY.text("picker.back", "Back")
	_back.pressed.connect(func() -> void:
		if _upgrade:
			close_picker()
			cancelled.emit()
	)
	add_child(_back)

	## The play-data notice, with where to turn it off (Settings, "Play data").
	## Sits in the footer band under every card / Pick button — never across them.
	_notice = Label.new()
	_notice.name = "PlayDataNotice"
	_notice.size = Vector2(1196, NOTICE_H)
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_notice.add_theme_font_override("font", _font(FONT_REG))
	_notice.add_theme_font_size_override("font_size", 18)
	_notice.add_theme_color_override("font_color", COL_MUTED)
	_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_notice)
	_layout_footer()


func play_data_notice_text() -> String:
	if not TELEMETRY.sharing_on():
		return COPY.text("playtest.tier.notice.telemetry_is_off", "")
	var line := COPY.text("playtest.tier.notice.telemetry", "")
	var how := COPY.text("playtest.tier.notice.telemetry_off", "")
	return (line + " " + how).strip_edges()


## Y of the footer row under the card bottoms (base layout, before focus lift).
func footer_y() -> float:
	return CARD_TOP + CARD_SIZE.y + FOOTER_GAP


func _layout_footer() -> void:
	var y: float = footer_y()
	if _back:
		_back.position = Vector2(56.0, y)
	if _notice:
		## Right side of the footer; leaves the Back control clear on the left.
		_notice.position = Vector2(360.0, y)
		_notice.size = Vector2(1196.0, NOTICE_H)


func play_data_notice_rect() -> Rect2:
	if _notice == null:
		return Rect2()
	return _notice.get_global_rect()


func pick_button_rects() -> Array:
	var out: Array = []
	for card in _card_nodes:
		var pick: Button = card.find_child("Pick", true, false) as Button
		if pick:
			out.append(pick.get_global_rect())
	return out


func card_rects() -> Array:
	var out: Array = []
	for card in _card_nodes:
		out.append(card.get_global_rect())
	return out


func _make_card(spec: Dictionary, index: int) -> PanelContainer:
	var card := PanelContainer.new()
	card.position = Vector2(124 + 500 * index, CARD_TOP)
	card.custom_minimum_size = CARD_SIZE
	card.size = CARD_SIZE
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.focus_mode = Control.FOCUS_ALL
	card.set_meta("tier", int(spec.get("tier", 0)))
	card.set_meta("spec", spec)
	card.set_meta("id", str(spec.get("id", "")))
	card.pivot_offset = CARD_SIZE * 0.5
	card.gui_input.connect(_on_card_gui.bind(card))
	card.focus_entered.connect(func() -> void:
		_focus_i = _index_of_card(card)
		_paint_focus()
	)
	card.mouse_entered.connect(func() -> void:
		if _busy:
			return
		if _tier_enabled(int(card.get_meta("tier", 0))):
			_focus_i = _index_of_card(card)
			_paint_focus()
	)
	card.mouse_exited.connect(func() -> void:
		_reset_card_hover(card)
	)

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("100e0c")
	sb.border_color = COL_BORDER
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(0)
	sb.shadow_color = Color("080706")
	sb.shadow_size = 0
	sb.shadow_offset = Vector2(0, 10)
	sb.content_margin_left = 0
	sb.content_margin_right = 0
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	card.add_theme_stylebox_override("panel", sb)
	card.set_meta("style", sb)

	var root := Control.new()
	root.custom_minimum_size = CARD_SIZE
	root.size = CARD_SIZE
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.clip_contents = true
	card.add_child(root)

	var art := TextureRect.new()
	art.name = "Art"
	art.texture = _tex("res://assets/ui/biome_splash/bg_%s.png" % str(spec.get("splash", "verdant")))
	art.texture_filter = TEXTURE_FILTER_NEAREST
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.position = Vector2(-204, 0)
	art.size = Vector2(840, 416)
	## Dim deep splash under the vignette (SCREEN-title §3 + batch2 picker art).
	art.modulate = Color(0.42, 0.38, 0.34, 1.0)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(art)

	## Native 200×112 vignette shown at 2× = 400×224; side margin 20 px; bottom ≤ y 240.
	## Shadow Abyss uses the same framed plate as Verdant / Crystal (skeleton-free scene).
	var vid := str(spec.get("id", "quick"))
	var vignette := TextureRect.new()
	vignette.name = "Vignette"
	vignette.texture = _tex("res://assets/ui/title/picker/card_vignette_%s.png" % vid)
	vignette.texture_filter = TEXTURE_FILTER_LINEAR  # art batch 4: 800x448 painted vignettes shown at half size
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.position = Vector2(20, 12)
	vignette.size = Vector2(400, 224)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(vignette)

	var fade := TextureRect.new()
	fade.name = "Fade"
	fade.position = Vector2(0, 240)
	fade.size = Vector2(432, CARD_SIZE.y - 240.0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grad := GradientTexture2D.new()
	grad.width = 4
	grad.height = 64
	grad.fill_from = Vector2(0.5, 0.0)
	grad.fill_to = Vector2(0.5, 1.0)
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.0627, 0.0549, 0.0471, 0.0), Color("100e0c")])
	## Solid by card-local y 323, the same place as before the card grew taller.
	g.offsets = PackedFloat32Array([0.0, 83.0 / (CARD_SIZE.y - 240.0)])
	grad.gradient = g
	fade.texture = grad
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.stretch_mode = TextureRect.STRETCH_SCALE
	## LINEAR for gradient only is fine; documented exception is intro preview.
	root.add_child(fade)

	var spr := AnimatedSprite2D.new()
	spr.name = "Presenter"
	spr.centered = true
	spr.position = Vector2(220, 166)
	spr.scale = Vector2(float(spec.get("scale", 5.0)), float(spec.get("scale", 5.0)))
	spr.texture_filter = TEXTURE_FILTER_NEAREST
	spr.sprite_frames = _presenter_frames(str(spec.get("monster", "goblin")))
	spr.animation = &"idle"
	spr.frame = 0
	spr.pause()
	root.add_child(spr)
	card.set_meta("presenter", spr)

	var ring := TextureRect.new()
	ring.name = "GoalMark"
	ring.texture = _tex("res://assets/ui/title/goal/goal_ring_%s.png" % str(spec.get("id", "quick")))
	ring.texture_filter = TEXTURE_FILTER_NEAREST
	ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ring.stretch_mode = TextureRect.STRETCH_SCALE
	ring.position = Vector2(181, 290)
	ring.size = Vector2(78, 78)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(ring)

	var title := Label.new()
	title.name = "Title"
	title.position = Vector2(30, TITLE_Y)
	title.custom_minimum_size = Vector2(380, TITLE_H)
	title.size = Vector2(380, TITLE_H)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	## Clip so a tall wrap cannot paint into "Shadow Abyss" (Dec 25 Card 3).
	title.clip_text = true
	title.add_theme_font_override("font", _font(FONT_TITLE))
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", COL_TITLE)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(title)

	var biome := Label.new()
	biome.name = "Biome"
	biome.position = Vector2(30, BIOME_Y)
	biome.custom_minimum_size = Vector2(380, BIOME_H)
	biome.size = Vector2(380, BIOME_H)
	biome.add_theme_font_override("font", _font(FONT_SEMI))
	biome.add_theme_font_size_override("font_size", 21)
	biome.add_theme_color_override("font_color", COL_BODY)
	biome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(biome)

	## Short goal (includes time). The designer's longer line is printed under it.
	## Extra height so Crystal / Abyss time lines never collide (Batch 4 B1-20).
	var goal := Label.new()
	goal.name = "Goal"
	goal.position = Vector2(30, GOAL_Y)
	goal.custom_minimum_size = Vector2(380, GOAL_H)
	goal.size = Vector2(380, GOAL_H)
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal.max_lines_visible = 2
	goal.add_theme_font_override("font", _font(FONT_REG))
	goal.add_theme_font_size_override("font_size", 17)
	goal.add_theme_color_override("font_color", COL_MUTED)
	goal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(goal)

	## Go-deeper progress: "✓ Done" on completed cards, "Current" on the active one.
	## Top-right of the vignette so it never hits title / face line / Pick.
	var badge := Label.new()
	badge.name = "ProgressBadge"
	badge.position = Vector2(220, 18.0)
	badge.size = Vector2(190, 28)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	badge.add_theme_font_override("font", _font(FONT_SEMI))
	badge.add_theme_font_size_override("font_size", 18)
	badge.add_theme_color_override("font_color", Color("8DCB8D"))
	badge.add_theme_color_override("font_outline_color", COL_BG)
	badge.add_theme_constant_override("outline_size", 3)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.visible = false
	root.add_child(badge)
	## The Abyss card shows what is in it for the player: a framed prize with a
	## mystery card, and the line beside it. The other two print the line plain.
	var has_prize: bool = int(spec.get("tier", 0)) == C.TIER_BIG
	if has_prize:
		root.add_child(_make_prize_box())
	var line := Label.new()
	line.name = "Line"
	var line_x: float = PRIZE_TEXT_X if has_prize else 30.0
	var line_w: float = PRIZE_TEXT_W if has_prize else FACE_W
	line.position = Vector2(line_x, FACE_Y)
	line.size = Vector2(line_w, FACE_H)
	line.set_meta("face_w", line_w)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER if has_prize else VERTICAL_ALIGNMENT_TOP
	line.add_theme_font_override("font", _font(FONT_REG))
	line.add_theme_font_size_override("font_size", FACE_SIZES[0])
	line.add_theme_color_override("font_color", COL_BODY)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(line)

	var pick := KIT.choice_tag(str(spec.get("pick_key", "picker.pick.quick")), Vector2(88, 14))
	pick.name = "Pick"
	## FACE_Y+FACE_H+4; tag ~56–63 px tall → ends ≤ CARD_SIZE.y-4.
	pick.position = Vector2(44, FACE_Y + FACE_H + 4.0)
	pick.focus_mode = Control.FOCUS_ALL
	pick.text = COPY.text(str(spec.get("pick_key", "")), "Pick")
	pick.pressed.connect(func() -> void:
		_focus_i = _index_of_card(card)
		_confirm_focus()
	)
	root.add_child(pick)

	return card


## Gold-edged box with a blank card and a question mark: the monster or item
## nobody has designed yet. Drawn from plain boxes, no picture file.
func _make_prize_box() -> Control:
	var box := Panel.new()
	box.name = "Prize"
	## Top flush with FACE_Y — never intrude into the Goal band above.
	box.position = Vector2(20, FACE_Y)
	box.size = Vector2(400, FACE_H)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = COL_PRIZE_BG
	sb.border_color = COL_TITLE
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(0)
	box.add_theme_stylebox_override("panel", sb)
	box.add_child(_mystery_card("MysteryBack", COL_PAPER_BACK, 8.0, false))
	box.add_child(_mystery_card("Mystery", COL_PAPER, -6.0, true))
	return box


func _mystery_card(node_name: String, paper: Color, tilt_deg: float, marked: bool) -> Panel:
	var c := Panel.new()
	c.name = node_name
	c.position = Vector2(18, 20)
	c.size = Vector2(54, 76)
	c.pivot_offset = c.size * 0.5
	c.rotation_degrees = tilt_deg
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = paper
	sb.border_color = COL_INK
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(0)
	c.add_theme_stylebox_override("panel", sb)
	## Art: pixel blank ? card picture replaces the plain boxes. Same rect and tilt. Look only.
	const MYSTERY_TEX := "res://assets/ui/cards/mystery_card.png"
	if ResourceLoader.exists(MYSTERY_TEX):
		c.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		var pic := TextureRect.new()
		pic.name = "Picture"
		pic.texture = load(MYSTERY_TEX) as Texture2D
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_SCALE
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not marked:
			pic.modulate = Color(0.78, 0.72, 0.64)
		c.add_child(pic)
	if marked:
		var q := Label.new()
		q.name = "Mark"
		if c.find_child("Picture", false, false) != null:
			q.visible = false  # the picture carries the ?; kept for the self-test
		q.text = "?"
		q.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		q.add_theme_font_override("font", _font(FONT_TITLE))
		q.add_theme_font_size_override("font_size", 48)
		q.add_theme_color_override("font_color", COL_INK)
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(q)
	return c


## Biggest size from FACE_SIZES at which `text` wraps inside width x max_h.
## Leaves room for the small gap a Label puts between lines.
static func face_font_size(font: Font, text: String, width: float, max_h: float) -> int:
	if font == null or text == "":
		return FACE_SIZES[0]
	for s in FACE_SIZES:
		var h: float = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, s).y
		var lines: int = maxi(1, int(round(h / maxf(1.0, font.get_height(s)))))
		if h + 3.0 * float(lines - 1) <= max_h:
			return s
	return FACE_SIZES[FACE_SIZES.size() - 1]


func _presenter_frames(monster: String) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.add_animation(&"idle")
	sf.add_animation(&"present")
	sf.set_animation_speed(&"idle", 4.0)
	sf.set_animation_loop(&"idle", true)
	sf.set_animation_speed(&"present", 10.0)
	sf.set_animation_loop(&"present", false)
	for f in range(4):
		var p := "res://assets/dungeon/anim/facing/%s_facing_idle_f%d.png" % [monster, f]
		var t := _tex(p)
		if t:
			sf.add_frame(&"idle", t)
	var have_present := true
	## Batch-2 presenters ship 6 frames (f0..f5), play once at 10 fps, then hold.
	for f in range(6):
		var pp := "res://assets/ui/title/presenters/%s_present_f%d.png" % [monster, f]
		var pt := _tex(pp)
		if pt == null:
			have_present = false
			break
		sf.add_frame(&"present", pt)
	if not have_present:
		sf.clear(&"present")
		sf.set_animation_speed(&"present", 8.0)
		for f in range(sf.get_frame_count(&"idle")):
			sf.add_frame(&"present", sf.get_frame_texture(&"idle", f))
	return sf


func _refresh_cards() -> void:
	if _title:
		var key := "playtest.tier.upgrade_title" if _upgrade else "playtest.tier.choose_title"
		_title.text = COPY.text(key, "")
	if _back:
		_back.visible = _upgrade
	if _notice:
		_notice.text = play_data_notice_text()
	## Each card sizes its designer line on its own width (Abyss is narrower).
	for i in range(_card_nodes.size()):
		var card: PanelContainer = _card_nodes[i]
		var spec: Dictionary = _cards[i]
		var tier: int = int(spec.get("tier", 0))
		var enabled: bool = _tier_enabled(tier)
		var title_l: Label = card.find_child("Title", true, false) as Label
		var biome_l: Label = card.find_child("Biome", true, false) as Label
		var goal_l: Label = card.find_child("Goal", true, false) as Label
		var line_l: Label = card.find_child("Line", true, false) as Label
		var pick_b: Button = card.find_child("Pick", true, false) as Button
		var badge_l: Label = card.find_child("ProgressBadge", true, false) as Label
		var title_txt := COPY.text(str(spec.get("title_key", "")), "")
		var bk := "biome.name.%s" % str(spec.get("slug", "verdant"))
		var biome_txt := COPY.text(bk, "")
		if biome_txt == "" and str(spec.get("biome_key", "")) != "":
			biome_txt = COPY.text(str(spec.get("biome_key", "")), "")
		var goal_txt := COPY.text(str(spec.get("goal_key", "")), "")
		var line_txt := COPY.text(str(spec.get("line_key", "")), "")
		if title_l:
			title_l.text = title_txt
		if biome_l:
			biome_l.text = biome_txt
		if goal_l:
			goal_l.text = goal_txt
		if line_l:
			line_l.text = line_txt
			var face_w: float = float(line_l.get_meta("face_w", FACE_W))
			var face_px: int = face_font_size(_font(FONT_REG), line_txt, face_w, FACE_H)
			line_l.add_theme_font_size_override("font_size", face_px)
		if pick_b:
			pick_b.text = COPY.text(str(spec.get("pick_key", "")), "Pick")
			pick_b.disabled = not enabled
		if badge_l:
			_paint_progress_badge(badge_l, str(spec.get("id", "")), tier)
		card.modulate = Color.WHITE if enabled else COL_DIM
		card.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW
	_paint_focus()


## Go-deeper mode: mark completed cards and the one the player is on.
func _paint_progress_badge(badge: Label, id: String, tier: int) -> void:
	if badge == null:
		return
	if not _upgrade:
		badge.visible = false
		badge.text = ""
		return
	var is_current: bool = tier == _current_tier and _current_tier > C.TIER_NONE
	var is_done: bool = bool(_reached.get(id, false))
	if is_current:
		badge.text = COPY.text("playtest.tier.current_mark", "Current")
		badge.add_theme_color_override("font_color", COL_TITLE)
		badge.visible = true
	elif is_done:
		badge.text = COPY.text("playtest.tier.done_check", "✓ Done")
		badge.add_theme_color_override("font_color", Color("8DCB8D"))
		badge.visible = true
	else:
		badge.visible = false
		badge.text = ""


func _tier_enabled(tier: int) -> bool:
	return tier >= _min_enabled and tier <= C.TIER_BIG


func _index_of_card(card: Control) -> int:
	for i in range(_card_nodes.size()):
		if _card_nodes[i] == card:
			return i
	return 0


func _paint_focus() -> void:
	for i in range(_card_nodes.size()):
		var card: PanelContainer = _card_nodes[i]
		var sb: StyleBoxFlat = card.get_meta("style") as StyleBoxFlat
		if sb == null:
			continue
		var tier: int = int(card.get_meta("tier", 0))
		var enabled: bool = _tier_enabled(tier)
		var focused: bool = enabled and i == _focus_i
		sb.border_color = COL_BORDER_HOVER if focused else COL_BORDER
		card.add_theme_stylebox_override("panel", sb)
		var base_y: float = float(_base_ys.get(card, card.position.y))
		var spr: AnimatedSprite2D = card.get_meta("presenter") as AnimatedSprite2D
		if focused and not reduce_motion:
			if absf(card.position.y - (base_y - 8.0)) > 0.5:
				var tw := create_tween().bind_node(self)
				tw.tween_property(card, "position:y", base_y - 8.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			if spr:
				spr.play(&"idle")
			if _audio and _audio.has_method("play_event"):
				_audio.play_event(&"ui.picker_hover", {"goal": str(card.get_meta("id", ""))})
		else:
			card.position.y = base_y
			if spr:
				spr.pause()
				spr.frame = 0
				spr.animation = &"idle"


func _reset_card_hover(card: Control) -> void:
	if _index_of_card(card) == _focus_i:
		return
	var base_y: float = float(_base_ys.get(card, card.position.y))
	card.position.y = base_y
	var spr: AnimatedSprite2D = card.get_meta("presenter") as AnimatedSprite2D
	if spr:
		spr.pause()
		spr.frame = 0


func _grab_focus_card() -> void:
	if _focus_i >= 0 and _focus_i < _card_nodes.size():
		var card: Control = _card_nodes[_focus_i]
		if card.focus_mode != Control.FOCUS_NONE:
			card.grab_focus()


func _process(delta: float) -> void:
	if not visible:
		return
	if _arm > 0.0:
		_arm -= delta


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _busy:
		return
	if event.is_action_pressed("ui_cancel") and _upgrade:
		close_picker()
		cancelled.emit()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up"):
		_move_focus(-1)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down"):
		_move_focus(1)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_accept"):
		_confirm_focus()
		get_viewport().set_input_as_handled()


func _move_focus(dir: int) -> void:
	if _card_nodes.is_empty():
		return
	var i := _focus_i
	for _n in range(_card_nodes.size()):
		i = (i + dir) % _card_nodes.size()
		if i < 0:
			i = _card_nodes.size() - 1
		var tier: int = int(_card_nodes[i].get_meta("tier", 0))
		if _tier_enabled(tier):
			_focus_i = i
			_paint_focus()
			_grab_focus_card()
			return


func _on_card_gui(event: InputEvent, card: Control) -> void:
	if _busy or _arm > 0.0:
		return
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var tier: int = int(card.get_meta("tier", 0))
	if not _tier_enabled(tier):
		return
	_focus_i = _index_of_card(card)
	_paint_focus()
	_confirm_focus()


func _confirm_focus() -> void:
	if _busy or _focus_i < 0 or _focus_i >= _card_nodes.size():
		return
	var tier: int = int(_card_nodes[_focus_i].get_meta("tier", 0))
	if not _tier_enabled(tier):
		return
	_busy = true
	var card: Control = _card_nodes[_focus_i]
	var sb: StyleBoxFlat = card.get_meta("style") as StyleBoxFlat
	if sb:
		sb.border_color = COL_BORDER_PRESS
		card.add_theme_stylebox_override("panel", sb)
	if not reduce_motion:
		var base_y: float = float(_base_ys.get(card, card.position.y))
		var tw := create_tween().bind_node(self)
		tw.tween_property(card, "position:y", base_y + 4.0, 0.08)
		tw.tween_property(card, "position:y", base_y - 8.0, 0.08)
		var spr: AnimatedSprite2D = card.get_meta("presenter") as AnimatedSprite2D
		if spr:
			spr.play(&"present")
	## Punchy lock-in SFX + spark burst (Batch 4 B1-20).
	if _audio != null:
		if _audio.has_method("play"):
			_audio.play("confirm_big", -6.0, 1.0)
		elif _audio.has_method("play_event"):
			_audio.play_event(&"ui.picker_confirm")
	_burst_lock_in(card)
	chosen.emit(tier, _upgrade)


func _burst_lock_in(card: Control) -> void:
	if card == null or reduce_motion:
		return
	var star := _tex("res://assets/dungeon/vfx/star_04.png")
	if star == null:
		return
	var center: Vector2 = card.size * 0.5
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for n in range(8):
		var spr := Sprite2D.new()
		spr.texture = star
		spr.material = add_mat
		spr.centered = true
		spr.scale = Vector2(0.05, 0.05)
		spr.modulate = Color(1.0, 0.92, 0.55, 1.0)
		spr.position = center
		spr.z_index = 20
		card.add_child(spr)
		var ang: float = TAU * float(n) / 8.0
		var dest: Vector2 = center + Vector2(cos(ang), sin(ang)) * 90.0
		var tw := create_tween().bind_node(spr)
		tw.set_parallel(true)
		tw.tween_property(spr, "position", dest, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(spr, "modulate:a", 0.0, 0.35)
		tw.tween_property(spr, "scale", Vector2(0.12, 0.12), 0.35)
		tw.chain().tween_callback(spr.queue_free)


## Source contract helpers for selftests.
static func shows_only_when_tier_none(tier: int) -> bool:
	return tier == C.TIER_NONE


static func upgrade_disables_lower(current_tier: int, candidate: int) -> bool:
	return candidate <= current_tier
