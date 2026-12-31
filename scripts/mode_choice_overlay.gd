extends Control
class_name ModeChoiceOverlay
## Anchored Tabletop Choice Tray (Visual Picker Option A, compacted Dec 25 2026).
## Slim dark-oak + brass tray pinned above the active hotbar seat (Net / Knife / Magnet)
## with a brass caret pointing at that slot. Header = icon + item name only.
## Rows = boxed 1/2/3 keycap + concise choice label. Every chooser uses the stacked
## `rows` layout (no side-by-side knife tray). No rarity plaque, no prompt,
## no pip dots, no instructional sublines. Theme/StyleBox + Labels + TextureRect +
## Tweens only. Not ItemCard clones. Copy and choice mechanics are owned by Main.

const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const Tray := preload("res://scripts/ui/choice_tray_chrome.gd")

signal option_picked(opt: Dictionary)
signal cancelled

const COL_BADGE_THROW := Color("C41E1E")
const COL_BADGE_KEEP := Color("2F9E5B")

const PANEL_W_ROWS := 236.0
const TARGET_ROW := Vector2(220.0, 34.0)
const PAD := 8.0
const CARET_H := 10.0
const ANCHOR_GAP := 6.0
const VIEW_MARGIN := 8.0

var _scrim: ColorRect
var _panel_host: Control
var _panel: PanelContainer
var _caret: TextureRect
var _body: VBoxContainer
var _head_icon: TextureRect
var _title: Label
var _targets_host: Control
var _options: Array = []
## Always stacked rows (Knife / Net / Magnet share one tray structure).
var _layout: String = "rows"
var _icon_tex: Texture2D
var _anchor_global: Rect2 = Rect2()
## Kept for call-site / selftest stability; pin-above-card ignores FreeSpace seats.
var prefer_left: bool = false
var prefer_near_anchor: bool = true
var placed_left: bool = false
var _avoid_rects: Array = []
var _hand_rect: Rect2 = Rect2()
var _wheel_hub: Vector2 = Vector2.ZERO
var _wheel_rim: float = 0.0
var _appear_tw: Tween
var _target_panels: Array = []
var _badge_throw: Texture2D
var _badge_keep: Texture2D
var _caret_tex: Texture2D
## Wheel rect snapshot for selftests — choice tray must never resize the wheel.
var last_wheel_hub: Vector2 = Vector2.ZERO
var last_wheel_rim: float = 0.0
## JuiceUi.reduce_motion_enabled walks parents for this flag (headless selftests set it).
var reduce_motion: bool = false


func _ready() -> void:
	## Absolute z so this beats TakeArc (MoveBox is z 20 on Main). A relative
	## z loses that fight, and the click falls through onto Take.
	z_as_relative = false
	z_index = 80
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process_unhandled_input(true)
	gui_input.connect(_on_scrim_input)
	visible = false
	## Opt-in for key_scan.blocking_root() — Knife / mode choice panel owns the keyboard.
	add_to_group("key_modal")
	_badge_throw = _make_badge_tex(COL_BADGE_THROW, "throw")
	_badge_keep = _make_badge_tex(COL_BADGE_KEEP, "keep")
	_caret_tex = Tray.make_brass_caret_tex()
	_build_chrome()


func clear() -> void:
	visible = false
	_options.clear()
	if _appear_tw != null:
		_appear_tw.kill()
		_appear_tw = null
	if _targets_host != null:
		for c in _targets_host.get_children():
			_targets_host.remove_child(c)
			c.queue_free()
	if _panel_host != null:
		_panel_host.modulate = Color.WHITE
		_panel_host.scale = Vector2.ONE


## `layout` kept for call-site stability; every tray uses stacked `rows`.
## `rows`: [{ "label": String, "opt": Dictionary, "badge": "throw"|"keep"|"", ... }, ...]
## Pin above the starter card (hand row stays clear). May overlap combat log,
## monster callout, and the wheel's lower rim. Hub Spin/Take/Resolve stay locked
## while this panel is open, so overlapping them is fine.
## `prompt` / `tier` / `avoid_disks` kept for call-site stability.
func show_choice(
	title: String,
	_prompt: String,
	_layout_arg: String,
	rows: Array,
	icon: Texture2D,
	starter_global: Rect2,
	avoid_rects: Array = [],
	_avoid_disks: Array = [],
	hand: Rect2 = Rect2(),
	wheel_hub: Vector2 = Vector2.ZERO,
	wheel_rim: float = 0.0,
	_tier: int = 1
) -> void:
	if not is_inside_tree():
		return
	_layout = "rows"
	_icon_tex = icon
	_anchor_global = starter_global
	_avoid_rects = avoid_rects.duplicate()
	_hand_rect = hand
	_wheel_hub = wheel_hub
	_wheel_rim = wheel_rim
	last_wheel_hub = wheel_hub
	last_wheel_rim = wheel_rim
	_options.clear()
	for row_v in rows:
		if typeof(row_v) == TYPE_DICTIONARY:
			_options.append(row_v)
	if _options.is_empty():
		clear()
		return
	_ensure_built()
	_title.text = title
	Tray.dress_item_title(_title)
	if _head_icon != null:
		_head_icon.texture = _icon_tex
	_rebuild_targets()
	_fill_viewport()
	_place_over_starter()
	visible = true
	_pulse_in()


