extends ColorRect
## First-open playtest talk. Nib's face, Nathan's name. Skip, Back, click anywhere.
## Title beats: living-trophy SubViewport preview (preview_mode) over intro_frame still.
## Visual Picker Option A (locked Dec 24 2026): Wide Hearthside Dialogue Banner —
## dark-oak + gilt/brass frame, linen strip across the lower vista, portrait left
## facing the dialogue, Nunito body / Crimson Pro speaker accent. Progression,
## copy, skip/advance, save flags, and cabin handoff are unchanged.

signal finished
signal skipped
signal wants_f2(on: bool)
signal wants_fab(on: bool)

const COPY := preload("res://scripts/player_copy.gd")
const HEARTH := preload("res://scripts/ui/hearthside_chrome.gd")
const TITLE_SCENE := preload("res://scenes/ui/title_screen.tscn")
const INTRO_FRAME := preload("res://assets/ui/title/intro/intro_frame.png")

## Option A: wide lower banner (hearthside_chrome). Legacy TALK_W kept as alias for selftests.
const TALK_W := HEARTH.BANNER_W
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
## Inner linen dialogue strip (oak frame wraps this).
var _linen: PanelContainer
var _face: TextureRect
var _portrait_well: PanelContainer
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
	color = HEARTH.GROUND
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
	if _talk != null and is_instance_valid(_talk):
		_talk.visible = true
	move_to_front()
	_advance()


