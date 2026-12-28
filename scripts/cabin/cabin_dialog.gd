extends Control
## Nib talk box and a small non-blocking bubble. Copy keys only.

signal finished(choice: int)
signal line_advanced(line_index: int)
## Central pointer lifecycle: NibPointer / cabin clear on these.
signal line_changed(line_index: int)
signal closed

const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const TEXT_RESERVE := preload("res://scripts/ui/text_reserve.gd")
const PlaytestUx := preload("res://scripts/playtest_ux.gd")
const COMFORT := preload("res://scripts/comfort.gd")
const PX := 4.0

var cabin
var _box: NinePatchRect
var _shade: ColorRect
var _plate: NinePatchRect
var _plate_lab
var _bust_clip: Control
var _bust: TextureRect
var _text
## B1-07: painted keyword/stat body (icons + paper inks). FitLabelBox stays for measure/fit.
var _body_rtl: RichTextLabel
var _painted: String = ""
var _next: AnimatedSprite2D
var _space_hint: Label
var _space_t: float = 0.0
var _tail: TextureRect
var _choices: HBoxContainer
var _bubble: NinePatchRect
var _bubble_lab
var _bubble_tw: Tween
var _keys: Array = []
var _choice_keys: Array = []
var _line_i: int = 0
var _typing: bool = false
var _full: String = ""
var _shown: int = 0
var _cps: float = 45.0
var _acc: float = 0.0
var _bust_t: float = 0.0
var _bust_i: int = 0
var _blink_t: float = 8.0
var _blink_hold: float = 0.0
var _blinking: bool = false
var _open: bool = false
var _picked: int = -1
var _sfx
var _talk_cb: Callable
var _fallbacks: Dictionary = {}
var _vars: Dictionary = {}
## Small talk block (tutorial-sized), not the full-width cabin dialog bar. Used for post-tutorial wrap if routed here.
var _tutorial_chrome: bool = false
## Wide enough for nib.lesson.new_mark at 14px without ellipsis (was 420 — too tight).
const TUTORIAL_BOX_W := 520.0
const TUTORIAL_BOX_H_MIN := 132.0
const TUTORIAL_BOX_H_MAX := 320.0
const TUTORIAL_BUST := 72.0
## Bust offset inside BustClip: head/shoulders in well; torso exits bottom of mask.
const NIB_BUST_OFFSET := Vector2(-12.0, -36.0)
## When a Nib pointer is live, avoid covering this global rect (+ margin) by docking top.
const POINTER_AVOID_MARGIN := 24.0
## Solid parchment under the 9-slice so wheel labels never read through the talk plate.
const PANEL_FILL := Color("efe6d4")
## In-run / tutorial Nib talk paints on this CanvasLayer so name tags stay underneath.
## Must sit above KeyPlay (215) / SlashLayer (128); PlaytestGoalLayer is 220 — talk wins.
const TALK_CANVAS_LAYER := 230
var _pointer_avoid: Rect2 = Rect2()
var _has_pointer_avoid: bool = false
var _dock_top: bool = false
## Combat lessons: sit the bar above this many pixels from the view bottom (hotbar clearance).
## -1 = default cabin safe. Does not top-dock — keeps a short arrow to the hotbar star.
var _lift_bottom: float = -1.0
## In-run lessons (Nib's coaching in a dungeon): small box at the right side, like the
## tutorial's, so it never covers the wheel or the hand he is talking about.
var _side_dock: bool = false
## Wave 2: narrower + right-shifted cabin bar so standing Nib near Melodeon stays clear.
var _clear_nib: bool = false
## A seat of its own for the bar (the rest room: top left, over the soup pot). Empty = off.
var _corner: Rect2 = Rect2()
const CORNER_FONT := 30
const CORNER_MIN_FONT := 22
var _talk_layer: CanvasLayer
var _panel_fill: ColorRect
## Extra height for the small talk block after measuring the line (side dock / tutorial chrome).
var _small_box_h: float = TUTORIAL_BOX_H_MIN
## True while the close fade is still painting the bar (layer must stay up until then).
var _closing: bool = false


