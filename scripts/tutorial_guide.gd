extends Control
## Vignette, hole, and Nib's talk box. No new screens — sits on the live board.

const COPY := preload("res://scripts/player_copy.gd")
const PlaytestUx := preload("res://scripts/playtest_ux.gd")
const KEYWORD_TIP := preload("res://scripts/keyword_tip.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const PointerPlacement := preload("res://scripts/ui/pointer_placement.gd")
const COMFORT := preload("res://scripts/comfort.gd")

signal continued
signal progress_key
signal skipped
signal finished

const PAD := 10.0
const TALK_W := 420.0
## Pop-in toast: compact one-line callout (no face / Next / blocking panel).
const POPIN_TOAST_W := 340.0
const POPIN_AUTO_CONTINUE_S := 1.15
const TALK_SLIDE_PX := 24.0
const DIM_FADE_OPEN_S := 0.18
const DIM_FADE_CLOSE_S := 0.14
## Above the fight portrait, monster callout, wheel _draw name tags, SlashLayer (128),
## and KeyPlay captions (215). Was 20, then 100 — B42 still read Harpy / Impatient
## and "Hold to explain" over Nib until talk cleared KeyPlay.
const TALK_LAYER := 230

var step: int = -1
var wait: String = ""
var focus_tag: String = ""
var force_id: String = ""
var then_focus: String = ""
## Optional per-beat hand approach override (below_right / left / …). Empty = auto.
var pointer_side: String = ""
var choice: String = ""
var land: String = ""
var branch_ok: Callable = Callable()
var beat_id: String = ""
var line_n: int = 0
var rig: String = ""
var allow: Array = []
var trigger: String = ""
var free_mode: bool = false
var vo_enabled: bool = false ## Overnight tip: text-only Nib (no speak blips).
var nib_close: float = 0.0
var _arm: float = 0.0
var _frames: Array = []
var _fi: float = 0.0
var _dim: Array = []
var _ring: Panel
var _talk_layer: CanvasLayer
var _talk: PanelContainer
var _talk_on: bool = false
var _skip_on: bool = false
var _face: TextureRect
var _name
var _body
var _hint
var _kw_tip: PanelContainer
var _kw_layer: CanvasLayer
var _go: Button
var _skip: Button
var _target: Control
var _beats: Array = []
## The short tutorial: the same lines up to the end of the Goblin fight, a two-line
## handover, then the usual closing advice. Set by main before open().
var short_mode: bool = false
## Pop-in alternative (dev / review only): same rigged fight, non-blocking one-line
## floating callouts that dismiss when the player clicks the highlighted control.
## Default Brand New / Replay still uses the guided vignette tutorial.
var popin_mode: bool = false
const SHORT_CUT_BEAT := "B28"
const SHORT_RESUME_BEAT := "B50"
const SHORT_WRAP := [
	["tutorial.short.wrap.1", "That's the heart of it. Spin, use your items, then take the hit. Or don't."],
	["tutorial.short.wrap.2", "The rest can wait. Moves, Bosses, the nastier tricks. I'll point them out down in the mountain, when they matter."],
]
## Continue beats kept in pop-in (comedy spine + open/close). Everything else in
## pop-in is an action wait (Spin / item / draft / choice / Move / Take / hover).
const POPIN_KEEP_CONTINUE := {
	"B01-a": true,
	"B01": true,
	## B11.2 seats Golem #1 from the deck before the Shield draft / forced spin.
	"B11": true,
	"B14": true,
	## B20.4 releases the held Golem exit (Slice 4 remapped from B20.6).
	"B20": true,
	## B21.1 seats Shark (fangs_t2) before the Fangs draft / B28 forced spin.
	"B21": true,
	"B22": true,
	"B24": true,
	"B25": true,
	## B32.1 collapses the Shark empty seat (Slice 4 remapped from B32.4).
	"B32": true,
	## B32c.1 runs wheel_collapse before the forced Harpy A spin.
	"B32c": true,
	"B34": true,
	"B38": true,
	"B38a": true,
	"B38aa": true,
	"B38aaa": true,
	"B40": true,
	"B41": true,
	"B44": true,
	"B47": true,
	"B50": true,
	"B27a": true,
	"B27b": true,
	"B27c": true,
}
var _tiny: bool = false
var world_open: bool = false
var _spots: Array = []
var _arrows: Array = []
var _dimmer: ColorRect
var _ink
var _pin_key: String = ""
var _pin_pos: Vector2 = Vector2.ZERO
var _idle: float = 0.0
## Pop-in continue beats auto-advance after the line finishes (no Next button).
var _popin_auto_t: float = -1.0
var _space_hint: Label
var sfx
var lift_dim: bool = false
## Tutorial glove bob frames + static arrowhead (SpotInk draws these).
var _tut_glove_tex: Array = []
var _tut_arrow_tex: Texture2D = null
var _tut_pointer_ready: bool = false
## Item-teach beats: the hotbar still receives hover while Nib is talking.
var item_hover_open: bool = false
## A talk line that rings an item the very next line asks the player to click: that
## item is live already, and clicking it skips the "click it" line (B30 Breastplate).
var early_item: String = ""
## Lines where Nib owns up to a blunder: a sad horn and a shake of his picture.
const WOMP_LINES := ["B38.3"]
const WOMP_SHAKE_S := 0.55
const WOMP_SHAKE_PX := 7.0
var _face_shake_t: float = 0.0
var _type_full: String = ""
## Visible-character budget for the typewriter (parsed RTL count), not raw BBCode length.
var _type_total: int = 0
var _type_shown: int = 0
var _typing: bool = false
var _type_acc: float = 0.0
var _body_lock_h: float = 48.0
var _body_lock_key: String = ""
var _body_font_px: int = 20
var _note_teach: String = ""
var _note_deny: String = ""
var _desk_visuals: Dictionary = {}
var _ack_frame: int = -1
var _saved_step: int = -1
var _on_trigger: bool = false
var _dim_a_shown: float = 0.0
var _dim_a_tw: Tween = null
var _talk_slide_y: float = 0.0
var _talk_juice_tw: Tween = null
var _close_busy: bool = false
## Bumps on open() / close_now() so a pending close-juice await cannot hide a restarted guide.
var _close_gen: int = 0
var _go_show_prev: bool = false
var _go_juice_tw: Tween = null
var _go_breath_tw: Tween = null
var _face_squash_tw: Tween = null
var _face_bob_off: float = 0.0
var _anim_track_beat: String = ""
## Cause 8: spoken Nib line is ready but held until combat/callout anim settles.
var _prompt_held: bool = false
var _held_hint: String = ""
const TYPE_CPS := 48.0
signal beat_entered(beat: String, rig_id: String)


func pointer_blocks_hover(at: Vector2) -> bool:
	if _talk != null and _talk.visible and _talk.get_global_rect().has_point(at):
		return true
	if _skip != null and _skip.visible and _skip.get_global_rect().has_point(at):
		return true
	return false


func setup(art, p_sfx = null) -> void:
	sfx = p_sfx
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	## Above fly_tip (110–140) / keyword tip (141) so Next/Skip stay clickable on continue
	## even if a hover plate opens over the talk box.
	z_index = 160
	top_level = true
	visible = false
	if art != null:
		if art.has_method("nib_frames"):
			_frames = art.nib_frames()
		if _frames.is_empty():
			_frames = art.frames("goblin")
		if _frames.is_empty():
			_frames = art.frames("dwarf_f")
	for _i in range(4):
		var d := ColorRect.new()
		## Block world clicks during Nib continue; holes open only for armed waits.
		## Not a KeyPlay modal — fight-board 1–5 badges must stay live (B10.2 Sai).
		d.mouse_filter = Control.MOUSE_FILTER_STOP
		d.set_meta("key_not_modal", true)
		d.color = Color(0, 0, 0, 0)
		d.visible = true
		add_child(d)
		_dim.append(d)
	_dimmer = ColorRect.new()
	_dimmer.set_anchors_preset(PRESET_FULL_RECT)
	## Visual dim only — click blocking is the four hole rects above.
	_dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dimmer.color = Color(0, 0, 0, 0)
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform vec4 h0;
uniform vec4 h1;
uniform vec4 h2;
uniform vec4 h3;
uniform vec4 h4;
uniform vec4 h5;
uniform vec4 h6;
uniform vec4 h7;
uniform int hole_n = 0;
uniform float dim_a = 0.78;
uniform vec2 view_size = vec2(1280.0, 720.0);
bool _in(vec2 p, vec4 h) {
	return h.z > 4.0 && h.w > 4.0 && p.x >= h.x && p.y >= h.y && p.x <= h.x + h.z && p.y <= h.y + h.w;
}
void fragment() {
	vec2 p = UV * view_size;
	float a = dim_a;
	if (hole_n > 0 && _in(p, h0)) a = 0.0;
	if (hole_n > 1 && _in(p, h1)) a = 0.0;
	if (hole_n > 2 && _in(p, h2)) a = 0.0;
	if (hole_n > 3 && _in(p, h3)) a = 0.0;
	if (hole_n > 4 && _in(p, h4)) a = 0.0;
	if (hole_n > 5 && _in(p, h5)) a = 0.0;
	if (hole_n > 6 && _in(p, h6)) a = 0.0;
	if (hole_n > 7 && _in(p, h7)) a = 0.0;
	COLOR = vec4(0.04, 0.03, 0.02, a);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	_dimmer.material = mat
	add_child(_dimmer)
	## Pointer / shaft draw ABOVE Nib's talk CanvasLayer so the hand is never under the panel.
	var ink_layer := CanvasLayer.new()
	ink_layer.name = "TutPointerLayer"
	ink_layer.layer = TALK_LAYER + 5
	add_child(ink_layer)
	_ink = SpotInk.new()
	_ink.host = self
	_ink.set_anchors_preset(PRESET_FULL_RECT)
	_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ink.z_as_relative = false
	_ink.z_index = 10
	ink_layer.add_child(_ink)
	_ring = Panel.new()
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rs := StyleBoxFlat.new()
	rs.bg_color = Color(0, 0, 0, 0)
	rs.border_color = Color("e8c36a")
	rs.set_border_width_all(3)
	rs.set_corner_radius_all(10)
	_ring.add_theme_stylebox_override("panel", rs)
	add_child(_ring)
	_build_talk(art)
	set_process(true)


func _build_talk(art) -> void:
	_talk_layer = CanvasLayer.new()
	_talk_layer.name = "TutorialTalkLayer"
	_talk_layer.layer = TALK_LAYER
	add_child(_talk_layer)
	_talk = PanelContainer.new()
	## CanvasLayer children stay drawn when this Control is hidden. The box
	## used to sit empty at (0, 0) through the playtest note.
	_talk.visible = false
	_talk.mouse_filter = Control.MOUSE_FILTER_STOP
	_talk.gui_input.connect(_on_talk_gui)
	## Above the wheel ability callout (170) and the tutorial hover plate (172).
	_talk.z_as_relative = false
	_talk.z_index = 190
	_talk.custom_minimum_size = Vector2(TALK_W, 0)
	## Fully opaque plate — panel_beige has transparent corners and the old flat
	## fallback used alpha f5, so wheel "Harpy / Impatient" labels read through.
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("efe6d4")
	sb.border_color = Color("3a2414")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	## Extra top pad so bold/outline ascenders are not clipped by the parchment.
	sb.content_margin_top = 16
	sb.content_margin_bottom = 14
	_talk.add_theme_stylebox_override("panel", sb)
	_talk_layer.add_child(_talk)
	var row := HBoxContainer.new()
	row.name = "TalkRow"
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.gui_input.connect(_on_talk_gui)
	row.add_theme_constant_override("separation", 12)
	_talk.add_child(row)
	_face = TextureRect.new()
	## Square bust well — tall 64×112 + COVERED squished Nib (B3 / Wave 2 Priority 2).
	_face.custom_minimum_size = Vector2(96, 96)
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_face.texture_filter = TEXTURE_FILTER_NEAREST
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.clip_contents = false
	if not _frames.is_empty():
		_face.texture = _frames[0]
	row.add_child(_face)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_PASS
	col.gui_input.connect(_on_talk_gui)
	col.add_theme_constant_override("separation", 6)
	row.add_child(col)
	_name = FitLabelBox.make()
	_name.show_frame = false
	_name.padding = 0
	_name.max_font_size = 18
	_name.min_font_size = 12
	_name.set_copy("tutorial.speaker")
	_name.font_color = Color("6b4a10")
	_name.custom_minimum_size = Vector2(230, 24)
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_name)
	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.meta_underlined = false
	_body.fit_content = true
	_body.scroll_active = false
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.clip_contents = false
	_body.add_theme_color_override("default_color", Color("1c120c"))
	_body.add_theme_font_size_override("normal_font_size", 20)
	_body.add_theme_font_size_override("bold_font_size", 20)
	_body.custom_minimum_size = Vector2(230, 48)
	col.add_child(_body)
	_kw_layer = CanvasLayer.new()
	_kw_layer.layer = TALK_LAYER + 1
	_kw_layer.name = "KeywordTipLayer"
	add_child(_kw_layer)
	_kw_tip = KEYWORD_TIP.new()
	_kw_layer.add_child(_kw_tip)
	_kw_tip.setup()
	_kw_tip.top_level = false
	_kw_tip.z_index = 1
	_hint = FitLabelBox.make()
	_hint.show_frame = false
	_hint.padding = 0
	_hint.max_font_size = 13
	_hint.min_font_size = 12
	_hint.font_color = Color("6b4a10")
	_hint.custom_minimum_size = Vector2(230, 20)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_hint)
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_END
	btns.mouse_filter = Control.MOUSE_FILTER_PASS
	btns.gui_input.connect(_on_talk_gui)
	btns.add_theme_constant_override("separation", 8)
	col.add_child(btns)
	_go = FitButton.new()
	_go.max_font_size = 26
	_go.min_font_size = 16
	_go.text = COPY.text("tutorial.next", "Next")
	_go.custom_minimum_size = Vector2(210, 58)
	_go.mouse_filter = Control.MOUSE_FILTER_STOP
	_go.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_go.focus_mode = Control.FOCUS_ALL
	_go.z_index = 5
	_go.add_theme_font_size_override("font_size", 26)
	_style_btn(_go, Color("efe6d4"), Color("3a2414"))
	_go.pressed.connect(func() -> void: continued.emit())
	btns.add_child(_go)
	## Always-on corner Skip during rails. No confirm modal → skipped → reveal → arrive.
	_skip = Button.new()
	_skip.flat = true
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_skip.text = COPY.text("tutorial.chrome.skip", COPY.text("tutorial.skip", "Skip"))
	_skip.add_theme_font_size_override("font_size", 20)
	_skip.add_theme_color_override("font_color", Color("a89888"))
	_skip.add_theme_color_override("font_hover_color", Color("fff6df"))
	_skip.visible = false
	_skip.z_as_relative = false
	_skip.z_index = 191
	_skip.pressed.connect(func() -> void: skipped.emit())
	_talk_layer.add_child(_skip)
	_space_hint = Label.new()
	_space_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_space_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_space_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_space_hint.text = COPY.text("tutorial.space_hint", "Press Space to continue.")
	_space_hint.add_theme_font_size_override("font_size", 20)
	_space_hint.add_theme_color_override("font_color", Color("fff6df"))
	_space_hint.add_theme_color_override("font_outline_color", Color("100e0c"))
	_space_hint.add_theme_constant_override("outline_size", 8)
	_space_hint.modulate = Color(1, 1, 1, 0)
	_space_hint.z_as_relative = false
	_space_hint.z_index = 188
	add_child(_space_hint)
	_apply_chrome_visibility()


