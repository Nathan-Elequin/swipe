extends Control
## Intro and ending player. Key-ring panel uses the same frame. Copy keys only.
## Storybook Framed Vista (Visual Picker Option A): matching gilt matte / parchment
## caption chrome + Nunito captions. Triggers and panel order unchanged.

signal finished(skipped: bool)

const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const TEXT_RESERVE := preload("res://scripts/ui/text_reserve.gd")
const HOLD_SKIP := preload("res://scripts/ui/hold_skip.gd")
const Storybook := preload("res://scripts/ui/storybook_chrome.gd")
const GameFonts := preload("res://scripts/ui/game_fonts.gd")
const PX := 4.0
const CPS := 40.0
const COMFORT := preload("res://scripts/comfort.gd")
const FADE_S := 0.35
## Skipping fades to black with the one shared screen fade.
const SKIP_FADE_S := preload("res://scripts/fx/screen_fade.gd").SECONDS

var cabin
var playing: bool = false
var replay: bool = false
var skippable: bool = true
var kind: String = ""
var panel_index: int = 0
## First-run Brand New: leave solid black up so cabin never flashes before road_frame.
var _hold_black_for_road: bool = false

var _black: ColorRect
var _frame: TextureRect
var _panel_a: TextureRect
var _panel_b: TextureRect
var _sprites_a: TextureRect
var _sprites_b: TextureRect
var _fx: Control
var _rain: AnimatedSprite2D
var _drip: ColorRect
var _caption
var _bust: TextureRect
var _deed
## Intro will panel: live title + signature on the painted scroll (copy keys will.title / will.sign).
var _will_title
var _will_sign
var _skip: Button
var _autoplay: Button
## Hold Space, Enter, the mouse or a finger to skip the whole scene (ring under Skip).
var _hold_skip
var _next
var _bar: Control
var _bar_bg: Panel
var _glints: Array = []
var _panels: Array = []
var _line_i: int = 0
var _full: String = ""
var _shown: int = 0
var _typing: bool = false
var _acc: float = 0.0
var _hold: float = 0.0
var _elapsed: float = 0.0
var _web_wait: bool = false
var _audio_started: bool = false
var _busy_fade: bool = false
var _drip_t: float = 0.0
var _bust_t: float = 0.0
var _knock_done: bool = false
var _stamp_done: bool = false
var _motion: Tween
var _built: bool = false
var _held: bool = false
## Optional looping panel frames (PixelLab candle / wax-seal loops). Empty = the still.
var _panel_anim: Array = []
var _panel_anim_t: float = 0.0
var _next_blink: float = 0.0
const PANEL_ANIM_FPS := 8.0


func setup(p_cabin) -> void:
	cabin = p_cabin
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 8
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()


func is_playing() -> bool:
	return playing


func play(p_kind: String, opts: Dictionary = {}) -> void:
	kind = p_kind
	replay = bool(opts.get("replay", false))
	## CA-A: first-run intro hands off to road_frame — keep black so cabin stays gone.
	_hold_black_for_road = p_kind == "intro" and bool(opts.get("road_frame", false))
	skippable = kind != "keyring" and kind != "arrive" and kind != "lantern_quest"
	playing = true
	visible = true
	if _frame:
		_frame.visible = true
	if _panel_a:
		_panel_a.visible = true
	if _panel_b:
		_panel_b.visible = true
	if _bar:
		_bar.visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_audio_started = false
	_busy_fade = false
	# Itch already consumed a click to launch the iframe; waiting again hid
	# captions and made the first in-game click skip the still instead of reading it.
	_web_wait = false
	_panels = _make_panels(kind, opts)
	panel_index = 0
	_skip.visible = skippable
	_sync_autoplay_btn()
	if _hold_skip != null:
		if skippable:
			_hold_skip.arm()
		else:
			_hold_skip.disarm()
	_black.modulate.a = 1.0
	_panel_b.modulate.a = 0.0
	_start_audio()
	_show_panel(0, true)
	set_process(true)


func request_advance() -> void:
	_advance()


func skip() -> void:
	if not playing or _busy_fade:
		return
	if not skippable:
		_advance()
		return
	_busy_fade = true
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_black, "modulate:a", 1.0, SKIP_FADE_S)
	tw.tween_callback(func() -> void:
		_finish(true)
	)


func set_held(on: bool) -> void:
	_held = on
	## Paused (the pause menu is up): a held click there must not skip the scene.
	if _hold_skip != null:
		if on:
			_hold_skip.disarm()
		elif playing and skippable:
			_hold_skip.arm()
	set_process(playing and not _held)
	if _motion:
		if on:
			_motion.pause()
		else:
			_motion.play()


func abort() -> void:
	if not playing:
		return
	if _motion:
		_motion.kill()
		_motion = null
	_held = false
	_finish(true)


