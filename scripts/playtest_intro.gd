extends ColorRect
## First-open playtest talk. Nib's face, Nathan's name. Skip, Back, click anywhere.
## Title beats: living-trophy SubViewport preview (preview_mode) over intro_frame still.

signal finished
signal skipped
signal wants_f2(on: bool)
signal wants_fab(on: bool)

const COPY := preload("res://scripts/player_copy.gd")
const PARCHMENT := preload("res://scripts/ui/parchment_card.gd")
const TITLE_SCENE := preload("res://scenes/ui/title_screen.tscn")
const INTRO_FRAME := preload("res://assets/ui/title/intro/intro_frame.png")

## Wave 1 Batch 4: ~2× landscape talk box with room for a larger Nib bust.
const TALK_W := 980.0
const EDGE := 16.0
const GAP := 20.0
## Framed still — design/visual/SCREEN-title.md §5.
const FRAME_W := 900.0
const FRAME_H := 580.0
const WELL_W := 892.0
const WELL_H := 572.0
const STILL_H := 574.0
## Half-size title preview, nearest-neighbor, centered in the gold frame (Nathan 2026-12-20).
const TITLE_PREVIEW_SCALE := 0.45
const TITLE_PREVIEW_W := 1680.0 * TITLE_PREVIEW_SCALE
const TITLE_PREVIEW_H := 1040.0 * TITLE_PREVIEW_SCALE

var step: int = -1
var sfx
var _arm: float = 0.0
var _frames: Array = []
var _fi: float = 0.0
var _talk: PanelContainer
var _face: TextureRect
var _name
var _body
var _go: Button
var _skip: Button
var _back: Button
var _ring: Panel
var _arrow: Control
var _panel: Control
var _frame: Panel
var _intro_still: TextureRect
## Half-size blit of the live title SubViewport (TextureRect, not stretched container).
var _preview_host: TextureRect
var _preview_viewport: SubViewport
var _title_preview: Control
var _caption: Label
var _beats: Array = []
var _pin_fab: Control
var _pin_send: Control
var _pin_panel: Control
var _bold_re: RegEx


func setup(art, p_sfx = null, fab: Control = null, send_btn: Control = null) -> void:
	sfx = p_sfx
	_pin_fab = fab
	_pin_send = send_btn
	_bold_re = RegEx.new()
	_bold_re.compile("\\*\\*(.+?)\\*\\*")
	process_mode = Node.PROCESS_MODE_ALWAYS
	color = Color("100e0c")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 135
	visible = false
	name = "playtest_intro"
	## Opt-in for key_scan.blocking_root() — welcome is a real modal, not a playfield Control.
	add_to_group("key_modal")
	gui_input.connect(_on_catch)
	if art != null:
		var bust: Texture2D = art.home_tex("nib/nib_bust_f0") if art.has_method("home_tex") else null
		if bust != null:
			_frames = [bust]
			var blink: Texture2D = art.home_tex("nib/nib_bust_blink")
			if blink != null:
				_frames.append(blink)
		if _frames.is_empty() and art.has_method("nib_frames"):
			_frames = art.nib_frames()
	_build_title_panel()
	_build_ring()
	_build_arrow()
	_build_talk()
	set_process(true)


func pin_send(btn: Control) -> void:
	_pin_send = btn


func pin_panel(panel: Control) -> void:
	_pin_panel = panel


func open_intro() -> void:
	_beats = _beats_of()
	step = -1
	visible = true
	move_to_front()
	_advance()


func close_intro() -> void:
	visible = false
	step = -1
	wants_f2.emit(false)
	wants_fab.emit(false)


func showing_fab() -> bool:
	return visible and _tag() == "fab"


func _beats_of() -> Array:
	## Seven beats after Batch 4: drop the redundant "Starting fresh" title beat.
	return [
		{"key": "playtest.intro.01", "fallback": "Hey friends — thanks for playtesting my game, Spinheritance.\nJust a few notes before you jump in."},
		{"key": "playtest.intro.02", "fallback": "First. This game is in early prototype mode. The things I most want to hear from your feedback are about what is fun, what is boring, what is confusing, and what things you think I should add to the game."},
		{"key": "playtest.intro.03", "fallback": "Be honest and picky. I want YOUR take. And have fun: break the game, find cool combos, and dream big with your requests."},
		{"key": "playtest.intro.04", "fallback": "This is the title screen. **New Game** starts a fresh run from here. Your progress saves right here in your browser.", "focus": "title"},
		_note_beat(),
		{"key": "playtest.intro.07_note", "fallback": "Every note you send goes straight to Nathan's desk. Type what you notice while you play — nothing is too small.", "focus": "send"},
		{"key": "playtest.intro.08", "fallback": "Thanks again for playing. If something feels off, open the **Feedback** tab anytime. Enjoy!", "go": "done"},
	]


