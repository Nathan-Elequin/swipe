extends Control
## Road-to-cabin wrapper: approach (A1) → ambush (A2) → Yes/Skip overlay (O1).
## No Nib portrait or VO. Copy keys: road.caption.* / road.overlay.*.
## Storybook Framed Vista caption chrome matches the opening cutscene.

signal choice_made(chose_tutorial: bool)

const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const COPY := preload("res://scripts/player_copy.gd")
const Storybook := preload("res://scripts/ui/storybook_chrome.gd")
const GameFonts := preload("res://scripts/ui/game_fonts.gd")
const PX := 4.0
const SHAKE_S := 0.55
## Auto-advance holds (~40% slower than the original 1.6 / 1.2 / 1.4). Click / Space still skips immediately.
const CAPTION_HOLD_SCALE := 1.4
const CAPTION_HOLD := 1.6 * CAPTION_HOLD_SCALE
const CAPTION_HOLD_A2_1 := 1.2 * CAPTION_HOLD_SCALE
const CAPTION_HOLD_A2_2 := 1.4 * CAPTION_HOLD_SCALE

var cabin
var _black: ColorRect
var _frame: TextureRect
var _panel: TextureRect
var _sprites: TextureRect
var _bar: Control
var _caption
## Parchment backing for the Yes/Skip question so road art / enemy labels never bleed through.
var _title_panel: NinePatchRect
var _title: Label
var _yes: FitButton
var _no: FitButton
var _busy: bool = false
var _built: bool = false
var _shake: Tween
var _waiting_choice: bool = false
var _choice: int = -1
var _caption_skip: bool = false


func setup(p_cabin) -> void:
	cabin = p_cabin
	## Hide before anchors so NOTIFICATION_RESIZED cannot call _layout before _build.
	visible = false
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()


func is_open() -> bool:
	return visible


func arm_cover() -> void:
	## Solid black only — call the frame after intro p3 so cabin/title never flash.
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_black.modulate.a = 1.0
	_set_overlay_ui(false)
	_set_caption("")
	_bar.visible = false
	if _panel:
		_panel.visible = false
	if _frame:
		_frame.visible = false


func play_and_ask() -> bool:
	## Returns true if Yes (start tutorial), false if Skip.
	if _busy:
		return false
	_busy = true
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	## Keep solid black under the framed art so cabin chrome never shows through
	## (Nathan: cabin must be fully gone during approach / ambush / overlay).
	_black.modulate.a = 1.0
	if _frame:
		_frame.visible = true
	if _panel:
		_panel.visible = true
	_bar.visible = true
	_set_overlay_ui(false)
	_show_approach()
	## Silence cabin beds/loops; intro bed may still be playing until ambush combat.
	if cabin and cabin.has_method("silence_for_road"):
		cabin.silence_for_road()
	await _caption_beat("road.caption.A1.1", CAPTION_HOLD)
	await _play_ambush()
	await _caption_beat("road.caption.A2.1", CAPTION_HOLD_A2_1)
	await _caption_beat("road.caption.A2.2", CAPTION_HOLD_A2_2)
	var yes: bool = await _ask_overlay()
	_busy = false
	## Leave solid black up; home_cabin / main hide cabin then abort this cover.
	choice_made.emit(yes)
	return yes