func _build() -> void:
	if _built:
		return
	_built = true
	_black = ColorRect.new()
	_black.color = Color("100e0c")
	_black.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)
	## Warm storybook matte behind the existing panel_frame art (matching title chrome).
	var matte := PanelContainer.new()
	matte.name = "StoryMatte"
	matte.add_theme_stylebox_override("panel", Storybook.matte_style())
	matte.position = Vector2(Storybook.MATTE_INSET, Storybook.MATTE_INSET)
	matte.size = Vector2(
		KIT.ROOM_W - Storybook.MATTE_INSET * 2.0,
		KIT.ROOM_H - Storybook.MATTE_INSET * 2.0
	)
	matte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	matte.z_index = 0
	add_child(matte)
	_frame = KIT.tex_rect("cutscenes/panel_frame.png", KIT.STORY_FRAME_NATIVE, Vector2(336, 196), 4)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	## Gilt lip via modulate so the shipped frame art picks up storybook warmth.
	_frame.modulate = Color(1.05, 0.98, 0.88, 1.0)
	add_child(_frame)
	_panel_a = TextureRect.new()
	_panel_a.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel_a.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_panel_a.stretch_mode = TextureRect.STRETCH_KEEP
	_panel_a.position = KIT.story_panel_pos()
	_panel_a.size = Vector2(320, 180) * PX
	_panel_a.pivot_offset = _panel_a.size * 0.5
	_panel_a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel_a.z_index = 1
	add_child(_panel_a)
	_sprites_a = _make_sprite_overlay()
	_panel_a.add_child(_sprites_a)
	_panel_b = _panel_a.duplicate() as TextureRect
	_panel_b.modulate.a = 0.0
	_panel_b.z_index = 2
	add_child(_panel_b)
	_sprites_b = _panel_b.get_child(0) as TextureRect
	if _sprites_b == null:
		_sprites_b = _make_sprite_overlay()
		_panel_b.add_child(_sprites_b)
	# Native scroll coords from cutscenes/intro_p3.png (320x180 at 4x): title above the double rule, name on the signature rule.
	_will_title = KIT.fit_label("will.title", Rect2(KIT.pt(108, 22), KIT.pt(132, 28)), 34, 18, 2, KIT.INK, HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_BOTTOM, 0)
	_will_title.visible = false
	_panel_a.add_child(_will_title)
	## Wave 2: sit just above the painted signature underline (was y 136, which sat on/through the line).
	_will_sign = KIT.fit_label("will.sign", Rect2(KIT.pt(110, 128), KIT.pt(80, 11)), 28, 16, 1, KIT.INK, HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_BOTTOM, 0)
	_will_sign.visible = false
	_panel_a.add_child(_will_sign)
	_fx = Control.new()
	_fx.name = "CutsceneFx"
	_fx.position = _panel_a.position
	_fx.size = _panel_a.size
	_fx.clip_contents = true
	_fx.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.z_index = 3
	_fx.z_as_relative = true
	_fx.set_meta("fx", true)
	add_child(_fx)
	_rain = KIT.anim_sprite(
		["cutscenes/rain_f0.png", "cutscenes/rain_f1.png", "cutscenes/rain_f2.png"],
		"r", 1000.0 / 90.0, true, Vector2.ZERO
	)
	_rain.visible = false
	_track_fx(_rain)
	_fx.add_child(_rain)
	_drip = ColorRect.new()
	_drip.color = Color("8cbc48")
	_drip.size = Vector2(2, 8)
	_drip.visible = false
	_drip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_track_fx(_drip)
	_fx.add_child(_drip)
	_bar = Control.new()
	_bar.name = "DialogBar"
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.clip_contents = true
	_bar.z_index = 6
	add_child(_bar)
	_bar_bg = Panel.new()
	_bar_bg.name = "DialogPanel"
	_bar_bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	## Storybook Framed Vista: gilt parchment caption plate (matching title chrome).
	_bar_bg.add_theme_stylebox_override("panel", Storybook.caption_bar_style())
	_bar.add_child(_bar_bg)
	_bust = TextureRect.new()
	_bust.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bust.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bust.stretch_mode = TextureRect.STRETCH_KEEP
	_bust.size = Vector2(32, 32) * PX
	_bust.visible = false
	_bust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(_bust)
	## Nunito captions, cream on dark gilt plate, clipped — zero overflow into the frame.
	_caption = RichTextLabel.new()
	_caption.name = "Caption"
	_caption.bbcode_enabled = true
	_caption.fit_content = false
	_caption.scroll_active = false
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Storybook.dress_caption(_caption, KIT.DIALOG_FONT)
	_bar.add_child(_caption)
	## Floating Space prompt (existing tutorial.space_hint). Blink alone is not enough.
	_next = KIT.label("tutorial.space_hint", 22, Color("fff6df"))
	_next.max_lines = 1
	_next.min_font_size = 16
	_next.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_next.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_next.visible = false
	GameFonts.dress_body(_next, 22, true)
	_bar.add_child(_next)
	_layout_dialog()
	_deed = KIT.label("ending.deed", 34, KIT.INK)
	_deed.position = KIT.story_panel_pos() + Vector2(0, 20)
	_deed.size = Vector2(1280, 48)
	_deed.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_deed.visible = false
	_deed.z_index = 6
	add_child(_deed)
	_skip = Button.new()
	_skip.text = KIT.copy_text("intro.skip")
	_skip.size = KIT.pt(28, 14)
	_skip.position = Vector2(KIT.ROOM_W - 40.0 - _skip.size.x, KIT.STORY_CHROME_TOP)
	_skip.z_index = 7
	_skip.mouse_filter = Control.MOUSE_FILTER_STOP
	Storybook.dress_parchment_button(_skip, 18)
	_skip.pressed.connect(skip)
	add_child(_skip)
	_autoplay = Button.new()
	_autoplay.size = KIT.pt(52, 14)
	_autoplay.z_index = 7
	_autoplay.mouse_filter = Control.MOUSE_FILTER_STOP
	Storybook.dress_parchment_button(_autoplay, 18)
	_autoplay.pressed.connect(_toggle_autoplay)
	add_child(_autoplay)
	_hold_skip = HOLD_SKIP.new()
	_hold_skip.name = "HoldSkip"
	_hold_skip.z_index = 7
	add_child(_hold_skip)
	_hold_skip.position = Vector2(KIT.ROOM_W - 32.0 - HOLD_SKIP.SIZE.x, 32.0 + _skip.size.y + 8.0)
	_hold_skip.completed.connect(skip)
	_sync_autoplay_btn()
	gui_input.connect(_on_gui)