## Beat that points at Feedback. Phones and tablets cannot right-click or press F2.
func _note_beat() -> Dictionary:
	if touch_first():
		return {"key": "playtest.intro.06_touch", "fallback": "Spot something? Tap **Feedback** and type me a note. It lands straight on Nathan's desk.", "focus": "fab"}
	return {"key": "playtest.intro.06", "fallback": "Spot something? Right-click any monster or item, or press **F2** (or click **Feedback**), and type me a note. It lands straight on Nathan's desk.", "focus": "fab"}


## True on a phone or tablet: a mobile build, or the web build on Android, iOS, or an
## iPad (which reports itself as a Mac with a touch screen). Touch laptops keep the
## mouse words, since they can still right-click.
static func touch_first() -> bool:
	if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		return true
	return OS.has_feature("web_macos") and DisplayServer.is_touchscreen_available()


func _tag() -> String:
	if step < 0 or step >= _beats.size():
		return ""
	return str(_beats[step].get("focus", ""))


func _advance() -> void:
	step += 1
	if step >= _beats.size():
		finished.emit()
		return
	_show()


func _back_step() -> void:
	if step <= 0:
		return
	step -= 2
	if step < -1:
		step = -1
	_advance()


func _show() -> void:
	if _beats.is_empty():
		_beats = _beats_of()
	var b: Dictionary = _beats[step]
	var raw: String = COPY.text(str(b.get("key", "")), str(b.get("fallback", "")))
	var spoken: String = _md_bold(raw)
	_body.clear()
	## B1-07: same keyword/stat paint as cabin Nib talk.
	const UX := preload("res://scripts/ux_style.gd")
	_body.append_text(UX.paint_nib_talk(spoken))
	if sfx and sfx.has_method("speak"):
		sfx.speak(&"nib", raw)
	_name.set_plain(COPY.text("playtest.intro.speaker", "Nathan"))
	var go_kind: String = str(b.get("go", ""))
	_go.text = COPY.text("playtest.intro.done", "Continue") if go_kind == "done" else COPY.text("tutorial.next", "Next")
	_skip.text = COPY.text("tutorial.skip", "Skip")
	_back.text = COPY.text("playtest.intro.back", "Back")
	_skip.visible = true
	_go.visible = true
	_back.visible = step > 0
	_arm = 0.35
	var tag: String = str(b.get("focus", ""))
	var on_title: bool = tag == "title"
	_panel.visible = on_title
	if on_title and _caption != null:
		_caption.text = COPY.text("intro.preview.caption", "Your progress, right on the title screen.")
	wants_fab.emit(tag == "fab")
	wants_f2.emit(tag == "send")
	_talk.reset_size()


func _process(delta: float) -> void:
	if not visible:
		return
	if _arm > 0.0:
		_arm -= delta
	if not _frames.is_empty() and _face != null:
		_fi += delta * 3.0
		_face.texture = _frames[int(_fi) % _frames.size()]
	_place_talk()
	_place_ring()
	_place_arrow()