func setup(p_cabin) -> void:
	cabin = p_cabin
	_sfx = p_cabin.sfx if p_cabin else null
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	## Above ability cards (~48) and fly tips; CanvasLayer also lifts past wheel _draw tags.
	z_as_relative = false
	z_index = 200
	visible = false
	_talk_layer = CanvasLayer.new()
	_talk_layer.name = "NibTalkLayer"
	_talk_layer.layer = TALK_CANVAS_LAYER
	## CanvasLayer does NOT inherit Control.visible — start hidden or an empty bar paints
	## across every screen while CabinDialog is idle (PR #853 regression).
	_talk_layer.visible = false
	add_child(_talk_layer)
	_shade = ColorRect.new()
	_shade.name = "DialogShade"
	_shade.color = Color("100e0ce8")
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_talk_layer.add_child(_shade)
	_box = KIT.nine("ui/dialog_box_9.png", Vector2(12, 12))
	## Clicks on the parchment advance the line. The shade behind it must not eat them.
	_box.mouse_filter = Control.MOUSE_FILTER_STOP
	_box.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_box.gui_input.connect(_on_box_gui_input)
	_box.z_as_relative = false
	_box.z_index = 2
	_talk_layer.add_child(_box)
	## Opaque fill under the wood 9-slice (and its children) so gameplay never shows through.
	_panel_fill = ColorRect.new()
	_panel_fill.name = "PanelFill"
	_panel_fill.color = PANEL_FILL
	_panel_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel_fill.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_box.add_child(_panel_fill)
	_box.move_child(_panel_fill, 0)
	_tail = TextureRect.new()
	_tail.name = "SpeechTail"
	_tail.texture = KIT.load_tex("ui/speech_tail.png")
	_tail.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tail.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tail.stretch_mode = TextureRect.STRETCH_KEEP
	_tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tail.size = Vector2(10, 8) * PX
	_tail.visible = _tail.texture != null
	## Tail / nameplate hang on the frame — never steal body width via text_reserve.
	_tail.set_meta("text_reserve_skip", true)
	_box.add_child(_tail)
	_plate = KIT.nine("ui/nameplate_9.png", Vector2(6, 4))
	## B1-05: larger name tag so "Nib" reads clearly.
	_plate.size = Vector2(48, 18) * PX
	_plate.set_meta("text_reserve_skip", true)
	_box.add_child(_plate)
	_plate_lab = KIT.label("tutorial.speaker", 26, KIT.INK)
	_plate_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_plate_lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	## FitLabelBox is a Control host — never set Label.clip_text on it (boot crash).
	_plate_lab.clip_contents = false
	_plate_lab.set_anchors_preset(PRESET_FULL_RECT)
	const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
	GAME_FONTS.dress_title(_plate_lab, 26)
	var plate_inner: Label = _plate_lab.get_node_or_null("Label") as Label
	if plate_inner != null:
		plate_inner.clip_text = false
		GAME_FONTS.dress_title(plate_inner, 26)
	_plate.add_child(_plate_lab)
	## Clip only this well — never clip_contents on _box (nameplate hangs above).
	_bust_clip = Control.new()
	_bust_clip.name = "BustClip"
	_bust_clip.clip_contents = true
	_bust_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_bust_clip)
	_bust = TextureRect.new()
	_bust.name = "NibBust"
	_bust.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bust.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	## B1-05: keep aspect — no vertical stretch / lateral squash.
	_bust.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_bust.size = Vector2(KIT.NIB_BUST_TEX, KIT.NIB_BUST_TEX)
	_bust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bust_clip.add_child(_bust)
	add_to_group("nib_talk")
	_text = KIT.raw_label("", KIT.NIB_TALK_FONT, KIT.INK, true)
	_text.max_lines = 2
	_text.min_font_size = KIT.NIB_TALK_MIN_FONT
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	## Never silently clip Nib's line — grow / shrink font instead.
	_text.clip_contents = false
	## Measure host stays invisible; painted RTL is what the player reads.
	_text.modulate.a = 0.0
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_text)
	_body_rtl = RichTextLabel.new()
	_body_rtl.name = "NibBodyPainted"
	_body_rtl.bbcode_enabled = true
	_body_rtl.meta_underlined = false
	_body_rtl.fit_content = false
	_body_rtl.scroll_active = false
	_body_rtl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_rtl.clip_contents = false
	_body_rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body_rtl.add_theme_color_override("default_color", KIT.INK)
	_body_rtl.add_theme_font_size_override("normal_font_size", KIT.NIB_TALK_FONT)
	_body_rtl.add_theme_font_size_override("bold_font_size", KIT.NIB_TALK_FONT)
	const GAME_FONTS2 := preload("res://scripts/ui/game_fonts.gd")
	GAME_FONTS2.dress_rtl(_body_rtl, KIT.NIB_TALK_FONT)
	_box.add_child(_body_rtl)
	const UX := preload("res://scripts/ux_style.gd")
	UX.wire_def_hover(_body_rtl, null)
	_next = KIT.anim_sprite(["ui/dialog_next_f0.png", "ui/dialog_next_f1.png"], "n", 1000.0 / 300.0, true, Vector2(0, 0))
	## A corner chevron is not an obstacle. text_reserve was cutting the whole line down to 32px and clipping the words.
	_next.set_meta("text_reserve_skip", true)
	_box.add_child(_next)
	_space_hint = Label.new()
	_space_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_space_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_space_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_space_hint.text = KIT.copy_text("tutorial.space_hint")
	if _space_hint.text.strip_edges() == "":
		_space_hint.text = "Press Space to continue."
	_space_hint.add_theme_font_size_override("font_size", 18)
	_space_hint.add_theme_color_override("font_color", Color("fff6df"))
	_space_hint.add_theme_color_override("font_outline_color", Color("100e0c"))
	_space_hint.add_theme_constant_override("outline_size", 6)
	_space_hint.modulate = Color(1, 1, 1, 0)
	_space_hint.z_as_relative = false
	_space_hint.z_index = 9
	_talk_layer.add_child(_space_hint)
	_choices = HBoxContainer.new()
	_choices.add_theme_constant_override("separation", int(12 * PX))
	_choices.visible = false
	_box.add_child(_choices)
	_layout_talk(false)
	_bubble = KIT.nine("ui/dialog_box_9.png", Vector2(KIT.BUBBLE_PATCH_NATIVE, KIT.BUBBLE_PATCH_NATIVE))
	_bubble.visible = false
	_bubble.z_as_relative = false
	_bubble.z_index = 8
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_talk_layer.add_child(_bubble)
	_bubble_lab = KIT.raw_label("", KIT.BUBBLE_FONT, KIT.INK)
	_bubble_lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble.add_child(_bubble_lab)
	## Layout computes bar geometry, then chrome stays hidden until say().
	_box.visible = false
	if _shade:
		_shade.visible = false
	_sync_talk_layer_visible()
	set_process(true)


## CanvasLayer children keep drawing when this Control is hidden. Gate the layer
## (and the bar) so an idle CabinDialog never leaves an empty Nib strip on screen.
func _sync_talk_layer_visible() -> void:
	if _talk_layer == null or not is_instance_valid(_talk_layer):
		return
	var bubble_on: bool = _bubble != null and is_instance_valid(_bubble) and _bubble.visible
	var show_bar: bool = _open or _closing
	var up: bool = is_inside_tree() and visible and show_bar
	_talk_layer.visible = up or bubble_on
	if _box != null and is_instance_valid(_box):
		_box.visible = show_bar
	if _space_hint != null and is_instance_valid(_space_hint) and not show_bar:
		_space_hint.modulate.a = 0.0


func is_open() -> bool:
	return _open


func talk_bar_rect() -> Rect2:
	## Local to this dialog control (rope_exit / haul pointers use .position.y).
	if _box == null:
		return Rect2()
	return Rect2(_box.position, _box.size)


func talk_bar_global_rect() -> Rect2:
	if _box == null:
		return Rect2()
	if is_inside_tree():
		return _box.get_global_rect()
	return Rect2(_box.position, _box.size)


func is_docked_top() -> bool:
	return _dock_top