func _layout_dialog() -> void:
	var view := Vector2(KIT.ROOM_W, KIT.ROOM_H)
	if is_inside_tree():
		view = get_viewport_rect().size
	var L: Dictionary = KIT.story_bar(view)
	var bar: Rect2 = L["bar"]
	var inner: Rect2 = L["inner"]
	var bust_sz: Vector2 = L["bust_sz"]
	var prompt_h: float = float(L["prompt_h"])
	var gap: float = float(L["gap"])
	## Auto-grow the caption bar when the live line needs more height than the
	## default story strip (audit screen 02 — 2nd dialogue line was sliced).
	var text_x := inner.position.x
	var text_w := inner.size.x
	if _bust.visible:
		text_x = inner.position.x + bust_sz.x + gap
		text_w = inner.size.x - bust_sz.x - gap
	var want_text_h: float = inner.size.y - prompt_h - gap
	if _caption != null and str(_caption.text).strip_edges() != "":
		Storybook.dress_caption(_caption, KIT.DIALOG_FONT)
		_caption.custom_minimum_size = Vector2(text_w, 0)
		_caption.size = Vector2(text_w, 8)
		## Measure full content (ignore typing reveal for layout).
		var prev_vis: int = _caption.visible_characters
		_caption.visible_characters = -1
		var content_h: float = float(_caption.get_content_height())
		_caption.visible_characters = prev_vis
		if content_h > want_text_h + 1.0:
			var grow: float = content_h - want_text_h + 16.0
			var max_bar: float = maxf(bar.size.y, view.y - KIT.DIALOG_SAFE - float(L.get("safe_bottom", KIT.STORY_BAR_BOTTOM)) - 8.0)
			## Keep the framed still readable — cap growth under the frame bottom.
			var frame_bottom: float = KIT.story_panel_pos().y + 196.0 * KIT.PX
			var max_from_frame: float = maxf(bar.size.y, view.y - KIT.STORY_BAR_BOTTOM - (frame_bottom + 8.0))
			bar.size.y = minf(bar.size.y + grow, minf(max_bar, max_from_frame))
			bar.position.y = clampf(view.y - KIT.STORY_BAR_BOTTOM - bar.size.y, KIT.DIALOG_SAFE, view.y)
			inner = Rect2(
				Vector2(KIT.DIALOG_PAD, KIT.DIALOG_PAD),
				bar.size - Vector2(KIT.DIALOG_PAD * 2.0, KIT.DIALOG_PAD * 2.0)
			)
			want_text_h = inner.size.y - prompt_h - gap
			if _bust.visible:
				text_x = inner.position.x + bust_sz.x + gap
				text_w = inner.size.x - bust_sz.x - gap
			else:
				text_x = inner.position.x
				text_w = inner.size.x
	_bar.position = bar.position
	_bar.size = bar.size
	if _bust.visible:
		_bust.position = inner.position
		_bust.size = bust_sz
	var text_h := want_text_h
	_caption.position = Vector2(text_x, inner.position.y)
	_caption.size = Vector2(text_w, maxf(8.0, text_h))
	## Re-assert Nunito + contrast after layout (Fit paths may clear overrides).
	Storybook.dress_caption(_caption, KIT.DIALOG_FONT)
	## Clip only after size fits content — avoids slicing the last line.
	_caption.clip_contents = true
	var next_w := minf(520.0, maxf(220.0, text_w))
	_next.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_caption.set_anchors_preset(Control.PRESET_TOP_LEFT)
	var next_x: float = text_x
	if text_w > next_w:
		next_x = inner.position.x + (text_w - next_w) * 0.5
	_next.position = Vector2(next_x, inner.end.y - prompt_h)
	_next.size = Vector2(next_w, prompt_h)
	_next.fit()
	TEXT_RESERVE.settle(_bar)
	_next.fit()
	_sync_fx_clip()