func _place_talk() -> void:
	var vp: Vector2 = get_viewport_rect().size
	_talk.reset_size()
	var ts: Vector2 = _talk.get_combined_minimum_size()
	ts.x = maxf(ts.x, TALK_W)
	## Keep a landscape feel: prefer a shorter, wider box.
	ts.y = maxf(ts.y, 220.0)
	_talk.size = ts
	var tag: String = _tag()
	if _panel.visible and tag == "title":
		## Preview + caption left; dialog right when both fit. Never cover the caption.
		_panel.reset_size()
		var ms: Vector2 = _panel.get_combined_minimum_size()
		if ms.x < 8.0:
			ms = _panel.size
		_panel.size = ms
		var left_x: float = EDGE + 8.0
		var side_fit: bool = left_x + ms.x + GAP + ts.x <= vp.x - EDGE
		if side_fit:
			var mid_y: float = (vp.y - ms.y) * 0.5
			_panel.position = Vector2(left_x, clampf(mid_y, EDGE, maxf(EDGE, vp.y - ms.y - EDGE)))
			var right_x: float = left_x + ms.x + GAP
			var talk_y: float = (vp.y - ts.y) * 0.5
			_talk.global_position = Vector2(
				clampf(right_x, EDGE, maxf(EDGE, vp.x - ts.x - EDGE)),
				clampf(talk_y, EDGE, maxf(EDGE, vp.y - ts.y - EDGE))
			)
		else:
			## Stack: preview+caption on top, talk under it, both fully on screen.
			var total_h: float = ms.y + GAP + ts.y
			var top_y: float = clampf(
				(vp.y - total_h) * 0.5,
				EDGE,
				maxf(EDGE, vp.y - total_h - EDGE)
			)
			_panel.position = Vector2(left_x, top_y)
			_talk.global_position = Vector2(
				clampf((vp.x - ts.x) * 0.5, EDGE, maxf(EDGE, vp.x - ts.x - EDGE)),
				top_y + ms.y + GAP
			)
		## Last guard: if anything still overlaps the framed preview+caption, shove talk clear.
		var panel_r := Rect2(_panel.global_position, _panel.size).grow(4.0)
		var talk_r := Rect2(_talk.global_position, _talk.size)
		if panel_r.intersects(talk_r):
			var clear_y: float = panel_r.end.y + GAP
			if clear_y + ts.y <= vp.y - EDGE:
				_talk.global_position.y = clear_y
			else:
				_panel.position.y = EDGE
				_talk.global_position.y = minf(EDGE + ms.y + GAP, maxf(EDGE, vp.y - ts.y - EDGE))
		return
	var pos := Vector2((vp.x - ts.x) * 0.5, (vp.y - ts.y) * 0.5)
	var block := Rect2()
	if tag == "send" and _pin_panel != null and is_instance_valid(_pin_panel) and _pin_panel.is_visible_in_tree():
		block = _pin_panel.get_global_rect()
	elif tag == "fab" and _pin_fab != null and is_instance_valid(_pin_fab) and _pin_fab.is_visible_in_tree():
		var centered := Rect2(pos, ts)
		var fab_r: Rect2 = _pin_fab.get_global_rect()
		if centered.grow(GAP).intersects(fab_r):
			block = fab_r
	if block.size.x > 4.0:
		pos = _highest_free(ts, vp, block.grow(GAP))
	pos.x = clampf(pos.x, EDGE, maxf(EDGE, vp.x - ts.x - EDGE))
	pos.y = clampf(pos.y, EDGE, maxf(EDGE, vp.y - ts.y - EDGE))
	_talk.global_position = pos


func _highest_free(ts: Vector2, vp: Vector2, block: Rect2) -> Vector2:
	var x: float = (vp.x - ts.x) * 0.5
	var y: float = EDGE
	var box := Rect2(Vector2(x, y), ts)
	if box.intersects(block):
		var above: float = block.position.y - ts.y
		if above >= EDGE:
			y = above
		else:
			y = block.end.y
	return Vector2(x, y)


func _md_bold(raw: String) -> String:
	if _bold_re == null:
		return raw
	return _bold_re.sub(raw, "[b]$1[/b]", true)


func _place_ring() -> void:
	var tag: String = _tag()
	var target: Control = null
	match tag:
		"title":
			target = _panel
		"fab":
			target = _pin_fab
		"send":
			target = _pin_send
	if target == null or not is_instance_valid(target) or not target.is_visible_in_tree():
		_ring.visible = false
		return
	var r: Rect2 = target.get_global_rect().grow(8.0)
	_ring.visible = true
	_ring.global_position = r.position
	_ring.size = r.size


func _place_arrow() -> void:
	if _arrow == null:
		return
	var tag: String = _tag()
	var target: Control = null
	if tag == "fab":
		target = _pin_fab
	elif tag == "send":
		target = _pin_send
	if target == null or not is_instance_valid(target) or not target.is_visible_in_tree():
		_arrow.visible = false
		return
	var fab_r: Rect2 = target.get_global_rect()
	var tip := fab_r.position + Vector2(fab_r.size.x * 0.5, -6.0)
	_arrow.visible = true
	_arrow.global_position = tip - Vector2(18.0, 52.0)


func _armed() -> bool:
	return _arm <= 0.0


func _on_catch(event: InputEvent) -> void:
	if not _is_advance_click(event):
		return
	_advance()
	accept_event()


func _on_talk_gui(event: InputEvent) -> void:
	if not _is_advance_click(event):
		return
	var hover: Control = get_viewport().gui_get_hovered_control()
	if hover == _go or hover == _skip or hover == _back:
		return
	_advance()
	accept_event()


func _is_advance_click(event: InputEvent) -> bool:
	if not visible or not _armed():
		return false
	## B1-09: wheel never advances intro dialogue.
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			return false
		return mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not mb.double_click
	return false