## Keep the talk bar clear of a pointer target (global rect + margin).
## Docks top when the target centre is in the bottom half, or the bottom bar would overlap.
func set_pointer_avoid(target_global: Rect2, margin: float = POINTER_AVOID_MARGIN) -> void:
	_has_pointer_avoid = true
	_pointer_avoid = target_global.grow(margin)
	_refresh_dock_for_avoid()
	if _open:
		_layout_talk(_choices.visible)


func clear_pointer_avoid() -> void:
	if not _has_pointer_avoid and not _dock_top and _lift_bottom < 0.0:
		return
	_has_pointer_avoid = false
	_pointer_avoid = Rect2()
	_dock_top = false
	if _open:
		_layout_talk(_choices.visible)


## Seat the talk bar just above a global rect (combat hotbar) instead of covering it
## or jumping to the top of the screen.
func set_lift_above_global(target_global: Rect2, gap: float = 16.0) -> void:
	var view := Vector2(KIT.ROOM_W, KIT.ROOM_H)
	if is_inside_tree():
		view = get_viewport_rect().size
	_lift_bottom = maxf(KIT.DIALOG_SAFE_CABIN, view.y - target_global.position.y + gap)
	_dock_top = false
	if _open:
		_layout_talk(_choices.visible)


## Seat the talk as a small box on the right side (tutorial-sized), away from the wheel
## and the hand. Stays on until turned off.
func set_side_dock(on: bool) -> void:
	if _side_dock == on:
		return
	_side_dock = on
	if _open:
		_layout_talk(_choices.visible)


func is_side_docked() -> bool:
	return _side_dock


## Wave 2: push the cabin bar right + narrower so standing Nib near Melodeon stays clear.
func set_clear_nib(on: bool) -> void:
	if _clear_nib == on:
		return
	_clear_nib = on
	if _open:
		_layout_talk(_choices.visible)


## Seat the bar in this rect until told otherwise (Rect2() puts it back).
func set_corner_dock(r: Rect2) -> void:
	_corner = r
	if _open:
		_layout_talk(_choices.visible)


## Which line is up, "" when nobody is talking.
func line_key() -> String:
	return str(_keys[_line_i]) if _open and _line_i >= 0 and _line_i < _keys.size() else ""


func is_typing() -> bool:
	return _open and _typing


func clear_lift_above() -> void:
	if _lift_bottom < 0.0:
		return
	_lift_bottom = -1.0
	if _open:
		_layout_talk(_choices.visible)


func _refresh_dock_for_avoid() -> void:
	_dock_top = false
	## Combat lift-above wins — do not send the bar to the top and draw a line through the wheel.
	if _lift_bottom >= 0.0:
		return
	if not _has_pointer_avoid:
		return
	var view := Vector2(KIT.ROOM_W, KIT.ROOM_H)
	if is_inside_tree():
		view = get_viewport_rect().size
	var bottom_layout: Dictionary = KIT.nib_talk_bar(view, KIT.DIALOG_SAFE_CABIN, false)
	var bottom_bar: Rect2 = bottom_layout["bar"]
	var centre: Vector2 = _pointer_avoid.get_center()
	if centre.y >= view.y * 0.5:
		_dock_top = true
	elif _pointer_avoid.intersects(bottom_bar):
		_dock_top = true


func has_choices() -> bool:
	return _open and _choices.visible


func say(keys: Array, choices: Array = [], vars: Dictionary = {}, fallbacks: Dictionary = {}) -> void:
	_tutorial_chrome = false
	_begin_say(keys, choices, vars, fallbacks)


func say_tutorial(keys: Array, choices: Array = [], vars: Dictionary = {}, fallbacks: Dictionary = {}) -> void:
	## Victory / wrap speech hook: same lines as say(), but tutorial-sized chrome (no full-screen cover).
	_tutorial_chrome = true
	_begin_say(keys, choices, vars, fallbacks)


func _begin_say(keys: Array, choices: Array = [], vars: Dictionary = {}, fallbacks: Dictionary = {}) -> void:
	## Full talk bar replaces any lingering locked/psst tip.
	hide_bubble()
	_keys = keys.duplicate()
	_choice_keys = choices.duplicate()
	_fallbacks = fallbacks.duplicate()
	_vars = vars.duplicate()
	_line_i = 0
	_picked = -1
	_open = true
	_closing = false
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	if _shade:
		## Tutorial chrome: no dimming veil. Standard: stop clicks behind the bar.
		_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE if _tutorial_chrome else Control.MOUSE_FILTER_STOP
		_shade.visible = not _tutorial_chrome
	_choices.visible = false
	_blinking = false
	_blink_hold = 0.0
	_blink_t = randf_range(6.0, 10.0)
	## Re-evaluate top/bottom dock from any live pointer avoid rect.
	_refresh_dock_for_avoid()
	_refresh_gate()
	_layout_talk(choices.size() > 0)
	_box.modulate.a = 0.0
	_shade.modulate.a = 0.0
	_sync_talk_layer_visible()
	if not _tutorial_chrome and _shade:
		var shade_tw := create_tween()
		shade_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		shade_tw.tween_property(_shade, "modulate:a", 1.0, 0.15)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_box, "modulate:a", 1.0, 0.15)
	if _keys.is_empty():
		_text.text = ""
		_text.visible_characters = -1
		_typing = false
		if _choice_keys.size() > 0:
			_show_choices()
		else:
			_close(-1)
		return
	_show_line()


## Non-blocking locked/psst tip. Must never linger over Will / tutorial / other modals.
func hide_bubble() -> void:
	if _bubble_tw != null and is_instance_valid(_bubble_tw):
		_bubble_tw.kill()
	_bubble_tw = null
	if _bubble != null and is_instance_valid(_bubble):
		_bubble.visible = false
		_bubble.modulate.a = 1.0
	_sync_talk_layer_visible()


func bubble_showing() -> bool:
	return _bubble != null and is_instance_valid(_bubble) and _bubble.visible