func _make_panels(p_kind: String, opts: Dictionary = {}) -> Array:
	if p_kind == "ending":
		return [
			{"tex": "cutscenes/ending_p1.png", "lines": [{"key": "ending.p1", "nib": false}], "hold": 6.0, "fx": "glint", "motion": "pan_x", "sting": "cabin.ending_start"},
			{"tex": "cutscenes/ending_p2.png", "lines": [{"key": "ending.p2", "nib": false}], "hold": 6.0, "fx": "", "motion": "", "stamp": true},
			{"tex": "cutscenes/ending_p3.png", "lines": [{"key": "ending.p3", "nib": false}, {"key": "ending.p4", "nib": false}, {"key": "ending.nib", "nib": true}], "hold": 7.0, "fx": "deed", "motion": "", "sting": "sting.ending"},
		]
	## Slice 10: Tithe throw ending — same frames, dark tint, Grandfather letter keys.
	if p_kind == "tithe_throw":
		return [
			{"tex": "cutscenes/ending_p1.png", "lines": [{"key": "nib.ending.tithe.1", "nib": false}], "hold": 5.5, "fx": "glint", "motion": "pan_x", "sting": "cabin.ending_start", "tint": "abyss"},
			{"tex": "cutscenes/ending_p2.png", "lines": [{"key": "nib.ending.tithe.2", "nib": false}], "hold": 5.5, "fx": "", "motion": "", "tint": "abyss"},
			{"tex": "cutscenes/ending_p3.png", "lines": [{"key": "nib.ending.tithe.3", "nib": false}, {"key": "nib.ending.tithe.4", "nib": false}], "hold": 7.0, "fx": "", "motion": "", "sting": "sting.ending", "tint": "abyss"},
		]
	if p_kind == "keyring":
		return [
			{"tex": "cutscenes/keyring_p1.png", "lines": [{"key": "keyring.1", "nib": true}, {"key": "keyring.2", "nib": true}], "hold": 8.0, "fx": "", "motion": ""},
		]
	if p_kind == "lantern_quest":
		## Forced Nib lantern-quest intro on first cabin visit after Shadow Abyss unlocks.
		return [
			{"tex": "cutscenes/lantern_quest_nib.png", "lines": [{"key": "nib.cabin.tithe.1", "nib": true}], "hold": 6.0, "fx": "", "motion": ""},
		]
	if p_kind == "arrive":
		## Post-reveal splash: live cabin_exterior + Sprout/Nib at the door (not framed intro_p5).
		return [
			{"live_exterior": true, "lines": [{"key": "intro.p5_nib", "nib": true}], "hold": 6.0, "fx": "", "motion": ""},
		]
	var panels: Array = [
		## Direction A: characters baked into the still. No candle full-panel swap (old frames
		## are pre-A art). Rain overlays off — new window/doorway openings do not align with
		## the old rain sprite (streaks landed on the wall). p2 already has rain in the art.
		{"tex": "cutscenes/intro_p1.png", "lines": [{"key": "intro.p1", "nib": false}], "hold": 6.0, "fx": "", "motion": "push_in"},
		{"tex": "cutscenes/intro_p2.png", "lines": [{"key": "intro.p2", "nib": false}, {"key": "intro.p2_nib", "nib": true}], "hold": 6.0, "fx": "", "motion": "", "knock": true},
		{"tex": "cutscenes/intro_p3.png", "anim": "cutscenes/intro_p3_seal", "lines": [{"key": "intro.p3", "nib": false}, {"key": "intro.p3_nib", "nib": true}], "hold": 7.0, "fx": "", "motion": "nudge_up", "sting": "sting.intro", "will_text": true},
	]
	## First-run road frame owns p4 approach + ambush. Replay keeps walk-home + live arrive.
	if not bool(opts.get("road_frame", false)):
		panels.append({"tex": "cutscenes/intro_p4.png", "lines": [{"key": "intro.p4", "nib": false}], "hold": 5.0, "fx": "", "motion": "pan_x"})
		panels.append({"live_exterior": true, "lines": [{"key": "intro.p5_nib", "nib": true}], "hold": 6.0, "fx": "", "motion": ""})
	return panels