func _style_btn(b: Button, fill: Color, rim: Color) -> void:
	## Polish: talk-box Next on the shared plank instead of the cream pill.
	const PLANK_CARD := preload("res://scripts/ui/parchment_card.gd")
	if ResourceLoader.exists("res://assets/ui/button/btn_plank_normal.png"):
		PLANK_CARD.dress_button(b, b.custom_minimum_size.x, false, 26)
		b.custom_minimum_size = Vector2(210, 58)
		b.add_theme_constant_override("outline_size", 0)
		return
	b.add_theme_color_override("font_color", Color("1c120c"))
	b.add_theme_color_override("font_hover_color", Color("100e0c"))
	b.add_theme_color_override("font_outline_color", Color("fff3d6"))
	b.add_theme_constant_override("outline_size", 2)
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = rim
	s.set_border_width_all(2)
	s.set_corner_radius_all(999)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	b.add_theme_stylebox_override("normal", s)
	var h := s.duplicate() as StyleBoxFlat
	h.bg_color = fill.lightened(0.16)
	b.add_theme_stylebox_override("hover", h)


func open() -> void:
	## Cancel any in-flight close juice before revealing again (review reel restages).
	_close_gen += 1
	step = -1
	choice = ""
	land = ""
	_idle = 0.0
	force_id = ""
	then_focus = ""
	beat_id = ""
	line_n = 0
	rig = ""
	allow = []
	trigger = ""
	free_mode = false
	world_open = false
	_on_trigger = false
	_saved_step = -1
	_spots = []
	_arrows = []
	nib_close = 0.0
	_close_busy = false
	_kill_talk_juice()
	_dim_a_shown = 0.0
	_beats = _load_beats()
	if short_mode:
		var wrap: Array = []
		for pair in SHORT_WRAP:
			wrap.append(COPY.text(str(pair[0]), str(pair[1])))
		_beats = short_beats(_beats, wrap)
	elif popin_mode:
		_beats = popin_beats(_beats)
	_popin_auto_t = -1.0
	_apply_popin_chrome()
	visible = true
	_show_chrome_skip(true)
	_set_talk_on(true)
	_play_open_juice()
	advance()


func close() -> void:
	_run_close_juice()


## Instant hide for review-reel restages / headless walks. Cancels pending close juice.
func close_now() -> void:
	_close_gen += 1
	_close_busy = false
	_kill_talk_juice()
	_close_finalize()


## Snap the spoken line fully onto the plate (review reel captions need the complete text).
func finish_typing() -> void:
	if _typing or (_type_total > 0 and _type_shown < _type_total):
		_finish_type()


func _run_close_juice() -> void:
	if _close_busy:
		return
	if not visible:
		_close_finalize()
		return
	if JuiceUi.reduce_motion_enabled(self):
		_close_finalize()
		return
	_close_busy = true
	_close_gen += 1
	var gen: int = _close_gen
	_kill_talk_juice()
	_tween_shader_dim(0.0, DIM_FADE_CLOSE_S)
	_talk_juice_tw = JuiceUi.process_tween(self)
	_talk_juice_tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_talk_juice_tw.tween_property(self, "_talk_slide_y", TALK_SLIDE_PX, DIM_FADE_CLOSE_S)
	_close_after_juice(gen)


func _close_after_juice(gen: int) -> void:
	await JuiceUi.await_tween(self, _talk_juice_tw, 90)
	## open() / close_now() bumped the gen — do not hide a restarted guide.
	if gen != _close_gen:
		return
	_close_finalize()
	_close_busy = false


func _close_finalize() -> void:
	_kill_talk_juice()
	_stop_next_breath()
	_talk_slide_y = 0.0
	_dim_a_shown = 0.0
	if _dim_a_tw != null and is_instance_valid(_dim_a_tw):
		_dim_a_tw.kill()
	_dim_a_tw = null
	visible = false
	wait = ""
	focus_tag = ""
	force_id = ""
	then_focus = ""
	beat_id = ""
	line_n = 0
	rig = ""
	allow = []
	trigger = ""
	free_mode = false
	world_open = false
	_on_trigger = false
	_spots = []
	_arrows = []
	_target = null
	step = -1
	nib_close = 0.0
	_go_show_prev = false
	_anim_track_beat = ""
	early_item = ""
	_face_shake_t = 0.0
	_prompt_held = false
	_held_hint = ""
	_popin_auto_t = -1.0
	_show_chrome_skip(false)
	_set_talk_on(false)
	## Skip and finish both land here: wipe the last hand and gold ring off the screen.
	if _ink:
		_ink.on_spots_changed()
		_ink.queue_redraw()


func _show_chrome_skip(on: bool) -> void:
	_skip_on = on
	if _skip == null:
		return
	if on:
		_skip.text = COPY.text("tutorial.chrome.skip", COPY.text("tutorial.skip", "Skip"))
		_layout_chrome_skip()
	_apply_chrome_visibility()


func _set_talk_on(on: bool) -> void:
	_talk_on = on
	_apply_chrome_visibility()
	if on and is_inside_tree() and visible:
		_layout()


func _dim_target_a() -> float:
	var dim_a: float = PlaytestUx.spotlight_dim_alpha()
	if popin_mode:
		## Soft wash only — the board stays fully clickable.
		dim_a = 0.10
	elif world_open:
		dim_a = 0.14
	elif lift_dim:
		dim_a = PlaytestUx.spotlight_lift_alpha()
	return dim_a