func say_bubble(key: String, at_native: Vector2 = Vector2(216, 150), vars: Dictionary = {}) -> void:
	## A full talk bar or another modal owns the screen — do not stack a tip over it.
	if _open or _closing or _foreign_modal_open():
		hide_bubble()
		return
	var t: String = KIT.fill_text(key, vars)
	if t == "":
		t = KIT.copy_text(key)
	var sz: Vector2 = KIT.fit_bubble(_bubble, _bubble_lab, t, KIT.BUBBLE_FONT)
	var view := Vector2(KIT.ROOM_W, KIT.ROOM_H)
	if is_inside_tree():
		view = get_viewport_rect().size
	var avoid := Rect2()
	if _open and _box:
		avoid = Rect2(_box.position, _box.size)
	_bubble.position = KIT.place_bubble(sz, at_native * PX, view, avoid)
	_bubble.visible = true
	_bubble.modulate.a = 1.0
	_sync_talk_layer_visible()
	if _bubble_tw:
		_bubble_tw.kill()
	var hold: float = 1.2 + 0.04 * float(t.length())
	_bubble_tw = create_tween()
	_bubble_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_bubble_tw.tween_interval(hold)
	_bubble_tw.tween_property(_bubble, "modulate:a", 0.0, 0.2)
	_bubble_tw.tween_callback(func() -> void:
		_bubble.visible = false
		_sync_talk_layer_visible()
	)
	if key == "nib.prompt":
		KIT.cue(_sfx, &"speech.nib_psst")


## True when some other key_modal (Will, settings, intro, …) is on screen.
func _foreign_modal_open() -> bool:
	if not is_inside_tree():
		return false
	for n in get_tree().get_nodes_in_group("key_modal"):
		if n == null or not is_instance_valid(n) or n == self:
			continue
		if n is Control and (n as Control).is_visible_in_tree():
			return true
	return false


func advance_or_pick() -> void:
	if not _open:
		return
	if _choices.visible:
		if _choices.get_child_count() == 1:
			pick(0)
		return
	advance()


func advance() -> void:
	if not _open:
		return
	if _choices.visible:
		if _choices.get_child_count() == 1:
			pick(0)
		return
	if _typing:
		_shown = _full.length()
		_text.visible_characters = _shown
		if _body_rtl:
			_body_rtl.visible_characters = _shown
		_typing = false
		_next.visible = true
		_sync_inline_icon()
		return
	_line_i += 1
	line_advanced.emit(_line_i)
	line_changed.emit(_line_i)
	## Pointer belongs to one line — clear before the next line or close.
	if cabin != null and cabin.has_method("clear_nib_pointer"):
		cabin.clear_nib_pointer()
	if _line_i >= _keys.size():
		if _choice_keys.size() > 0:
			_show_choices()
			return
		_close(-1)
		return
	_show_line()


func pick(i: int) -> void:
	if not _choices.visible:
		return
	_close(i)


func _layout_talk(with_choices: bool) -> void:
	var view := Vector2(KIT.ROOM_W, KIT.ROOM_H)
	if is_inside_tree():
		view = get_viewport_rect().size
	if _tutorial_chrome:
		_layout_tutorial_talk(view, with_choices)
		return
	if _side_dock:
		_layout_tutorial_talk(view, with_choices, true)
		return
	## Cabin Nib path: forked bar (do not touch shared dialog_bar used by intro stills).
	## Top-dock when a pointer target would sit under the bottom bar.
	_refresh_dock_for_avoid()
	var safe_bot: float = _lift_bottom if _lift_bottom >= 0.0 else KIT.DIALOG_SAFE_CABIN
	var L: Dictionary = KIT.nib_talk_bar(view, safe_bot, _dock_top, _clear_nib)
	var cornered: bool = _corner.has_area()
	if cornered:
		## The frame is thin; the rest is room for words. The top clears the nameplate.
		L["bar"] = _corner
		L["inner"] = Rect2(Vector2(28, 46), _corner.size - Vector2(56, 70))
		L["font"] = CORNER_FONT
		L["min_font"] = CORNER_MIN_FONT
	var bar: Rect2 = L["bar"]
	var inner: Rect2 = L["inner"]
	var well_sz: Vector2 = L["well_sz"]
	var bust_tex: Vector2 = L["bust_tex"]
	var gap: float = float(L["gap"])
	_box.position = bar.position
	_box.size = bar.size
	## Never set clip_contents on _box — nameplate hangs above the wood frame.
	_box.clip_contents = false
	if _panel_fill:
		_panel_fill.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		_panel_fill.visible = true
	_shade.position = Vector2(bar.position.x - 8.0, bar.position.y - 8.0)
	_shade.size = Vector2(bar.size.x + 16.0, bar.size.y + 16.0)
	_plate.position = Vector2(8, -8) * PX
	if _bust_clip:
		_bust_clip.position = inner.position
		_bust_clip.size = well_sz
		_bust_clip.clip_contents = true
	## Cabin well: native bust, aspect locked (B1-05).
	_bust.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_bust.position = NIB_BUST_OFFSET
	_bust.size = bust_tex
	var text_x := inner.position.x + well_sz.x + gap
	var chev := 40.0
	var text_w := inner.size.x - well_sz.x - gap - chev
	## Fill parchment; no always-on choice-height reserve (choices float above).
	var text_h := inner.size.y
	_text.position = Vector2(text_x, inner.position.y)
	_text.size = Vector2(maxf(8.0, text_w), maxf(8.0, text_h))
	_text.max_lines = 5 if cornered else 3
	_text.max_font_size = int(L["font"])
	_text.min_font_size = int(L["min_font"])
	_text.clip_contents = false
	_text.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_text.fit()
	_sync_body_rtl(int(L["font"]))
	## Grow the wood bar when the painted body still overflows (audit screen 12 —
	## Nib line cut mid-word at "and t"). Never invent copy; only fit existing text.
	if not cornered and _body_rtl != null and is_instance_valid(_body_rtl):
		_body_rtl.visible_characters = -1
		var need_h: float = float(_body_rtl.get_content_height()) + 8.0
		if need_h > text_h + 2.0:
			var grow: float = need_h - text_h + 24.0
			var max_h: float = minf(320.0, view.y - safe_bot - KIT.DIALOG_SAFE)
			var new_h: float = minf(bar.size.y + grow, max_h)
			if new_h > bar.size.y + 1.0:
				bar.size.y = new_h
				if not _dock_top:
					bar.position.y = clampf(view.y - safe_bot - bar.size.y, KIT.DIALOG_SAFE, view.y)
				_box.position = bar.position
				_box.size = bar.size
				var patch: float = float(L.get("patch", KIT.DIALOG_PATCH_NATIVE * PX))
				inner = Rect2(Vector2(patch, patch), bar.size - Vector2(patch * 2.0, patch * 2.0))
				well_sz = Vector2(KIT.NIB_WELL_W, minf(KIT.NIB_WELL_H, maxf(PX, inner.size.y)))
				if _bust_clip:
					_bust_clip.position = inner.position
					_bust_clip.size = well_sz
				text_x = inner.position.x + well_sz.x + gap
				text_w = inner.size.x - well_sz.x - gap - chev
				text_h = inner.size.y
				_text.position = Vector2(text_x, inner.position.y)
				_text.size = Vector2(maxf(8.0, text_w), maxf(8.0, text_h))
				_text.fit()
				_sync_body_rtl(int(L["font"]))
	_next.position = Vector2(inner.end.x - 32.0, inner.end.y - 32.0)
	if _space_hint != null:
		var view_sz: Vector2 = get_viewport_rect().size if is_inside_tree() else Vector2(KIT.ROOM_W, KIT.ROOM_H)
		if cornered:
			_space_hint.position = Vector2(bar.position.x, bar.end.y + 8.0)
		elif _dock_top:
			## Sit just under the top-docked bar.
			_space_hint.position = Vector2(24.0, minf(view_sz.y - 44.0, bar.end.y + 8.0))
		else:
			_space_hint.position = Vector2(24.0, maxf(8.0, view_sz.y - 44.0))
		_space_hint.size = Vector2(maxf(120.0, view_sz.x - 48.0), 32.0)
	## Float choice tags above the shortened bar (keeps tags usable without empty parchment).
	var choice_h: float = PlaytestUx.dialog_choice_reserve_px() if with_choices else 0.0
	if _dock_top:
		_choices.position = Vector2(text_x, bar.size.y + 8.0)
	else:
		_choices.position = Vector2(text_x, -choice_h - 8.0)
	_choices.size = Vector2(maxf(8.0, text_w), maxf(8.0, choice_h))
	if _tail and _tail.texture and _bust_clip:
		# Point at BustClip center under the box bottom edge (toward the room).
		_tail.position = Vector2(
			_bust_clip.position.x + well_sz.x * 0.5 - 5.0 * PX,
			bar.size.y - 1.0 * PX
		)
		_tail.visible = true
	TEXT_RESERVE.settle(_box)
	_text.fit()
	_relax_body()
	## Pointer hand must re-seat after the bar moves — never leave it on the dialog edge.
	if cabin != null and cabin.has_method("refresh_nib_pointer_after_dialog"):
		cabin.refresh_nib_pointer_after_dialog()