func _start_audio() -> void:
	if _audio_started:
		return
	_audio_started = true
	if kind == "intro":
		KIT.cue(cabin.sfx if cabin else null, &"cabin.intro_start")
	elif kind == "ending" or kind == "tithe_throw":
		KIT.cue(cabin.sfx if cabin else null, &"cabin.ending_start")
	elif kind == "keyring":
		KIT.cue(cabin.sfx if cabin else null, &"cabin.key_jingle")
		KIT.cue(cabin.sfx if cabin else null, &"cabin.panel")


func _panel_tint(spec: Dictionary) -> Color:
	## Slice 10 abyss throw: reuse ending art with a cold dark wash (Pixel replaces later).
	if str(spec.get("tint", "")) == "abyss":
		return Color(0.42, 0.38, 0.55, 1.0)
	return Color.WHITE


func _show_panel(i: int, instant: bool) -> void:
	if i < 0 or i >= _panels.size():
		_finish(false)
		return
	panel_index = i
	var spec: Dictionary = _panels[i]
	_line_i = 0
	_elapsed = 0.0
	_hold = float(spec.get("hold", 6.0))
	_knock_done = false
	_stamp_done = false
	_drip_t = 0.0
	_clear_glints()
	_deed.visible = str(spec.get("fx", "")) == "deed"
	var live_ext: bool = bool(spec.get("live_exterior", false))
	_set_live_exterior(live_ext)
	if live_ext:
		_panel_anim = []
		_will_title.visible = false
		_will_sign.visible = false
		_set_sprite_overlay(_sprites_a, "")
		_set_sprite_overlay(_sprites_b, "")
		_apply_fx(spec)
		_start_motion(spec)
		_start_line()
		return
	var tex: Texture2D = KIT.load_tex(str(spec.get("tex", "")))
	var tint: Color = _panel_tint(spec)
	if instant:
		_panel_a.texture = tex
		## Direction A panels already include Sprout/Nib/monsters — never stack cs_sprites_*.
		_set_sprite_overlay(_sprites_a, "")
		_panel_a.position = KIT.story_panel_pos()
		_panel_a.scale = Vector2.ONE
		_panel_a.modulate = tint
		_panel_b.modulate = Color(tint.r, tint.g, tint.b, 0.0)
		_set_panel_anim(spec)
		_apply_fx(spec)
		_start_motion(spec)
		_start_line()
		return
	KIT.cue(cabin.sfx if cabin else null, &"cabin.panel")
	_will_title.visible = false
	_will_sign.visible = false
	_panel_anim = []
	_panel_b.texture = tex
	_set_sprite_overlay(_sprites_b, "")
	_panel_b.position = KIT.story_panel_pos()
	_panel_b.scale = Vector2.ONE
	_panel_b.modulate = Color(tint.r, tint.g, tint.b, 0.0)
	_busy_fade = true
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_panel_b, "modulate:a", 1.0, FADE_S)
	tw.tween_callback(func() -> void:
		_panel_a.texture = tex
		_set_sprite_overlay(_sprites_a, "")
		_panel_a.position = KIT.story_panel_pos()
		_panel_a.scale = Vector2.ONE
		_panel_a.modulate = tint
		_panel_b.modulate = Color(tint.r, tint.g, tint.b, 0.0)
		_busy_fade = false
		_set_panel_anim(spec)
		_apply_fx(spec)
		_start_motion(spec)
		_start_line()
	)


func _apply_fx(spec: Dictionary) -> void:
	var fx: String = str(spec.get("fx", ""))
	var will_on: bool = bool(spec.get("will_text", false))
	_will_title.visible = will_on
	_will_sign.visible = will_on
	_rain.visible = fx.begins_with("rain")
	_drip.visible = fx == "rain_window"
	if fx == "rain_window":
		## New MJ p1 window is smaller and further right (~native 225,48 over the panes).
		_rain.position = Vector2(225, 48) * PX
		if _rain.sprite_frames:
			_rain.play("r")
	elif fx == "rain_full":
		_rain.position = Vector2.ZERO
		if _rain.sprite_frames:
			_rain.play("r")
	if fx == "glint":
		_spawn_glints()
	_sync_fx_clip()
	var sting: String = str(spec.get("sting", ""))
	if sting != "" and sting != "cabin.ending_start":
		KIT.cue(cabin.sfx if cabin else null, StringName(sting))
	if sting == "cabin.ending_start" and not _audio_started:
		_start_audio()


func _start_motion(spec: Dictionary) -> void:
	if _motion:
		_motion.kill()
		_motion = null
	_panel_a.position = KIT.story_panel_pos()
	_panel_a.scale = Vector2.ONE
	var motion: String = str(spec.get("motion", ""))
	var hold: float = float(spec.get("hold", 6.0))
	if motion == "":
		return
	_motion = create_tween()
	_motion.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_motion.set_trans(Tween.TRANS_SINE)
	_motion.set_ease(Tween.EASE_IN_OUT)
	match motion:
		"push_in":
			_motion.tween_property(_panel_a, "scale", Vector2(1.03, 1.03), hold)
		"nudge_up":
			_motion.tween_property(_panel_a, "position:y", _panel_a.position.y - 4.0 * PX, hold)
		"pan_x":
			_motion.tween_property(_panel_a, "position:x", _panel_a.position.x - 6.0 * PX, hold)