func _tween_shader_dim(to_a: float, dur_s: float) -> void:
	if _dim_a_tw != null and is_instance_valid(_dim_a_tw):
		_dim_a_tw.kill()
	_dim_a_tw = null
	if JuiceUi.reduce_motion_enabled(self):
		_dim_a_shown = to_a
		if is_inside_tree():
			_push_dim(get_viewport_rect().size)
		return
	var from_a: float = _dim_a_shown
	_dim_a_tw = JuiceUi.process_tween(self)
	_dim_a_tw.tween_method(
		func(a: float) -> void:
			_dim_a_shown = a
			if is_inside_tree():
				_push_dim(get_viewport_rect().size),
		from_a,
		to_a,
		dur_s
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _kill_talk_juice() -> void:
	if _talk_juice_tw != null and is_instance_valid(_talk_juice_tw):
		_talk_juice_tw.kill()
	_talk_juice_tw = null


func _play_open_juice() -> void:
	_kill_talk_juice()
	_talk_slide_y = TALK_SLIDE_PX
	if JuiceUi.reduce_motion_enabled(self):
		_talk_slide_y = 0.0
		_dim_a_shown = _dim_target_a()
		if is_inside_tree():
			_push_dim(get_viewport_rect().size)
		return
	_tween_shader_dim(_dim_target_a(), DIM_FADE_OPEN_S)
	_talk_juice_tw = JuiceUi.process_tween(self)
	_talk_juice_tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_talk_juice_tw.tween_property(self, "_talk_slide_y", 0.0, DIM_FADE_OPEN_S)


func _stop_next_breath() -> void:
	if _go_breath_tw != null and is_instance_valid(_go_breath_tw):
		_go_breath_tw.kill()
	_go_breath_tw = null
	if _go_juice_tw != null and is_instance_valid(_go_juice_tw):
		_go_juice_tw.kill()
	_go_juice_tw = null
	if _go != null:
		_go.scale = Vector2.ONE


func _reveal_next_button() -> void:
	_stop_next_breath()
	if _go == null:
		return
	if _go.pivot_offset == Vector2.ZERO and _go.size != Vector2.ZERO:
		_go.pivot_offset = _go.size * 0.5
	if JuiceUi.reduce_motion_enabled(self):
		_go.modulate = Color(1, 1, 1, 1)
		_go.scale = Vector2.ONE
		return
	_go.scale = Vector2.ONE
	_go.modulate = Color(1, 1, 1, 0)
	_go_juice_tw = JuiceUi.process_tween(self)
	_go_juice_tw.tween_property(_go, "modulate:a", 1.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_go_breath_tw = JuiceUi.breath_scale_loop(self, _go, 1.0, 1.04, 2.0)


func _pulse_face_on_beat() -> void:
	if _face == null:
		return
	var key: String = "%s|%s|%d" % [step, beat_id, line_n]
	if key == _anim_track_beat:
		return
	_anim_track_beat = key
	if _face_squash_tw != null and is_instance_valid(_face_squash_tw):
		_face_squash_tw.kill()
	_face.scale = Vector2.ONE
	_face_squash_tw = JuiceUi.squash_pop(self, _face, Vector2(0.94, 1.06), 1.05, 0.22)


func _apply_chrome_visibility() -> void:
	## The talk layer is not hidden with this Control, so gate its children here.
	var up := is_inside_tree() and is_visible_in_tree()
	if _talk != null and is_instance_valid(_talk):
		_talk.visible = up and _talk_on
	if _skip != null and is_instance_valid(_skip):
		_skip.visible = up and _skip_on
	_sync_talk_layer()


func _canvas_up(n: Variant) -> bool:
	## `is CanvasItem` errors if the Variant still holds a freed instance.
	if n == null or not is_instance_valid(n):
		return false
	return n is CanvasItem and (n as CanvasItem).is_visible_in_tree()


func _modal_covering() -> bool:
	if not is_inside_tree():
		return false
	var tree := get_tree()
	for group_name in ["authoring_overlay", "playtest_feedback"]:
		for n in tree.get_nodes_in_group(group_name):
			if _canvas_up(n):
				return true
	var main: Node = tree.root.get_node_or_null("Main")
	if main == null:
		return false
	return _canvas_up(main.get("settings_ui"))


func _sync_talk_layer() -> void:
	if _talk_layer == null or not is_instance_valid(_talk_layer):
		return
	var modal := _modal_covering()
	## Modal drops to the default canvas so authoring overlays can cover Nib — keep
	## z high enough that wheel name tags / ability cards (z~48) stay underneath.
	_talk_layer.layer = 0 if modal else TALK_LAYER
	var z := 200 if modal else 190
	if _talk != null and is_instance_valid(_talk):
		_talk.z_as_relative = false
		_talk.z_index = z
		## Pop-in toast never catches clicks — board stays fully playable.
		_talk.mouse_filter = Control.MOUSE_FILTER_IGNORE if (modal or popin_mode or _tip_passes_clicks()) else Control.MOUSE_FILTER_STOP
	if _skip != null and is_instance_valid(_skip):
		_skip.z_as_relative = false
		_skip.z_index = z + 1
		if modal:
			_skip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		elif _skip_on:
			_skip.mouse_filter = Control.MOUSE_FILTER_STOP


func _tip_passes_clicks() -> bool:
	## Action beats (Take, Spin, an item): the parchment must not cover that control.
	## Continue beats keep the click — that is the "click anywhere" acknowledge.
	return not _wait_shows_next(wait)


func _on_talk_gui(event: InputEvent) -> void:
	## Click anywhere on the parchment while letters are still appearing:
	## finish the line and show Next. That click does not advance.
	## After the line is up, a continue beat treats the parchment click as Next.
	if _tip_passes_clicks():
		return
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	var frame: int = Engine.get_process_frames()
	if frame == _ack_frame:
		return
	_ack_frame = frame
	if _typing:
		_finish_type()
		if _talk:
			_talk.accept_event()
		return
	if _wait_shows_next(wait):
		continued.emit()
		if _talk:
			_talk.accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_apply_chrome_visibility()
		## The hand and gold ring live on their own layer, which does not hide with us.
		## Redraw it so a closed or hidden guide leaves nothing on screen.
		if _ink:
			_ink.queue_redraw()


func _layout_chrome_skip() -> void:
	if _skip == null:
		return
	var view := get_viewport_rect().size if is_inside_tree() else Vector2(1680, 1040)
	_skip.size = Vector2(96, 36)
	_skip.position = Vector2(view.x - 32.0 - _skip.size.x, 28.0)


func advance() -> void:
	if free_mode and not _on_trigger:
		## Free-play seed: hide Nib until a trigger or dungeon-clear resumes rails.
		wait = "free"
		focus_tag = ""
		force_id = ""
		then_focus = ""
		pointer_side = ""
		rig = ""
		allow = []
		_set_talk_on(false)
		_go.visible = false
		world_open = true
		_show_chrome_skip(true)
		return
	step += 1
	while step < _beats.size():
		var skip: Dictionary = _beats[step]
		var br: String = str(skip.get("branch", ""))
		if _branch_shows(br):
			break
		step += 1
	if step >= _beats.size():
		wait = ""
		finished.emit()
		return
	_apply_beat(_beats[step])


func _apply_beat(b: Dictionary) -> void:
	var prev_beat: String = beat_id
	wait = str(b.get("wait", "continue"))
	focus_tag = str(b.get("focus", ""))
	force_id = str(b.get("force", ""))
	then_focus = str(b.get("then_focus", ""))
	pointer_side = str(b.get("pointer_side", b.get("hand_side", "")))
	beat_id = str(b.get("beat", ""))
	line_n = int(b.get("line", 0))
	_note_teach = str(b.get("note_teach", ""))
	_note_deny = str(b.get("note_deny", ""))
	rig = str(b.get("rig", ""))
	var allow_raw: Variant = b.get("allow", [])
	allow = allow_raw if typeof(allow_raw) == TYPE_ARRAY else []
	trigger = str(b.get("trigger", ""))
	nib_close = float(b.get("nib", 0.0))
	_tiny = bool(b.get("tiny", false)) or popin_mode
	early_item = _early_item_for_step()
	var spoken: String = COPY.apply_names(str(b.get("text", "")))
	_type_full = spoken
	_type_shown = 0
	_type_total = 0
	_type_acc = 0.0
	_held_hint = COPY.apply_names(str(b.get("hint", "")))
	_popin_auto_t = -1.0
	## Hold the spoken prompt while a combat/callout animation still owns the board
	## (Harpy Impatient slash over B42; next line over mid-flight / SLAIN).
	var hold: bool = spoken != "" and _host_overlay_anim_busy()
	_prompt_held = hold
	_typing = spoken != "" and not hold
	## A deleted line that only exists to spin should not flash an empty bubble.
	_set_talk_on(spoken != "" and not hold)
	## A spin can hide the whole guide. The next spoken line has to show it again.
	if spoken != "":
		visible = true
	_body.clear()
	_body.append_text(_paint_on_paper(spoken))
	## Count parsed glyphs (incl. one per keyword [img]), never raw BBCode length.
	## Counting tags made long Move lines stay "typing" past the shot, and mid-tag
	## visible_characters scrambled chips onto letters (B40 / B41).
	_type_total = maxi(0, int(_body.get_total_character_count()))
	if _type_total <= 0 and spoken != "":
		_type_total = _bbcode_plain(spoken).length()
	_body.visible_characters = 0 if (_typing or hold) else -1
	_wire_body_keywords()
	_idle = 0.0
	## Text-only overnight: suppress tip Nib VO blips on tutorial lines.
	if vo_enabled and not hold and sfx and sfx.has_method("speak") and spoken != "":
		sfx.speak(&"nib", spoken)
	_hint.text = "" if hold else _held_hint
	var go_raw: String = str(b.get("go", "")).strip_edges()
	_go.text = COPY.apply_names(go_raw) if go_raw != "" else COPY.text("tutorial.next", "Next")
	_name.text = COPY.text("tutorial.speaker", "Nib")
	_show_chrome_skip(not (beat_id == "B54" or beat_id == "B55"))
	## Nathan lock: Next always clickable on continue (and similar talk-only) beats.
	## Hide only when the beat requires an item click, Take, choice, draft, spin, move, hover, etc.
	## Pop-in: toast chrome (no face / Next); continue lines auto-advance after reading.
	_apply_popin_chrome()
	_body_lock_key = ""
	_sync_next_slot()
	_go.z_index = 20
	_talk.z_index = 190
	var said: String = str(b.get("text", "")).to_lower()
	if said.find("survived all") >= 0 or said.find("venture deeper") >= 0 or said.find("come back") >= 0:
		world_open = true
	if beat_id == "B52" and line_n >= 2:
		## Last B52 line arms free play after this advance resolves via Main rig.
		pass
	## Pop-in toast stays readable at 14; guided tiny stays 12.
	var toast_font: int = 14 if popin_mode else 12
	_body.add_theme_font_size_override("normal_font_size", toast_font if _tiny else 20)
	_body.add_theme_font_size_override("bold_font_size", toast_font if _tiny else 20)
	_arm = 0.2
	_talk.reset_size()
	## Re-pin talk each beat so Next never sits under a stale layout.
	_pin_key = ""
	_pin_pos = Vector2.ZERO
	if beat_id != "":
		var line_key: String = beat_id if line_n <= 0 else "%s.%s" % [beat_id, line_n]
		var rig_now: String = rig if beat_id != prev_beat else ""
		beat_entered.emit(line_key, rig_now)
	if not hold:
		if not popin_mode:
			_pulse_face_on_beat()
		_play_line_fx()
	if not _typing and not hold:
		_arm_popin_auto_continue()


func enter_free() -> void:
	free_mode = true
	world_open = true
	_on_trigger = false
	wait = "free"
	focus_tag = ""
	force_id = ""
	allow = []
	_set_talk_on(false)
	_go.visible = false
	_show_chrome_skip(true)


func fire_trigger(ev: String) -> bool:
	if not free_mode or _on_trigger:
		return false
	for i in range(_beats.size()):
		var b: Dictionary = _beats[i]
		if str(b.get("branch", "")) != "trigger":
			continue
		if str(b.get("trigger", "")) != ev:
			continue
		## Jump to the first line of this trigger beat.
		var beat: String = str(b.get("beat", ""))
		var start_i: int = i
		while start_i > 0 and str(_beats[start_i - 1].get("beat", "")) == beat:
			start_i -= 1
		_saved_step = step
		_on_trigger = true
		free_mode = false
		step = start_i - 1
		advance()
		return true
	return false


func end_trigger_resume_free() -> void:
	_on_trigger = false
	free_mode = true
	if _saved_step >= 0:
		step = _saved_step
	enter_free()


func resume_after_free_at(beat: String) -> void:
	free_mode = false
	_on_trigger = false
	world_open = false
	for i in range(_beats.size()):
		if str(_beats[i].get("beat", "")) == beat:
			step = i - 1
			advance()
			return
	finished.emit()


func jump_to_beat(beat: String) -> void:
	free_mode = false
	_on_trigger = false
	for i in range(_beats.size()):
		if str(_beats[i].get("beat", "")) == beat:
			step = i - 1
			advance()
			return


func _wait_shows_next(w: String) -> bool:
	## Pop-in never uses Next — toast auto-advances or dismisses on the highlighted action.
	if popin_mode:
		return false
	## Talk-only beats show Next. Action gates hide it so the player must do the thing.
	if w == "continue" or w == "":
		return true
	## item:*, done/Take, choice, draft:*, spin, auto_spin, move, hover* — require the action.
	return false


## Guided dialogue: face + Next (or continue parchment). False in pop-in toast mode.
func is_blocking_dialogue_panel() -> bool:
	if popin_mode:
		return false
	if not _talk_on or _talk == null or not is_instance_valid(_talk) or not _talk.visible:
		return false
	return _go != null and _go.visible


## Non-blocking one-line Nib toast (pop-in). Face/Next must be hidden.
func is_popin_toast_visible() -> bool:
	if not popin_mode or not _talk_on:
		return false
	if _talk == null or not is_instance_valid(_talk) or not _talk.visible:
		return false
	if _go != null and _go.visible:
		return false
	if _face != null and _face.visible:
		return false
	if _name != null and bool(_name.visible):
		return false
	return true


func _apply_popin_chrome() -> void:
	## Toast chrome: body only. Guided restores face / name / Next layout.
	var toast: bool = popin_mode
	if _face != null and is_instance_valid(_face):
		_face.visible = not toast
	if _name != null and is_instance_valid(_name):
		_name.visible = not toast
	if _space_hint != null and is_instance_valid(_space_hint) and toast:
		_space_hint.modulate.a = 0.0
	if _talk != null and is_instance_valid(_talk):
		if toast:
			_talk.custom_minimum_size = Vector2(POPIN_TOAST_W, 0)
			_talk.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var sb: StyleBox = _talk.get_theme_stylebox("panel")
			if sb is StyleBoxFlat:
				var flat := sb as StyleBoxFlat
				flat.content_margin_left = 12
				flat.content_margin_right = 12
				flat.content_margin_top = 10
				flat.content_margin_bottom = 10
				flat.set_corner_radius_all(6)
		else:
			_talk.custom_minimum_size = Vector2(TALK_W, 0)
			var sb2: StyleBox = _talk.get_theme_stylebox("panel")
			if sb2 is StyleBoxFlat:
				var flat2 := sb2 as StyleBoxFlat
				flat2.content_margin_left = 16
				flat2.content_margin_right = 16
				flat2.content_margin_top = 16
				flat2.content_margin_bottom = 14
				flat2.set_corner_radius_all(8)
	if toast and _go != null and is_instance_valid(_go):
		_go.visible = false
		_go.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_go.modulate = Color(1, 1, 1, 0)
	if _hint != null and is_instance_valid(_hint):
		## Toast is one spoken line; action cues stay on the board pointer.
		_hint.visible = not toast


func _review_reel_holding() -> bool:
	## Ctrl+Shift+F9 stop must keep the toast on the listed beat (no auto-advance).
	if not is_inside_tree():
		return false
	var reel: Node = get_tree().root.get_node_or_null("ReviewReel")
	return reel != null and bool(reel.get("active"))


func _arm_popin_auto_continue() -> void:
	_popin_auto_t = -1.0
	if not popin_mode:
		return
	if _review_reel_holding():
		return
	if wait != "continue" and wait != "":
		return
	if not _talk_on or _typing or _prompt_held:
		return
	_popin_auto_t = POPIN_AUTO_CONTINUE_S


func nudge(msg: String) -> void:
	## Always show the caller message (e.g. "(click Take)" after Breastplate at Goblin).
	## Do not fall back to the beat's static hint — that hid mid-beat prompts and
	## the old `tut.hint = …` assignment crashed (no such property).
	_held_hint = msg
	if not _prompt_held:
		_hint.text = msg


func armed() -> bool:
	## Held prompts are not ready for bot shots / key progress.
	return _arm <= 0.0 and not _prompt_held


func is_typing() -> bool:
	return _typing


func prompt_held() -> bool:
	return _prompt_held


## Hide the current action prompt immediately (click Shield / Flail / Take / Spin).
## Does not clear wait/focus — Main still owns the armed gate until advance.
func dismiss_action_prompt() -> void:
	_prompt_held = false
	_held_hint = ""
	_typing = false
	_type_full = ""
	_type_shown = 0
	_type_total = 0
	_type_acc = 0.0
	if _hint != null:
		_hint.text = ""
	if _body != null:
		_body.clear()
		_body.visible_characters = -1
	_set_talk_on(false)
	set_spots([], [])
	_sync_next_slot()


func _host_overlay_anim_busy() -> bool:
	if not is_inside_tree():
		return false
	var host: Node = get_tree().root.get_node_or_null("Main")
	if host == null:
		return false
	if host.has_method("overlay_anim_busy"):
		return bool(host.overlay_anim_busy())
	## Fallback if Main is an older build without the helper.
	var slash: Variant = host.get("ability_slash")
	if slash != null and is_instance_valid(slash) and bool(slash.visible):
		return true
	if bool(host.get("_walker_busy")) or bool(host.get("_spin_inflight")):
		return true
	if bool(host.get("_slay_busy")) or int(host.get("_item_resolve_depth")) > 0:
		return true
	return false


func _release_held_prompt() -> void:
	if not _prompt_held:
		return
	if _host_overlay_anim_busy():
		return
	_prompt_held = false
	var spoken: String = _type_full
	if spoken == "":
		_set_talk_on(false)
		_hint.text = _held_hint
		_sync_next_slot()
		return
	_set_talk_on(true)
	visible = true
	_hint.text = _held_hint
	_type_shown = 0
	_type_acc = 0.0
	_typing = true
	if _body != null:
		_body.visible_characters = 0
	if vo_enabled and sfx and sfx.has_method("speak"):
		sfx.speak(&"nib", spoken)
	_apply_popin_chrome()
	_sync_next_slot()
	if not popin_mode:
		_pulse_face_on_beat()
	_play_line_fx()
	if is_inside_tree():
		_layout()


## The item this talk line rings when the next line to be shown waits for a click on
## that same item. Empty for every other line.
func _early_item_for_step() -> String:
	if wait != "continue" or not focus_tag.begins_with("item:"):
		return ""
	var i: int = step + 1
	while i < _beats.size():
		var nb: Dictionary = _beats[i]
		if _branch_shows(str(nb.get("branch", ""))):
			if str(nb.get("wait", "")) == focus_tag:
				return focus_tag.substr(5)
			return ""
		i += 1
	return ""


## The early item was clicked: step onto the "click it" line without showing it or
## running its set-up, so the caller can answer it at once.
func take_early_item() -> void:
	if early_item == "":
		return
	early_item = ""
	var i: int = step + 1
	while i < _beats.size() and not _branch_shows(str(_beats[i].get("branch", ""))):
		i += 1
	if i >= _beats.size():
		return
	var nb: Dictionary = _beats[i]
	step = i
	wait = str(nb.get("wait", "continue"))
	focus_tag = str(nb.get("focus", ""))
	beat_id = str(nb.get("beat", ""))
	line_n = int(nb.get("line", 0))


## Sound and movement that belong to one spoken line, played as the line appears.
func _play_line_fx() -> void:
	var key: String = beat_id if line_n <= 0 else "%s.%s" % [beat_id, line_n]
	if not WOMP_LINES.has(key):
		return
	if sfx and sfx.has_method("play_event"):
		sfx.play_event(&"tut.womp")
	if not JuiceUi.reduce_motion_enabled(self):
		_face_shake_t = WOMP_SHAKE_S


## Desk note "don't highlight anything" (B44) — talk only, no gold rings / finger.
func wants_no_highlight() -> bool:
	var blob: String = (_note_teach + "\n" + _note_deny).to_lower()
	return blob.find("don't highlight") >= 0 or blob.find("dont highlight") >= 0 or blob.find("do not highlight") >= 0


func spoken() -> String:
	if _body == null:
		return ""
	return _body.get_parsed_text() if _body.has_method("get_parsed_text") else _body.text


func follow(target: Control) -> void:
	_target = target


func set_spots(spots: Array, arrows: Array) -> void:
	## The board refreshes many times a line. Restarting the ring's grow-in each time
	## left the gold box hovering wide of its own cutout.
	var changed: bool = _spots_differ(_spots, spots)
	_spots = spots
	_arrows = arrows
	if _ink:
		if changed:
			_ink.on_spots_changed()
		_ink.queue_redraw()
	## Spots arrive after talk layout; nudge Nib clear of any gold ring that still overlaps.
	if is_inside_tree() and _talk_on and _talk != null and _talk.visible:
		_layout()


func _spots_differ(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return true
	for i in a.size():
		if not (a[i] is Rect2) or not (b[i] is Rect2):
			return true
		var ra: Rect2 = a[i]
		var rb: Rect2 = b[i]
		if ra.position.distance_to(rb.position) > 1.5 or (ra.size - rb.size).length() > 1.5:
			return true
	return false


func set_lift(on: bool) -> void:
	if lift_dim == on:
		return
	lift_dim = on
	_tween_shader_dim(_dim_target_a(), DIM_FADE_OPEN_S)
	if _ink:
		_ink.queue_redraw()
	if is_inside_tree():
		_push_dim(get_viewport_rect().size)


func _finish_type() -> void:
	_typing = false
	_type_shown = _type_total if _type_total > 0 else _bbcode_plain(_type_full).length()
	_body.visible_characters = -1
	_sync_next_slot()
	_arm_popin_auto_continue()


func _sync_next_slot() -> void:
	## Keep Next in the layout the whole time it will be used, so the box
	## does not grow and shove Nib down when the letters finish.
	if _go == null:
		return
	## Pop-in toast never shows Next.
	if popin_mode:
		_go.visible = false
		_go.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_go.modulate = Color(1, 1, 1, 0)
		if _go_show_prev:
			_stop_next_breath()
		_go_show_prev = false
		_apply_tip_tree_filter()
		return
	var slot: bool = _wait_shows_next(wait) and not _prompt_held and _talk_on
	_go.visible = slot
	var show: bool = slot and not _typing
	if show and not _go_show_prev:
		_reveal_next_button()
	elif not show and _go_show_prev:
		_stop_next_breath()
	_go_show_prev = show
	## Never disable the button. A disabled button still swallows the click.
	_go.disabled = false
	_go.mouse_filter = Control.MOUSE_FILTER_STOP if show else Control.MOUSE_FILTER_IGNORE
	## Keep alpha 1 when shown; fade-in handles reveal.
	if not show:
		_go.modulate = Color(1, 1, 1, 0)
	elif _go_juice_tw == null or not is_instance_valid(_go_juice_tw):
		_go.modulate = Color(1, 1, 1, 1)
	_go.z_index = 20
	_apply_tip_tree_filter()


func _apply_tip_tree_filter() -> void:
	## The row under the parchment is PASS, so it still catches Take when the
	## panel itself is IGNORE. Push IGNORE through the whole bubble on action beats.
	## Pop-in toast always passes clicks through.
	if _talk == null:
		return
	var through: bool = popin_mode or _modal_covering() or _tip_passes_clicks()
	_walk_tip_filter(_talk, through)


func _walk_tip_filter(n: Node, through: bool) -> void:
	if n is Control and n != _talk:
		var ctl := n as Control
		if ctl == _go or ctl == _skip:
			if through:
				ctl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		elif through or ctl.gui_input.get_connections().is_empty():
			ctl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		else:
			ctl.mouse_filter = Control.MOUSE_FILTER_STOP
	for c in n.get_children():
		_walk_tip_filter(c, through)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if is_inside_tree():
		for n in get_tree().get_nodes_in_group("authoring_overlay"):
			if _canvas_up(n):
				return
	_idle = 0.0
	var key_ok: bool = event.is_action_pressed("ui_accept")
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.physical_keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			key_ok = true
	if not key_ok:
		return
	get_viewport().set_input_as_handled()
	if _typing:
		_finish_type()
		return
	progress_key.emit()


func _paint_on_paper(spoken: String) -> String:
	## Tutorial prose: keyword highlights only — never Mad-Libs chrome on "this one".
	## Only stems this beat is teaching. "always" in ordinary English stays plain.
	## Direction A: paper inks + icon chips (hoverable via _wire_body_keywords).
	## Strip author [color]/[b] wrappers first so paint can attach chips once.
	## Leaving Jam's [color] tags in made paint early-return, then the typewriter
	## still counted those tags and scrambled the line mid-reveal.
	var plain_spoken: String = _strip_author_paint(spoken)
	var bb: String = UxStyle.paint(plain_spoken, true, "#7a2408", "", false, true, true, _taught_keyword_ids(), _paper_denied_ids(), true)
	## Match chip icons to the body font so a 24px glyph cannot sit on 16px letters.
	bb = _scale_paper_kw_icons(bb, _body_font_px if _body_font_px > 0 else 20)
	return bb


## Words Nib never dresses up as a keyword. "Facing" is plain English, not a rule
## word with a pop-up of its own, even where a line capitalises it.
const NEVER_KEYWORDS := ["facing"]


func _paper_denied_ids() -> PackedStringArray:
	var out: PackedStringArray = _denied_keyword_ids(_note_deny)
	for w in NEVER_KEYWORDS:
		if not out.has(w):
			out.append(w)
	return out


## Author desk sometimes bakes [color]/[b] onto tutorial lines. Unwrap to words.
func _strip_author_paint(raw: String) -> String:
	var t: String = raw
	if t.find("[") < 0:
		return t
	var rx := RegEx.new()
	## Drop only style wrappers. Keep [br] / urls if any already exist.
	if rx.compile("\\[/(?:color|b|i|u|outline_size|outline_color)\\]|\\[(?:color|outline_size|outline_color)=[^\\]]*\\]|\\[(?:b|i|u)\\]") == OK:
		t = rx.sub(t, "", true)
	return t


## [img=24x24] on a 16px line overlaps glyphs. Retarget to font_px (+4 for the chip).
func _scale_paper_kw_icons(bb: String, font_px: int) -> String:
	if bb.find("[img=") < 0:
		return bb
	var side: int = clampi(font_px + 4, 14, 22)
	var rx := RegEx.new()
	if rx.compile("\\[img=\\d+x\\d+") != OK:
		return bb
	return rx.sub(bb, "[img=%dx%d" % [side, side], true)


func _wire_body_keywords() -> void:
	if _body == null or _kw_tip == null:
		return
	var sample: String = _paint_on_paper(_type_full) if _type_full != "" else ""
	var has_kw: bool = sample.find("[url=kw:") >= 0 or str(_body.text).find("[url=kw:") >= 0
	if has_kw:
		_body.mouse_filter = Control.MOUSE_FILTER_STOP
		UxStyle.wire_def_hover(_body, _kw_tip, _talk if _talk else self)
	else:
		_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	## Next/Skip stay above the keyword card (buttons are siblings under talk box).
	if _go:
		_go.z_index = 5
	if _skip:
		_skip.z_index = 5


func _taught_keyword_ids() -> PackedStringArray:
	var allow: Dictionary = {}
	_add_focus_keywords(allow)
	_add_short_keywords(_note_teach, allow)
	_add_short_keywords(_visual_for_beat(beat_id), allow)
	for denied in _denied_keyword_ids(_note_deny):
		allow.erase(denied)
	var out := PackedStringArray()
	for id in allow.keys():
		out.append(str(id))
	return out


func _add_focus_keywords(allow: Dictionary) -> void:
	var fam := ""
	match focus_tag:
		"block", "block_done":
			fam = "block"
		"spin":
			fam = "spin"
		"atk":
			fam = "attack"
		"hp", "hp_math", "hearts":
			fam = "hp"
		"move_arrow":
			fam = "move"
		_:
			fam = ""
	if fam != "":
		allow[fam] = true


func _add_short_keywords(blob: String, allow: Dictionary) -> void:
	## Long stage directions ("it should always be fully visible") are not a lesson.
	for line in blob.split("\n"):
		var bit: String = line.strip_edges()
		if bit == "":
			continue
		var low: String = bit.to_lower()
		var scan: String = bit
		var on_at: int = low.find(" on:")
		if on_at >= 0:
			scan = bit.substr(on_at + 4)
		elif bit.split(" ").size() > 16:
			continue
		for raw_w in scan.replace(",", " ").replace(".", " ").replace(":", " ").split(" "):
			var w: String = raw_w.strip_edges().trim_prefix("'").trim_suffix("'").trim_prefix("\"").trim_suffix("\"").to_lower()
			var fam: String = UxStyle.keyword_family(w)
			if fam != "":
				allow[fam] = true


func _denied_keyword_ids(blob: String) -> PackedStringArray:
	var low: String = blob.to_lower()
	var denies: bool = low.find("don't format") >= 0 or low.find("do not format") >= 0 or low.find("remove formatting") >= 0 or low.find("don't color") >= 0 or low.find("do not color") >= 0
	if not denies:
		return PackedStringArray()
	var rx := RegEx.new()
	if rx.compile("['\"]([A-Za-z]+)['\"]") != OK:
		return PackedStringArray()
	var out := PackedStringArray()
	for m in rx.search_all(blob):
		var fam: String = UxStyle.keyword_family(str(m.get_string(1)).to_lower())
		if fam != "" and not out.has(fam):
			out.append(fam)
	return out


func _visual_for_beat(id: String) -> String:
	if id == "":
		return ""
	if _desk_visuals.is_empty():
		_desk_visuals["_loaded"] = true
		if FileAccess.file_exists("res://data/tutorial-desk.json"):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/tutorial-desk.json"))
			if typeof(parsed) == TYPE_DICTIONARY:
				var beats: Variant = (parsed as Dictionary).get("beats", {})
				if typeof(beats) == TYPE_DICTIONARY:
					_desk_visuals = beats
	return str(_desk_visuals.get(id, ""))


func _branch_shows(br: String) -> bool:
	if br == "" or br == "join":
		return true
	## Trigger / skip-only rows stay out of the linear Yes path.
	if br == "trigger" or br == "skip_only":
		return _on_trigger and (br == "trigger")
	if br == choice or (land != "" and br == land):
		return true
	if branch_ok.is_valid():
		return bool(branch_ok.call(br))
	return false


func _process(delta: float) -> void:
	_sync_talk_layer()
	if _prompt_held:
		_release_held_prompt()
	if not visible:
		return
	_arm = maxf(0.0, _arm - delta)
	_idle += delta
	if _typing:
		var budget: int = _type_total if _type_total > 0 else maxi(1, _bbcode_plain(_type_full).length())
		_type_acc += delta * COMFORT.talk_cps_for(self, TYPE_CPS)
		while _type_acc >= 1.0 and _type_shown < budget:
			_type_acc -= 1.0
			_type_shown += 1
		_body.visible_characters = _type_shown
		if _type_shown >= budget:
			_finish_type()
	_sync_next_slot()
	## Pop-in continue: auto-advance after the toast finishes typing (no Next).
	## Review reel holds the beat so stop captions stay accurate.
	if popin_mode and _popin_auto_t >= 0.0 and not _typing and not _prompt_held and not _review_reel_holding():
		_popin_auto_t -= delta
		if _popin_auto_t <= 0.0:
			_popin_auto_t = -1.0
			continued.emit()
	elif popin_mode and _review_reel_holding():
		_popin_auto_t = -1.0
	var host: Node = get_tree().root.get_node_or_null("Main")
	if host != null:
		var slash: Variant = host.get("ability_slash")
		var slash_up: bool = slash != null and is_instance_valid(slash) and bool(slash.visible)
		var want: bool = bool(host.get("_walker_busy")) or slash_up
		if host.has_method("overlay_anim_busy"):
			want = want or bool(host.overlay_anim_busy())
		if want != lift_dim:
			set_lift(want)
	if _space_hint != null:
		## Always show the Space line while waiting on continue (SP-10 blink alone is not enough).
		## Pop-in never shows it — toast only.
		var waiting_space: bool = (not popin_mode) and _wait_shows_next(wait) and not _typing
		var pulse: float = 0.72 + 0.28 * absf(sin(_idle * 4.5)) if waiting_space else 0.0
		var step_a: float = delta / 0.28
		_space_hint.modulate.a = move_toward(_space_hint.modulate.a, pulse, step_a)
	if not popin_mode and not _frames.is_empty() and _face != null:
		_fi += delta * 5.0
		var n: int = _frames.size()
		_face.texture = _frames[int(_fi) % n]
		var bob_amp: float = 4.0 if _typing else 2.0
		_face_bob_off = sin(_fi * 1.4) * bob_amp
		_face.position.y = _face_bob_off
		## Womp: a quick side-to-side shake that dies away. Layout does not touch x.
		var shake_x: float = 0.0
		if _face_shake_t > 0.0:
			_face_shake_t = maxf(0.0, _face_shake_t - delta)
			var left: float = _face_shake_t / WOMP_SHAKE_S
			shake_x = sin((WOMP_SHAKE_S - _face_shake_t) * 62.0) * WOMP_SHAKE_PX * left
		_face.position.x = shake_x
	_layout()
	if _ink:
		_ink.queue_redraw()


func _layout() -> void:
	var vp: Vector2 = get_viewport_rect().size
	if _dimmer:
		_dimmer.position = Vector2.ZERO
		_dimmer.size = vp
	if _ink:
		_ink.position = Vector2.ZERO
		_ink.size = vp
	_layout_chrome_skip()
	if _space_hint != null:
		_space_hint.position = Vector2(24.0, vp.y - 46.0)
		_space_hint.size = Vector2(maxf(120.0, vp.x - 48.0), 36.0)
	_lock_talk_body(vp)
	_push_dim(vp)
	_ring.visible = false
	_place_dims(Rect2(), vp)
	_apply_popin_chrome()
	var face_s: float = 1.0 + 1.125 * nib_close
	if _face != null and not popin_mode:
		var face_px: float = 96.0 * face_s
		_face.custom_minimum_size = Vector2(face_px, face_px)
		## Keep Nib's face bob from shoving the body text under the top margin.
		_face.position.y = _face_bob_off
	_talk.reset_size()
	var ts: Vector2 = _talk.get_combined_minimum_size()
	var outer: float = _talk_outer_width(vp)
	ts.x = maxf(ts.x, outer)
	## Lock the wrap width via custom_minimum_size only. Forcing size.x every frame
	## fought RichTextLabel's img chip advance and stacked glyphs on icons (B41).
	if _body != null:
		var col_w: float = _talk_text_width(vp)
		_body.custom_minimum_size.x = col_w
	_talk.size = ts
	if ts.y < 8.0:
		return
	## Stay on the right. A spotlight on the wheel used to shove this box to the left.
	var pos := Vector2(vp.x - ts.x - 16.0, clampf((vp.y - ts.y) * 0.28, 16.0, vp.y - ts.y - 16.0))
	## nib_close: Nib steps toward the middle of the screen, larger, for a direct aside.
	if nib_close > 0.0:
		pos.x -= 160.0 * nib_close
		pos.y += 36.0 * nib_close
	var key: String = "%s|%s|%s" % [step, wait, focus_tag]
	if key == _pin_key and _pin_pos != Vector2.ZERO:
		pos.y = _pin_pos.y
	pos.x = clampf(pos.x, 12.0, maxf(12.0, vp.x - ts.x - 12.0))
	pos.y = clampf(pos.y, 12.0, maxf(12.0, vp.y - ts.y - 12.0))
	## If a gold ring still intersects the talk box, slide Nib clear (left / up / down).
	pos = _nudge_talk_clear_of_spots(Rect2(pos, ts), vp)
	_pin_key = key
	_pin_pos = pos
	_talk.global_position = pos + Vector2(0.0, _talk_slide_y)


func _talk_outer_width(vp: Vector2) -> float:
	## Pop-in: compact toast — prefer one wrapped line, never the full dialogue plate.
	if popin_mode:
		var plain_p: String = _bbcode_plain(_strip_author_paint(_type_full))
		if plain_p.length() > 70:
			return clampf(vp.x * 0.32, POPIN_TOAST_W, 420.0)
		return POPIN_TOAST_W
	## Long keyword-dense lines (Move teach, Fangs explain) need a wider parchment
	## so the finished sentence wraps inside the box instead of clipping mid-word.
	## Chip icons add ~font_px horizontal each; pad so "Movement" stays on one line.
	var base: float = clampf(vp.x * 0.28, TALK_W, vp.x * 0.38) + 80.0 * nib_close
	var plain: String = _bbcode_plain(_strip_author_paint(_type_full))
	if plain.length() > 90:
		base = maxf(base, clampf(vp.x * 0.36, TALK_W + 60.0, vp.x * 0.46))
	elif plain.length() > 60:
		base = maxf(base, clampf(vp.x * 0.32, TALK_W + 24.0, vp.x * 0.42))
	return maxf(TALK_W, base)


## Slide the talk box so it does not sit under a gold teach ring.
func _nudge_talk_clear_of_spots(box: Rect2, vp: Vector2) -> Vector2:
	var pos: Vector2 = box.position
	if _spots.is_empty():
		return pos
	var trial := Rect2(pos, box.size)
	if not _hits_spot(trial):
		return pos
	## Any near-top teach (deck, goal strip): prefer sliding Nib down/left so the
	## talk box clears the highlight — shared rule, not a B11-only branch.
	var spot_top: bool = false
	for s in _spots:
		if s is Rect2:
			var sr: Rect2 = s as Rect2
			## Wholly inside the top band (the deck card). A move arrow that only starts
			## up there is not a "top" teach: Nib steps up past it instead of dropping.
			if sr.end.y < vp.y * 0.32:
				spot_top = true
				break
	## Prefer left (away from right-side arcs / Move teach), then up, then down.
	## Move-arc rings are tall — need larger steps than the first-pass deltas (B41).
	var deltas: Array = [
		Vector2(-48.0, 0.0), Vector2(-96.0, 0.0), Vector2(-140.0, 0.0), Vector2(-200.0, 0.0),
		Vector2(-240.0, 0.0), Vector2(-280.0, 0.0), Vector2(-320.0, 0.0), Vector2(-360.0, 0.0),
		Vector2(0.0, -40.0), Vector2(0.0, -80.0), Vector2(0.0, -120.0), Vector2(0.0, -160.0),
		## The wheel is the real-outing size now, so the move arrows sit higher: allow
		## a longer step up before ever dropping onto the monster plate below.
		Vector2(0.0, -200.0), Vector2(0.0, -240.0),
		Vector2(0.0, 40.0), Vector2(0.0, 80.0), Vector2(0.0, 120.0), Vector2(0.0, 160.0),
		Vector2(-120.0, -80.0), Vector2(-160.0, -100.0), Vector2(-200.0, -60.0),
		Vector2(-240.0, -80.0), Vector2(-280.0, -40.0),
		Vector2(-120.0, 60.0), Vector2(-180.0, 80.0), Vector2(-220.0, 100.0),
	]
	if spot_top:
		deltas = [
			Vector2(0.0, 80.0), Vector2(0.0, 120.0), Vector2(0.0, 160.0), Vector2(0.0, 200.0),
			Vector2(-80.0, 100.0), Vector2(-140.0, 120.0), Vector2(-200.0, 140.0),
			Vector2(-48.0, 0.0), Vector2(-96.0, 0.0), Vector2(-140.0, 0.0), Vector2(-200.0, 0.0),
			Vector2(-240.0, 0.0), Vector2(-280.0, 0.0),
			Vector2(-120.0, 60.0), Vector2(-180.0, 80.0),
		]
	for d in deltas:
		var next: Vector2 = pos + d
		next.x = clampf(next.x, 12.0, maxf(12.0, vp.x - box.size.x - 12.0))
		next.y = clampf(next.y, 12.0, maxf(12.0, vp.y - box.size.y - 12.0))
		if not _hits_spot(Rect2(next, box.size)):
			return next
	## Last resort: park just left of every spot that intersects the default seat.
	var clear_x: float = pos.x
	var clear_y: float = pos.y
	for s in _spots:
		if s is Rect2 and trial.intersects(s):
			var hit: Rect2 = s as Rect2
			clear_x = minf(clear_x, hit.position.x - box.size.x - 16.0)
			if spot_top:
				clear_y = maxf(clear_y, hit.end.y + 16.0)
	if clear_x < pos.x - 4.0 or (spot_top and clear_y > pos.y + 4.0):
		var forced := Vector2(
			clampf(clear_x, 12.0, maxf(12.0, vp.x - box.size.x - 12.0)),
			clampf(clear_y if spot_top else pos.y, 12.0, maxf(12.0, vp.y - box.size.y - 12.0))
		)
		if not _hits_spot(Rect2(forced, box.size)):
			return forced
		forced.y = clampf(forced.y + (80.0 if spot_top else -100.0), 12.0, maxf(12.0, vp.y - box.size.y - 12.0))
		return forced
	return pos


func _talk_text_width(vp: Vector2) -> float:
	## Same width the parchment will give the line. The old formula shrank
	## this whenever a spotlight was up, then the panel stayed 420 wide,
	## so the height was measured for a different wrap than the one drawn.
	var face_s: float = 1.0 + 1.125 * nib_close
	var face_w: float = 0.0 if popin_mode else (64.0 * face_s)
	var margin_x: float = 32.0
	if _talk != null:
		var sb: StyleBox = _talk.get_theme_stylebox("panel")
		if sb != null:
			margin_x = sb.get_margin(SIDE_LEFT) + sb.get_margin(SIDE_RIGHT)
	var min_w: float = 160.0 if popin_mode else 200.0
	return maxf(min_w, _talk_outer_width(vp) - margin_x - 12.0 - face_w)


func _bbcode_plain(bb: String) -> String:
	var out := ""
	var i := 0
	while i < bb.length():
		if bb.substr(i, 1) == "[":
			var end := bb.find("]", i)
			if end < 0:
				out += bb.substr(i)
				break
			var tag := bb.substr(i + 1, end - i - 1).to_lower().strip_edges()
			if tag == "br" or tag == "p" or tag == "/p":
				out += "\n"
			i = end + 1
			continue
		out += bb.substr(i, 1)
		i += 1
	return out


func _bbcode_wrap_height(bb: String, width: float, font_px: int) -> float:
	## Painted keywords are color tags. Measuring the raw string counted
	## those tags as letters and made the box too tall. The visible words,
	## at the column width the parchment actually uses, match the label.
	var font: Font = _body.get_theme_default_font() if _body != null else null
	if font == null:
		font = ThemeDB.fallback_font
	var plain := _bbcode_plain(bb)
	var h: float = font.get_multiline_string_size(plain, HORIZONTAL_ALIGNMENT_LEFT, maxf(40.0, width), font_px).y
	## Outline on keywords draws outside the line. Keep the last line intact.
	return h + 18.0


func _lock_talk_body(vp: Vector2) -> void:
	## Size the parchment for the finished line, Nib, and Next before any
	## letter is shown. visible_characters must not change that height.
	if _talk == null or _body == null:
		return
	var font_px: int = (14 if popin_mode else 12) if _tiny else 20
	var col_w: float = _talk_text_width(vp)
	## Keep font ≥ 18 when keyword chips are present so img chips cannot crush letters.
	_body_font_px = font_px
	var painted: String = _paint_on_paper(_type_full)
	var has_chip: bool = painted.find("[img=") >= 0
	var est: float = _bbcode_wrap_height(painted, col_w, font_px) if _type_full != "" else 0.0
	var cap: float = maxf(160.0, vp.y - 28.0)
	## Pop-in toast: body only — no face / name / Next chrome budget.
	var chrome: float = 24.0 if popin_mode else (28.0 + 28.0 + 24.0 + 18.0)
	if (not popin_mode) and _wait_shows_next(wait):
		chrome += 64.0
	var room: float = maxf(48.0, cap - chrome)
	## Prefer a wider column (already in _talk_outer_width) over shrinking past chip size.
	var min_font: int = 18 if has_chip else 16
	if not _tiny and est > room and font_px > min_font:
		font_px = min_font
		_body_font_px = font_px
		_body.add_theme_font_size_override("normal_font_size", font_px)
		_body.add_theme_font_size_override("bold_font_size", font_px)
		painted = _paint_on_paper(_type_full)
		est = _bbcode_wrap_height(painted, col_w, font_px) if _type_full != "" else 0.0
	elif not _tiny:
		_body_font_px = 20
		_body.add_theme_font_size_override("normal_font_size", 20)
		_body.add_theme_font_size_override("bold_font_size", 20)
	var key: String = "%s|%d|%d|%s" % [_type_full, int(col_w), font_px, str(_wait_shows_next(wait))]
	if key != _body_lock_key or _body_lock_h + 1.0 < est:
		var shown: int = _body.visible_characters
		_body.fit_content = true
		_body.scroll_active = false
		_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body.clip_contents = false
		_body.custom_minimum_size = Vector2(col_w, 0)
		_body.size = Vector2(col_w, 32)
		_body.visible_characters = -1
		## Outline + keyword chips need headroom so ascenders are not shaved by the
		## parchment top margin (B41 "Great" tops clipped).
		var full_h: float = maxf(_body.get_content_height() + 22.0, est)
		if full_h > room:
			## Last resort: allow scroll, but keep enough height that one full line shows.
			_body.scroll_active = true
			full_h = room
		else:
			_body.scroll_active = false
		_body_lock_h = full_h
		_body_lock_key = key
		_body.visible_characters = shown
	## fit_content would shrink the label down to the letters typed so far.
	_body.fit_content = false
	_body.custom_minimum_size = Vector2(col_w, _body_lock_h)
	_body.size = Vector2(col_w, _body_lock_h)


func _hits_spot(box: Rect2) -> bool:
	for s in _spots:
		if s is Rect2 and box.intersects(s):
			return true
	return false


func _plate_rects() -> Array:
	var host: Node = get_tree().root.get_node_or_null("Main")
	if host == null or not host.has_method("tutorial_item_plate_rects"):
		return []
	var got: Variant = host.tutorial_item_plate_rects()
	return got if typeof(got) == TYPE_ARRAY else []


func _visual_holes() -> Array:
	## The item hover card is a hole of its own, so the dim never grays it.
	var holes: Array = []
	for r in _plate_rects():
		if r is Rect2 and holes.size() < 8:
			var plate: Rect2 = r
			if lift_dim:
				plate.position += Vector2(0.0, -4.0)
			holes.append(plate)
	## The cutout is the gold box, edge for edge, the whole time the box grows in.
	for s in _spots:
		if holes.size() >= 8:
			break
		if s is Rect2 and _ink != null:
			holes.append((s as Rect2).grow(_ink.ring_pad(s)))
		else:
			holes.append(s)
	return holes


func _push_dim(_vp: Vector2) -> void:
	if _dimmer == null or _dimmer.material == null:
		return
	var mat: ShaderMaterial = _dimmer.material as ShaderMaterial
	var origin: Vector2 = _dimmer.global_position
	var holes: Array = _visual_holes()
	var packed: Array[Vector4] = []
	for i in 8:
		if i < holes.size() and holes[i] is Rect2:
			var r: Rect2 = holes[i]
			packed.append(Vector4(r.position.x - origin.x, r.position.y - origin.y, r.size.x, r.size.y))
		else:
			packed.append(Vector4.ZERO)
	for i in 8:
		mat.set_shader_parameter("h%d" % i, packed[i])
	mat.set_shader_parameter("hole_n", mini(holes.size(), 8))
	mat.set_shader_parameter("view_size", _dimmer.size)
	var dim_target: float = _dim_target_a()
	if _dim_a_tw == null or not is_instance_valid(_dim_a_tw):
		_dim_a_shown = dim_target
	mat.set_shader_parameter("dim_a", _dim_a_shown)


func _place_dims(hole: Rect2, vp: Vector2) -> void:
	## Click shield under Nib. Talk/Skip sit later in the tree so they keep their clicks.
	## Continue/typing: full-board block (no loot behind the dialog).
	## Armed waits: carve one hole around spotlight spots so the required control works.
	## Pop-in never blocks the board — rings + toast only.
	if world_open or popin_mode:
		for i in range(4):
			_dim[i].visible = false
			_dim[i].mouse_filter = Control.MOUSE_FILTER_IGNORE
			_dim[i].size = Vector2.ZERO
		return
	## Continue normally blocks the board. Item-teach lines leave the hotbar hoverable.
	var block_world: bool = (wait == "continue" or _typing or wait == "" or wait == "auto_spin") and not item_hover_open and early_item == ""
	var primary := Rect2()
	if not block_world:
		for s in _spots:
			if s is Rect2 and (s as Rect2).size.x >= 8.0 and (s as Rect2).size.y >= 8.0:
				if primary.size.x < 8.0:
					primary = s
				else:
					primary = primary.merge(s)
		if item_hover_open:
			var host: Node = get_tree().root.get_node_or_null("Main")
			if host != null and host.has_method("tutorial_hotbar_rect"):
				var hb: Variant = host.tutorial_hotbar_rect()
				if hb is Rect2 and (hb as Rect2).size.x >= 8.0 and (hb as Rect2).size.y >= 8.0:
					primary = hb if primary.size.x < 8.0 else primary.merge(hb)
	if primary.size.x < 8.0:
		_dim[0].position = Vector2.ZERO
		_dim[0].size = vp
		_dim[0].visible = true
		_dim[0].mouse_filter = Control.MOUSE_FILTER_STOP
		for i in range(1, 4):
			_dim[i].size = Vector2.ZERO
			_dim[i].visible = false
			_dim[i].mouse_filter = Control.MOUSE_FILTER_IGNORE
		return
	_dim[0].position = Vector2.ZERO
	_dim[0].size = Vector2(vp.x, maxf(0.0, primary.position.y))
	_dim[1].position = Vector2(0.0, primary.end.y)
	_dim[1].size = Vector2(vp.x, maxf(0.0, vp.y - primary.end.y))
	_dim[2].position = Vector2(0.0, primary.position.y)
	_dim[2].size = Vector2(maxf(0.0, primary.position.x), primary.size.y)
	_dim[3].position = Vector2(primary.end.x, primary.position.y)
	_dim[3].size = Vector2(maxf(0.0, vp.x - primary.end.x), primary.size.y)
	for i in range(4):
		var on: bool = _dim[i].size.x >= 1.0 and _dim[i].size.y >= 1.0
		_dim[i].visible = on
		_dim[i].mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE


## Pop-in script: keep every action wait, plus a short comedy/story spine of continue
## lines. Pure recap continues are dropped so the board stays the teacher.
static func popin_beats(all: Array) -> Array:
	var out: Array = []
	for raw in all:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = raw
		var w: String = str(row.get("wait", "continue"))
		var beat: String = str(row.get("beat", ""))
		if w != "continue" and w != "":
			out.append(row)
			continue
		if POPIN_KEEP_CONTINUE.get(beat, false):
			## One-line toast: keep the first continue of a keep-beat, plus side-effect lines.
			var line_n: int = int(row.get("line", 0))
			var key: String = str(row.get("key", ""))
			if key.ends_with(".3") and beat == "B38":
				out.append(row)
				continue
			## Hardcoded seating / exit hooks that live on line 2+ (audit before cutting).
			if beat == "B11" and line_n >= 2:
				out.append(row)
				continue
			if beat == "B20" and (line_n == 4 or line_n == 6):
				out.append(row)
				continue
			if beat == "B32" and (line_n == 1 or line_n == 4):
				out.append(row)
				continue
			if line_n <= 1 or beat == "B50":
				out.append(row)
	return out


## The short tutorial's lines, cut from the full list. Everything before the Shark fight
## stays as written. `wrap_lines` are said next, then the closing lines and any
## trigger or skip rows. If the list does not have both marker beats, it comes back whole.
static func short_beats(all: Array, wrap_lines: Array) -> Array:
	var cut := -1
	var resume := -1
	for i in all.size():
		if typeof(all[i]) != TYPE_DICTIONARY:
			continue
		var b: String = str(all[i].get("beat", ""))
		if cut < 0 and b == SHORT_CUT_BEAT:
			cut = i
		if resume < 0 and b == SHORT_RESUME_BEAT:
			resume = i
	if cut <= 0 or resume <= cut:
		return all
	var out: Array = all.slice(0, cut)
	var template: Dictionary = all[resume]
	for n in wrap_lines.size():
		var w: Dictionary = template.duplicate(true)
		w["key"] = "tutorial.short.wrap.%d" % (n + 1)
		w["beat"] = "W1"
		w["line"] = n + 1
		w["text"] = str(wrap_lines[n])
		w["hint"] = ""
		w["focus"] = ""
		w["wait"] = "continue"
		w["force"] = ""
		w["then_focus"] = ""
		w["branch"] = ""
		w["rig"] = ""
		out.append(w)
	out.append_array(all.slice(resume))
	return out


func _load_beats() -> Array:
	var lines: Array = COPY.tutorial_lines()
	if not lines.is_empty():
		return lines
	var raw: String = COPY.text("tutorial.beat.01.body", "")
	if raw.find("(Click") >= 0 or raw.find("(Highlight") >= 0:
		var scripted: Array = _parse_nib_script(raw)
		if scripted.size() >= 8:
			return scripted
	## The old thief-story tutorial (BEATS) is never shown any more (Nathan, 2026-12-20).
	## With no tutorial lines at all, the guide has nothing to say and finishes at once.
	push_warning("tutorial_guide: no tutorial lines in player-copy; nothing to show")
	return []


## Retired: the spare tutorial from the thief story. Kept, not called.
func _legacy_beats() -> Array:
	var out: Array = []
	for i in BEATS.size():
		var b: Dictionary = BEATS[i].duplicate(true)
		var n: String = "%02d" % (i + 1)
		b["text"] = COPY.text("tutorial.beat.%s.body" % n, str(b.get("text", "")))
		b["hint"] = COPY.text("tutorial.beat.%s.hint" % n, str(b.get("hint", "")))
		b["go"] = COPY.text("tutorial.beat.%s.go" % n, str(b.get("go", "Alright")))
		out.append(b)
	return out


func _fix_mojibake(s: String) -> String:
	return COPY.fix_mojibake(s)


func _new_beat() -> Dictionary:
	return {
		"text": "",
		"hint": "",
		"focus": "",
		"wait": "continue",
		"go": "Next",
		"force": "",
		"then_focus": "",
		"branch": "",
		"nib": 0.0,
		"tiny": false,
	}


func _parse_nib_script(raw: String) -> Array:
	var lines: PackedStringArray = _fix_mojibake(raw).split("\n")
	var out: Array = []
	var cur: Dictionary = _new_beat()
	var branch := ""
	var nib: float = 0.0
	for line in lines:
		var t: String = line.strip_edges()
		if t == "":
			continue
		if t.begins_with("---"):
			_flush_beat(out, cur)
			cur = _new_beat()
			var low: String = t.to_lower()
			if low.find("landed on the wizard") >= 0:
				branch = "wizard"
			elif low.find("landed on the golem") >= 0:
				branch = "golem"
			elif low.find("landed on the goblin") >= 0:
				branch = "goblin"
			elif low.find("golem is still") >= 0:
				branch = "golem_waiting"
			elif low.find("goblin is still") >= 0:
				branch = "goblin_waiting"
			elif low.find("da boot") >= 0 or (low.find("the boot") >= 0 and low.find("chose") >= 0):
				branch = "boot"
			elif low.find("take 3") >= 0:
				branch = "take"
			elif low.find("join") >= 0:
				branch = "join"
			continue
		if t.begins_with("(") and _is_direction_line(t):
			if t.to_lower().find("y'know") >= 0 or t.to_lower().find("tiny text") >= 0:
				_flush_beat(out, cur)
				cur = _new_beat()
				cur["text"] = _tiny_aside(t)
				cur["tiny"] = true
				cur["nib"] = nib
				cur["branch"] = branch
				_apply_direction(cur, t)
				continue
			_apply_direction(cur, t)
			nib = float(cur.get("nib", nib))
			if _direction_ends_beat(t):
				cur["nib"] = nib
				cur["branch"] = branch
				_flush_beat(out, cur)
				cur = _new_beat()
				cur["nib"] = nib
				cur["branch"] = branch
			continue
		if str(cur.get("text", "")) != "" and str(cur.get("wait", "continue")) != "continue":
			cur["nib"] = nib
			cur["branch"] = branch
			_flush_beat(out, cur)
			cur = _new_beat()
		if str(cur.get("text", "")) != "":
			cur["text"] = str(cur["text"]) + "\n" + t
		else:
			cur["text"] = t
		cur["nib"] = nib
		cur["branch"] = branch
	cur["nib"] = nib
	cur["branch"] = branch
	_flush_beat(out, cur)
	return out


func _is_direction_line(t: String) -> bool:
	var low: String = t.to_lower()
	if low.begins_with("(click") or low.begins_with("(highlight") or low.begins_with("(take") or low.begins_with("(turn") or low.begins_with("(sprite") or low.begins_with("(comes") or low.begins_with("(returns") or low.begins_with("(nib") or low.begins_with("(only now") or low.begins_with("(when the") or low.begins_with("(the player") or low.begins_with("(animates") or low.begins_with("(vignette") or low.begins_with("(in very tiny"):
		return true
	return t.begins_with("(") and t.ends_with(")") and t.length() < 120 and low.find("highlight") >= 0


func _direction_ends_beat(t: String) -> bool:
	var low: String = t.to_lower()
	if low.begins_with("(click") or low.begins_with("(take") or low.begins_with("(turn") or low.begins_with("(the player") or low.begins_with("(when the user hovers"):
		return true
	if low.begins_with("(only now") or low.begins_with("(vignette") or low.begins_with("(animates"):
		return true
	return false


func _tiny_aside(t: String) -> String:
	var inner: String = t
	if inner.begins_with("(") and inner.ends_with(")"):
		inner = inner.substr(1, inner.length() - 2)
	var cut: int = inner.find("y'know")
	if cut >= 0:
		return "(" + inner.substr(cut).strip_edges().trim_suffix(")") + ")"
	return "(y'know, cause of the round dungeon...)"


func _apply_direction(cur: Dictionary, t: String) -> void:
	var low: String = t.to_lower()
	if low.find("closer") >= 0 or low.find("close to") >= 0 or low.find("leaning") >= 0 or low.find("80%") >= 0:
		cur["nib"] = 0.85 if low.find("80%") >= 0 else 0.55
	if low.find("returns") >= 0 or low.find("original position") >= 0 or low.find("returns to his") >= 0:
		cur["nib"] = 0.0
	if low.find("center screen") >= 0:
		cur["nib"] = 0.4
	if low.find("got it") >= 0:
		cur["go"] = "Got It"
		cur["wait"] = "continue"
	elif low.find("click 'next'") >= 0 or low.find("click to continue") >= 0 or low.find("click 'got") >= 0:
		cur["wait"] = "continue"
		if str(cur.get("go", "")) == "":
			cur["go"] = "Next"
	if low.find("highlights begin") >= 0 or (low.find("click begin") >= 0 and low.find("click 'next'") < 0):
		cur["focus"] = "begin"
		cur["hint"] = "(click Begin)"
	if low.find("click 'spin'") >= 0 or low.find("click spin") >= 0 or low.find("click the wizard") >= 0:
		cur["wait"] = "spin"
		cur["focus"] = "spin"
		cur["force"] = ""
		cur["hint"] = "(click Spin)"
		if low.find("golem") >= 0:
			cur["force"] = "golem"
		elif low.find("goblin") >= 0:
			cur["force"] = "goblin"
	if low.find("only now") >= 0:
		cur["wait"] = "auto_spin"
		cur["focus"] = "spin"
		cur["force"] = "golem"
		cur["hint"] = ""
	if low.find("sai") >= 0 and (low.find("click") >= 0 or low.find("highlight") >= 0 or low.find("use") >= 0):
		cur["focus"] = "item:sai"
		if low.find("click") >= 0 or low.find("use it") >= 0:
			cur["wait"] = "item:sai"
			cur["hint"] = "(click the Sai)"
	if low.find("helmet") >= 0 and (low.find("click") >= 0 or low.find("highlight") >= 0):
		cur["focus"] = "item:helmet"
		if low.find("click the helmet") >= 0:
			cur["wait"] = "item:helmet"
			cur["hint"] = "(click Helmet)"
	if (low.find("da boot") >= 0 or low.find("the boot") >= 0) and low.find("take 3") >= 0:
		cur["wait"] = "choice"
		cur["focus"] = "item:da_boot"
		cur["hint"] = "(click The Boot, or Take 3)"
	elif low.find("da boot") >= 0 or low.find("the boot") >= 0:
		cur["focus"] = "item:da_boot"
	if low.find("safe") >= 0 and (low.find("click") >= 0 or low.find("highlight") >= 0):
		cur["focus"] = "done"
		if low.find("click 'safe'") >= 0 or low.find("click safe") >= 0:
			cur["wait"] = "done"
			cur["hint"] = "(click Safe)"
	if low.find("when the user hovers") >= 0:
		var blob: String = (str(cur.get("text", "")) + " " + str(cur.get("focus", ""))).to_lower()
		var item_focus: bool = str(cur.get("focus", "")).begins_with("item:")
		if blob.find("monster") >= 0 and not item_focus:
			cur["wait"] = "hover_shift"
			cur["focus"] = "wheel"
			cur["then_focus"] = "inspect"
			cur["hint"] = "(hover the monster)"
		elif item_focus or blob.find("item") >= 0 or blob.find("boot") >= 0 or blob.find("helmet") >= 0:
			cur["wait"] = "hover_item"
			if not item_focus:
				cur["focus"] = "hotbar"
			cur["hint"] = "(hover the item)"
		else:
			cur["wait"] = "hover_shift"
			cur["focus"] = "wheel"
			cur["then_focus"] = "inspect"
			cur["hint"] = "(hover the monster)"
	elif low.find("hovers and holds") >= 0 or low.find("hover over any monster") >= 0 or (low.find("hover") >= 0 and low.find("monster") >= 0):
		cur["wait"] = "hover_shift"
		cur["focus"] = "wheel"
		cur["then_focus"] = "inspect"
		cur["hint"] = "(hover a monster)"
	if low.find("empty slice") >= 0 or low.find("corridor") >= 0:
		cur["focus"] = "empty"
	elif low.find("dungeon wheel") >= 0 or low.find("monster card") >= 0 or low.find("2 random") >= 0:
		cur["focus"] = "wheel"
	if (low.find("hotbar") >= 0 or low.find("your loot") >= 0) and not str(cur.get("focus", "")).begins_with("item:"):
		cur["focus"] = "hotbar"
	if low.find("healthbar") >= 0 or low.find("6 health") >= 0 or (low.find("player hp") >= 0 and low.find("golem") < 0):
		cur["focus"] = "hearts"
	if low.find("attack icon") >= 0:
		cur["focus"] = "atk"
	if low.find("hp icon") >= 0 or low.find("golem's hp") >= 0 or low.find("both player hp") >= 0:
		cur["focus"] = "hp"
	if low.find("both player hp") >= 0:
		cur["focus"] = "hp_math"
	if low.find("block icon") >= 0:
		cur["focus"] = "block"
	if low.find("detail view") >= 0 or low.find("the details") >= 0:
		cur["focus"] = "inspect"
	# Hover-and-hold has to land on the monster. "Highlight the details" is the panel they should see after that, not the hole that blocks the wheel.
	if str(cur.get("wait", "")) == "hover_shift" or str(cur.get("wait", "")) == "hover":
		cur["focus"] = "wheel"
		if low.find("the details") >= 0 or low.find("detail view") >= 0:
			cur["then_focus"] = "inspect"
	if low.find("dungeon deck") >= 0:
		cur["focus"] = "deck"
	if low.find("take the shuriken") >= 0:
		cur["wait"] = "draft:shuriken"
		cur["focus"] = "draft"
		cur["hint"] = "(take the Shuriken)"
	elif low.find("shuriken") >= 0 and low.find("click") >= 0:
		cur["wait"] = "item:shuriken"
		cur["focus"] = "item:shuriken"
		cur["hint"] = "(click the Shuriken)"
	if low.find("turn to the bandit") >= 0:
		cur["wait"] = "face"
		cur["force"] = "bandit"
		cur["focus"] = "wheel"
		cur["hint"] = "(turn to the Bandit)"
	if low.find("move arrow") >= 0:
		cur["wait"] = "move"
		cur["force"] = "gelatinous_cube"
		cur["focus"] = "move_arrow"
		cur["hint"] = "(click the arrow)"


func _flush_beat(out: Array, cur: Dictionary) -> void:
	var text: String = str(cur.get("text", "")).strip_edges()
	var wait_s: String = str(cur.get("wait", "continue"))
	if text == "" and wait_s == "continue":
		return
	if text == "" and wait_s == "auto_spin":
		cur["text"] = ""
	if str(cur.get("go", "")) == "":
		cur["go"] = "Next"
	if wait_s == "continue" and str(cur.get("hint", "")) == "":
		cur["hint"] = ""
	out.append(cur.duplicate(true))


## Retired spare tutorial from the old thief story. Nothing reads it; kept as history.
const BEATS := [
	{
		"text": "Name's Nib. You're the sticky-fingered one. You stole a pile and stuffed it in this round room. Get through three fights and I'll pretend this was always the plan.",
		"hint": "",
		"focus": "",
		"wait": "continue",
		"go": "Let's go",
	},
	{
		"text": "This circle is your nest — eight alcoves, no polite exit. It turns. You fight whoever lands. I seated a Golem, a Wizard, and a Berserker. I'm steering.",
		"hint": "",
		"focus": "wheel",
		"wait": "continue",
		"go": "Got it",
	},
	{
		"text": "Those hearts are you. Empty means the monsters win. One heart left is still a win. Nobody grades on leftovers.",
		"hint": "",
		"focus": "hearts",
		"wait": "continue",
		"go": "Alright",
	},
	{
		"text": "Your loot's along the bottom. Hover a card. Hold Shift if you want the equation instead of the number.",
		"hint": "(hover any item)",
		"focus": "hotbar",
		"wait": "hover_item",
		"go": "Alright",
	},
	{
		"text": "Helmet's number is alive — it changes with health. We probably won't tap it if you listen. Shield is the pillow. Flail gets ideas later. I also slipped a boot in. Don't ask.",
		"hint": "",
		"focus": "item:helmet",
		"wait": "continue",
		"go": "Fine",
	},
	{
		"text": "Click Spin. I'll land the Golem. Big, slow, hits for three.",
		"hint": "(click Spin)",
		"focus": "spin",
		"wait": "spin",
		"go": "Alright",
	},
	{
		"text": "Golem. Three in the knuckles. Your Shield is four. Click the Shield.",
		"hint": "(click Shield)",
		"focus": "item:shield",
		"wait": "item:shield",
		"go": "Alright",
	},
	{
		"text": "That gold in the hub is Block. It's a pillow. When this fight ends, the pillow goes in the trash. Hearts stay.",
		"hint": "",
		"focus": "wheel",
		"wait": "continue",
		"go": "OK",
	},
	{
		"text": "Click Safe. You blocked it all this time. If a heart had popped, we'd keep walking. Alive is the only score.",
		"hint": "(click Safe)",
		"focus": "done",
		"wait": "done",
		"go": "Alright",
	},
	{
		"text": "Block's gone. Hearts aren't. That little plaque is your body count — the Flail is counting too. Two monsters left.",
		"hint": "",
		"focus": "trophy",
		"wait": "continue",
		"go": "Spin when ready",
	},
	{
		"text": "Spin again. Wizard this time. Don't eat what they throw.",
		"hint": "(click Spin)",
		"focus": "spin",
		"wait": "spin",
		"go": "Alright",
	},
	{
		"text": "Five attack, two health. You could hide and still get nicked — or you end it. Click the Boot. If they have less health than you, the fight just stops.",
		"hint": "(click the Boot)",
		"focus": "item:da_boot",
		"wait": "item:da_boot",
		"go": "Alright",
	},
	{
		"text": "That's the other trick: finish the small ones. The Flail only grows when you bleed — you didn't, so it's still 2. Helmet's the pillow for this last one.",
		"hint": "",
		"focus": "item:helmet",
		"wait": "continue",
		"go": "Got it",
	},
	{
		"text": "Last alcove. Hover it. Monsters have hobbies too — they tell you if you ask. This one gets stronger when you win. Rude.",
		"hint": "(hover the Berserker)",
		"focus": "wheel",
		"wait": "hover_slice:berserker",
		"go": "Alright",
	},
	{
		"text": "Spin. Berserker hits 3. Helmet is the lower of your HP and theirs.",
		"hint": "(click Spin)",
		"focus": "spin",
		"wait": "spin",
		"go": "Alright",
	},
	{
		"text": "Click the Helmet. Four block against three attack.",
		"hint": "(click Helmet)",
		"focus": "item:helmet",
		"wait": "item:helmet",
		"go": "Alright",
	},
	{
		"text": "Click Safe. Block dumps after this. Hearts stay. That's how you keep a pile.",
		"hint": "(click Safe)",
		"focus": "done",
		"wait": "done",
		"go": "Alright",
	},
	{
		"text": "You lived. I get a cut later. Dive In is the real heist — I don't pick the order, and there are eight of them. Try not to need me.",
		"hint": "",
		"focus": "",
		"wait": "continue",
		"go": "I'm good",
	},
]


class SpotInk extends Control:
	var host
	const ARROW_ART_ANGLE := -PI / 4.0
	const RING_GROW_S := 0.2
	const RING_GROW_PX := 14.0
	const RING_PULSE_S := 1.4
	const GLOVE_FRAME_S := 0.166
	const GLOVE_TRAVEL_PX := 6.0

	var _ring_grow_t: float = 0.0
	var _pulse_clock: float = 0.0
	var _pointer_clock: float = 0.0

	func _ready() -> void:
		set_process(true)

	func on_spots_changed() -> void:
		_ring_grow_t = 0.0

	## How far outside its box the gold ring sits right now. It settles at 0, so the
	## ring's inner edge is the box edge. The dim cutout uses the same number.
	func ring_pad(r: Rect2) -> float:
		if host == null or JuiceUi.reduce_motion_enabled(host):
			return 0.0
		var grow_u: float = clampf(_ring_grow_t / RING_GROW_S, 0.0, 1.0)
		var pad: float = lerpf(RING_GROW_PX, 0.0, grow_u)
		## Large boxes keep a tight grow so the pulse does not sweep across Nib.
		if r.size.x >= 360.0 or r.size.y >= 360.0:
			pad = minf(pad, 4.0)
		return pad

	func _process(delta: float) -> void:
		if host == null:
			return
		var need_draw: bool = false
		if not host._spots.is_empty():
			_ring_grow_t += delta
			_pulse_clock += delta
			need_draw = true
		if not host._arrows.is_empty():
			_ensure_tut_tex()
			if host._tut_glove_tex.is_empty():
				if need_draw:
					queue_redraw()
				return
			_pointer_clock += delta
			need_draw = true
		if need_draw:
			queue_redraw()

	func _ensure_tut_tex() -> void:
		if host == null or host._tut_pointer_ready:
			return
		host._tut_pointer_ready = true
		host._tut_glove_tex = []
		for i in 5:
			var path := "res://assets/ui/tutorial/tut_glove_bob_f%d.png" % i
			if ResourceLoader.exists(path):
				var tex: Texture2D = load(path) as Texture2D
				if tex:
					host._tut_glove_tex.append(tex)
		if ResourceLoader.exists("res://assets/ui/tutorial/tut_arrowhead_f0.png"):
			host._tut_arrow_tex = load("res://assets/ui/tutorial/tut_arrowhead_f0.png") as Texture2D

	func _draw() -> void:
		if host == null:
			return
		## This layer does not hide with the guide. Draw nothing while the guide is away,
		## or the last hand and ring stay stuck over the reveal, the cabin and the map.
		if not host.visible:
			return
		_ensure_tut_tex()
		var origin: Vector2 = global_position
		var gold := Color("e8c36a")
		var pulse_t: float = 0.5 + 0.5 * sin(_pulse_clock * TAU / RING_PULSE_S)
		var ring_w: float = lerpf(4.0, 6.0, pulse_t)
		var ring_a: float = lerpf(0.8, 1.0, pulse_t)
		var ring_col := Color(gold.r, gold.g, gold.b, ring_a)
		## Gold only around the line's spotlight. Hover plates punch the dim, they do not get a ring.
		var holes: Array = host._spots
		for s in holes:
			if not (s is Rect2):
				continue
			var r: Rect2 = s
			if r.size.x < 8.0 or r.size.y < 8.0:
				continue
			## The line is drawn centred on its path. Push the path out by half the
			## width so the gold's inner edge is exactly the cutout, and the pulse
			## only ever thickens outward.
			var pad: float = ring_pad(r)
			draw_rect(Rect2(r.position - origin, r.size).grow(pad + ring_w * 0.5), ring_col, false, ring_w)
		if host.lift_dim:
			for pr in host._plate_rects():
				if pr is Rect2:
					var plate: Rect2 = pr
					if plate.size.x < 8.0 or plate.size.y < 8.0:
						continue
					var lifted := Rect2(plate.position + Vector2(0.0, -4.0), plate.size)
					var local := Rect2(lifted.position - origin, lifted.size)
					var shadow := local.grow(2.0)
					shadow.position += Vector2(3.0, 8.0)
					draw_rect(shadow, Color(0, 0, 0, 0.32), true)
		var gloves: Array = host._tut_glove_tex
		var ah: Texture2D = host._tut_arrow_tex
		var use_sprites: bool = gloves.size() > 0 and ah != null
		var bob_i: int = 0
		if use_sprites and gloves.size() > 0:
			bob_i = int(_pointer_clock / GLOVE_FRAME_S) % gloves.size()
		var march: float = fmod(_pointer_clock * 48.0, 16.0)
		var reduce: bool = JuiceUi.reduce_motion_enabled(host)
		for pair in host._arrows:
			if typeof(pair) != TYPE_ARRAY or pair.size() < 2:
				continue
			var meta: Dictionary = {}
			if pair.size() >= 3 and typeof(pair[2]) == TYPE_DICTIONARY:
				meta = pair[2]
			var a_global: Vector2 = pair[0]
			var b_global: Vector2 = pair[1]
			## A line that starts on Nib's speech box: the box moves and resizes with
			## each sentence, so its end of the line is worked out here, every frame.
			if bool(meta.get("from_talk", false)):
				if host._talk == null or not host._talk.visible or not (meta.get("target") is Rect2):
					continue
				var talk_r: Rect2 = host._talk.get_global_rect()
				var aim: Rect2 = meta["target"]
				a_global = PointerPlacement.panel_edge_toward(talk_r, aim.get_center())
				var toward: Vector2 = aim.get_center() - a_global
				if toward.length() < 8.0:
					continue
				b_global = PointerPlacement.edge_point(aim, toward.normalized(), 4.0)
			var a: Vector2 = a_global - origin
			var b: Vector2 = b_global - origin
			if a.distance_to(b) < 8.0:
				continue
			var dir: Vector2 = (b - a).normalized()
			if meta.has("approach") and typeof(meta["approach"]) == TYPE_VECTOR2:
				var ap: Vector2 = meta["approach"]
				if ap.length() > 0.001:
					dir = ap.normalized()
			var ang: float = float(meta.get("rotation", dir.angle()))
			var bob_amp: float = float(meta.get("bob_amp", GLOVE_TRAVEL_PX))
			if reduce:
				bob_amp = 0.0
			var travel: float = 0.0
			if bob_amp > 0.0:
				## Bob along approach; never carry the hand into the target.
				var raw: float = sin(_pointer_clock * 9.0) * bob_amp
				travel = clampf(raw, -bob_amp, bob_amp)
				if meta.has("target") and meta["target"] is Rect2:
					var tgt: Rect2 = meta["target"]
					var trial: Vector2 = a_global + dir * travel
					var tip_off: Vector2 = PointerPlacement.default_fingertip()
					var tip_at: Vector2 = PointerPlacement.fingertip_world(trial, ang, tip_off)
					var pref: Rect2 = PointerPlacement.pointer_rect_at(
						trial,
						PointerPlacement.default_glove_size(),
						ang,
						0.0,
						dir
					)
					if pref.intersects(tgt) or tgt.has_point(tip_at):
						travel = minf(0.0, travel)
			var seg_from: Vector2 = a + dir * travel
			var seg_len: float = seg_from.distance_to(b)
			## One pointer per target: a hand beside it, or (style "arrow") a line
			## with an arrowhead. Never both on the same target.
			var as_arrow: bool = str(meta.get("style", "hand")) == "arrow" or not use_sprites
			if as_arrow:
				var along: Vector2 = (b - seg_from).normalized() if seg_len > 0.001 else dir
				## Stop the line where the arrowhead starts.
				var shaft_len: float = maxf(0.0, seg_len - 14.0)
				if shaft_len >= 8.0:
					_draw_marching_shaft(seg_from, b, along, shaft_len, march, Color("100e0c"), 9.0)
					_draw_marching_shaft(seg_from, b, along, shaft_len, march, gold, 5.0)
				if ah != null:
					var head_ang: float = along.angle() - ARROW_ART_ANGLE
					## Tip of the arrowhead sits on the target edge from outside — never over the art.
					var head_at: Vector2 = PointerPlacement.arrowhead_center(b + origin, along, 20.0) - origin
					draw_set_transform(head_at, head_ang, Vector2(2.5, 2.5))
					draw_texture(ah, -ah.get_size() * 0.5)
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				else:
					var side: Vector2 = Vector2(-along.y, along.x)
					draw_colored_polygon(PackedVector2Array([
						b,
						b - along * 18.0 + side * 9.0,
						b - along * 18.0 - side * 9.0,
					]), Color("100e0c"))
					draw_colored_polygon(PackedVector2Array([
						b - along * 2.0,
						b - along * 16.0 + side * 6.0,
						b - along * 16.0 - side * 6.0,
					]), gold)
			else:
				var glove: Texture2D = gloves[bob_i]
				draw_set_transform(seg_from, ang, Vector2(2.5, 2.5))
				draw_texture(glove, -glove.get_size() * 0.5)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_marching_shaft(
		a: Vector2,
		_b: Vector2,
		dir: Vector2,
		seg_len: float,
		march: float,
		col: Color,
		width: float
	) -> void:
		var dash: float = 10.0
		var gap: float = 7.0
		var step: float = dash + gap
		var t: float = -march
		while t < seg_len:
			var t0: float = maxf(0.0, t)
			var t1: float = minf(seg_len, t + dash)
			if t1 > t0:
				draw_line(a + dir * t0, a + dir * t1, col, width, true)
			t += step