func _relax_body() -> void:
	## Fit's ellipsis path was keeping the sentence on one line and cutting it,
	## even when the parchment still had room for a second line.
	if _text == null:
		return
	var lab: Label = _text.get_node_or_null("Label") as Label
	if lab == null:
		return
	## Restore the full source after FitLabelBox.plan's ellipsis path.
	if _full.strip_edges() != "":
		lab.text = _full
		## Keep FitLabelBox plain cache in sync without re-entering fit().
		_text.set("_plain", _full)
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.max_lines_visible = maxi(5, int(_text.max_lines))
	lab.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	lab.clip_text = false
	lab.clip_contents = false
	lab.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var floor_px: int = maxi(12, int(_text.min_font_size))
	var guard := 0
	while guard < 24 and lab.get_line_count() > 0 and lab.get_line_height() * float(lab.get_line_count()) > lab.size.y - 6.0:
		var sz := lab.get_theme_font_size("font_size") - 2
		if sz < floor_px:
			break
		lab.add_theme_font_size_override("font_size", sz)
		guard += 1


func _body_overflows() -> bool:
	if _text == null:
		return false
	var lab: Label = _text.get_node_or_null("Label") as Label
	if lab == null or lab.text.strip_edges() == "":
		return false
	if lab.get_line_count() <= 0:
		return false
	if lab.get_line_count() > _text.max_lines:
		return true
	return lab.get_line_height() * float(lab.get_line_count()) > lab.size.y - 4.0


func _measure_small_box_height(view: Vector2, with_choices: bool) -> float:
	## Grow the side/tutorial box until the current line fits at min font (no ellipsis).
	var prompt_h: float = 28.0 if with_choices else 0.0
	var gap: float = 12.0
	var box_w: float = minf(TUTORIAL_BOX_W, maxf(320.0, view.x * 0.40))
	var bust_sz := Vector2(TUTORIAL_BUST, TUTORIAL_BUST)
	var inner_w: float = box_w - 24.0
	var text_w: float = maxf(8.0, inner_w - bust_sz.x - gap)
	var src: String = _full if _full.strip_edges() != "" else str(_text.text if _text else "")
	if src.strip_edges() == "":
		return TUTORIAL_BOX_H_MIN + prompt_h
	var font: Font = FitLabelBox.theme_font(_text)
	var min_px: int = 14
	var needed: Vector2 = FitLabelBox.measure(font, src, min_px, text_w, true)
	var text_h: float = maxf(needed.y + 12.0, float(min_px) * 2.4)
	var box_h: float = text_h + prompt_h + gap + 24.0
	return clampf(box_h, TUTORIAL_BOX_H_MIN + prompt_h, TUTORIAL_BOX_H_MAX + prompt_h)