func _start_line() -> void:
	var spec: Dictionary = _panels[panel_index]
	var lines: Array = spec.get("lines", [])
	if _line_i >= lines.size():
		_typing = false
		_next.visible = true
		return
	var line: Dictionary = lines[_line_i]
	_full = KIT.copy_text(str(line.get("key", "")))
	_shown = 0
	_acc = 0.0
	_typing = _full != ""
	## Plain while typing (BBCode would skew visible_characters); paint when the line settles.
	_caption.text = _full
	_caption.visible_characters = 0 if _typing else -1
	if not _typing:
		_caption.text = _paint_snatchwick(_full)
	_next.visible = _web_wait
	var is_nib: bool = bool(line.get("nib", false))
	_bust.visible = is_nib
	if is_nib:
		_bust.texture = KIT.load_tex("nib/nib_bust_f0.png")
		## Road-to-cabin lock: Nib text only — no VO on arrive splash either.
		var allow_vo: bool = kind != "arrive"
		if allow_vo and not _web_wait and cabin and cabin.sfx and cabin.sfx.has_method("speak"):
			cabin.sfx.speak(&"nib", _full)
	_layout_dialog()
	if _web_wait:
		_typing = false
		_caption.visible_characters = 0


func _advance() -> void:
	if not playing or _busy_fade:
		return
	if _web_wait:
		_web_wait = false
		_start_audio()
		_typing = _full != ""
		_next.visible = false
		return
	if _typing:
		_shown = _full.length()
		_caption.visible_characters = -1
		_caption.text = _paint_snatchwick(_full)
		_typing = false
		_next.visible = not _autoplay_on()
		return
	var spec: Dictionary = _panels[panel_index]
	var lines: Array = spec.get("lines", [])
	_line_i += 1
	if _line_i < lines.size():
		_start_line()
		return
	if panel_index + 1 >= _panels.size():
		_finish(false)
		return
	_show_panel(panel_index + 1, false)


func _has_point(point: Vector2) -> bool:
	## Godot 4.7 picks by tree order, not z-index. This full-screen control is
	## added after the dev buttons, so it used to take their clicks.
	if cabin != null and cabin.get("_editor_strip") != null:
		var strip: Control = cabin._editor_strip
		if strip.visible and strip.is_visible_in_tree():
			var inv := get_global_transform().affine_inverse()
			var gr := strip.get_global_rect()
			var a := inv * gr.position
			var b := inv * gr.end
			var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y))
			var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y))
			if Rect2(lo, hi - lo).has_point(point):
				return false
	return true


func _process(delta: float) -> void:
	if playing:
		_raise_corner_buttons()
		if cabin != null and cabin.has_method("raise_editor_strip"):
			cabin.raise_editor_strip()
	if not playing or _held:
		return
	_tick_typing(delta)
	_tick_hold(delta)
	_tick_fx(delta)
	_tick_bust(delta)
	_tick_panel_anim(delta)
	_tick_next_cue(delta)


func _set_panel_anim(spec: Dictionary) -> void:
	_panel_anim = []
	_panel_anim_t = 0.0
	var stem: String = str(spec.get("anim", ""))
	if stem == "":
		return
	for i in 8:
		var t: Texture2D = KIT.load_tex("%s_f%d.png" % [stem, i])
		if t == null:
			break
		_panel_anim.append(t)
	if _panel_anim.size() < 2:
		_panel_anim = []


func _tick_panel_anim(delta: float) -> void:
	if _panel_anim.is_empty() or _busy_fade:
		return
	_panel_anim_t += delta * PANEL_ANIM_FPS
	var idx: int = int(_panel_anim_t) % _panel_anim.size()
	var t: Texture2D = _panel_anim[idx]
	if _panel_a.texture != t:
		_panel_a.texture = t


func _tick_typing(delta: float) -> void:
	if not _typing or _web_wait:
		return
	_acc += delta * COMFORT.talk_cps_for(self, CPS)
	var add: int = int(_acc)
	if add <= 0:
		return
	_acc -= float(add)
	_shown = mini(_full.length(), _shown + add)
	_caption.visible_characters = _shown
	if _shown >= _full.length():
		_typing = false
		_caption.visible_characters = -1
		_caption.text = _paint_snatchwick(_full)
		_next.visible = not _autoplay_on()


func _autoplay_on() -> bool:
	if cabin != null and cabin.sfx != null:
		return bool(cabin.sfx.cutscene_autoplay)
	return true


func _autoplay_caption() -> String:
	var on: bool = _autoplay_on()
	var key: String = "intro.autoplay.on" if on else "intro.autoplay.off"
	var t: String = KIT.copy_text(key)
	if t != "":
		return t
	return "Autoplay: On" if on else "Autoplay: Off"


