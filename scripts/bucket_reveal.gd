extends Control
## Own screen after a dungeon ends, before the next one is seated.
## The wheel, hand, and inspect panel stay hidden while this is up.
## Hover opens the same fight callout as the wheel and the hotbar.
## Visual Picker (Dec 24 2026): Heirloom Trunk items + Looming Spotlight monsters.
## Portal unlocks: Portal Ignition cinemascope framing + Stirring Next forecast.
## Never shows the word "Tier". Presentation only — unlock math unchanged.

signal finished
signal card_hovered(kind: String, card_id: String, slot: Control)
signal card_unhovered

const COPY := preload("res://scripts/player_copy.gd")
const RANKS := preload("res://scripts/ui/rank_colors.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const HEARTS := preload("res://scripts/ui/hearts.gd")
const DUNGEON_ART := preload("res://scripts/dungeon_art.gd")
const STYLE := preload("res://scripts/ui/unlock_reveal_style.gd")
const VIS := preload("res://scripts/cabin/portal_visuals.gd")
const ATK_ICON := "res://assets/ui/icons/atk_burst.png"
const ATK_ICON_ALT := "res://assets/ui/icons/atk_burst_single_s24_2x.png"
## Boss monster rim — crimson, distinct from item Rare gold.
const MONSTER_BOSS := Color("c41e1e")
const HEADLINE := "Grandpa's Will fills — new heirlooms await"
## Monster plaque height/width vs tile width (items use ITEM_H_RATIO).
## Slightly shorter than the Dec 24 1.55 so Minion/Elite/Boss keep a real gap on 1680×1040.
const MONSTER_H_RATIO := 1.42
const ITEM_H_RATIO := 1.22
## Progressive plaque scale by rank relative to Minion (Nathan: size by rank).
## Elite ~1.12×, Boss ~1.26× — readable step-up without covering the row above
## (Dec 24 audit batch 3 tightened these after Elite/Boss Rect2 collisions).
const MONSTER_TIER_SCALE := [1.0, 1.12, 1.26]

var sfx = null
var _go: bool = false
var _playing: bool = false
var _t: float = 0.0
var _fitted: Vector2 = Vector2(-1, -1)
var _title
var _sub
var _cabinet_progress
var _loot_head
var _foe_head
var _loot_grids: Array = []
var _foe_grids: Array = []
var _loot_side: Control = null
var _foe_side: Control = null
var _item_trunk: TextureRect = null
var _item_trunk_host: Control = null
var _foe_beams: Control = null
var _fly_layer: Control = null
var _stirring: Control = null
var _stirring_row: HBoxContainer = null
var _next: Button
## Slice 5 portal context last applied (selftests / spies).
var last_portal_ctx: Dictionary = {}
var _portal_mode: bool = false
var _portal_tint: Color = Color("e8b84a")
var _art = null
var _anim_slots: Array = []
const TRUNK_NATIVE := Vector2(168, 112)
const TRUNK_UI := "res://assets/ui/unlock/trunk_open.png"


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 200
	top_level = true
	visible = false
	set_process(false)
	## Opt-in for key_scan / ModalDim — unlock / reward reveal is a real modal.
	add_to_group("key_modal")
	_build()
	_fly_layer = Control.new()
	_fly_layer.name = "FlyLayer"
	_fly_layer.set_anchors_preset(PRESET_FULL_RECT)
	_fly_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fly_layer.z_index = 40
	add_child(_fly_layer)


func _process(delta: float) -> void:
	_t += delta
	var vp: Vector2 = get_viewport_rect().size
	if global_position != Vector2.ZERO or size != vp:
		global_position = Vector2.ZERO
		size = vp
	if size != _fitted:
		_fit_cards()
	_tick_monster_anim(delta)
	queue_redraw()


func _draw() -> void:
	var s: Vector2 = size
	if s.x < 2.0 or s.y < 2.0:
		return
	draw_rect(Rect2(Vector2.ZERO, s), Color("07060b"), true)
	var c: Vector2 = s * 0.5
	var pulse: float = 0.5 + 0.5 * sin(_t * 1.3)
	var reach: float = minf(s.x, s.y)
	if _portal_mode:
		## Portal Ignition: biome-tinted embers + widescreen wash.
		var tint: Color = _portal_tint
		draw_circle(c + Vector2(0, -60), reach * 0.62, Color(tint.r, tint.g, tint.b, 0.14 + 0.06 * pulse))
		draw_arc(c + Vector2(0, -30), reach * 0.48, 0, TAU, 128, Color(tint.r, tint.g, tint.b, 0.22 + 0.1 * pulse), 3.5, true)
		var bar_h: float = maxf(28.0, s.y * 0.04)
		draw_rect(Rect2(0, 0, s.x, bar_h), Color(0, 0, 0, 0.88), true)
		draw_rect(Rect2(0, s.y - bar_h, s.x, bar_h), Color(0, 0, 0, 0.88), true)
		draw_rect(Rect2(0, bar_h - 2.0, s.x, 3.0), Color(tint.r, tint.g, tint.b, 0.4 + 0.15 * pulse), true)
		draw_rect(Rect2(0, s.y - bar_h - 1.0, s.x, 3.0), Color(tint.r, tint.g, tint.b, 0.4 + 0.15 * pulse), true)
		for i in range(22):
			var p: float = fmod(_t * 0.1 + float(i) * 0.11, 1.0)
			var x: float = fmod(float(i) * 113.0 + _t * 28.0, s.x)
			var y: float = s.y * (1.0 - p)
			draw_circle(Vector2(x, y), 1.8, Color(tint.r, tint.g, tint.b, sin(p * PI) * 0.5))
	else:
		draw_circle(c + Vector2(0, -40), reach * 0.55, Color(0.16, 0.10, 0.05, 0.22 + 0.06 * pulse))
		draw_arc(c + Vector2(0, -20), reach * 0.46, 0, TAU, 128, Color(0.91, 0.72, 0.32, 0.16 + 0.1 * pulse), 3.0, true)
		draw_arc(c + Vector2(0, -20), reach * 0.34, 0, TAU, 96, Color(0.91, 0.76, 0.4, 0.07), 1.5, true)
		var shaft := Color(0.95, 0.82, 0.45, 0.035 + 0.02 * pulse)
		draw_rect(Rect2(s.x * 0.5 - 90.0, 0, 180, s.y * 0.42), shaft, true)
		for i in range(18):
			var p2: float = fmod(_t * 0.08 + float(i) * 0.137, 1.0)
			var x2: float = fmod(float(i) * 97.0 + _t * 18.0, s.x)
			var y2: float = s.y * (1.0 - p2)
			draw_circle(Vector2(x2, y2), 1.6, Color(0.95, 0.84, 0.5, sin(p2 * PI) * 0.45))


func _build() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	add_child(margin)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	margin.add_child(col)

	_title = FitLabelBox.make()
	_title.show_frame = false
	_title.padding = 0
	_title.max_font_size = 56
	_title.min_font_size = 22
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.custom_minimum_size = Vector2(720, 64)
	_title.font_color = Color("f0d78a")
	_dress_fit_title(_title, 56)
	col.add_child(_title)

	_sub = FitLabelBox.make()
	_sub.show_frame = false
	_sub.padding = 0
	_sub.max_font_size = 20
	_sub.min_font_size = 14
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.custom_minimum_size = Vector2(640, 0)
	_sub.font_color = Color("e6d7c4")
	_sub.visible = false
	col.add_child(_sub)

	_cabinet_progress = FitLabelBox.make()
	_cabinet_progress.show_frame = false
	_cabinet_progress.padding = 0
	_cabinet_progress.max_font_size = 22
	_cabinet_progress.min_font_size = 14
	_cabinet_progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cabinet_progress.custom_minimum_size = Vector2(240, 28)
	_cabinet_progress.font_color = Color("f0d78a")
	_cabinet_progress.visible = false
	col.add_child(_cabinet_progress)

	var halves := HBoxContainer.new()
	halves.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	halves.add_theme_constant_override("separation", 28)
	col.add_child(halves)
	var loot_side := _half(true)
	halves.add_child(loot_side["side"])
	_loot_side = loot_side["side"]
	_loot_head = loot_side["head"]
	_loot_head.set_plain(COPY.text("bucket.loot", "Items"))
	_loot_grids = loot_side["grids"]
	var split := ColorRect.new()
	split.custom_minimum_size = Vector2(2, 0)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.color = Color(0.91, 0.72, 0.32, 0.22)
	split.mouse_filter = Control.MOUSE_FILTER_IGNORE
	halves.add_child(split)
	var foe_side := _half(false)
	halves.add_child(foe_side["side"])
	_foe_side = foe_side["side"]
	_foe_head = foe_side["head"]
	_foe_head.set_plain(COPY.text("bucket.foes", "Monsters"))
	_foe_grids = foe_side["grids"]

	## Stirring Next strip (Portal Ignition only — filled when portal_ctx has stirring).
	_stirring = VBoxContainer.new()
	_stirring.visible = false
	_stirring.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stirring.add_theme_constant_override("separation", 4)
	var stir_head := Label.new()
	stir_head.name = "StirringTitle"
	stir_head.text = STYLE.stirring_title()
	stir_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	GAME_FONTS.dress_card_title(stir_head, 28)
	stir_head.add_theme_color_override("font_color", Color("ffe2a0"))
	stir_head.add_theme_color_override("font_outline_color", Color("1a0c06"))
	stir_head.add_theme_constant_override("outline_size", 8)
	_stirring.add_child(stir_head)
	var stir_hint := Label.new()
	stir_hint.text = STYLE.stirring_hint()
	stir_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stir_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	GAME_FONTS.dress_body(stir_hint, 14, true)
	stir_hint.add_theme_color_override("font_color", STYLE.STIRRING_INK)
	_stirring.add_child(stir_hint)
	_stirring_row = HBoxContainer.new()
	_stirring_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_stirring_row.add_theme_constant_override("separation", 12)
	_stirring.add_child(_stirring_row)
	col.add_child(_stirring)

	var bar := CenterContainer.new()
	col.add_child(bar)
	_next = FitButton.new()
	_next.max_font_size = 26
	_next.min_font_size = 16
	_next.text = COPY.text("bucket.onward", "Onward")
	_next.custom_minimum_size = Vector2(240, 64)
	_next.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_next.add_theme_font_size_override("font_size", 26)
	_next.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_paint_button(_next)
	_next.pressed.connect(_on_next)
	bar.add_child(_next)


func _dress_fit_title(box, px: int) -> void:
	if box == null:
		return
	var font: Font = GAME_FONTS.display()
	if font == null:
		return
	box.add_theme_font_override("font", font)
	var lab = box.get_node_or_null("Label")
	if lab == null and "_label" in box:
		lab = box._label
	if lab is Label:
		GAME_FONTS.dress_title(lab, px)
		lab.add_theme_color_override("font_color", Color("f0d78a"))
		lab.add_theme_color_override("font_outline_color", Color("1a0c06"))
		lab.add_theme_constant_override("outline_size", 10)


func _section(text: String) -> Control:
	## Large display header (Wave 1/2): was ~18 px; now ≥24 with gold plaque underline.
	var l: FitLabelBox = FitLabelBox.make()
	l.show_frame = false
	l.padding = 0
	l.max_font_size = 40
	l.min_font_size = 24
	l.set_plain(text)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.font_color = Color("f0d78a")
	l.custom_minimum_size = Vector2(280, 44)
	_dress_fit_title(l, 36)
	return l


func _half(trunk: bool) -> Dictionary:
	## Outer panel: Heirloom Trunk warmth (items) or Spotlight Stage void (monsters).
	## Trunk / beams sit as overlays so they never steal height from the card stack
	## (pre-#1093 row spacing must stay exact — no overlap).
	var shell := PanelContainer.new()
	shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shell_sb := StyleBoxFlat.new()
	if trunk:
		shell_sb.bg_color = Color("1c1410")
		shell_sb.border_color = Color("8a5a28")
	else:
		shell_sb.bg_color = Color("100e16")
		shell_sb.border_color = Color("6a3038")
	shell_sb.set_border_width_all(3)
	shell_sb.set_corner_radius_all(12)
	shell_sb.content_margin_left = 10
	shell_sb.content_margin_right = 10
	shell_sb.content_margin_top = 8
	shell_sb.content_margin_bottom = 8
	shell.add_theme_stylebox_override("panel", shell_sb)
	var root := Control.new()
	root.name = "HalfRoot"
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shell.add_child(root)
	## Stage beams under monster plaques (UnlockRevealView StageCanvas look).
	if not trunk:
		var beams := StageBeams.new()
		beams.name = "MonsterStageBeams"
		beams.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		beams.mouse_filter = Control.MOUSE_FILTER_IGNORE
		beams.z_index = 0
		root.add_child(beams)
		_foe_beams = beams
	var side := VBoxContainer.new()
	side.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	side.add_theme_constant_override("separation", 6)
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.z_index = 1
	root.add_child(side)
	var head := _section("")
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_child(head)
	## Gold / iron plaque underline under Items / Monsters.
	var rule_host := CenterContainer.new()
	rule_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(160, 3)
	rule.color = Color(0.91, 0.72, 0.32, 0.9) if trunk else Color(0.75, 0.35, 0.38, 0.9)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule_host.add_child(rule)
	side.add_child(rule_host)
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.alignment = BoxContainer.ALIGNMENT_BEGIN
	stack.add_theme_constant_override("separation", 14)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(stack)
	var grids: Array = []
	for _t in range(3):
		var band := VBoxContainer.new()
		band.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		band.add_theme_constant_override("separation", 0)
		band.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var grid := _row()
		band.add_child(_center(grid))
		stack.add_child(band)
		grids.append(grid)
	## Open trunk overlays the items column bottom — not a VBox sibling (keeps pre-#1093 fit).
	if trunk:
		var trunk_host := Control.new()
		trunk_host.name = "ItemTrunkHost"
		trunk_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
		trunk_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		trunk_host.z_index = 2
		var trunk_art := TextureRect.new()
		trunk_art.name = "ItemTrunk"
		var tex: Texture2D = STYLE.trunk_texture()
		if tex == null and ResourceLoader.exists(TRUNK_UI):
			tex = load(TRUNK_UI) as Texture2D
		trunk_art.texture = tex
		trunk_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		trunk_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		trunk_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		## 1× native (168×112) — integer scale, Nearest.
		trunk_art.custom_minimum_size = TRUNK_NATIVE
		trunk_art.size = TRUNK_NATIVE
		trunk_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		trunk_host.add_child(trunk_art)
		root.add_child(trunk_host)
		_item_trunk = trunk_art
		_item_trunk_host = trunk_host
	return {"side": shell, "head": head, "grids": grids}


func _row() -> GridContainer:
	var row := GridContainer.new()
	row.columns = 1
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 8)
	return row