func abort() -> void:
	if _shake and is_instance_valid(_shake):
		_shake.kill()
	_shake = null
	_busy = false
	_waiting_choice = false
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _build() -> void:
	if _built:
		return
	_built = true
	_black = ColorRect.new()
	_black.color = Color("100e0c")
	_black.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)
	var matte := PanelContainer.new()
	matte.name = "StoryMatte"
	matte.add_theme_stylebox_override("panel", Storybook.matte_style())
	matte.position = Vector2(Storybook.MATTE_INSET, Storybook.MATTE_INSET)
	matte.size = Vector2(
		KIT.ROOM_W - Storybook.MATTE_INSET * 2.0,
		KIT.ROOM_H - Storybook.MATTE_INSET * 2.0
	)
	matte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(matte)
	_frame = KIT.tex_rect("cutscenes/panel_frame.png", KIT.STORY_FRAME_NATIVE, Vector2(336, 196), 4)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.modulate = Color(1.05, 0.98, 0.88, 1.0)
	add_child(_frame)
	_panel = TextureRect.new()
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_panel.stretch_mode = TextureRect.STRETCH_KEEP
	_panel.position = KIT.story_panel_pos()
	_panel.size = Vector2(320, 180) * PX
	_panel.pivot_offset = _panel.size * 0.5
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.z_index = 1
	add_child(_panel)
	_sprites = TextureRect.new()
	_sprites.name = "RoadSprites"
	_sprites.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprites.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprites.stretch_mode = TextureRect.STRETCH_KEEP
	_sprites.position = Vector2.ZERO
	_sprites.size = _panel.size
	_sprites.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sprites.z_index = 1
	_sprites.visible = false
	_panel.add_child(_sprites)
	_bar = Control.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.z_index = 6
	add_child(_bar)
	var bar_bg := Panel.new()
	bar_bg.name = "DialogPanel"
	bar_bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bg.add_theme_stylebox_override("panel", Storybook.caption_bar_style())
	_bar.add_child(bar_bg)
	_caption = KIT.raw_label("", KIT.DIALOG_FONT, Storybook.CAPTION_CREAM, true)
	_caption.max_lines = 3
	_caption.min_font_size = 16
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.clip_contents = true
	GameFonts.dress_body(_caption, KIT.DIALOG_FONT, false)
	_caption.add_theme_color_override("font_color", Storybook.CAPTION_CREAM)
	_caption.add_theme_constant_override("outline_size", 3)
	_caption.add_theme_color_override("font_outline_color", Color("100e0c"))
	_bar.add_child(_caption)
	## Opaque parchment panel behind the choice question (Cause 6 — no bare text over busy art).
	_title_panel = KIT.nine("ui/dialog_box_9.png", Vector2(KIT.BUBBLE_PATCH_NATIVE, KIT.BUBBLE_PATCH_NATIVE))
	_title_panel.name = "ChoicePromptPanel"
	_title_panel.z_index = 7
	_title_panel.visible = false
	_title_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title_panel)
	_title = Label.new()
	_title.name = "ChoicePrompt"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 36)
	_title.add_theme_color_override("font_color", KIT.INK)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_panel.add_child(_title)
	_yes = KIT.plank(Rect2(520, 560, 280, 72), 8, true)
	_yes.text = COPY.text("road.overlay.yes", "Yes")
	_yes.visible = false
	_yes.pressed.connect(func() -> void: _pick(0))
	_yes.set_meta("key_direct", true)
	add_child(_yes)
	_no = KIT.plank(Rect2(880, 560, 280, 72), 8, false)
	_no.text = COPY.text("road.overlay.no", "Skip")
	_no.visible = false
	_no.pressed.connect(func() -> void: _pick(1))
	_no.set_meta("key_direct", true)
	add_child(_no)
	_layout()


func _layout() -> void:
	if not _built or _bar == null or _caption == null or _yes == null or _no == null:
		return
	var view := Vector2(KIT.ROOM_W, KIT.ROOM_H)
	if is_inside_tree():
		view = get_viewport_rect().size
	var L: Dictionary = KIT.story_bar(view)
	var bar: Rect2 = L["bar"]
	_bar.position = bar.position
	_bar.size = bar.size
	var inner: Rect2 = L["inner"]
	_caption.position = inner.position
	_caption.size = inner.size
	_caption.fit()
	_layout_choice_prompt(view)
	_yes.position = Vector2(view.x * 0.5 - 300.0, view.y * 0.52)
	_no.position = Vector2(view.x * 0.5 + 20.0, view.y * 0.52)


## Size the parchment panel so it fully encloses the choice label, then center it.
func _layout_choice_prompt(view: Vector2) -> void:
	if _title_panel == null or _title == null:
		return
	var pad: float = KIT.BUBBLE_PATCH_NATIVE * PX
	## Extra air so Label line metrics never poke past the nine-slice rim.
	var air := Vector2(36.0, 32.0)
	var max_inner_w: float = maxf(120.0, view.x * 0.7 - pad * 2.0 - air.x)
	var font: Font = _title.get_theme_font("font")
	if font == null:
		font = ThemeDB.fallback_font
	var font_px: int = _title.get_theme_font_size("font_size")
	var src: String = _title.text
	var text_sz: Vector2 = font.get_multiline_string_size(
		src, HORIZONTAL_ALIGNMENT_CENTER, max_inner_w, font_px
	) if src != "" else Vector2(max_inner_w * 0.5, float(font_px) * 1.2)
	## Prefer the Label's own minimum height once it has a size assigned.
	var inner_w: float = clampf(text_sz.x + 16.0, 48.0, max_inner_w)
	var inner_h: float = maxf(float(font_px) * 1.4, text_sz.y + 12.0)
	_title.size = Vector2(inner_w, inner_h)
	## Grow to the Label's reported minimum so wrap / ascent never overflow the panel.
	var need: Vector2 = _title.get_minimum_size()
	inner_w = maxf(inner_w, need.x)
	inner_h = maxf(inner_h, need.y)
	_title.size = Vector2(inner_w, inner_h)
	_title_panel.size = Vector2(inner_w + pad * 2.0 + air.x, inner_h + pad * 2.0 + air.y)
	_title.position = Vector2(pad + air.x * 0.5, pad + air.y * 0.5)
	_title_panel.position = Vector2(
		view.x * 0.5 - _title_panel.size.x * 0.5,
		view.y * 0.38 - _title_panel.size.y * 0.5
	)


