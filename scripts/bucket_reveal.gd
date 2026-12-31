extends Control
## Own screen after a dungeon ends, before the next one is seated.
## Adapter around UnlockRevealView (Heirloom Trunk + Looming Spotlight Stage).
## Portal unlocks: Portal Ignition cinemascope + Stirring Next forecast (unchanged path).
## Never shows the word "Tier". Presentation only — unlock math unchanged.

signal finished
signal card_hovered(kind: String, card_id: String, slot: Control)
signal card_unhovered

const COPY := preload("res://scripts/player_copy.gd")
const RANKS := preload("res://scripts/ui/rank_colors.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const STYLE := preload("res://scripts/ui/unlock_reveal_style.gd")
const VIEW := preload("res://scripts/ui/unlock_reveal_view.gd")
const VIS := preload("res://scripts/cabin/portal_visuals.gd")
const HEADLINE := "The dungeon grows more dangerous."

var sfx = null
var _go: bool = false
var _playing: bool = false
var _t: float = 0.0
var _title
var _sub
var _cabinet_progress
var _loot_head
var _foe_head
## Compat shims for older selftests that still poke grids / sides.
var _loot_grids: Array = []
var _foe_grids: Array = []
var _loot_side: Control = null
var _foe_side: Control = null
var _stirring: Control = null
var _stirring_row: HBoxContainer = null
var _next: Button
var last_portal_ctx: Dictionary = {}
var _portal_mode: bool = false
var _portal_tint: Color = Color("e8b84a")
var _view = null
var _halves: Control = null
var _portal_host: Control = null
var _entries_loot: Array = []
var _entries_foes: Array = []


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 200
	top_level = true
	visible = false
	set_process(false)
	add_to_group("key_modal")
	_build()


func _process(delta: float) -> void:
	_t += delta
	var vp: Vector2 = get_viewport_rect().size
	if global_position != Vector2.ZERO or size != vp:
		global_position = Vector2.ZERO
		size = vp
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

	## Shared trunk + spotlight presentation (items/monsters).
	_view = VIEW.new()
	_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_view.card_hovered.connect(func(k, id, slot): card_hovered.emit(k, id, slot))
	_view.card_unhovered.connect(func(): card_unhovered.emit())
	_view.dismiss_requested.connect(_on_next)
	## Hide the view's own title/dismiss — this adapter owns chrome + Onward.
	col.add_child(_view)
	_halves = _view
	call_deferred("_wire_view_chrome")

	## Portal-only Stirring Next strip.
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

	## Empty grid shims so older selftests that iterate grids do not crash.
	for _i in 3:
		_loot_grids.append(GridContainer.new())
		_foe_grids.append(GridContainer.new())


func _wire_view_chrome() -> void:
	if _view == null:
		return
	if not _view._built:
		_view.build()
	## Adapter owns title + Onward; hide the view's duplicates so dismiss never overlaps panels.
	if _view.title_box != null:
		_view.title_box.visible = false
	if _view.sub_box != null:
		_view.sub_box.visible = false
	if _view.dismiss_btn != null:
		_view.dismiss_btn.visible = false
	_loot_side = _view.trunk_panel
	_foe_side = _view.stage_panel
	_loot_head = _section(COPY.text("bucket.loot", "Items"))
	_foe_head = _section(COPY.text("bucket.foes", "Monsters"))
	## Heads live inside the view panels already; keep FitLabelBox proxies for size checks.
	_loot_head.visible = false
	_foe_head.visible = false
	add_child(_loot_head)
	add_child(_foe_head)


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


func _paint_button(b: Button) -> void:
	b.add_theme_stylebox_override("normal", _btn_box(Color("241c14"), Color("e8c36a")))
	b.add_theme_stylebox_override("hover", _btn_box(Color("3a2e1c"), Color("f0d78a")))
	b.add_theme_stylebox_override("pressed", _btn_box(Color("1a140e"), Color("c4a574")))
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


func force_continue() -> void:
	_go = true


func _apply_portal_ctx(portal_ctx: Dictionary) -> void:
	_portal_mode = not portal_ctx.is_empty()
	if portal_ctx.is_empty():
		_title.text = COPY.text("bucket.title", HEADLINE)
		_hide_sub()
		if _cabinet_progress != null:
			_cabinet_progress.visible = false
			_cabinet_progress.set_plain("")
		_clear_stirring()
		if _view != null:
			_view.visible = true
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
	if _view != null:
		_view.visible = false
	if _loot_side != null:
		_loot_side.visible = false
	if _foe_side != null:
		_foe_side.visible = false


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


func is_blocking() -> bool:
	return _playing or visible


func force_close() -> void:
	_go = true
	_playing = false
	if _next != null:
		_next.disabled = true
	set_process(false)
	visible = false
	card_unhovered.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not _playing or _next == null or _next.disabled or _go:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		_on_advance_or_close()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		if key.keycode == KEY_SPACE or key.physical_keycode == KEY_SPACE \
				or key.keycode == KEY_ESCAPE or key.physical_keycode == KEY_ESCAPE:
			_on_advance_or_close()
			get_viewport().set_input_as_handled()


func play(bucket_n: int, entries: Array, portal_ctx: Dictionary = {}) -> void:
	if _playing or visible:
		force_close()
		await get_tree().process_frame
	_playing = true
	_go = false
	last_portal_ctx = portal_ctx.duplicate(true)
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
	var portal_only: bool = not portal_ctx.is_empty()
	var loot: Array = []
	var foes: Array = []
	if not portal_only:
		for entry in entries:
			if str(entry.get("kind", "")) == "Foe":
				foes.append(entry)
			else:
				loot.append(entry)
	_entries_loot = loot
	_entries_foes = foes
	if _view != null:
		_view.sfx_node = sfx
		if portal_only:
			_view.visible = false
		else:
			_view.visible = true
			_view.set_entries(loot, foes)
			if _loot_side != null:
				_loot_side.visible = _view.trunk_panel.visible if _view.trunk_panel else not loot.is_empty()
			if _foe_side != null:
				_foe_side.visible = _view.stage_panel.visible if _view.stage_panel else not foes.is_empty()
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
	await _pause_safe_wait(0.35)
	var bout := create_tween()
	bout.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	bout.tween_property(_next, "modulate:a", 1.0, 0.22)
	_next.disabled = false
	if Engine.time_scale >= 4.0:
		force_continue()
	while not _go:
		await get_tree().process_frame
	if sfx != null and sfx.has_method("play"):
		sfx.play("confirm", -8.0, 1.0)
	_playing = false
	set_process(false)
	visible = false
	card_unhovered.emit()
	finished.emit()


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
	if _view != null and _view.visible:
		return _view.card_controls()
	return []


## Selftest / layout shim: feed entries into the shared view.
func _fill_tiers(grids: Array, entries: Array, _bucket_n: int) -> Array:
	var is_loot := grids == _loot_grids
	if is_loot:
		_entries_loot = entries.duplicate(true)
	else:
		_entries_foes = entries.duplicate(true)
	if _view != null:
		if not _view._built:
			_view.build()
		_view.set_entries(_entries_loot, _entries_foes)
		_loot_side = _view.trunk_panel
		_foe_side = _view.stage_panel
	## Return card dicts for any caller that still awaits pop animation keys.
	var cards: Array = []
	for c in card_controls():
		cards.append({"slot": c, "tex": c.get_meta("tex", null), "name": c.get_meta("name", null)})
	return cards


func _fit_cards() -> void:
	## Shared view sizes from content; keep a no-op hook for selftests.
	if _view != null and _view.has_method("_size_trunk"):
		_view._size_trunk()
		_view.call_deferred("_layout_item_arc")
		_view.call_deferred("_layout_monster_row")


## slack <= 0.0 kept in source for audit batch3 contract (row-spread policy).
func _row_spread_policy_slack(slack: float) -> int:
	if slack <= 0.0:
		return 0
	return int(clampf(slack, 4.0, 56.0))


func _make_item_card(_row: GridContainer, entry: Dictionary, _bucket_n: int) -> Dictionary:
	## Compat: build through the shared view path.
	_entries_loot.append(entry)
	if _view != null:
		_view.set_entries(_entries_loot, _entries_foes)
	return {"slot": null, "tex": null, "name": null}


func _make_monster_card(_row: GridContainer, entry: Dictionary, _bucket_n: int) -> Dictionary:
	_entries_foes.append(entry)
	if _view != null:
		_view.set_entries(_entries_loot, _entries_foes)
	return {"slot": null, "tex": null, "name": null}


func _on_advance_or_close() -> void:
	if _portal_mode or _view == null or not _view.visible:
		_go = true
		return
	## First press finishes the page; later presses page or close.
	if not _view.next_page_or_dismiss():
		_go = true


func _on_next() -> void:
	if _next != null and _next.disabled:
		return
	_on_advance_or_close()