func _center(row: GridContainer) -> CenterContainer:
	var c := CenterContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_child(row)
	return c


func _paint_button(b: Button) -> void:
	var normal := _btn_box(Color("241c14"), Color("e8c36a"))
	var hover := _btn_box(Color("3a2e1c"), Color("f0d78a"))
	var pressed := _btn_box(Color("1a140e"), Color("c4a574"))
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", _btn_box(Color("16130f"), Color("5c5144")))
	b.add_theme_color_override("font_color", Color("f4ede3"))
	b.add_theme_color_override("font_hover_color", Color("fff6e4"))
	b.add_theme_color_override("font_disabled_color", Color("8a7d6c"))


func _btn_box(bg: Color, edge: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = edge
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


## Portal / headless: dismiss Onward without a click.
func force_continue() -> void:
	_go = true


## Slice 5 / Portal Ignition: biome name, live cabinet count, grandfather reminder,
## Stirring Next forecast. Tutorial / plain bucket reveal: one dramatic headline.
func _apply_portal_ctx(portal_ctx: Dictionary) -> void:
	_portal_mode = not portal_ctx.is_empty()
	if portal_ctx.is_empty():
		_title.text = COPY.text("bucket.title", HEADLINE)
		_hide_sub()
		if _cabinet_progress != null:
			_cabinet_progress.visible = false
			_cabinet_progress.set_plain("")
		_clear_stirring()
		return
	var biome_name := str(portal_ctx.get("biome_name", "")).strip_edges()
	var slug := str(portal_ctx.get("biome_slug", portal_ctx.get("slug", ""))).strip_edges()
	if slug != "":
		var look: Dictionary = VIS.resolve(slug)
		_portal_tint = look.get("tint", Color("e8b84a"))
		if _portal_tint.is_equal_approx(Color.WHITE):
			_portal_tint = Color("e8b84a")
	if biome_name != "":
		_title.text = biome_name
	else:
		_title.text = COPY.text("bucket.title", HEADLINE)
	var reminder := str(portal_ctx.get("reminder", "")).strip_edges()
	if reminder != "":
		_sub.text = reminder
		_sub.visible = true
		_sub.custom_minimum_size = Vector2(640, 32)
	else:
		_hide_sub()
	var progress := str(portal_ctx.get("progress", "")).strip_edges()
	if _cabinet_progress != null:
		if progress != "":
			_cabinet_progress.set_plain(progress)
			_cabinet_progress.visible = true
		else:
			_cabinet_progress.set_plain("")
			_cabinet_progress.visible = false
	_fill_stirring(portal_ctx.get("stirring", []))


func _clear_stirring() -> void:
	if _stirring != null:
		_stirring.visible = false
	if _stirring_row != null:
		for c in _stirring_row.get_children():
			_stirring_row.remove_child(c)
			c.free()


func _fill_stirring(cards: Variant) -> void:
	_clear_stirring()
	if _stirring == null or _stirring_row == null:
		return
	if typeof(cards) != TYPE_ARRAY or (cards as Array).is_empty():
		return
	_stirring.visible = true
	for c in cards:
		if typeof(c) != TYPE_DICTIONARY:
			continue
		var wrap := PanelContainer.new()
		wrap.custom_minimum_size = Vector2(96, 72)
		wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("1a1218")
		sb.border_color = RANKS.metal(clampi(int(c.get("tier", c.get("rank", 1))), 1, 3))
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(8)
		sb.content_margin_left = 4
		sb.content_margin_right = 4
		sb.content_margin_top = 3
		sb.content_margin_bottom = 3
		wrap.add_theme_stylebox_override("panel", sb)
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		wrap.add_child(col)
		var pic := TextureRect.new()
		pic.texture = c.get("tex", null) as Texture2D
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.custom_minimum_size = Vector2(40, 40)
		pic.modulate = Color(0.12, 0.1, 0.08, 1.0)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(pic)
		var nm := Label.new()
		nm.text = str(c.get("name", "?"))
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.clip_text = true
		GAME_FONTS.dress_body(nm, 11, true)
		nm.add_theme_color_override("font_color", Color("e6d7c4"))
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(nm)
		_stirring_row.add_child(wrap)


func _hide_sub() -> void:
	_sub.text = ""
	_sub.visible = false
	_sub.custom_minimum_size = Vector2(640, 0)
	_sub.modulate.a = 0.0


## True while this plate owns the screen (portal / tutorial unlock).
func is_blocking() -> bool:
	return _playing or visible


## Hard dismiss used when a cabin lever must reclaim the hall under a stuck plate.
func force_close() -> void:
	_go = true
	_playing = false
	_next.disabled = true
	set_process(false)
	visible = false
	_anim_slots.clear()
	card_unhovered.emit()


func _unhandled_input(event: InputEvent) -> void:
	## Escape hatch: once Onward is armed, Space / Esc / ui_cancel also leave.
	## Stops soft-locks when Onward clicks miss (web letterbox / overlay races).
	if not visible or not _playing or _next == null or _next.disabled or _go:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		_go = true
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		if key.keycode == KEY_SPACE or key.physical_keycode == KEY_SPACE \
				or key.keycode == KEY_ESCAPE or key.physical_keycode == KEY_ESCAPE:
			_go = true
			get_viewport().set_input_as_handled()


func play(bucket_n: int, entries: Array, portal_ctx: Dictionary = {}) -> void:
	## Stuck prior play (re-entry while `_playing`) used to no-op and leave the
	## plate visible — that is the cabin-lever soft-lock on the tutorial unlock UI.
	if _playing or visible:
		force_close()
		await get_tree().process_frame
	_playing = true
	_go = false
	last_portal_ctx = portal_ctx.duplicate(true)
	## Cabin portal runs while other systems may pause — keep this screen alive.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fit()
	set_process(true)
	visible = true
	move_to_front()
	_apply_portal_ctx(portal_ctx)
	_title.modulate.a = 0.0
	_sub.modulate.a = 0.0
	if _cabinet_progress != null:
		_cabinet_progress.modulate.a = 0.0
	_next.disabled = true
	_next.modulate.a = 0.0
	var loot: Array = []
	var foes: Array = []
	## Portal Ignition (biome unlock): dedicated cinemascope + Stirring Next — never the
	## Items/Monsters trunk+stage board (audit screen 26).
	var portal_only: bool = not portal_ctx.is_empty()
	if not portal_only:
		for entry in entries:
			if str(entry.get("kind", "")) == "Foe":
				foes.append(entry)
			else:
				loot.append(entry)
	_loot_head.visible = not loot.is_empty()
	_foe_head.visible = not foes.is_empty()
	if _loot_side != null:
		_loot_side.visible = (not portal_only) and (not loot.is_empty() or foes.is_empty())
	if _foe_side != null:
		_foe_side.visible = (not portal_only) and (not foes.is_empty() or loot.is_empty())
	if loot.is_empty() and not foes.is_empty() and _loot_side != null:
		_loot_side.visible = false
	if foes.is_empty() and not loot.is_empty() and _foe_side != null:
		_foe_side.visible = false
	if portal_only:
		if _loot_side != null:
			_loot_side.visible = false
		if _foe_side != null:
			_foe_side.visible = false
	_anim_slots.clear()
	var cards: Array = []
	if not portal_only:
		cards.append_array(_fill_tiers(_loot_grids, loot, bucket_n))
		cards.append_array(_fill_tiers(_foe_grids, foes, bucket_n))
	else:
		## Clear leftover tier tiles from a prior non-portal reveal.
		_fill_tiers(_loot_grids, [], bucket_n)
		_fill_tiers(_foe_grids, [], bucket_n)
	if _item_trunk_host != null:
		_item_trunk_host.visible = (not portal_only) and (not loot.is_empty())
	if _item_trunk != null:
		_item_trunk.modulate.a = 1.0
		_item_trunk.visible = _item_trunk_host != null and _item_trunk_host.visible
	_fitted = Vector2(-1, -1)
	_fit_cards()
	if sfx != null and sfx.has_method("play"):
		sfx.play("bong", -6.0, 0.72)
		sfx.play("whoosh", -8.0, 0.85)
		if sfx.has_method("play_event"):
			sfx.play_event(&"bucket.open")
			sfx.play_event(&"sting.bucket")
	var tin := create_tween()
	tin.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tin.tween_property(_title, "modulate:a", 1.0, 0.35)
	if _sub.visible:
		tin.parallel().tween_property(_sub, "modulate:a", 1.0, 0.45)
	if _cabinet_progress != null and _cabinet_progress.visible:
		tin.parallel().tween_property(_cabinet_progress, "modulate:a", 1.0, 0.45)
	await _pause_safe_wait(0.28)
	## Items fly out of the open trunk into their seats, then the usual swell / flip plays.
	await _fly_items_from_trunk(cards)
	for card in cards:
		if not visible:
			break
		var slot: Control = card["slot"]
		var tex_rect: TextureRect = card["tex"]
		## Hover already flipped this one to color — do not pop it or silhouette it again.
		if _card_is_revealed(slot):
			continue
		## Monster spotlight fades in behind the plaque as the reveal starts.
		if str(slot.get_meta("card_kind", "")) == "monster":
			_fade_monster_spotlight(slot, 1.0, 0.28)
		slot.modulate.a = 0.0
		slot.scale = Vector2(0.82, 0.82)
		slot.pivot_offset = slot.custom_minimum_size * 0.5
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.set_parallel(true)
		tw.tween_property(slot, "modulate:a", 1.0, 0.16)
		tw.tween_property(slot, "scale", Vector2(1.06, 1.06), 0.12)
		tw.chain().tween_property(slot, "scale", Vector2.ONE, 0.08)
		if not _card_is_revealed(slot):
			tex_rect.modulate = Color(0.04, 0.03, 0.025, 1)
		## Names + chips + monster HP/Attack readable after each tile lands.
		var fade := create_tween()
		fade.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		fade.set_parallel(true)
		if card.has("name") and card["name"] is CanvasItem:
			fade.tween_property(card["name"], "modulate:a", 1.0, 0.18)
		if slot.has_meta("stats"):
			fade.tween_property(slot.get_meta("stats"), "modulate:a", 1.0, 0.18)
		if slot.has_meta("chips"):
			fade.tween_property(slot.get_meta("chips"), "modulate:a", 1.0, 0.18)
		if slot.has_meta("panel"):
			var panel = slot.get_meta("panel")
			if panel != null and panel.has_meta("call_lab"):
				fade.tween_property(panel.get_meta("call_lab"), "modulate:a", 1.0, 0.18)
		## Flip silhouette to color as the card lands so rarity reads immediately.
		fade.tween_property(tex_rect, "modulate", Color.WHITE, 0.2)
		_mark_revealed(slot.get_meta("panel") if slot.has_meta("panel") else null)
		if sfx != null and sfx.has_method("play_event"):
			sfx.play_event(&"bucket.card_pop")
		await _pause_safe_wait(0.09)
	if sfx != null and sfx.has_method("play"):
		sfx.play("confirm_big", -8.0, 1.0)
	var bout := create_tween()
	bout.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	bout.tween_property(_next, "modulate:a", 1.0, 0.22)
	_next.disabled = false
	## Headless / fast portal selftests cannot click Onward.
	if Engine.time_scale >= 4.0:
		force_continue()
	while not _go:
		await get_tree().process_frame
	if sfx != null and sfx.has_method("play"):
		sfx.play("confirm", -8.0, 1.0)
	_playing = false
	set_process(false)
	visible = false
	_anim_slots.clear()
	card_unhovered.emit()
	finished.emit()


## Mouth of the open trunk in global space (items launch from here).
func _trunk_mouth_global() -> Vector2:
	if _item_trunk != null and is_instance_valid(_item_trunk):
		var r: Rect2 = _item_trunk.get_global_rect()
		## Lid opening — slightly above the trunk centerline.
		return Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.28)
	if _loot_side != null and is_instance_valid(_loot_side):
		var side: Rect2 = _loot_side.get_global_rect()
		return Vector2(side.position.x + side.size.x * 0.5, side.end.y - 40.0)
	return get_global_rect().get_center()