func _sync_autoplay_btn() -> void:
	if _autoplay == null:
		return
	## Arrive splash is caption-only over the live exterior — no Autoplay/Skip chrome.
	_autoplay.visible = playing and skippable
	_autoplay.text = _autoplay_caption()
	var skip_x: float = KIT.ROOM_W - 32.0
	if _skip != null:
		skip_x = _skip.position.x
	_autoplay.position = Vector2(skip_x - 16.0 - _autoplay.size.x, KIT.STORY_CHROME_TOP)


func _toggle_autoplay() -> void:
	var on: bool = not _autoplay_on()
	if cabin != null and cabin.sfx != null and cabin.sfx.has_method("set_cutscene_autoplay"):
		cabin.sfx.set_cutscene_autoplay(on)
	_sync_autoplay_btn()


func _tick_hold(delta: float) -> void:
	if _web_wait or _busy_fade:
		return
	_elapsed += delta
	if not _autoplay_on():
		return
	if _elapsed < _hold:
		return
	if _typing:
		_advance()
		return
	if panel_index + 1 >= _panels.size():
		_finish(false)
	else:
		_show_panel(panel_index + 1, false)


func _tick_fx(delta: float) -> void:
	if panel_index < 0 or panel_index >= _panels.size():
		return
	var spec: Dictionary = _panels[panel_index]
	if str(spec.get("fx", "")) == "rain_window" and _drip.visible:
		_drip_t += delta
		if _drip_t >= 1.4:
			_drip_t = 0.0
			## Drip stays inside the new smaller window panes (native ~232,52 → 78).
			_drip.position = Vector2(232, 52) * PX
			var tw := create_tween()
			tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tw.tween_property(_drip, "position:y", 78.0 * PX, 0.7)
	if bool(spec.get("knock", false)) and not _knock_done and _elapsed >= 0.3:
		_knock_done = true
		KIT.cue(cabin.sfx if cabin else null, &"cabin.door")
		var t := get_tree().create_timer(0.18, true, true, true)
		t.timeout.connect(func() -> void:
			KIT.cue(cabin.sfx if cabin else null, &"cabin.door")
		, CONNECT_ONE_SHOT)
	if bool(spec.get("stamp", false)) and not _stamp_done and _elapsed >= 2.5:
		_stamp_done = true
		KIT.cue(cabin.sfx if cabin else null, &"cabin.seal_stamp")
		var base: Vector2 = _panel_a.position
		var sh := create_tween()
		sh.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		sh.tween_property(_panel_a, "position", base + Vector2(2, -2) * PX, 0.05)
		sh.tween_property(_panel_a, "position", base + Vector2(-2, 2) * PX, 0.05)
		sh.tween_property(_panel_a, "position", base, 0.05)


func _tick_bust(delta: float) -> void:
	if not _bust.visible or not _typing:
		return
	_bust_t += delta
	if _bust_t >= 0.12:
		_bust_t = 0.0
		var i: int = randi() % 3
		_bust.texture = KIT.load_tex("nib/nib_bust_f%d.png" % i)


func _spawn_glints() -> void:
	var spots: Array = [
		Vector2(40, 40), Vector2(120, 50), Vector2(200, 36),
		Vector2(80, 90), Vector2(160, 100), Vector2(240, 80),
	]
	for p in spots:
		var sp: AnimatedSprite2D = KIT.anim_sprite(
			["plaque_glint_f0.png", "plaque_glint_f1.png", "plaque_glint_f2.png", "plaque_glint_f3.png"],
			"g", 8.0, true, p
		)
		_track_fx(sp)
		_fx.add_child(sp)
		if sp.sprite_frames:
			sp.play("g")
		_glints.append(sp)


func _make_sprite_overlay() -> TextureRect:
	var tr := TextureRect.new()
	tr.name = "CutsceneSprites"
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP
	tr.position = Vector2.ZERO
	tr.size = Vector2(320, 180) * PX
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.z_index = 1
	tr.visible = false
	return tr


func _sprite_overlay_path(_tex_rel: String) -> String:
	## Direction A intro/road art bakes Sprout, Nib, and monsters into the still.
	## Old cs_sprites_* overlays would double the characters — never load them.
	return ""


func _set_sprite_overlay(node: TextureRect, _tex_rel: String) -> void:
	if node == null:
		return
	node.texture = null
	node.visible = false


func _set_live_exterior(on: bool) -> void:
	## Arrive splash: caption band over the live cabin exterior (door closed, glows on).
	if cabin != null and cabin.has_method("set_arrive_splash_exterior"):
		cabin.set_arrive_splash_exterior(on)
	if _frame:
		_frame.visible = not on
	if _panel_a:
		_panel_a.visible = not on
		if on:
			_panel_a.texture = null
	if _panel_b:
		_panel_b.visible = not on
		if on:
			_panel_b.texture = null
	if _black:
		_black.modulate.a = 0.0 if on else 1.0
	if on:
		_rain.visible = false
		_drip.visible = false