func _layout_tutorial_talk(view: Vector2, with_choices: bool, side_right: bool = false) -> void:
	## Match tutorial_guide's small talk block: bottom-left, ~420 wide, no full-width cover.
	## side_right: the tutorial's own spot in fights, right edge, a little above middle.
	## Always clamp the wood plate (plus nameplate / Space hint hang) fully on screen.
	var pad: float = 16.0
	var bust_sz := Vector2(TUTORIAL_BUST, TUTORIAL_BUST)
	var prompt_h: float = 28.0 if with_choices else 0.0
	var gap: float = 12.0
	var plate_hang: float = 8.0 * PX ## nameplate sits above the wood frame
	var hint_hang: float = 32.0
	var max_w: float = maxf(240.0, view.x - pad * 2.0)
	var box_w: float = minf(TUTORIAL_BOX_W, minf(max_w, maxf(280.0, view.x * 0.40)))
	_small_box_h = _measure_small_box_height(view, with_choices)
	var box_h: float = minf(_small_box_h, maxf(96.0, view.y - pad * 2.0 - plate_hang - hint_hang))
	_small_box_h = box_h
	var bar := Rect2(pad, maxf(pad + plate_hang, view.y - pad - box_h - 48.0), box_w, box_h)
	if side_right:
		bar.position = Vector2(
			view.x - pad - box_w,
			clampf((view.y - box_h) * 0.28, pad + plate_hang, maxf(pad + plate_hang, view.y - box_h - pad - hint_hang))
		)
	bar = _clamp_talk_bar(bar, view, pad, plate_hang, hint_hang)
	var inner := Rect2(Vector2(12.0, 12.0), bar.size - Vector2(24.0, 24.0))
	_box.position = bar.position
	_box.size = bar.size
	_box.clip_contents = false
	if _panel_fill:
		_panel_fill.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		_panel_fill.visible = true
	if _shade:
		_shade.visible = false
	_plate.position = Vector2(8, -8) * PX
	_plate.size = Vector2(36, 12) * PX
	if _bust_clip:
		_bust_clip.position = inner.position
		_bust_clip.size = bust_sz
		_bust_clip.clip_contents = true
	## 128² bust must scale into the well — STRETCH_KEEP drew native 128 and clipped the face.
	_bust.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bust.position = Vector2.ZERO
	_bust.size = bust_sz
	var text_x := inner.position.x + bust_sz.x + gap
	var text_w := inner.size.x - bust_sz.x - gap
	var text_h := inner.size.y - prompt_h - gap
	_text.position = Vector2(text_x, inner.position.y)
	_text.size = Vector2(maxf(8.0, text_w), maxf(8.0, text_h))
	_text.max_lines = 5
	_text.max_font_size = 20
	_text.min_font_size = 14
	_text.clip_contents = false
	_text.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_text.fit()
	_next.position = Vector2(inner.end.x - 14.0 * PX, inner.end.y - 12.0 * PX)
	if _space_hint != null:
		_space_hint.position = Vector2(bar.position.x, minf(view.y - 40.0, bar.end.y + 4.0))
		_space_hint.size = Vector2(maxf(120.0, bar.size.x), 28.0)
	_choices.position = Vector2(text_x, inner.end.y - prompt_h)
	_choices.size = Vector2(text_w, prompt_h)
	if _tail and _tail.texture:
		var well_x: float = _bust_clip.position.x if _bust_clip else inner.position.x
		_tail.position = Vector2(
			well_x + bust_sz.x * 0.5 - 5.0 * PX,
			bar.size.y - 1.0 * PX
		)
		_tail.visible = true
	TEXT_RESERVE.settle(_box)
	_text.fit()
	_relax_body()
	_sync_body_rtl(14)
	## If settle / fit still overflow, grow once more with the measured height.
	if _body_overflows() and _small_box_h < TUTORIAL_BOX_H_MAX + prompt_h - 0.5:
		_small_box_h = minf(TUTORIAL_BOX_H_MAX + prompt_h, _small_box_h + 36.0)
		## Avoid infinite recursion: only one bump via direct re-measure path.
		box_h = minf(_small_box_h, maxf(96.0, view.y - pad * 2.0 - plate_hang - hint_hang))
		_small_box_h = box_h
		bar.size.y = box_h
		if not side_right:
			bar.position.y = maxf(pad + plate_hang, view.y - pad - box_h - 48.0)
		else:
			bar.position.y = clampf((view.y - box_h) * 0.28, pad + plate_hang, maxf(pad + plate_hang, view.y - box_h - pad - hint_hang))
		bar = _clamp_talk_bar(bar, view, pad, plate_hang, hint_hang)
		_box.position = bar.position
		_box.size = bar.size
		inner = Rect2(Vector2(12.0, 12.0), bar.size - Vector2(24.0, 24.0))
		if _bust_clip:
			_bust_clip.position = inner.position
			_bust_clip.size = bust_sz
		_bust.position = Vector2.ZERO
		_bust.size = bust_sz
		text_x = inner.position.x + bust_sz.x + gap
		text_w = inner.size.x - bust_sz.x - gap
		text_h = inner.size.y - prompt_h - gap
		_text.position = Vector2(text_x, inner.position.y)
		_text.size = Vector2(maxf(8.0, text_w), maxf(8.0, text_h))
		_text.fit()
		_relax_body()
		_sync_body_rtl(14)
		_next.position = Vector2(inner.end.x - 14.0 * PX, inner.end.y - 12.0 * PX)
		_choices.position = Vector2(text_x, inner.end.y - prompt_h)
		_choices.size = Vector2(text_w, prompt_h)
		if _space_hint != null:
			_space_hint.position = Vector2(bar.position.x, minf(view.y - 40.0, bar.end.y + 4.0))
			_space_hint.size = Vector2(maxf(120.0, bar.size.x), 28.0)
	## Final safety: wood + hanging chrome stay inside the viewport.
	bar = _clamp_talk_bar(Rect2(_box.position, _box.size), view, pad, plate_hang, hint_hang)
	_box.position = bar.position
	_box.size = bar.size


## Keep the side/tutorial talk plate fully on screen, including nameplate / Space hint hang.
func _clamp_talk_bar(bar: Rect2, view: Vector2, pad: float, plate_hang: float, hint_hang: float) -> Rect2:
	var out := bar
	out.size.x = minf(out.size.x, maxf(240.0, view.x - pad * 2.0))
	out.size.y = minf(out.size.y, maxf(96.0, view.y - pad * 2.0 - plate_hang - hint_hang))
	out.position.x = clampf(out.position.x, pad, maxf(pad, view.x - pad - out.size.x))
	out.position.y = clampf(out.position.y, pad + plate_hang, maxf(pad + plate_hang, view.y - pad - hint_hang - out.size.y))
	return out