func _fill_viewport() -> void:
	var vp := get_viewport_rect().size
	if vp.x < 8.0 or vp.y < 8.0:
		return
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = vp
	if _scrim != null:
		_scrim.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_scrim.position = Vector2.ZERO
		_scrim.size = vp


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		if key.keycode == KEY_ESCAPE:
			_emit_cancel()
			get_viewport().set_input_as_handled()
			return
		var idx := -1
		if key.keycode == KEY_1 or key.keycode == KEY_KP_1:
			idx = 0
		elif key.keycode == KEY_2 or key.keycode == KEY_KP_2:
			idx = 1
		elif key.keycode == KEY_3 or key.keycode == KEY_KP_3:
			idx = 2
		if idx >= 0 and idx < _options.size():
			_pick_index(idx)
			get_viewport().set_input_as_handled()


func _build_chrome() -> void:
	_scrim = ColorRect.new()
	_scrim.name = "Scrim"
	_scrim.color = Tray.SCRIM
	_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scrim.gui_input.connect(_on_scrim_input)
	add_child(_scrim)

	_panel_host = Control.new()
	_panel_host.name = "PanelHost"
	_panel_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel_host.pivot_offset = Vector2(PANEL_W_ROWS * 0.5, 40.0)
	add_child(_panel_host)

	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", Tray.tray_panel_style())
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel_host.add_child(_panel)

	_body = VBoxContainer.new()
	_body.name = "Body"
	_body.add_theme_constant_override("separation", 4)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_body)

	## Slim header: small item icon + Crimson Pro name only.
	var head := HBoxContainer.new()
	head.name = "Head"
	head.add_theme_constant_override("separation", 6)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(head)

	var icon_tile := PanelContainer.new()
	icon_tile.name = "HeadIconTile"
	icon_tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_tile.custom_minimum_size = Vector2(Tray.ICON_HEAD, Tray.ICON_HEAD)
	icon_tile.add_theme_stylebox_override("panel", Tray.icon_tile_style())
	head.add_child(icon_tile)

	_head_icon = TextureRect.new()
	_head_icon.name = "HeadIcon"
	_head_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_head_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_head_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_head_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_head_icon.offset_left = 3.0
	_head_icon.offset_top = 3.0
	_head_icon.offset_right = -3.0
	_head_icon.offset_bottom = -3.0
	icon_tile.add_child(_head_icon)

	_title = Label.new()
	_title.name = "Title"
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Tray.dress_item_title(_title)
	head.add_child(_title)

	_targets_host = Control.new()
	_targets_host.name = "Targets"
	_targets_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_targets_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(_targets_host)

	_caret = TextureRect.new()
	_caret.name = "Caret"
	_caret.texture = _caret_tex
	_caret.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_caret.stretch_mode = TextureRect.STRETCH_KEEP
	_caret.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_caret.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caret.custom_minimum_size = Vector2(18.0, CARET_H)
	_panel_host.add_child(_caret)


func _ensure_built() -> void:
	if _scrim == null:
		_build_chrome()


func _rebuild_targets() -> void:
	_target_panels.clear()
	for c in _targets_host.get_children():
		_targets_host.remove_child(c)
		c.queue_free()
	var col := VBoxContainer.new()
	col.name = "RowStack"
	col.add_theme_constant_override("separation", 4)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var n: int = _options.size()
	_targets_host.custom_minimum_size = Vector2(
		PANEL_W_ROWS - PAD * 2.0,
		TARGET_ROW.y * float(n) + 4.0 * float(maxi(n - 1, 0))
	)
	_targets_host.add_child(col)
	for i2 in n:
		col.add_child(_make_row_target(i2, _options[i2]))
	for child2 in col.get_children():
		_target_panels.append(child2)