## Item cards launch from the trunk mouth into their grid seats (arc + overshoot), staggered.
## Ghosts are the same card backs the flip starts from (rank rim + silhouette art), not bare dark blobs.
func _fly_items_from_trunk(cards: Array) -> void:
	if _item_trunk_host != null:
		_item_trunk_host.visible = true
	if _item_trunk != null:
		_item_trunk.modulate.a = 1.0
		_item_trunk.visible = true
		_place_trunk_overlay()
	var items: Array = []
	for card in cards:
		var slot: Control = card.get("slot") as Control
		if slot == null:
			continue
		if str(slot.get_meta("card_kind", "")) != "item":
			continue
		if _card_is_revealed(slot):
			continue
		items.append(card)
	if items.is_empty():
		return
	## Let the grid finish seating so we know each landing rect.
	await get_tree().process_frame
	await get_tree().process_frame
	_place_trunk_overlay()
	var mouth: Vector2 = _trunk_mouth_global()
	var i: int = 0
	## Real cards stay in the grid (hidden). Ghost plaques fly so layout never breaks.
	for card in items:
		var slot: Control = card["slot"]
		slot.modulate.a = 0.0
	var ghosts: Array = []
	var last_tw: Tween = null
	for card in items:
		if not visible:
			return
		var slot: Control = card["slot"]
		var seat_global: Vector2 = slot.global_position
		var seat_size: Vector2 = slot.size if slot.size.x > 1.0 else slot.custom_minimum_size
		var ghost := _make_fly_ghost(card, seat_size)
		if _fly_layer != null:
			_fly_layer.add_child(ghost)
		else:
			add_child(ghost)
		ghost.global_position = mouth - seat_size * 0.5
		ghost.scale = Vector2(0.18, 0.18)
		ghost.modulate.a = 0.0
		ghost.rotation = -0.28 if (i % 2) == 0 else 0.28
		var dur: float = 0.42
		var arc_h: float = 70.0 + float(i % 3) * 18.0
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.set_parallel(true)
		tw.tween_property(ghost, "modulate:a", 1.0, 0.10)
		tw.tween_method(_make_item_arc(ghost, mouth, seat_global, seat_size, arc_h), 0.0, 1.0, dur)
		tw.tween_property(ghost, "scale", Vector2(1.06, 1.06), dur * 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(ghost, "rotation", 0.0, dur * 0.75)
		tw.chain().tween_property(ghost, "scale", Vector2.ONE, 0.08)
		last_tw = tw
		ghosts.append(ghost)
		if sfx != null and sfx.has_method("play_event"):
			sfx.play_event(&"bucket.card_pop")
		await _pause_safe_wait(0.10)
		i += 1
	## Trunk stays until the last card lands, then fades.
	if last_tw != null:
		await last_tw.finished
	else:
		await _pause_safe_wait(0.36)
	for g in ghosts:
		if g != null and is_instance_valid(g):
			g.queue_free()
	for card in items:
		var slot: Control = card["slot"]
		if slot == null or not is_instance_valid(slot):
			continue
		## Stay hidden until the shared swell/flip pass (silhouette → color) below.
		slot.modulate.a = 0.0
		var tex_rect2: TextureRect = card.get("tex") as TextureRect
		if tex_rect2 != null:
			tex_rect2.modulate = Color(0.04, 0.03, 0.025, 1)
		if card.has("name") and card["name"] is CanvasItem:
			(card["name"] as CanvasItem).modulate.a = 0.0
		if slot.has_meta("chips"):
			(slot.get_meta("chips") as CanvasItem).modulate.a = 0.0
	if _item_trunk != null and is_instance_valid(_item_trunk):
		var fade := create_tween()
		fade.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		fade.tween_property(_item_trunk, "modulate:a", 0.0, 0.22)
		fade.tween_callback(func() -> void:
			if _item_trunk_host != null:
				_item_trunk_host.visible = false
		)


## Card-back ghost matching the pre-flip silhouette plaque (rank rim + dark art).
func _make_fly_ghost(card: Dictionary, seat_size: Vector2) -> Control:
	var slot: Control = card.get("slot") as Control
	var panel: PanelContainer = null
	if slot != null and slot.has_meta("panel"):
		panel = slot.get_meta("panel") as PanelContainer
	var ghost := PanelContainer.new()
	ghost.size = seat_size
	ghost.custom_minimum_size = seat_size
	ghost.pivot_offset = seat_size * 0.5
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("241810")
	sb.border_color = Color("c9a227")
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	if panel != null and panel.has_meta("edge"):
		var edge: StyleBoxFlat = panel.get_meta("edge")
		if edge != null:
			## Same plaque fill/rim the flip starts from (silhouette art on the face).
			sb.bg_color = edge.bg_color
			sb.border_color = edge.border_color
			sb.set_border_width_all(edge.get_border_width(SIDE_LEFT))
			sb.set_corner_radius_all(edge.get_corner_radius(CORNER_TOP_LEFT))
	ghost.add_theme_stylebox_override("panel", sb)
	var inner := VBoxContainer.new()
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.add_theme_constant_override("separation", 2)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.add_child(inner)
	## Rank chip on the back, matching the seated plaque.
	var rank_lab := Label.new()
	var tier: int = 1
	if slot != null:
		tier = clampi(int(slot.get_meta("tier", 1)), 1, 3)
	rank_lab.text = ["", "Common", "Uncommon", "Rare"][tier]
	rank_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rank_lab.add_theme_font_size_override("font_size", 11)
	rank_lab.add_theme_color_override("font_color", Color("f0d78a"))
	rank_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(rank_lab)
	var tex_rect: TextureRect = card.get("tex") as TextureRect
	if tex_rect != null and tex_rect.texture != null:
		var pic := TextureRect.new()
		pic.texture = tex_rect.texture
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		## Same silhouette the swell/flip starts from.
		pic.modulate = Color(0.04, 0.03, 0.025, 1)
		pic.custom_minimum_size = Vector2(maxf(24.0, seat_size.x - 18.0), maxf(28.0, seat_size.y * 0.42))
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(pic)
	return ghost


func _place_trunk_overlay() -> void:
	if _item_trunk == null or _item_trunk_host == null:
		return
	if not is_instance_valid(_item_trunk) or not is_instance_valid(_item_trunk_host):
		return
	var host_size: Vector2 = _item_trunk_host.size
	if host_size.x < 4.0 or host_size.y < 4.0:
		return
	_item_trunk.size = TRUNK_NATIVE
	_item_trunk.position = Vector2(
		(host_size.x - TRUNK_NATIVE.x) * 0.5,
		host_size.y - TRUNK_NATIVE.y - 10.0
	)


## Bound arc updater for one item fly-out (ease-out + slight overshoot).
func _make_item_arc(slot: Control, mouth: Vector2, land: Vector2, seat_size: Vector2, arc_h: float) -> Callable:
	return func(t: float) -> void:
		if slot == null or not is_instance_valid(slot):
			return
		var p: float = clampf(t, 0.0, 1.0)
		var over: float = 1.08
		var u: float = 1.0 - pow(1.0 - minf(p / 0.85, 1.0), 2.4)
		if p > 0.85:
			u = lerpf(over, 1.0, (p - 0.85) / 0.15)
		var pos: Vector2 = mouth.lerp(land + seat_size * 0.5, minf(u, over)) - seat_size * 0.5
		pos.y -= arc_h * sin(PI * minf(p, 1.0))
		slot.global_position = pos


func _fade_monster_spotlight(slot: Control, to: float, dur: float) -> void:
	if slot == null or not slot.has_meta("spotlight"):
		return
	var spot = slot.get_meta("spotlight")
	if spot == null or not is_instance_valid(spot):
		return
	spot.visible = true
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(spot, "strength", to, dur)


func _card_is_revealed(slot: Control) -> bool:
	if slot == null:
		return false
	if bool(slot.get_meta("revealed", false)):
		return true
	if slot.has_meta("panel"):
		var panel = slot.get_meta("panel")
		if panel != null and bool(panel.get_meta("open", false)):
			return true
	return bool(slot.get_meta("open", false))


func _mark_revealed(panel: PanelContainer) -> void:
	if panel == null:
		return
	panel.set_meta("open", true)
	var wrap: Node = panel.get_parent()
	if wrap is Control:
		(wrap as Control).set_meta("revealed", true)
		(wrap as Control).modulate.a = 1.0


func _pause_safe_wait(seconds: float) -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	await tree.create_timer(seconds / maxf(0.001, Engine.time_scale), true, false, true).timeout


func _fit() -> void:
	var vp: Vector2 = get_viewport_rect().size
	global_position = Vector2.ZERO
	size = vp


func card_controls() -> Array:
	var out: Array = []
	for grids in [_loot_grids, _foe_grids]:
		for grid in grids:
			if not (grid is GridContainer):
				continue
			for child in (grid as GridContainer).get_children():
				if child is Control:
					out.append(child)
	return out


func _fill_tiers(grids: Array, entries: Array, bucket_n: int) -> Array:
	var by_tier := {1: [], 2: [], 3: []}
	for entry in entries:
		var tier_n: int = clampi(int(entry.get("tier", 1)), 1, 3)
		(by_tier[tier_n] as Array).append(entry)
	var cards: Array = []
	for tier_n in [1, 2, 3]:
		var grid: GridContainer = grids[tier_n - 1]
		_clear_row(grid)
		var list: Array = by_tier[tier_n]
		var band: Node = grid.get_parent().get_parent()
		if band is CanvasItem:
			(band as CanvasItem).visible = not list.is_empty()
		for entry2 in list:
			cards.append(_make_card(grid, entry2, bucket_n))
	return cards


func _clear_row(row: GridContainer) -> void:
	for child in row.get_children():
		row.remove_child(child)
		child.free()


func _make_card(row: GridContainer, entry: Dictionary, bucket_n: int) -> Dictionary:
	if str(entry.get("kind", "")) == "Foe":
		return _make_monster_card(row, entry, bucket_n)
	return _make_item_card(row, entry, bucket_n)


func _item_fill(entry: Dictionary) -> Color:
	var authored: String = UxStyle.card_color_id(str(entry.get("card_color", "")))
	if authored != "auto":
		var fill: Color = UxStyle.card_color_fill(authored)
		if fill.a > 0.05:
			return fill
	var ops_kind := str(entry.get("ops_kind", "")).to_lower()
	match ops_kind:
		"blk", "block":
			return Color("1c3d52")
		"heal", "heal_both_draw", "heal_kills", "heal_keep", "heal_full", "heal_poison", "heal_swap_keep", "heal_then_flee":
			return Color("243a22")
		"defeat", "defeat_spins", "fangs", "mark_poison", "blight_flight":
			return Color("3a2450")
		"smoke", "skip", "draw":
			return Color("3a2a38")
		"chaos_reroll":
			return Color("3a1460")
		"utility", "hook_swap", "atk_neighbor", "atk_opposite", "atk_both_neighbors":
			return Color("4a3d14")
		_:
			return Color("5c2626")


func _monster_rim(tier: int, card_id: String) -> Color:
	## Named bosses + any Tier 3 foe get a crimson accent.
	var id := card_id.to_lower()
	if tier >= 3 or id in ["dragon", "slime_boss", "vampire"]:
		return MONSTER_BOSS
	return RANKS.metal(tier)


func _make_item_card(row: GridContainer, entry: Dictionary, bucket_n: int) -> Dictionary:
	var extra: bool = bool(entry.get("extra", false))
	var tier: int = clampi(int(entry.get("tier", 1)), 1, 3)
	var metal: Color = RANKS.metal(tier)
	var fill: Color = _item_fill(entry)
	var slot := PanelContainer.new()
	slot.custom_minimum_size = Vector2(96, 118)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if extra:
		slot.modulate = Color(0.78, 0.78, 0.78, 1)
	## Heirloom Trunk relic: rarity metal rim (Common copper / Uncommon silver / Rare gold).
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = metal
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	slot.add_theme_stylebox_override("panel", sb)
	slot.set_meta("edge", sb)
	slot.set_meta("open", false)
	slot.set_meta("card_kind", "item")
	slot.set_meta("metal", metal)
	slot.set_meta("fill", fill)

	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 3)
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(inner)

	## Common / Uncommon / Rare badge — never "Tier".
	var badge := STYLE.rarity_badge("item", tier)
	inner.add_child(badge)

	var tex_rect := TextureRect.new()
	tex_rect.texture = entry.get("tex", null)
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tex_rect.custom_minimum_size = Vector2(64, 64)
	tex_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex_rect.modulate = Color(0, 0, 0, 1)
	inner.add_child(tex_rect)

	var name := Label.new()
	name.text = str(entry.get("name", ""))
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.clip_text = true
	name.custom_minimum_size = Vector2(72, 28)
	name.add_theme_font_size_override("font_size", 13)
	name.add_theme_color_override("font_color", Color("f4ede3"))
	name.add_theme_color_override("font_outline_color", Color("100e0c"))
	name.add_theme_constant_override("outline_size", 4)
	name.modulate.a = 0.0
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	## Key item title — Crimson Pro Bold.
	GAME_FONTS.dress_card_title(name, 13)
	inner.add_child(name)

	## Crisp ability summary with Option B keyword chips (compact, clipped — never bleed
	## into the next rarity row).
	var ability := str(entry.get("ability", "")).strip_edges()
	var chips := STYLE.make_ability_rtl(11, Color("e6d7c4"))
	chips.fit_content = false
	chips.scroll_active = false
	chips.custom_minimum_size = Vector2(72, 20)
	chips.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	chips.modulate.a = 0.0
	chips.text = STYLE.keyword_chips_bb(ability, true)
	chips.visible = chips.text.strip_edges() != ""
	inner.add_child(chips)

	var wrap := Control.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	wrap.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	wrap.custom_minimum_size = Vector2(96, 118)
	wrap.clip_contents = true
	wrap.add_child(slot)
	slot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	slot.clip_contents = true
	wrap.set_meta("panel", slot)
	wrap.set_meta("tex", tex_rect)
	wrap.set_meta("name", name)
	wrap.set_meta("chips", chips)
	wrap.set_meta("extra", extra)
	wrap.set_meta("card_kind", "item")
	wrap.set_meta("tier", tier)
	wrap.set_meta("home_grid", row)
	row.add_child(wrap)
	wrap.mouse_entered.connect(_on_card_enter.bind(slot, tex_rect, name, entry))
	wrap.mouse_exited.connect(_on_card_exit.bind(slot, bucket_n))
	return {"slot": wrap, "tex": tex_rect, "name": name}