func _track_fx(node: CanvasItem) -> void:
	node.z_index = 0
	node.z_as_relative = true
	node.set_meta("fx", true)


func _frame_hole() -> Rect2:
	# panel_frame.png keeps an 8px-native clear window. Rain stays inside that hole.
	var inset := 8.0 * PX
	return Rect2(_frame.position + Vector2(inset, inset), _frame.size - Vector2(inset, inset) * 2.0)


func _sync_fx_clip() -> void:
	if _fx == null or _frame == null:
		return
	var hole := _frame_hole()
	if _bar != null and _bar.visible:
		var bar := Rect2(_bar.position, _bar.size)
		if hole.intersects(bar):
			hole.size.y = maxf(0.0, bar.position.y - hole.position.y)
	if _skip != null and _skip.visible:
		var skip_r := Rect2(_skip.position, _skip.size)
		if hole.intersects(skip_r) and skip_r.end.y > hole.position.y:
			var top: float = skip_r.end.y
			var bottom: float = hole.end.y
			hole.position.y = top
			hole.size.y = maxf(0.0, bottom - top)
	if _autoplay != null and _autoplay.visible:
		var ap_r := Rect2(_autoplay.position, _autoplay.size)
		if hole.intersects(ap_r) and ap_r.end.y > hole.position.y:
			var ap_bottom: float = hole.end.y
			hole.position.y = ap_r.end.y
			hole.size.y = maxf(0.0, ap_bottom - hole.position.y)
	_fx.position = hole.position
	_fx.size = hole.size
	_fx.clip_contents = true
	_fx.clip_children = CanvasItem.CLIP_CHILDREN_ONLY


func _clear_glints() -> void:
	for g in _glints:
		if is_instance_valid(g):
			g.queue_free()
	_glints.clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and playing:
		_layout_dialog()


func _tick_next_cue(delta: float) -> void:
	if _next == null:
		return
	var waiting: bool = _next.visible and not _typing and not _autoplay_on()
	if not waiting:
		_next.modulate = Color.WHITE if _next.visible else Color(1, 1, 1, 0)
		return
	_next_blink += delta
	var pulse: float = 0.35 + 0.65 * absf(sin(_next_blink * 5.0))
	_next.modulate = Color(1, 1, 1, pulse)


func _raise_corner_buttons() -> void:
	var n := get_child_count()
	if n < 2 or _skip == null or _autoplay == null:
		return
	if _skip.get_index() == n - 1 and _autoplay.get_index() == n - 2:
		return
	move_child(_autoplay, n - 1)
	move_child(_skip, get_child_count() - 1)


func _on_gui(event: InputEvent) -> void:
	if not playing or _busy_fade:
		return
	## B1-09: mouse wheel never advances cutscene dialogue.
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			accept_event()
			return
	var key_ok: bool = false
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.physical_keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			key_ok = true
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var gp := (event as InputEventMouseButton).global_position
		if _autoplay != null and _autoplay.visible and _autoplay.get_global_rect().has_point(gp):
			_toggle_autoplay()
			accept_event()
			return
		if _skip != null and _skip.visible and _skip.get_global_rect().has_point(gp):
			skip()
			accept_event()
			return
		_advance()
		accept_event()
	elif key_ok:
		_advance()
		accept_event()


## Wave 2: bold + gold the grandfather's name wherever it appears in cutscene dialogue.
func _paint_snatchwick(raw: String) -> String:
	var out: String = raw
	for name in ["Bartleby Snatchwick", "Lucky Snatchwick", "B. Snatchwick"]:
		if out.find(name) >= 0:
			out = out.replace(name, "[b][color=#e8c36a]%s[/color][/b]" % name)
	return out


func _finish(skipped: bool) -> void:
	if not playing:
		return
	playing = false
	set_process(false)
	_panel_anim = []
	if _motion:
		_motion.kill()
		_motion = null
	_clear_glints()
	_set_live_exterior(false)
	_rain.visible = false
	_drip.visible = false
	_bust.visible = false
	_deed.visible = false
	_next.visible = false
	if _bar:
		_bar.visible = false
	if _autoplay:
		_autoplay.visible = false
	if _skip:
		_skip.visible = false
	if _hold_skip != null:
		_hold_skip.disarm()
	_will_title.visible = false
	_will_sign.visible = false
	if _panel_a:
		_panel_a.visible = false
	if _panel_b:
		_panel_b.visible = false
	if _frame:
		_frame.visible = false
	_web_wait = false
	if _hold_black_for_road:
		## Solid black stays until home_cabin arms road_frame (cabin under road).
		_black.modulate.a = 1.0
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hold_black_for_road = false
	else:
		visible = false
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	finished.emit(skipped)