## Inline pictures in Nib's lines: a token in the copy ("[reroll]") becomes a small
## picture sitting inside the sentence. The label keeps a run of no-break spaces where
## the token was, and the picture is laid over that gap.
## Wave 2 Batch C-2: use the good Reroll badge art in Nib inline icons too.
const INLINE_ICONS := {"[reroll]": "res://assets/ui/reroll/reroll_badge.png"}
const INLINE_GAP := "\u00a0\u00a0\u00a0\u00a0\u00a0"
var _inline_icon: TextureRect = null
var _inline_at: int = -1


func _take_inline_icon(line: String) -> String:
	_inline_at = -1
	for token in INLINE_ICONS.keys():
		var at: int = line.find(str(token))
		if at < 0:
			continue
		_inline_at = at
		if _inline_icon == null or not is_instance_valid(_inline_icon):
			_inline_icon = TextureRect.new()
			_inline_icon.name = "InlineIcon"
			_inline_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_inline_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_inline_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_inline_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_inline_icon.texture = load(str(INLINE_ICONS[token])) if ResourceLoader.exists(str(INLINE_ICONS[token])) else null
		return line.replace(str(token), INLINE_GAP)
	return line


func _place_inline_icon() -> void:
	if _inline_icon == null or not is_instance_valid(_inline_icon):
		return
	var lab: Label = _text.get_node_or_null("Label") as Label if _text != null else null
	if _inline_at < 0 or lab == null or _inline_icon.texture == null:
		_inline_icon.visible = false
		return
	if _inline_icon.get_parent() != lab:
		if _inline_icon.get_parent() != null:
			_inline_icon.get_parent().remove_child(_inline_icon)
		lab.add_child(_inline_icon)
	var a: Rect2 = lab.get_character_bounds(_inline_at)
	var b: Rect2 = lab.get_character_bounds(_inline_at + INLINE_GAP.length() - 1)
	if a.size.y < 1.0:
		_inline_icon.visible = false
		return
	var side: float = a.size.y * 1.05
	var mid := Vector2((a.position.x + b.end.x) * 0.5, a.get_center().y)
	_inline_icon.position = mid - Vector2(side, side) * 0.5
	_inline_icon.size = Vector2(side, side)
	_sync_inline_icon()


func _sync_inline_icon() -> void:
	if _inline_icon == null or not is_instance_valid(_inline_icon):
		return
	_inline_icon.visible = _open and _inline_at >= 0 and _inline_icon.texture != null \
			and (not _typing or _shown > _inline_at)


func _show_line() -> void:
	var key: String = str(_keys[_line_i])
	_full = KIT.fill_text(key, _vars)
	if _full.strip_edges() == "" and _fallbacks.has(key):
		_full = str(_fallbacks[key])
	_full = _take_inline_icon(_full)
	_shown = 0
	_acc = 0.0
	_typing = true
	_text.text = _full
	_text.visible_characters = -1
	## Wave 2 Batch C-2: reroll tutorial line reads smaller than the normal Nib bar.
	if key.find("loot_reroll") >= 0 or key.find("reroll") >= 0:
		_text.max_font_size = 16
		_text.min_font_size = 12
		if _body_rtl != null:
			_body_rtl.add_theme_font_size_override("normal_font_size", 16)
			_body_rtl.add_theme_font_size_override("bold_font_size", 16)
	const UX := preload("res://scripts/ux_style.gd")
	_painted = UX.paint_nib_talk(_full)
	_apply_body_rtl(_painted)
	## Side / tutorial chrome: re-layout so the box grows for this line before fitting.
	if _tutorial_chrome or _side_dock:
		_layout_talk(_choices.visible)
	else:
		_text.fit()
		_relax_body()
		_sync_body_rtl(-1)
	_text.visible_characters = 0
	if _body_rtl:
		_body_rtl.visible_characters = 0
	_place_inline_icon.call_deferred()
	_next.visible = false
	_bust.texture = KIT.load_tex("nib/nib_bust_f0.png")
	if _sfx and _sfx.has_method("speak"):
		_sfx.speak(&"nib", _full)
	if cabin and cabin.has_method("nib_talk"):
		cabin.nib_talk(true)


func _apply_body_rtl(bb: String) -> void:
	if _body_rtl == null:
		return
	_body_rtl.clear()
	_body_rtl.append_text(bb if bb != "" else "")


func _sync_body_rtl(font_px: int = -1) -> void:
	if _body_rtl == null or _text == null:
		return
	_body_rtl.position = _text.position
	_body_rtl.size = _text.size
	var px: int = font_px
	if px < 1:
		px = int(_text.get("max_font_size")) if _text.get("max_font_size") != null else KIT.NIB_TALK_FONT
	var lab: Label = _text.get_node_or_null("Label") as Label
	if lab != null:
		px = lab.get_theme_font_size("font_size")
	_body_rtl.add_theme_font_size_override("normal_font_size", px)
	_body_rtl.add_theme_font_size_override("bold_font_size", px)
	_body_rtl.visible_characters = _text.visible_characters


func _show_choices() -> void:
	_layout_talk(true)
	for c in _choices.get_children():
		c.queue_free()
	_choices.visible = true
	for i in _choice_keys.size():
		var b: Button = KIT.choice_tag(str(_choice_keys[i]), Vector2(100, 18))
		b.add_theme_color_override("font_color", Color("1c120c"))
		b.add_theme_color_override("font_hover_color", Color("100e0c"))
		var idx: int = i
		b.set_meta("key_direct", true)
		b.pressed.connect(func() -> void:
			pick(idx)
		)
		_choices.add_child(b)
		b.scale = Vector2(0.8, 0.8)
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_interval(0.06 * float(i))
		tw.tween_property(b, "scale", Vector2.ONE, 0.12)


func talk_bar_anchor() -> Vector2:
	## Default: edge facing the room content (top edge when bottom-docked).
	if _box != null and is_instance_valid(_box):
		var g: Rect2 = _box.get_global_rect()
		if _dock_top:
			return Vector2(g.position.x + g.size.x * 0.55, g.end.y)
		return g.position + Vector2(g.size.x * 0.55, 10.0)
	return Vector2(840, 900)