func _build_title_panel() -> void:
	_panel = VBoxContainer.new()
	_panel.alignment = BoxContainer.ALIGNMENT_CENTER
	_panel.add_theme_constant_override("separation", 10)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)

	_frame = Panel.new()
	_frame.name = "IntroFrame"
	_frame.custom_minimum_size = Vector2(FRAME_W, FRAME_H)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame_sb := StyleBoxFlat.new()
	frame_sb.bg_color = Color("0b0908")
	frame_sb.border_color = Color("8a693e")
	frame_sb.set_border_width_all(4)
	frame_sb.shadow_color = Color("080706")
	frame_sb.shadow_size = 0
	frame_sb.shadow_offset = Vector2(0, 12)
	_frame.add_theme_stylebox_override("panel", frame_sb)
	_panel.add_child(_frame)

	## Painted hall still kept as a fallback cover only. Mockup letterbox is the
	## dark frame fill around the half-size title blit — showing the still in the
	## margins put side chrome (leaf rail / blank bars) beside the preview.
	_intro_still = TextureRect.new()
	_intro_still.name = "IntroStill"
	_intro_still.texture = INTRO_FRAME
	_intro_still.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_intro_still.stretch_mode = TextureRect.STRETCH_SCALE
	_intro_still.texture_filter = TEXTURE_FILTER_NEAREST
	_intro_still.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_still.position = Vector2(0.0, (FRAME_H - STILL_H) * 0.5)
	_intro_still.size = Vector2(FRAME_W, STILL_H)
	_intro_still.visible = false
	_frame.add_child(_intro_still)

	## Full-res title lives in a SubViewport; we blit it through a half-size
	## TextureRect. SubViewportContainer.stretch=true would resize the viewport
	## to 840×520 and crop/blank the menu; scaling a 1680 host blows the VBox.
	_preview_viewport = SubViewport.new()
	_preview_viewport.name = "IntroPreviewViewport"
	_preview_viewport.size = Vector2i(1680, 1040)
	_preview_viewport.transparent_bg = true
	_preview_viewport.handle_input_locally = false
	_preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	## Keep the viewport in-tree (required to render) but out of the panel layout.
	add_child(_preview_viewport)

	var title = TITLE_SCENE.instantiate()
	title.name = "TitlePreview"
	title.preview_mode = true
	title.scale = Vector2.ONE
	_preview_viewport.add_child(title)
	_title_preview = title as Control

	_preview_host = TextureRect.new()
	_preview_host.name = "IntroPreviewHost"
	_preview_host.texture = _preview_viewport.get_texture()
	_preview_host.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_host.stretch_mode = TextureRect.STRETCH_SCALE
	_preview_host.texture_filter = TEXTURE_FILTER_NEAREST
	_preview_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_host.custom_minimum_size = Vector2(TITLE_PREVIEW_W, TITLE_PREVIEW_H)
	_preview_host.size = Vector2(TITLE_PREVIEW_W, TITLE_PREVIEW_H)
	_preview_host.position = Vector2(
		(FRAME_W - TITLE_PREVIEW_W) * 0.5,
		(FRAME_H - TITLE_PREVIEW_H) * 0.5
	)
	_frame.add_child(_preview_host)

	_caption = Label.new()
	_caption.name = "IntroCaption"
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.custom_minimum_size = Vector2(FRAME_W, 0)
	_caption.add_theme_font_size_override("font_size", 22)
	_caption.add_theme_color_override("font_color", Color("f4ede3"))
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.text = COPY.text("intro.preview.caption", "Your progress, right on the title screen.")
	_panel.add_child(_caption)
	_panel.visible = false


func _build_ring() -> void:
	_ring = Panel.new()
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.top_level = true
	_ring.z_index = 149
	var rs := StyleBoxFlat.new()
	rs.bg_color = Color(0, 0, 0, 0)
	rs.border_color = Color("e8c36a")
	rs.set_border_width_all(3)
	rs.set_corner_radius_all(10)
	_ring.add_theme_stylebox_override("panel", rs)
	_ring.visible = false
	add_child(_ring)