func _make_monster_card(row: GridContainer, entry: Dictionary, bucket_n: int) -> Dictionary:
	var extra: bool = bool(entry.get("extra", false))
	var tier: int = clampi(int(entry.get("tier", 1)), 1, 3)
	var card_id := str(entry.get("id", ""))
	var metal: Color = _monster_rim(tier, card_id)
	var slot := PanelContainer.new()
	## Spotlight Stage plaque — taller than Heirloom Trunk relics.
	slot.custom_minimum_size = Vector2(88, 148)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if extra:
		slot.modulate = Color(0.78, 0.78, 0.78, 1)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("1a1014")
	sb.border_color = metal
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	slot.add_theme_stylebox_override("panel", sb)
	slot.set_meta("edge", sb)
	slot.set_meta("open", false)
	slot.set_meta("card_kind", "monster")
	slot.set_meta("metal", metal)

	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 3)
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(inner)

	## Minion / Elite / Boss badge — never "Tier".
	var badge := STYLE.rarity_badge("monster", tier)
	inner.add_child(badge)

	var name := Label.new()
	name.text = str(entry.get("name", ""))
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.clip_text = true
	name.custom_minimum_size = Vector2(72, 26)
	name.add_theme_font_size_override("font_size", 13)
	name.add_theme_color_override("font_color", Color("f4ede3"))
	name.add_theme_color_override("font_outline_color", Color("100e0c"))
	name.add_theme_constant_override("outline_size", 4)
	name.modulate.a = 0.0
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	## Key monster title — Crimson Pro Bold.
	GAME_FONTS.dress_card_title(name, 13)
	inner.add_child(name)

	var call := str(entry.get("call", "")).strip_edges()
	if call != "":
		var call_lab := Label.new()
		call_lab.text = call
		call_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		call_lab.clip_text = true
		call_lab.custom_minimum_size = Vector2(72, 16)
		GAME_FONTS.dress_body(call_lab, 11, true)
		call_lab.add_theme_color_override("font_color", Color("e8c36a"))
		call_lab.modulate.a = 0.0
		call_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(call_lab)
		slot.set_meta("call_lab", call_lab)

	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plate_sb := StyleBoxFlat.new()
	plate_sb.bg_color = metal.darkened(0.62)
	plate_sb.set_corner_radius_all(6)
	plate_sb.content_margin_left = 2
	plate_sb.content_margin_right = 2
	plate_sb.content_margin_top = 2
	plate_sb.content_margin_bottom = 2
	plate.add_theme_stylebox_override("panel", plate_sb)
	inner.add_child(plate)

	var tex_rect := TextureRect.new()
	tex_rect.texture = entry.get("tex", null)
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tex_rect.custom_minimum_size = Vector2(64, 72)
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex_rect.modulate = Color(0, 0, 0, 1)
	plate.add_child(tex_rect)

	## Ability chips under the portrait — fixed height, clipped so Elite/Boss never cover
	## the Minion/Elite stats row below (audit screens 25–26).
	var ability := str(entry.get("ability", "")).strip_edges()
	var chips := STYLE.make_ability_rtl(11, Color("e6d7c4"))
	chips.fit_content = false
	chips.scroll_active = false
	chips.custom_minimum_size = Vector2(72, 18)
	chips.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	chips.modulate.a = 0.0
	chips.text = STYLE.keyword_chips_bb(ability, false)
	chips.visible = chips.text.strip_edges() != ""
	inner.add_child(chips)

	var stats := HBoxContainer.new()
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	stats.add_theme_constant_override("separation", 8)
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats.modulate.a = 0.0
	inner.add_child(stats)

	var hp_s := str(entry.get("hp", "")).strip_edges()
	var atk_s := str(entry.get("atk", "")).strip_edges()
	stats.add_child(_stat_chip(true, hp_s if hp_s != "" else "—"))
	stats.add_child(_stat_chip(false, atk_s if atk_s != "" else "—"))

	var wrap := Control.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	wrap.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	wrap.custom_minimum_size = Vector2(88, 148)
	## Spotlight beam draws outside the plaque — do not clip it.
	wrap.clip_contents = false
	var spot := SpotlightBehind.new()
	spot.name = "MonsterSpotlight"
	spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spot.strength = 0.0
	spot.position = Vector2(-28, -90)
	spot.size = Vector2(88 + 56, 148 + 120)
	spot.z_index = -1
	wrap.add_child(spot)
	wrap.add_child(slot)
	slot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	slot.clip_contents = true
	wrap.set_meta("panel", slot)
	wrap.set_meta("tex", tex_rect)
	wrap.set_meta("name", name)
	wrap.set_meta("stats", stats)
	wrap.set_meta("chips", chips)
	wrap.set_meta("extra", extra)
	wrap.set_meta("card_kind", "monster")
	wrap.set_meta("tier", tier)
	wrap.set_meta("spotlight", spot)
	wrap.set_meta("home_grid", row)
	row.add_child(wrap)
	wrap.mouse_entered.connect(_on_card_enter.bind(slot, tex_rect, name, entry))
	wrap.mouse_exited.connect(_on_card_exit.bind(slot, bucket_n))
	_setup_monster_anim(wrap, tex_rect, card_id, entry)
	return {"slot": wrap, "tex": tex_rect, "name": name}