## True when the parchment panel is showing and fully covers the prompt label bounds.
func choice_prompt_panel_covers_label() -> bool:
	if _title_panel == null or _title == null:
		return false
	if not _title_panel.visible or not _title.visible:
		return false
	if _title_panel.modulate.a < 0.95:
		return false
	var panel_r: Rect2 = _title_panel.get_global_rect()
	var label_r: Rect2 = _title.get_global_rect()
	if panel_r.size.x < 4.0 or label_r.size.x < 4.0:
		return false
	## Grow panel check slightly — encloses is exclusive on the far edge in some builds.
	var padded := Rect2(panel_r.position - Vector2(0.5, 0.5), panel_r.size + Vector2(1.0, 1.0))
	return padded.encloses(label_r)


func choice_prompt_panel() -> NinePatchRect:
	return _title_panel


func choice_prompt_label() -> Label:
	return _title


func _set_sprite_overlay(_key: String) -> void:
	## Direction A road art already includes Sprout and the monsters.
	if _sprites == null:
		return
	_sprites.texture = null
	_sprites.visible = false


func _show_approach() -> void:
	## Approach: assets/dungeon/home/cutscenes/intro_p4.png (Direction A / road_approach_A).
	_panel.texture = KIT.load_tex("cutscenes/intro_p4.png")
	_set_sprite_overlay("")
	_panel.position = KIT.story_panel_pos()
	_set_caption("")


func _play_ambush() -> void:
	## Ambush: assets/dungeon/home/cutscenes/intro_ambush.png (Direction A / road_ambush_A).
	_panel.texture = KIT.load_tex("cutscenes/intro_ambush.png")
	_set_sprite_overlay("")
	if cabin and cabin.sfx:
		if cabin.sfx.has_method("play_event"):
			cabin.sfx.play_event(&"sting.intro")
		elif cabin.sfx.has_method("play"):
			cabin.sfx.play("scratch", -8.0)
		if cabin.sfx.has_method("set_combat_music"):
			cabin.sfx.set_combat_music(true)
	var base: Vector2 = KIT.story_panel_pos()
	_panel.position = base
	if _shake and is_instance_valid(_shake):
		_shake.kill()
	_shake = create_tween()
	_shake.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	var steps := 8
	for i in steps:
		var ox: float = (1.0 if i % 2 == 0 else -1.0) * (6.0 - float(i) * 0.5) * PX
		_shake.tween_property(_panel, "position", base + Vector2(ox, 0.0), SHAKE_S / float(steps))
	_shake.tween_property(_panel, "position", base, 0.08)
	await _shake.finished
	_shake = null


func _ask_overlay() -> bool:
	_set_caption("")
	_bar.visible = false
	_title.text = COPY.text("road.overlay.title", "Go through the tutorial with Nib?")
	_yes.text = COPY.text("road.overlay.yes", "Yes")
	_no.text = COPY.text("road.overlay.no", "Skip")
	_set_overlay_ui(true)
	_layout()
	_waiting_choice = true
	_choice = -1
	while _choice < 0 and visible:
		await get_tree().process_frame
	_waiting_choice = false
	_set_overlay_ui(false)
	_bar.visible = true
	return _choice == 0


func _pick(n: int) -> void:
	if not _waiting_choice:
		return
	if cabin and cabin.sfx and cabin.sfx.has_method("play"):
		cabin.sfx.play("click", -12.0)
	_choice = n


func _set_overlay_ui(on: bool) -> void:
	if _title_panel:
		_title_panel.visible = on
	if _title:
		_title.visible = on
	_yes.visible = on
	_no.visible = on


func _set_caption(key: String) -> void:
	var t: String = COPY.text(key, "") if key != "" else ""
	if t == "" and key != "":
		t = KIT.copy_text(key)
	_caption.text = COPY.apply_names(t) if t != "" else ""
	_caption.visible_characters = -1
	_caption.fit()


func _caption_beat(key: String, hold: float) -> void:
	_set_caption(key)
	_bar.visible = true
	_layout()
	_caption_skip = false
	var left: float = hold
	while left > 0.0 and visible and not _caption_skip:
		await get_tree().process_frame
		left -= get_process_delta_time()
	_caption_skip = false


func _request_caption_skip() -> void:
	if _waiting_choice or not visible or not _bar.visible:
		return
	_caption_skip = true


func _gui_input(event: InputEvent) -> void:
	if _caption_advance_event(event):
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if _caption_advance_event(event):
		get_viewport().set_input_as_handled()


func _caption_advance_event(event: InputEvent) -> bool:
	if _waiting_choice or not visible or not _busy:
		return false
	if not _bar.visible:
		return false
	var key_ok: bool = event.is_action_pressed("ui_accept")
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.physical_keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			key_ok = true
	var click_ok: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if key_ok or click_ok:
		_request_caption_skip()
		return true
	return false


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and visible:
		_layout()