func _wire_row_hover(panel: PanelContainer, index: int) -> void:
	var normal := Tray.row_style("normal")
	var hot := Tray.row_style("hover")
	panel.add_theme_stylebox_override("panel", normal)
	panel.mouse_entered.connect(func() -> void:
		panel.add_theme_stylebox_override("panel", hot)
		JuiceUi.punch_scale(self, panel, 1.03, 0.05, 0.07, 1.0)
	)
	panel.mouse_exited.connect(func() -> void:
		panel.add_theme_stylebox_override("panel", normal)
	)
	panel.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			panel.accept_event()
			_pick_index(index)
	)


func _make_row_target(index: int, row: Dictionary) -> Control:
	var panel := PanelContainer.new()
	panel.name = "RowTarget%d" % index
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	panel.custom_minimum_size = TARGET_ROW
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wire_row_hover(panel, index)

	var host := Control.new()
	host.name = "TargetHost"
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(host)

	var row_box := HBoxContainer.new()
	row_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row_box.add_theme_constant_override("separation", 8)
	row_box.alignment = BoxContainer.ALIGNMENT_CENTER
	row_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(row_box)

	row_box.add_child(_make_keycap(index + 1))

	var lab := Label.new()
	lab.text = str(row.get("label", "?"))
	lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Tray.dress_row_label(lab)
	row_box.add_child(lab)

	return panel


func _make_keycap(n: int) -> Control:
	## Bold boxed 1 / 2 / 3 keycap badge leading the choice row.
	var chip := PanelContainer.new()
	chip.name = "Keycap"
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.custom_minimum_size = Tray.KEYCAP
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_theme_stylebox_override("panel", Tray.keycap_style())
	var lab := Label.new()
	lab.text = str(n)
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Tray.dress_keycap(lab)
	chip.add_child(lab)
	return chip


func _place_over_starter() -> void:
	if _panel_host == null:
		return
	var panel_w: float = PANEL_W_ROWS
	## Force a layout pass so size is known before anchoring.
	_panel.reset_size()
	var panel_h: float = _panel.get_combined_minimum_size().y
	if panel_h < 48.0:
		panel_h = _targets_host.custom_minimum_size.y + 40.0
	var vp := get_viewport_rect().size
	## Host includes the brass caret under the oak tray.
	var host_sz := Vector2(panel_w, panel_h + CARET_H)
	var margin: float = VIEW_MARGIN
	## Pin directly above the starter card, centered on it.
	var at := Vector2(
		_anchor_global.get_center().x - host_sz.x * 0.5,
		_anchor_global.position.y - host_sz.y - ANCHOR_GAP
	)
	## Hand row is the only hard avoid — keep the tray's bottom above it.
	var hand: Rect2 = _hand_rect
	if hand.size.x < 8.0:
		for block_v in _avoid_rects:
			if typeof(block_v) == TYPE_RECT2 and (block_v as Rect2).size.x >= 8.0:
				hand = block_v
				break
	if hand.size.x >= 8.0:
		at.y = mini(at.y, hand.position.y - host_sz.y - ANCHOR_GAP)
	## Clamp inside the viewport; left/right cards slide the tray sideways.
	at.x = clampf(at.x, margin, maxf(margin, vp.x - host_sz.x - margin))
	at.y = clampf(at.y, margin, maxf(margin, vp.y - host_sz.y - margin))
	## After clamp, if we still cover the hand, push up again when there is room.
	if hand.size.x >= 8.0:
		var tray := Rect2(at, host_sz)
		if tray.intersects(hand):
			var clear_y: float = hand.position.y - host_sz.y - ANCHOR_GAP
			if clear_y >= margin:
				at.y = clear_y
	placed_left = false
	_panel_host.position = at
	_panel_host.size = host_sz
	_panel.position = Vector2.ZERO
	_panel.size = Vector2(panel_w, panel_h)
	_panel_host.pivot_offset = Vector2(panel_w * 0.5, panel_h)
	## Brass caret aims at the starter seat along the tray bottom.
	var starter_mid_x: float = _anchor_global.get_center().x
	var caret_x: float = clampf(starter_mid_x - at.x - 9.0, 4.0, maxf(4.0, panel_w - 22.0))
	_caret.position = Vector2(caret_x, panel_h - 1.0)
	_caret.size = Vector2(18.0, CARET_H)
	_caret.visible = true


## True when the oak tray (throw / nick / net rows) owns this click.
## Hotbar canvas hit-test must not steal these; the starter seat under the
## caret is still fair game for cancel.
func hits_choice_panel(global_pos: Vector2) -> bool:
	if not visible:
		return false
	if _panel != null and _panel.is_inside_tree() and _panel.get_global_rect().has_point(global_pos):
		return true
	if _targets_host != null and _targets_host.is_inside_tree() and _targets_host.get_global_rect().has_point(global_pos):
		return true
	return false