func close_intro() -> void:
	visible = false
	step = -1
	## top_level HearthsideBanner must hide explicitly so it cannot cover the goal picker
	## (Dec 24 audit screen 13 — Nib banner over Pick tags).
	if _talk != null and is_instance_valid(_talk):
		_talk.visible = false
	if _ring != null and is_instance_valid(_ring):
		_ring.visible = false
	if _arrow != null and is_instance_valid(_arrow):
		_arrow.visible = false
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
	## Option A: wide hearthside banner docked across the lower vista.
	var vp: Vector2 = get_viewport_rect().size
	var banner := HEARTH.banner_rect(vp)
	_talk.reset_size()
	var ts: Vector2 = _talk.get_combined_minimum_size()
	ts.x = maxf(ts.x, banner.size.x)
	ts.y = maxf(ts.y, HEARTH.BANNER_H)
	## Grow for multi-line dialogue so the last line is never sliced (batch 3).
	if _body != null and is_instance_valid(_body):
		var body_need: float = float(_body.get_content_height()) + 96.0
		ts.y = maxf(ts.y, body_need)
	## Cap height so the banner stays a strip, not a full modal card.
	ts.y = minf(ts.y, maxf(HEARTH.BANNER_H + 48.0, vp.y * 0.42))
	_talk.size = ts
	var tag: String = _tag()
	var pos := Vector2(
		clampf(banner.position.x, EDGE, maxf(EDGE, vp.x - ts.x - EDGE)),
		clampf(banner.position.y, EDGE, maxf(EDGE, vp.y - ts.y - EDGE))
	)
	if _panel.visible and tag == "title":
		## Title preview sits above the lower banner — never side-by-side overlap.
		_panel.reset_size()
		var ms: Vector2 = _panel.get_combined_minimum_size()
		if ms.x < 8.0:
			ms = _panel.size
		_panel.size = ms
		var left_x: float = clampf((vp.x - ms.x) * 0.5, EDGE, maxf(EDGE, vp.x - ms.x - EDGE))
		var above_banner: float = pos.y - GAP - ms.y
		var top_y: float = clampf(above_banner, EDGE, maxf(EDGE, vp.y - ms.y - EDGE))
		## Prefer a little air under the top edge when the stack is short.
		if above_banner > EDGE + 24.0:
			top_y = clampf(EDGE + 36.0, EDGE, above_banner)
		_panel.position = Vector2(left_x, top_y)
		## Last guard: if preview still intersects the banner, shove preview up.
		var panel_r := Rect2(_panel.global_position, _panel.size).grow(4.0)
		var talk_r := Rect2(pos, ts)
		if panel_r.intersects(talk_r):
			_panel.position.y = EDGE
			pos.y = minf(EDGE + ms.y + GAP, maxf(EDGE, vp.y - ts.y - EDGE))
		_talk.global_position = pos
		return
	var block := Rect2()
	if tag == "send" and _pin_panel != null and is_instance_valid(_pin_panel) and _pin_panel.is_visible_in_tree():
		block = _pin_panel.get_global_rect()
	elif tag == "fab" and _pin_fab != null and is_instance_valid(_pin_fab) and _pin_fab.is_visible_in_tree():
		var fab_r: Rect2 = _pin_fab.get_global_rect()
		if Rect2(pos, ts).grow(GAP).intersects(fab_r):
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
	const GameFonts := preload("res://scripts/ui/game_fonts.gd")
	GameFonts.dress_body(_caption, 22, true)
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
	## Option A — Wide Hearthside Dialogue Banner: oak+gilt outer, linen inner,
	## portrait well left (Nib faces right toward the text), dialogue + buttons right.
	_talk = PanelContainer.new()
	_talk.name = "HearthsideBanner"
	_talk.mouse_filter = Control.MOUSE_FILTER_STOP
	_talk.custom_minimum_size = Vector2(HEARTH.BANNER_W, HEARTH.BANNER_H)
	_talk.top_level = true
	_talk.z_index = 150
	_talk.gui_input.connect(_on_talk_gui)
	_talk.add_theme_stylebox_override("panel", HEARTH.banner_style())
	_talk.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_talk)

	_linen = PanelContainer.new()
	_linen.name = "LinenStrip"
	_linen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_linen.add_theme_stylebox_override("panel", HEARTH.linen_style())
	_linen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_linen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_talk.add_child(_linen)

	var row := HBoxContainer.new()
	row.name = "BannerRow"
	row.add_theme_constant_override("separation", 22)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_linen.add_child(row)

	_portrait_well = PanelContainer.new()
	_portrait_well.name = "PortraitWell"
	_portrait_well.custom_minimum_size = HEARTH.PORTRAIT_WELL
	_portrait_well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_well.add_theme_stylebox_override("panel", HEARTH.portrait_well_style())
	row.add_child(_portrait_well)

	_face = TextureRect.new()
	_face.name = "NibPortrait"
	_face.custom_minimum_size = HEARTH.PORTRAIT_FACE
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_face.texture_filter = TEXTURE_FILTER_NEAREST
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	## CRITICAL: Nib's art faces left by default — flip so he looks right at the dialogue.
	_face.flip_h = true
	if not _frames.is_empty():
		_face.texture = _frames[0]
	_portrait_well.add_child(_face)

	var col := VBoxContainer.new()
	col.name = "DialogueCol"
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)

	_name = FitLabelBox.make()
	_name.name = "SpeakerName"
	_name.show_frame = false
	_name.padding = 0
	_name.max_font_size = HEARTH.SPEAKER_FONT_PX
	_name.min_font_size = 18
	_name.font_color = HEARTH.SPEAKER_INK
	_name.custom_minimum_size = Vector2(640, 36)
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	## Crimson Pro Bold speaker accent only (Nunito everywhere else).
	HEARTH.dress_speaker(_name, HEARTH.SPEAKER_FONT_PX)
	col.add_child(_name)

	_body = RichTextLabel.new()
	_body.name = "DialogueBody"
	_body.bbcode_enabled = true
	_body.fit_content = true
	_body.scroll_active = false
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.custom_minimum_size = Vector2(900, 110)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	HEARTH.dress_body(_body, HEARTH.BODY_FONT_PX)
	col.add_child(_body)

	var btns := HBoxContainer.new()
	btns.name = "BannerButtons"
	btns.alignment = BoxContainer.ALIGNMENT_END
	btns.add_theme_constant_override("separation", 16)
	col.add_child(btns)
	_skip = _talk_btn(COPY.text("tutorial.skip", "Skip"), func() -> void: skipped.emit())
	_back = _talk_btn(COPY.text("playtest.intro.back", "Back"), func() -> void: _back_step())
	_go = _talk_btn(COPY.text("tutorial.next", "Next"), func() -> void: _advance())
	btns.add_child(_skip)
	btns.add_child(_back)
	btns.add_child(_go)


func _talk_btn(label: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = HEARTH.BTN_SIZE
	HEARTH.dress_banner_button(b, HEARTH.BTN_FONT_PX)
	b.mouse_entered.connect(func() -> void:
		b.pivot_offset = b.size * 0.5
		b.scale = Vector2(1.04, 1.04)
	)
	b.mouse_exited.connect(func() -> void:
		b.scale = Vector2.ONE
	)
	b.pressed.connect(cb)
	return b