func _build_arrow() -> void:
	## Gold chevron pointing at Feedback / note box (Batch 4 B1-14).
	_arrow = Control.new()
	_arrow.name = "IntroFocusArrow"
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.top_level = true
	_arrow.z_index = 151
	_arrow.custom_minimum_size = Vector2(36, 56)
	_arrow.size = Vector2(36, 56)
	_arrow.visible = false
	_arrow.draw.connect(func() -> void:
		var pts := PackedVector2Array([
			Vector2(18, 52),
			Vector2(4, 18),
			Vector2(14, 18),
			Vector2(14, 0),
			Vector2(22, 0),
			Vector2(22, 18),
			Vector2(32, 18),
		])
		_arrow.draw_colored_polygon(pts, Color("e8c36a"))
		_arrow.draw_polyline(pts + PackedVector2Array([pts[0]]), Color("100e0c"), 2.0, true)
	)
	add_child(_arrow)


func _build_talk() -> void:
	_talk = PanelContainer.new()
	_talk.mouse_filter = Control.MOUSE_FILTER_STOP
	_talk.custom_minimum_size = Vector2(TALK_W, 220)
	_talk.top_level = true
	_talk.z_index = 150
	_talk.gui_input.connect(_on_talk_gui)
	## Polish: Nib's intro talk box uses the cabin speech box (dialog_box_9) with ink text.
	var sb := PARCHMENT.paper_style()
	sb.content_margin_left = 48
	sb.content_margin_right = 48
	sb.content_margin_top = 36
	sb.content_margin_bottom = 36
	_talk.add_theme_stylebox_override("panel", sb)
	_talk.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_talk)
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 14)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_talk.add_child(wrap)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(row)
	_face = TextureRect.new()
	## Larger Nib bust on the left (Batch 4 B1-11).
	_face.custom_minimum_size = Vector2(148, 220)
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_face.texture_filter = TEXTURE_FILTER_NEAREST
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not _frames.is_empty():
		_face.texture = _frames[0]
	row.add_child(_face)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	_name = FitLabelBox.make()
	_name.show_frame = false
	_name.padding = 0
	_name.max_font_size = 28
	_name.min_font_size = 18
	_name.font_color = Color("6e4a12")
	_name.custom_minimum_size = Vector2(520, 34)
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_name)
	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.fit_content = true
	_body.scroll_active = false
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_theme_color_override("default_color", Color("3a2414"))
	## Wave 2: fill the Nathan box with larger, crisp type (Nearest texture filter on the panel).
	_body.add_theme_font_size_override("normal_font_size", 28)
	_body.add_theme_font_size_override("bold_font_size", 28)
	_body.add_theme_constant_override("outline_size", 0)
	_body.custom_minimum_size = Vector2(620, 140)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_body)
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_END
	btns.add_theme_constant_override("separation", 16)
	wrap.add_child(btns)
	_skip = _talk_btn(COPY.text("tutorial.skip", "Skip"), func() -> void: skipped.emit())
	_back = _talk_btn(COPY.text("playtest.intro.back", "Back"), func() -> void: _back_step())
	_go = _talk_btn(COPY.text("tutorial.next", "Next"), func() -> void: _advance())
	_go.custom_minimum_size = Vector2(168, 60)
	btns.add_child(_skip)
	btns.add_child(_back)
	btns.add_child(_go)


func _talk_btn(label: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(168, 60)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_color_override("font_color", Color("1c120c"))
	## The game theme turns button words white on hover. On this cream button that hid the
	## label under the mouse, so every state keeps the same dark ink.
	for key in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(key, Color("1c120c"))
	## Wave 2: larger Skip/Next with a clear hover response.
	for state in ["normal", "hover", "pressed", "disabled"]:
		var flat := StyleBoxFlat.new()
		flat.bg_color = Color("f0e6d8") if state != "pressed" else Color("e2d4bc")
		flat.border_color = Color("6e4a12")
		flat.set_border_width_all(2)
		flat.set_corner_radius_all(6)
		flat.content_margin_left = 22
		flat.content_margin_right = 22
		flat.content_margin_top = 12
		flat.content_margin_bottom = 12
		flat.shadow_color = Color(0.06, 0.04, 0.03, 0.28)
		flat.shadow_size = 2
		flat.shadow_offset = Vector2(0, 2)
		if state == "hover":
			flat.bg_color = Color("fff6e8")
			flat.border_color = Color("c49a3c")
			flat.border_width_left = 3
			flat.border_width_right = 3
			flat.border_width_top = 3
			flat.border_width_bottom = 3
			flat.shadow_size = 4
			flat.shadow_offset = Vector2(0, 3)
		b.add_theme_stylebox_override(state, flat)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.mouse_entered.connect(func() -> void:
		b.pivot_offset = b.size * 0.5
		b.scale = Vector2(1.06, 1.06)
	)
	b.mouse_exited.connect(func() -> void:
		b.scale = Vector2.ONE
	)
	b.pressed.connect(cb)
	return b