## Arrow origin on the talk-bar edge nearest the target centre.
func talk_bar_anchor_toward(target_center: Vector2) -> Vector2:
	if _box == null or not is_instance_valid(_box):
		return talk_bar_anchor()
	var g: Rect2 = _box.get_global_rect()
	## Side box: leave from the side that faces the target.
	if _side_dock and (target_center.x < g.position.x or target_center.x > g.end.x):
		var side_x: float = g.position.x if target_center.x < g.position.x else g.end.x
		return Vector2(side_x, clampf(target_center.y, g.position.y + 24.0, g.end.y - 24.0))
	var x: float = clampf(target_center.x, g.position.x + 24.0, g.end.x - 24.0)
	if target_center.y < g.get_center().y:
		return Vector2(x, g.position.y)
	return Vector2(x, g.end.y)


func dismiss() -> void:
	hide_bubble()
	if not _open and not visible:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_closing = false
		## Wave 2 Batch C-2: always clear the dim veil (undim bug after Nib closes).
		_undim_shade()
		_sync_talk_layer_visible()
		return
	var was_open: bool = _open
	_open = false
	_closing = false
	_typing = false
	_tutorial_chrome = false
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choices.visible = false
	## Emit closed immediately so a follow-up line can show a new pointer
	## without the fade tween wiping it.
	if cabin != null and cabin.has_method("clear_nib_pointer"):
		cabin.clear_nib_pointer()
	clear_pointer_avoid()
	clear_lift_above()
	closed.emit()
	## Unblock awaiters of `finished` (run lessons, coaches) when defeat / other
	## screens force-dismiss mid-line.
	if was_open:
		finished.emit(-1)
	_undim_shade()
	if cabin and cabin.has_method("nib_talk"):
		cabin.nib_talk(false)
	_sync_talk_layer_visible()
	_refresh_gate()


func _close(choice: int) -> void:
	_open = false
	_inline_at = -1
	_sync_inline_icon()
	_closing = true
	_typing = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_refresh_gate()
	## Clear + closed now (not after the fade) so the next say/pointer is safe.
	if cabin != null and cabin.has_method("clear_nib_pointer"):
		cabin.clear_nib_pointer()
	clear_pointer_avoid()
	clear_lift_above()
	closed.emit()
	if cabin and cabin.has_method("nib_talk"):
		cabin.nib_talk(false)
	_sync_talk_layer_visible()
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_box, "modulate:a", 0.0, 0.1)
	if _shade and _shade.visible:
		tw.parallel().tween_property(_shade, "modulate:a", 0.0, 0.1)
	tw.tween_callback(func() -> void:
		_tutorial_chrome = false
		_closing = false
		_undim_shade()
		visible = false
		_choices.visible = false
		_sync_talk_layer_visible()
		finished.emit(choice)
	)


## Wave 2 Batch C-2: restore full brightness whenever Nib talk ends.
func _undim_shade() -> void:
	if _shade == null or not is_instance_valid(_shade):
		return
	_shade.visible = false
	_shade.modulate.a = 0.0
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP


func _process(delta: float) -> void:
	## CanvasLayer 230 paints above cabin Will / settings — drop tips the moment a modal opens.
	if bubble_showing() and (_open or _closing or _foreign_modal_open()):
		hide_bubble()
	if _open and _typing:
		_acc += delta * COMFORT.talk_cps_for(self, _cps)
		while _acc >= 1.0 and _shown < _full.length():
			_acc -= 1.0
			_shown += 1
		_text.visible_characters = _shown
		if _body_rtl:
			_body_rtl.visible_characters = _shown
		if _shown >= _full.length():
			_typing = false
			_next.visible = true
		_sync_inline_icon()
		if not _typing:
			if _next.sprite_frames:
				_next.play("n")
		_bust_t += delta
		if _bust_t >= 0.09:
			_bust_t = 0.0
			_bust_i = (_bust_i + 1) % 3
			_bust.texture = KIT.load_tex("nib/nib_bust_f%d.png" % _bust_i)
		_blink_t = randf_range(6.0, 10.0)
		_blinking = false
	elif _blinking:
		_blink_hold -= delta
		if _blink_hold <= 0.0:
			_blinking = false
			_bust.texture = KIT.load_tex("nib/nib_bust_f0.png")
	elif _open:
		_blink_t -= delta
		if _blink_t <= 0.0:
			_bust.texture = KIT.load_tex("nib/nib_bust_blink.png")
			_blinking = true
			_blink_hold = 0.12
			_blink_t = randf_range(6.0, 10.0)
	_space_t += delta
	if _space_hint != null:
		var waiting_space: bool = _open and not _typing and _next.visible and not _choices.visible
		var pulse: float = 0.72 + 0.28 * absf(sin(_space_t * 4.5)) if waiting_space else 0.0
		_space_hint.modulate.a = move_toward(_space_hint.modulate.a, pulse, delta / 0.28)


func _refresh_gate() -> void:
	if cabin and cabin.has_method("_apply_gate"):
		cabin._apply_gate()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		## Parent Control.hide() does not hide CanvasLayer children — re-gate here.
		_sync_talk_layer_visible()
	if what == NOTIFICATION_RESIZED and _open:
		_layout_talk(_choices.visible)


func _progress_event(event: InputEvent) -> bool:
	if not _open:
		return false
	if PlaytestUx.feedback_open(get_tree()):
		return false
	## B1-09: mouse wheel never advances dialogue — only Click or Space/Enter.
	if event is InputEventMouseButton:
		var mb0 := event as InputEventMouseButton
		if mb0.button_index == MOUSE_BUTTON_WHEEL_UP or mb0.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			return false
	var key_ok: bool = false
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.physical_keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			key_ok = true
	var click_ok: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if key_ok or click_ok:
		advance_or_pick()
		return true
	if event.is_action_pressed("ui_left") and _choices.visible and _choices.get_child_count() > 0:
		(_choices.get_child(0) as Button).grab_focus()
		return true
	if event.is_action_pressed("ui_right") and _choices.visible and _choices.get_child_count() > 1:
		(_choices.get_child(1) as Button).grab_focus()
		return true
	return false


func _on_box_gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	## B1-09: ignore wheel on the parchment.
	if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_box.accept_event()
		return
	if not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if _progress_event(event):
		_box.accept_event()


func _gui_input(event: InputEvent) -> void:
	if _progress_event(event):
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if _progress_event(event):
		get_viewport().set_input_as_handled()