func _pulse_out() -> Tween:
	if _panel_host == null:
		return null
	if JuiceUi.reduce_motion_enabled(self):
		return null
	var tw := JuiceUi.pulse_out(self, _panel_host, 0.10)
	if tw != null and _scrim != null:
		tw.parallel().tween_property(_scrim, "modulate:a", 0.0, 0.10)
	if tw != null:
		tw.tween_callback(func() -> void:
			visible = false
			if _panel_host:
				_panel_host.modulate = Color.WHITE
				_panel_host.scale = Vector2.ONE
			if _scrim:
				_scrim.modulate = Color.WHITE
		)
	return tw


func _pulse_in() -> void:
	if _panel_host == null:
		return
	if _appear_tw != null:
		_appear_tw.kill()
	_panel_host.modulate = Color(1, 1, 1, 0)
	_panel_host.scale = Vector2(0.94, 0.94)
	_appear_tw = JuiceUi.process_tween(self)
	_appear_tw.set_parallel(true)
	_appear_tw.tween_property(_panel_host, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_appear_tw.tween_property(_panel_host, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _scrim != null:
		_scrim.modulate = Color(1, 1, 1, 0)
		_appear_tw.tween_property(_scrim, "modulate:a", 1.0, 0.12)
	if not JuiceUi.reduce_motion_enabled(self):
		for i in _target_panels.size():
			var p: CanvasItem = _target_panels[i] as CanvasItem
			if p == null or not is_instance_valid(p):
				continue
			p.modulate.a = 0.0
			p.scale = Vector2(0.94, 0.94)
			if p is Control:
				(p as Control).pivot_offset = (p as Control).size * 0.5
			## Delay lives on the Tweener, not Tween (Godot 4: Tween has no set_delay).
			var delay := 0.05 * float(i)
			var row_tw := JuiceUi.process_tween(self)
			row_tw.set_parallel(true)
			row_tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			row_tw.tween_property(p, "modulate:a", 1.0, 0.14).set_delay(delay)
			row_tw.tween_property(p, "scale", Vector2.ONE, 0.16).set_delay(delay)


func _on_scrim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		## Clicks on the starter seat (visible through scrim) still cancel — same as X.
		_emit_cancel()
		accept_event()


func _pick_index(index: int) -> void:
	if index < 0 or index >= _options.size():
		return
	var row: Dictionary = _options[index]
	var opt: Dictionary = row.get("opt", {}) if typeof(row.get("opt", {})) == TYPE_DICTIONARY else {}
	if index < _target_panels.size():
		var panel: CanvasItem = _target_panels[index] as CanvasItem
		if panel != null and is_instance_valid(panel):
			JuiceUi.punch_scale(self, panel, 1.04, 0.05, 0.07, 1.0)
	var tw := _pulse_out()
	if tw != null:
		await JuiceUi.await_tween(self, tw)
	else:
		visible = false
	option_picked.emit(opt)


func _emit_cancel() -> void:
	var tw := _pulse_out()
	if tw != null:
		await JuiceUi.await_tween(self, tw)
	else:
		visible = false
	cancelled.emit()


func _make_badge_tex(fill: Color, kind: String) -> Texture2D:
	var s := 20
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx := (s - 1) * 0.5
	var cy := (s - 1) * 0.5
	var r := 8.5
	for y in s:
		for x in s:
			var dx := float(x) - cx
			var dy := float(y) - cy
			if dx * dx + dy * dy <= r * r:
				img.set_pixel(x, y, fill)
	## Glyph in white.
	if kind == "throw":
		for i in 3:
			var yy := 6 + i * 3
			for xx in range(5, 15):
				if yy >= 0 and yy < s:
					img.set_pixel(xx, yy, Color.WHITE)
					if yy + 1 < s:
						img.set_pixel(xx, yy + 1, Color.WHITE)
	else:
		for yy in range(5, 14):
			img.set_pixel(6, yy, Color.WHITE)
			img.set_pixel(7, yy, Color.WHITE)
		for xx in range(6, 14):
			img.set_pixel(xx, 5, Color.WHITE)
			img.set_pixel(xx, 6, Color.WHITE)
		for yy2 in range(5, 11):
			img.set_pixel(13, yy2, Color.WHITE)
			img.set_pixel(14, yy2, Color.WHITE)
		img.set_pixel(12, 10, Color.WHITE)
		img.set_pixel(11, 11, Color.WHITE)
		img.set_pixel(10, 12, Color.WHITE)
		img.set_pixel(15, 10, Color.WHITE)
		img.set_pixel(16, 11, Color.WHITE)
	return ImageTexture.create_from_image(img)