func _stat_chip(is_hp: bool, value: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.custom_minimum_size = Vector2(18, 18)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_hp:
		icon.texture = HEARTS.full()
	else:
		var path := ATK_ICON if ResourceLoader.exists(ATK_ICON) else ATK_ICON_ALT
		if ResourceLoader.exists(path):
			icon.texture = load(path) as Texture2D
	row.add_child(icon)
	var lab := Label.new()
	lab.text = value
	lab.add_theme_font_size_override("font_size", 14)
	lab.add_theme_color_override("font_color", Color.WHITE)
	lab.add_theme_color_override("font_outline_color", Color("100e0c"))
	lab.add_theme_constant_override("outline_size", 4)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GAME_FONTS.dress_body(lab, 14, true)
	row.add_child(lab)
	return row


func _art_node():
	if _art == null:
		_art = DUNGEON_ART.new()
		add_child(_art)
	return _art


func _setup_monster_anim(wrap: Control, tex_rect: TextureRect, card_id: String, entry: Dictionary) -> void:
	var frames: Array = []
	var art = _art_node()
	if art != null and art.has_method("monster_idle"):
		var idle: Variant = art.monster_idle(card_id)
		if typeof(idle) == TYPE_ARRAY:
			frames = idle
	if frames.is_empty() and entry.get("tex", null) != null:
		frames = [entry.get("tex")]
	wrap.set_meta("frames", frames)
	wrap.set_meta("frame_i", 0)
	wrap.set_meta("frame_t", randf() * 0.2)
	wrap.set_meta("bob_phase", randf() * TAU)
	if not frames.is_empty() and tex_rect.texture == null:
		tex_rect.texture = frames[0]
	_anim_slots.append(wrap)


func _tick_monster_anim(delta: float) -> void:
	if _anim_slots.is_empty():
		return
	var live: Array = []
	for wrap in _anim_slots:
		if wrap == null or not is_instance_valid(wrap) or not (wrap is Control):
			continue
		live.append(wrap)
		var frames: Array = wrap.get_meta("frames", [])
		var tex_rect: TextureRect = wrap.get_meta("tex")
		if tex_rect == null:
			continue
		## Gentle breathe bob even for single-frame monsters.
		var phase: float = float(wrap.get_meta("bob_phase", 0.0)) + delta * 2.2
		wrap.set_meta("bob_phase", phase)
		if bool(wrap.get_meta("revealed", false)):
			tex_rect.position.y = sin(phase) * 2.0
		if frames.size() < 2:
			continue
		var t: float = float(wrap.get_meta("frame_t", 0.0)) + delta
		var fi: int = int(wrap.get_meta("frame_i", 0))
		if t >= 0.2:
			t = 0.0
			fi = (fi + 1) % frames.size()
			if bool(wrap.get_meta("revealed", false)) or bool(wrap.get_meta("open", false)):
				tex_rect.texture = frames[fi]
			elif tex_rect.modulate.r < 0.1:
				## Keep silhouette texture advancing so reveal still feels alive.
				tex_rect.texture = frames[fi]
		wrap.set_meta("frame_t", t)
		wrap.set_meta("frame_i", fi)
	_anim_slots = live


func _on_card_enter(slot: PanelContainer, tex_rect: TextureRect, name: Label, entry: Dictionary) -> void:
	_mark_revealed(slot)
	var edge: StyleBoxFlat = slot.get_meta("edge")
	var metal: Color = slot.get_meta("metal", Color("f0d78a"))
	edge.border_color = Color("f0d78a")
	if str(slot.get_meta("card_kind", "")) == "item":
		edge.bg_color = (slot.get_meta("fill", Color("1c1612")) as Color).lightened(0.08)
	else:
		edge.bg_color = Color("24141a")
	slot.add_theme_stylebox_override("panel", edge)
	var wrap: Control = slot.get_parent() as Control
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(tex_rect, "modulate", Color.WHITE, 0.14)
	tw.tween_property(name, "modulate:a", 1.0, 0.14)
	if wrap != null and wrap.has_meta("stats"):
		var stats: CanvasItem = wrap.get_meta("stats")
		tw.tween_property(stats, "modulate:a", 1.0, 0.14)
	if wrap != null and wrap.has_meta("chips"):
		var chips: CanvasItem = wrap.get_meta("chips")
		tw.tween_property(chips, "modulate:a", 1.0, 0.14)
	if slot.has_meta("call_lab"):
		var call_lab: CanvasItem = slot.get_meta("call_lab")
		tw.tween_property(call_lab, "modulate:a", 1.0, 0.14)
	slot.pivot_offset = slot.size * 0.5
	var pop := create_tween()
	pop.tween_property(slot, "scale", Vector2(1.07, 1.07), 0.08)
	pop.tween_property(slot, "scale", Vector2.ONE, 0.1)
	## Soft rarity gleam on hover.
	var gleam := create_tween()
	gleam.tween_property(slot, "modulate", Color(1.12, 1.08, 0.95, 1.0), 0.08)
	gleam.tween_property(slot, "modulate", Color.WHITE, 0.12)
	card_hovered.emit(str(entry.get("kind", "")), str(entry.get("id", "")), slot)
	if sfx != null and sfx.has_method("play_event"):
		sfx.play_event(&"bucket.card_hover")


func _on_card_exit(slot: PanelContainer, _bucket_n: int) -> void:
	if bool(slot.get_meta("open", false)):
		var edge: StyleBoxFlat = slot.get_meta("edge")
		var metal: Color = slot.get_meta("metal", RANKS.metal(1))
		edge.border_color = metal
		if str(slot.get_meta("card_kind", "")) == "item":
			edge.bg_color = slot.get_meta("fill", Color("5c2626"))
		else:
			edge.bg_color = Color("1a1014")
		slot.add_theme_stylebox_override("panel", edge)
	card_unhovered.emit()


func _monster_scale(tier: int) -> float:
	var i: int = clampi(tier, 1, 3) - 1
	return float(MONSTER_TIER_SCALE[i])


func _fit_cards() -> void:
	_fitted = size
	if _portal_mode:
		## Portal Ignition: no trunk/stage tiles — Stirring Next + Onward only.
		return
	# 48px margins, a 2px divider, and the 28px gap between the halves.
	var half_w: float = maxf(220.0, (size.x - 126.0) * 0.5)
	## Use the live panel height (minus Items/Monsters header) so plaques match pre-#1093
	## spacing. Window-based reserve over-estimated stack_h and let rows cover each other.
	var panel_h: float = size.y - 300.0
	if _loot_side != null and _loot_side.size.y > 80.0:
		panel_h = minf(panel_h, _loot_side.size.y)
	if _foe_side != null and _foe_side.size.y > 80.0:
		panel_h = minf(panel_h, _foe_side.size.y)
	## Header label + underline + separations inside the half.
	var stack_h: float = maxf(160.0, panel_h - 64.0)
	if _stirring != null and _stirring.visible:
		stack_h = maxf(140.0, stack_h - 80.0)
	var tile: float = _tile_for(half_w, stack_h, _loot_grids, _foe_grids)
	## Cap near pre-#1093 Minion tile (~84 → ~118px tall with MONSTER_H_RATIO 1.40).
	tile = minf(tile, 84.0)
	## Shrink until monster rows keep a real gap — never allow Elite/Boss to cover Minion.
	var foe_spread: int = _row_spread_for(stack_h, _foe_grids, tile, true)
	var guard: int = 0
	while foe_spread < 16 and tile > 52.0 and guard < 48:
		tile = maxf(52.0, tile - 2.0)
		foe_spread = _row_spread_for(stack_h, _foe_grids, tile, true)
		guard += 1
	var loot_spread: int = _row_spread_for(stack_h, _loot_grids, tile, false)
	_apply_tile(_loot_grids, tile, false)
	_spread_rows(_loot_grids, loot_spread)
	_apply_tile(_foe_grids, tile, true)
	_spread_rows(_foe_grids, foe_spread)
	_place_trunk_overlay()
	call_deferred("_refresh_foe_beams")


func _tile_for(half_w: float, stack_h: float, loot_grids: Array, foe_grids: Array) -> float:
	var sep := 12.0
	var vsep := 12.0
	var from_w: float = 140.0
	## Items: uniform tile; width from the widest item row.
	for grid in loot_grids:
		if not (grid is GridContainer):
			continue
		var n: int = (grid as GridContainer).get_child_count()
		if n <= 0:
			continue
		from_w = minf(from_w, (half_w - sep * float(n - 1)) / float(n))
	## Monsters: each tier row budgets for its scale (6×T1, 5×T2, 3×T3).
	for ti in range(mini(3, foe_grids.size())):
		var grid2: GridContainer = foe_grids[ti]
		if not (grid2 is GridContainer):
			continue
		var n2: int = grid2.get_child_count()
		if n2 <= 0:
			continue
		var sc: float = _monster_scale(ti + 1)
		from_w = minf(from_w, (half_w - sep * float(n2 - 1)) / (float(n2) * sc))
	## Height: sum of scaled row blocks must fit under the Onward button.
	var loot_factor: float = 0.0
	var loot_rows: int = 0
	for grid3 in loot_grids:
		if grid3 is GridContainer and (grid3 as GridContainer).get_child_count() > 0:
			loot_factor += ITEM_H_RATIO
			loot_rows += 1
	var foe_factor: float = 0.0
	var foe_rows: int = 0
	for ti2 in range(mini(3, foe_grids.size())):
		var g4: GridContainer = foe_grids[ti2]
		if g4 is GridContainer and g4.get_child_count() > 0:
			foe_factor += _monster_scale(ti2 + 1) * MONSTER_H_RATIO
			foe_rows += 1
	var from_h: float = 140.0
	if loot_rows > 0:
		from_h = minf(from_h, (stack_h - vsep * float(loot_rows - 1)) / maxf(loot_factor, 0.01))
	if foe_rows > 0:
		from_h = minf(from_h, (stack_h - vsep * float(foe_rows - 1)) / maxf(foe_factor, 0.01))
	return clampf(minf(from_w, from_h), 52.0, 140.0)


func _row_spread_for(stack_h: float, grids: Array, tile: float, monsters: bool) -> int:
	var block: float = 0.0
	var rows: int = 0
	for ti in range(grids.size()):
		var grid = grids[ti]
		if not (grid is GridContainer):
			continue
		if (grid as GridContainer).get_child_count() <= 0:
			continue
		var sc: float = _monster_scale(ti + 1) if monsters else 1.0
		var ratio: float = MONSTER_H_RATIO if monsters else ITEM_H_RATIO
		block += tile * sc * ratio
		rows += 1
	if rows < 2:
		return 14
	var slack: float = stack_h - block
	## Never force a positive gap when rows already overflow — that caused Rare/Elite
	## plaques to cover the row above (audit screens 25–26).
	if slack <= 0.0:
		return 0
	## Prefer breathing room above Onward; clamp so plaques never collide.
	return int(clampf(slack / float(rows - 1), 4.0, 56.0))


func _spread_rows(grids: Array, spread: int) -> void:
	for grid in grids:
		if not (grid is GridContainer):
			continue
		var band: Node = (grid as GridContainer).get_parent().get_parent()
		if band == null:
			continue
		var stack: Node = band.get_parent()
		if stack is BoxContainer:
			(stack as BoxContainer).add_theme_constant_override("separation", spread)
		return


func _apply_tile(grids: Array, tile: float, monsters: bool) -> void:
	var base_font: int = 15 if tile >= 110.0 else (13 if tile >= 88.0 else 11)
	for ti in range(grids.size()):
		var grid = grids[ti]
		if not (grid is GridContainer):
			continue
		var row: GridContainer = grid
		var n: int = row.get_child_count()
		row.columns = maxi(n, 1)
		## Slightly tighter gaps on the crowded Tier 1 monster row.
		var h_sep: int = 8 if (monsters and n >= 6) else 10
		row.add_theme_constant_override("h_separation", h_sep)
		for child in row.get_children():
			if not (child is Control):
				continue
			var wrap: Control = child
			var kind := str(wrap.get_meta("card_kind", "item"))
			var panel_node: PanelContainer = wrap.get_meta("panel")
			var tex_rect: TextureRect = wrap.get_meta("tex")
			var name: Label = wrap.get_meta("name")
			var tier: int = int(wrap.get_meta("tier", ti + 1))
			var sc: float = _monster_scale(tier) if kind == "monster" else 1.0
			var w: float = tile * sc
			var h: float = tile * sc * (MONSTER_H_RATIO if kind == "monster" else ITEM_H_RATIO)
			wrap.custom_minimum_size = Vector2(w, h)
			panel_node.custom_minimum_size = Vector2(w, h)
			wrap.size = Vector2(w, h)
			panel_node.size = Vector2(w, h)
			if kind == "monster":
				tex_rect.custom_minimum_size = Vector2(maxf(28.0, w - 18.0), maxf(32.0, h * 0.50))
				var font_px: int = int(round(float(base_font) * (0.94 + 0.12 * sc)))
				name.custom_minimum_size = Vector2(w - 10.0, 28.0 if sc >= 1.3 else (24.0 if sc >= 1.1 else 20.0))
				name.add_theme_font_size_override("font_size", font_px)
				_scale_monster_stats(wrap, sc)
				## Boss plaques get a slightly heavier rim.
				var edge: StyleBoxFlat = panel_node.get_meta("edge", null)
				if edge != null:
					edge.set_border_width_all(6 if tier >= 3 else (5 if tier >= 2 else 4))
					panel_node.add_theme_stylebox_override("panel", edge)
				## Per-card accent: short cone + floor under this plaque only (panel StageBeams owns the tall beams).
				if wrap.has_meta("spotlight"):
					var spot: Control = wrap.get_meta("spotlight")
					if spot != null and is_instance_valid(spot):
						spot.position = Vector2(-w * 0.18, -h * 0.12)
						spot.size = Vector2(w * 1.36, h * 1.28)
			else:
				tex_rect.custom_minimum_size = Vector2(w - 18.0, h * 0.48)
				name.custom_minimum_size = Vector2(w - 12.0, 26.0 if tile >= 100.0 else 22.0)
				name.add_theme_font_size_override("font_size", base_font)
			if wrap.has_meta("chips"):
				var chips_n: RichTextLabel = wrap.get_meta("chips")
				if chips_n != null:
					chips_n.fit_content = false
					chips_n.custom_minimum_size = Vector2(maxf(48.0, w - 14.0), 18.0 if kind == "monster" else 20.0)
					chips_n.size = chips_n.custom_minimum_size


func _scale_monster_stats(wrap: Control, sc: float) -> void:
	if not wrap.has_meta("stats"):
		return
	var stats = wrap.get_meta("stats")
	if not (stats is HBoxContainer):
		return
	var icon_px: float = clampf(18.0 * sc, 16.0, 26.0)
	var lab_px: int = int(round(clampf(14.0 * sc, 12.0, 20.0)))
	(stats as HBoxContainer).add_theme_constant_override("separation", int(round(8.0 * sc)))
	for chip in (stats as HBoxContainer).get_children():
		if not (chip is HBoxContainer):
			continue
		for part in (chip as HBoxContainer).get_children():
			if part is TextureRect:
				(part as TextureRect).custom_minimum_size = Vector2(icon_px, icon_px)
			elif part is Label:
				(part as Label).add_theme_font_size_override("font_size", lab_px)


func _on_next() -> void:
	if _next.disabled:
		return
	_go = true


func _refresh_foe_beams() -> void:
	if _foe_beams == null or not is_instance_valid(_foe_beams):
		return
	var centers: Array = []
	for grid in _foe_grids:
		if not (grid is GridContainer):
			continue
		for child in (grid as GridContainer).get_children():
			if not (child is Control):
				continue
			var wrap: Control = child
			if str(wrap.get_meta("card_kind", "")) != "monster":
				continue
			## Floor pool sits under the plaque feet, in beams-local space.
			var gr: Rect2 = wrap.get_global_rect()
			var local: Vector2 = _foe_beams.get_global_transform_with_canvas().affine_inverse() * (gr.position + Vector2(gr.size.x * 0.5, gr.size.y * 0.92))
			centers.append(local)
	(_foe_beams as StageBeams).spot_centers = centers
	(_foe_beams as StageBeams).queue_redraw()


## Soft light cone + elliptical floor pool drawn behind a monster plaque (UnlockRevealView port).
class SpotlightBehind extends Control:
	var strength: float = 0.0:
		set(v):
			strength = clampf(v, 0.0, 1.0)
			queue_redraw()
	var pulse: float = 0.5
	var _clock: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(true)

	func _process(delta: float) -> void:
		if not is_visible_in_tree() or strength <= 0.01:
			return
		_clock += delta
		pulse = 0.5 + 0.5 * sin(_clock * 1.6)
		queue_redraw()

	func _draw() -> void:
		if strength <= 0.01 or size.x < 2.0 or size.y < 2.0:
			return
		var floor_c := Vector2(size.x * 0.5, size.y * 0.88)
		## Short local cone — tall panel beams come from StageBeams so rows never look stacked.
		var beam_h: float = maxf(48.0, size.y * 0.55)
		modulate = Color(1, 1, 1, clampf(strength * 1.35, 0.0, 1.0))
		STYLE.draw_spotlight_beam(self, floor_c, beam_h, pulse)
		draw_circle(floor_c, 36.0, Color(1.0, 0.92, 0.7, 0.16 + 0.08 * pulse))
		draw_arc(floor_c, 30.0, 0.0, TAU, 40, Color(0.95, 0.8, 0.4, 0.36 + 0.12 * pulse), 2.5, true)


## Panel-level beams behind the monster grid (same StageCanvas look as UnlockRevealView).
class StageBeams extends Control:
	var pulse: float = 0.5
	var spot_centers: Array = []
	var _clock: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(true)

	func _process(delta: float) -> void:
		if not is_visible_in_tree() or spot_centers.is_empty():
			return
		_clock += delta
		pulse = 0.5 + 0.5 * sin(_clock * 1.6)
		queue_redraw()

	func _draw() -> void:
		if size.x < 4.0 or size.y < 4.0:
			return
		## Soft floor wash under the lowest row only — do not paint a slab behind upper rows.
		draw_rect(Rect2(0, size.y * 0.72, size.x, size.y * 0.28), Color(0.04, 0.03, 0.06, 0.40), true)
		for c in spot_centers:
			if typeof(c) != TYPE_VECTOR2:
				continue
			var floor_c: Vector2 = c
			## Beam height capped so the cone stays behind this plaque, not the row above.
			var beam_h: float = minf(150.0, maxf(90.0, size.y * 0.22))
			STYLE.draw_spotlight_beam(self, floor_c, beam_h, pulse)
			draw_circle(floor_c, 44.0, Color(1.0, 0.92, 0.7, 0.14 + 0.05 * pulse))
			draw_arc(floor_c, 38.0, 0.0, TAU, 48, Color(0.95, 0.8, 0.4, 0.34 + 0.1 * pulse), 3.0, true)
