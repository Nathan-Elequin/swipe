extends Control
## Settings as the Snatchwick Melodeon — Storybook Tavern Jukebox
## (Visual Picker Option C, locked Batch 4). Warm dark oak, brass horns/trim,
## glowing track cards, firefly lantern + brass power-flow conduit while playing.
## Knobs call the existing audio setters. Station selection / unlock / mute /
## volume / cabin return unchanged. Player-facing copy stays Spin-owned.
## B1-50 / Wave 2 Batch B locks: no Ambience dial, volumes 0–100, Left/Right
## station arrows, Gloria hover on top, plaque + dial hooks for Pixel.

signal closed

const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const JuiceHome := preload("res://scripts/fx/juice_home.gd")
const AwaitUtil := preload("res://scripts/await_util.gd")
const GameFonts := preload("res://scripts/ui/game_fonts.gd")
const Chrome := preload("res://scripts/ui/melodeon_chrome.gd")
const PX := 4.0
## Physical knob slots on the art (5 painted). Wave 2: 3 intact dials left, 2 empty gaps right.
## Mapped: Master, Music, Sound (SFX+UI) → slots 0, 1, 2. Gaps at 3, 4.
const KNOB_SLOT_INDICES := [0, 1, 2]
const KNOB_KEYS := ["pause.master", "pause.music", "pause.sound"]
const BEDS := ["cabin", "station_inn", "station_rag", "station_harp"]
## Gloria PNGs ship already at 4× (48×72). Do not scale by PX again (that made blocky 16× pixels).
const GLORIA_NATIVE := Vector2(48, 72)
## Plaque ink: thicker cream + drop shadow for readable Melodeon chrome.
const PLAQUE_INK := Color("fff3d6")
const PLAQUE_SHADOW := Color("1a100a")
const STATION_COUNT := 4

var cabin
var extra: Dictionary = {}
var audio
var _body: Control
var _knobs: Array = []
var _minus: Array = []
var _plus: Array = []
var _needle: TextureRect
var _station_lab
var _station_cap
var _static_gen: int = 0
var _knob_hover: Dictionary = {}
var _knob_vals: Array = []
var _veil: CanvasItem
var _closing: bool = false
var _btn_left: BaseButton
var _btn_right: BaseButton
var _title_plate: Control
var _dial_hooks: Array = []
var _title_lab: Label
var _now_playing: Label
var _track_cards: Array = [] ## Button
var _jar: PanelContainer
var _gloria: AnimatedSprite2D
var _gloria_base: Vector2 = Vector2.ZERO
var _conduit: _BrassConduit
var _firefly_tw: Tween
var _power_on: bool = false
var _cab_inner: Control


func setup(p_cabin, p_extra: Dictionary, p_audio) -> void:
	cabin = p_cabin
	extra = p_extra
	audio = p_audio
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 40
	visible = false
	## Opt-in modal so ModalDim + cabin HUD hide treat Melodeon like Will/Journal.
	add_to_group("key_modal")
	## Solid dimmed scrim (alpha ~0.78) so Trophy Wall never bleeds through the jukebox.
	var v: ColorRect = KIT.scrim(0.78, 0)
	v.name = "Veil"
	_veil = v
	v.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			close()
	)
	add_child(v)

	## Oak cabinet — open/close juice pivots on this node (was radio_close TextureRect).
	## Plain Control so absolute children are not reflowed by PanelContainer.
	_body = Control.new()
	_body.name = "MelodeonCabinet"
	_body.position = Chrome.CAB_POS
	_body.size = Chrome.CAB_SIZE
	_body.custom_minimum_size = Chrome.CAB_SIZE
	_body.mouse_filter = Control.MOUSE_FILTER_STOP
	_body.z_index = 1
	_body.pivot_offset = Chrome.CAB_SIZE * 0.5
	## Pixel hooks: 3 dials left + 2 empty gaps right; title plate painted into radio_close.png.
	_body.set_meta("melodeon_dials", KNOB_SLOT_INDICES.duplicate())
	_body.set_meta("melodeon_empty_gaps", [3, 4])
	_body.set_meta("title_plate", true)
	_body.set_meta("tavern_jukebox", true)
	add_child(_body)

	var shell := Panel.new()
	shell.name = "OakShell"
	shell.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	shell.add_theme_stylebox_override("panel", Chrome.cabinet_style())
	shell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(shell)

	_cab_inner = Control.new()
	_cab_inner.name = "CabinetInner"
	_cab_inner.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_cab_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(_cab_inner)

	## Hook kept for layout/selftests; hidden so it does not duplicate the Crimson title.
	_title_plate = Control.new()
	_title_plate.name = "TitlePlateHook"
	_title_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_plate.position = Vector2(40, 8)
	_title_plate.size = Vector2(Chrome.CAB_SIZE.x - 80.0, 56)
	_title_plate.z_index = 4
	_title_plate.visible = false
	_title_plate.set_meta("pixel_title_plate", true)
	_cab_inner.add_child(_title_plate)

	_build_header()
	_build_firefly_jar()
	_build_conduit()
	_build_track_cards()
	_build_now_playing()
	_build_station_chrome()
	_build_volume_dials()
	_place_gloria()

	var close_b: Button = KIT.choice_tag("radio.close", Vector2(80, 16))
	close_b.name = "MelodeonDone"
	Chrome.dress_ui_button(close_b, 22)
	## choice_tag(80,16) → 320×64; keep fully inside the oak rim (Dec 25 audit screen 11).
	close_b.position = Vector2(
		Chrome.CAB_SIZE.x - Chrome.DONE_INSET.x,
		Chrome.CAB_SIZE.y - Chrome.DONE_INSET.y
	)
	close_b.z_index = 6
	close_b.pressed.connect(close)
	_cab_inner.add_child(close_b)

	set_process(true)


func _build_header() -> void:
	_title_lab = Label.new()
	_title_lab.name = "JukeboxTitle"
	_title_lab.text = KIT.copy_text("radio.title")
	_title_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lab.position = Vector2(40, 16)
	_title_lab.size = Vector2(Chrome.CAB_SIZE.x - 80.0, 64)
	_title_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_lab.z_index = 5
	Chrome.dress_jukebox_title(_title_lab, 44)
	_cab_inner.add_child(_title_lab)

	## Brass horn accents flanking the title (drawn, not PNG).
	var horns := _HornTrim.new()
	horns.name = "BrassHorns"
	horns.position = Vector2(0, 0)
	horns.size = Vector2(Chrome.CAB_SIZE.x, 90)
	horns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	horns.z_index = 4
	_cab_inner.add_child(horns)


func _build_firefly_jar() -> void:
	_jar = PanelContainer.new()
	_jar.name = "FireflyJar"
	_jar.position = Chrome.JAR_RECT.position
	_jar.size = Chrome.JAR_RECT.size
	_jar.custom_minimum_size = Chrome.JAR_RECT.size
	_jar.add_theme_stylebox_override("panel", Chrome.jar_style())
	_jar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_jar.z_index = 3
	_cab_inner.add_child(_jar)

func _build_conduit() -> void:
	_conduit = _BrassConduit.new()
	_conduit.name = "BrassConduit"
	_conduit.position = Vector2(0, 0)
	_conduit.size = Vector2(Chrome.CAB_SIZE.x, Chrome.CAB_SIZE.y)
	_conduit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_conduit.z_index = 2
	_conduit.from_pt = Chrome.CONDUIT_FROM
	_conduit.to_pt = Chrome.CONDUIT_TO
	_conduit.set_process(true)
	_cab_inner.add_child(_conduit)


func _build_track_cards() -> void:
	var well := PanelContainer.new()
	well.name = "TrackWell"
	well.position = Chrome.TRACK_POS
	well.size = Chrome.TRACK_SIZE
	well.add_theme_stylebox_override("panel", Chrome.recess_style())
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	well.z_index = 3
	_cab_inner.add_child(well)

	var col := VBoxContainer.new()
	col.name = "TrackList"
	col.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", int(Chrome.TRACK_GAP))
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	well.add_child(col)

	_track_cards.clear()
	for i in STATION_COUNT:
		var card := Button.new()
		card.name = "TrackCard_%d" % i
		card.custom_minimum_size = Vector2(0, Chrome.TRACK_ROW_H)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.focus_mode = Control.FOCUS_NONE
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.text = KIT.copy_text("radio.station.%d" % i)
		card.set_meta("station_index", i)
		card.set_meta("unlocked", true) ## All four beds unlock with the cabin; preserve for UI state.
		Chrome.dress_ui(card, 24, true)
		card.add_theme_color_override("font_color", Chrome.CREAM)
		card.add_theme_color_override("font_hover_color", Color("ffffff"))
		card.add_theme_color_override("font_pressed_color", Chrome.FIREFLY)
		_apply_track_style(card, i, false)
		var idx: int = i
		card.pressed.connect(func() -> void:
			_select_station(idx)
		)
		card.mouse_entered.connect(func() -> void:
			var cur: int = int(cabin.radio_station) if cabin else 0
			if cur != idx:
				card.add_theme_stylebox_override("normal", Chrome.track_style("hover"))
		)
		card.mouse_exited.connect(func() -> void:
			_refresh_track_styles()
		)
		col.add_child(card)
		_track_cards.append(card)


func _build_now_playing() -> void:
	_now_playing = Label.new()
	_now_playing.name = "NowPlayingTitle"
	_now_playing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	## Sits under the track well, left of volume bay — never overlaps the "100" readout.
	_now_playing.position = Vector2(Chrome.TRACK_POS.x, Chrome.TRACK_POS.y + Chrome.TRACK_SIZE.y + 6.0)
	_now_playing.size = Vector2(Chrome.TRACK_SIZE.x, 40)
	_now_playing.clip_text = true
	_now_playing.max_lines_visible = 1
	_now_playing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_now_playing.z_index = 5
	Chrome.dress_jukebox_title(_now_playing, 28)
	_cab_inner.add_child(_now_playing)

	## Station name label used by Wave 2 / refresh paths (plaque-styled, no "station" word).
	_station_lab = KIT.label("radio.station.0", 28, PLAQUE_INK)
	_station_lab.name = "StationLab"
	_station_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_station_lab.position = _now_playing.position + Vector2(0, 36)
	_station_lab.size = Vector2(Chrome.TRACK_SIZE.x, 32)
	_station_lab.z_index = 4
	_style_plaque_label(_station_lab, 22)
	## Hidden twin — Crimson now-playing is the player-facing track header; keep for copy refresh.
	_station_lab.visible = false
	_cab_inner.add_child(_station_lab)


func _build_volume_dials() -> void:
	## Three brass volume dials across the lower bay (Master / Music / Sound).
	## Bay starts at DIAL_ROW_Y so volume "100" never collides with now-playing titles.
	var bay := PanelContainer.new()
	bay.name = "DialBay"
	bay.position = Vector2(48, Chrome.DIAL_ROW_Y)
	bay.size = Vector2(Chrome.CAB_SIZE.x - 96.0, 160)
	bay.add_theme_stylebox_override("panel", Chrome.recess_style())
	bay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bay.z_index = 3
	_cab_inner.add_child(bay)

	var centres: Array = extra.get("radio_knobs", [])
	## Default centres inside the bay when layout JSON is sparse (native → screen via PX later).
	if centres.size() < 3:
		centres = [[40, 28], [120, 28], [200, 28]]
	## Hover tips keyed by logical knob index (Master / Music / Sound).
	var tip_keys := {1: "radio.tip.music", 2: "radio.tip.sfx"}
	_knobs.clear()
	_minus.clear()
	_plus.clear()
	_knob_vals.clear()
	_dial_hooks.clear()

	var dial_w: float = (Chrome.CAB_SIZE.x - 96.0) / 3.0
	for logical in range(KNOB_SLOT_INDICES.size()):
		var slot: int = int(KNOB_SLOT_INDICES[logical])
		var col_x: float = 48.0 + dial_w * float(logical) + dial_w * 0.5
		var kn_y: float = Chrome.DIAL_ROW_Y + 40.0

		var hook := Control.new()
		hook.name = "DialHook_%d" % logical
		hook.position = Vector2(col_x - 16.0 * PX, kn_y - 16.0 * PX)
		hook.size = Vector2(32, 48) * PX
		hook.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hook.z_index = 1
		hook.set_meta("dial_index", logical)
		## Keep layout centres from cabin-layout when present (Pixel dial art alignment).
		if slot < centres.size():
			hook.set_meta("layout_centre", centres[slot])
		_cab_inner.add_child(hook)
		_dial_hooks.append(hook)

		var kn := TextureRect.new()
		kn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		kn.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		kn.position = Vector2(col_x - 12.0 * PX, kn_y - 12.0 * PX)
		kn.size = Vector2(24, 24) * PX
		kn.z_index = 4
		kn.mouse_filter = Control.MOUSE_FILTER_STOP
		kn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		## Only the mouse wheel turns it; the keyboard uses the + and - beside it.
		kn.set_meta("key_skip", true)
		var idx: int = logical
		kn.gui_input.connect(func(ev: InputEvent) -> void:
			_knob_input(idx, ev)
		)
		kn.mouse_entered.connect(func() -> void:
			_knob_hover[idx] = true
			_refresh_knob(idx)
			var tip: String = str(tip_keys.get(idx, ""))
			if tip != "" and cabin:
				cabin.show_hover_tag(tip, kn, {})
		)
		kn.mouse_exited.connect(func() -> void:
			_knob_hover[idx] = false
			_refresh_knob(idx)
			if cabin:
				cabin.hide_hover_tag()
		)
		_cab_inner.add_child(kn)
		_knobs.append(kn)

		var mid_x: float = kn.position.x + 12.0 * PX
		var row_y: float = kn.position.y + 25.0 * PX
		var minus_b: Button = _plaque_step("−", Vector2(16, 14))
		minus_b.position = Vector2(mid_x - 18.0 * PX, row_y)
		minus_b.z_index = 5
		minus_b.pressed.connect(func() -> void:
			_nudge(idx, -1.0)
		)
		_cab_inner.add_child(minus_b)
		_minus.append(minus_b)

		var plus_b: Button = _plaque_step("+", Vector2(16, 14))
		plus_b.position = Vector2(mid_x + 2.0 * PX, row_y)
		plus_b.z_index = 5
		plus_b.pressed.connect(func() -> void:
			_nudge(idx, 1.0)
		)
		_cab_inner.add_child(plus_b)
		_plus.append(plus_b)

		## Volume readout beside the ± row (inside DialBay) — never above the track title.
		var num := Label.new()
		num.name = "VolumeReadout_%d" % logical
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num.position = Vector2(mid_x - 32.0, row_y - 4.0)
		num.size = Vector2(64, 28)
		num.z_index = 6
		num.add_theme_font_size_override("font_size", 20)
		num.add_theme_color_override("font_color", PLAQUE_INK)
		num.add_theme_color_override("font_outline_color", PLAQUE_SHADOW)
		num.add_theme_constant_override("outline_size", 6)
		num.set_meta("plaque_readout", true)
		Chrome.dress_ui(num, 20, true)
		_cab_inner.add_child(num)
		_knob_vals.append(num)

		var lab := KIT.label(KNOB_KEYS[logical], 18, PLAQUE_INK)
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lab.position = Vector2(mid_x - 72.0, row_y + 14.0 * PX)
		lab.size = Vector2(176, 36)
		lab.z_index = 5
		lab.clip_contents = false
		_style_plaque_label(lab, 18)
		Chrome.dress_ui(lab, 18, true)
		_cab_inner.add_child(lab)
		if lab.has_method("fit"):
			lab.fit()


func _style_plaque_label(lab, font_px: int) -> void:
	if lab == null:
		return
	if lab is FitLabelBox:
		lab.font_color = PLAQUE_INK
		lab.max_font_size = font_px
	lab.add_theme_color_override("font_color", PLAQUE_INK)
	lab.add_theme_color_override("font_outline_color", PLAQUE_SHADOW)
	lab.add_theme_constant_override("outline_size", 6)
	lab.set_meta("plaque_style", true)
	Chrome.dress_ui(lab, font_px, true)


func _plaque_step(text: String, size_native: Vector2) -> Button:
	var b: Button = KIT.step_tag(text, size_native)
	Chrome.dress_ui_button(b, 22)
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_color_override("font_color", PLAQUE_INK)
	b.add_theme_color_override("font_hover_color", Color("ffffff"))
	b.add_theme_color_override("font_pressed_color", PLAQUE_INK)
	b.add_theme_color_override("font_outline_color", PLAQUE_SHADOW)
	b.add_theme_constant_override("outline_size", 5)
	return b


func _arrow_button(side: String) -> TextureButton:
	## Real left/right arrow art (trophy board arrows) — text tags both looked left-pointing.
	## 24× native (96 px) keeps L/R clear of DialBay / volume readouts on 1680×1040.
	var b := TextureButton.new()
	b.name = "Tuner%s" % side.capitalize()
	var stem := "trophy_board/arrow_l" if side == "left" else "trophy_board/arrow_r"
	b.texture_normal = KIT.ui_tex("%s_idle" % stem)
	b.texture_hover = KIT.ui_tex("%s_hover" % stem)
	b.texture_pressed = KIT.ui_tex("%s_press" % stem)
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	b.custom_minimum_size = Vector2(24, 24) * PX
	b.size = Vector2(24, 24) * PX
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.focus_mode = Control.FOCUS_NONE
	b.set_meta("tuner_side", side)
	return b


func _place_gloria() -> void:
	## Gloria lives in the firefly lantern well (storybook jar), not the old tube box.
	var jar_center := Chrome.JAR_RECT.position + Chrome.JAR_RECT.size * 0.5
	_gloria = KIT.anim_sprite(
		["overlays/gloria_f0.png", "overlays/gloria_f1.png", "overlays/gloria_f2.png", "overlays/gloria_f3.png"],
		"g", 1000.0 / 180.0, true, Vector2.ZERO
	)
	_gloria.name = "GloriaFirefly"
	## PNGs are already 48×72 (4× of 12×18). Scale 1× nearest — never PX again (blocky 16×).
	_gloria.scale = Vector2.ONE
	_gloria.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_gloria.position = jar_center - GLORIA_NATIVE * 0.5
	_gloria.z_index = 6
	_cab_inner.add_child(_gloria)
	_gloria_base = _gloria.position
	if _gloria.sprite_frames:
		_gloria.play("g")
	## Invisible hover over the jar so Gloria's tip still works — above Melodeon body.
	var tube_hit := Control.new()
	tube_hit.name = "GloriaHit"
	tube_hit.position = Chrome.JAR_RECT.position
	tube_hit.size = Chrome.JAR_RECT.size
	tube_hit.mouse_filter = Control.MOUSE_FILTER_STOP
	tube_hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tube_hit.z_index = 30
	tube_hit.mouse_entered.connect(func() -> void:
		if cabin:
			## Force hover into the foreground so Melodeon chrome never covers Gloria's tip.
			cabin.show_hover_tag("radio.gloria", tube_hit, {})
			if cabin.get("_hover_tag") != null:
				cabin._hover_tag.z_index = 80
	)
	tube_hit.mouse_exited.connect(func() -> void:
		if cabin:
			cabin.hide_hover_tag()
	)
	tube_hit.gui_input.connect(func(ev: InputEvent) -> void:
		## Tap the glass: same as radio tip, no station change.
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			KIT.cue(cabin.sfx if cabin else null, &"cabin.click")
	)
	_cab_inner.add_child(tube_hit)
	_start_firefly_bob()


func _build_station_chrome() -> void:
	## Wave 2: delete the tiny "Station" caption under/near Firefly.
	_station_cap = null

	## Compact dial strip under now-playing for the needle + L/R tuners.
	## Keep clear of DialBay (DIAL_ROW_Y) so arrows never cover volume readouts.
	var dial_pos := Vector2(Chrome.TRACK_POS.x + 80.0, Chrome.TRACK_POS.y + Chrome.TRACK_SIZE.y + 52.0)
	var dial_sz := Vector2(Chrome.TRACK_SIZE.x - 160.0, 20.0 * PX)

	var dial := Control.new()
	dial.name = "StationDial"
	dial.position = dial_pos
	dial.size = dial_sz
	dial.mouse_filter = Control.MOUSE_FILTER_STOP
	dial.z_index = 4
	dial.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			_step_station(1)
	)
	## Brass dial trough.
	var trough := ColorRect.new()
	trough.color = Chrome.OAK_RIM
	trough.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	trough.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dial.add_child(trough)
	var rim := ColorRect.new()
	rim.color = Chrome.BRASS_DIM
	rim.position = Vector2(0, dial_sz.y - 4.0)
	rim.size = Vector2(dial_sz.x, 4.0)
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dial.add_child(rim)
	_cab_inner.add_child(dial)

	_needle = KIT.tex_rect("overlays/radio_needle.png", Vector2.ZERO, Vector2(4, 16), 2)
	_needle.z_index = 5
	_cab_inner.add_child(_needle)

	## Large Left / Right arrows flanking the dial — textures point the correct way.
	## Copy keys radio.tuner.left / radio.tuner.right stay as tooltips (anim_r2 lock).
	_btn_left = _arrow_button("left")
	_btn_left.tooltip_text = KIT.copy_text("radio.tuner.left")
	if _btn_left.tooltip_text.strip_edges() == "":
		_btn_left.tooltip_text = "Left"
	var arrow_h: float = 24.0 * PX
	_btn_left.position = Vector2(dial_pos.x - 28.0 * PX, dial_pos.y + (dial_sz.y - arrow_h) * 0.5)
	_btn_left.z_index = 5
	_btn_left.pressed.connect(func() -> void: _step_station(-1))
	_cab_inner.add_child(_btn_left)

	_btn_right = _arrow_button("right")
	_btn_right.tooltip_text = KIT.copy_text("radio.tuner.right")
	if _btn_right.tooltip_text.strip_edges() == "":
		_btn_right.tooltip_text = "Right"
	_btn_right.position = Vector2(dial_pos.x + dial_sz.x + 4.0 * PX, dial_pos.y + (dial_sz.y - arrow_h) * 0.5)
	_btn_right.z_index = 5
	_btn_right.pressed.connect(func() -> void: _step_station(1))
	_cab_inner.add_child(_btn_right)

	## Keep the old station knob clickable as a next-station control (layout hook).
	var sk := Control.new()
	var skc: Array = extra.get("station_knob", [262, 84])
	sk.name = "StationKnobHook"
	sk.position = Vector2(float(skc[0]) - 12.0, float(skc[1]) - 12.0) * PX
	sk.size = Vector2(24, 24) * PX
	sk.mouse_filter = Control.MOUSE_FILTER_STOP
	sk.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	sk.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			_step_station(1)
	)
	_cab_inner.add_child(sk)

	## Stash dial rect for needle placement (cabinet-local).
	_body.set_meta("station_dial_local", [dial_pos.x, dial_pos.y, dial_sz.x, dial_sz.y])


func _start_firefly_bob() -> void:
	if _gloria == null:
		return
	if JuiceUi.reduce_motion_enabled(self) or _cabin_flag("reduce_motion"):
		_gloria.position = _gloria_base
		return
	if _firefly_tw != null and is_instance_valid(_firefly_tw):
		_firefly_tw.kill()
	_firefly_tw = JuiceUi.process_tween(self)
	if _firefly_tw == null:
		return
	_firefly_tw.set_loops()
	## Bob + soft glow pulse on the jar.
	_firefly_tw.tween_property(_gloria, "position:y", _gloria_base.y - 10.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_firefly_tw.tween_property(_gloria, "position:y", _gloria_base.y + 6.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if _jar != null:
		_firefly_tw.parallel().tween_property(_jar, "modulate", Color(1.15, 1.2, 1.05, 1.0), 0.55).set_trans(Tween.TRANS_SINE)
		_firefly_tw.tween_property(_jar, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.55).set_trans(Tween.TRANS_SINE)


func _process(_dt: float) -> void:
	if not visible:
		return
	var playing: bool = _music_powered()
	if playing != _power_on:
		_power_on = playing
		if _conduit != null:
			_conduit.flowing = playing
		_refresh_track_styles()
	if _conduit != null:
		_conduit.queue_redraw()


func _music_powered() -> bool:
	## Power-flow runs while Music (or Master) is audible — mute/zero volume dims the conduit.
	if audio == null:
		return true
	var master_v: float = float(audio.master_lin) if "master_lin" in audio else 1.0
	var music_v: float = float(audio.music_lin) if "music_lin" in audio else 1.0
	return master_v > 0.001 and music_v > 0.001


func open_radio() -> void:
	if _closing:
		return
	visible = true
	move_to_front()
	_refresh()
	_hum_static(-34.0, 0.25)
	KIT.cue(cabin.sfx if cabin else null, &"cabin.radio_on")
	## Opaque cabinet + solid scrim: force full alpha so Trophy Wall never bleeds through.
	if _body:
		_body.modulate.a = 1.0
	if _veil != null:
		_veil.modulate.a = 1.0
	JuiceUi.scale_open_back(self, _body, 0.95, 6.0, 0.18)
	if _veil != null and JuiceUi.reduce_motion_enabled(self):
		_veil.modulate.a = 1.0
	elif _veil != null:
		_veil.modulate.a = 0.0
		var tw := JuiceUi.process_tween(self)
		if tw != null:
			tw.tween_property(_veil, "modulate:a", 1.0, 0.12)
	_start_firefly_bob()
	_power_on = _music_powered()
	if _conduit != null:
		_conduit.flowing = _power_on
	## Hide Trophy Wall chrome while open so "2 / 35" cannot collide with the title.
	if cabin != null and cabin.has_method("_set_melodeon_room_hud"):
		cabin._set_melodeon_room_hud(false)


func close() -> void:
	if not visible or _closing:
		return
	_closing = true
	stop_static()
	if _firefly_tw != null and is_instance_valid(_firefly_tw):
		_firefly_tw.kill()
		_firefly_tw = null
	KIT.cue(cabin.sfx if cabin else null, &"cabin.click")
	await JuiceHome.await_overlay_close(self, _body, _veil)
	visible = false
	_closing = false
	if _body:
		_body.scale = Vector2.ONE
		_body.modulate.a = 1.0
	if cabin != null and cabin.has_method("_set_melodeon_room_hud"):
		cabin._set_melodeon_room_hud(true)
	closed.emit()


func stop_static() -> void:
	_static_gen += 1
	if cabin and cabin.sfx and cabin.sfx.has_method("loop_stop"):
		cabin.sfx.loop_stop(&"amb.radio_static", 0.3)


func _vol(i: int) -> float:
	if audio == null:
		return 1.0
	match i:
		0:
			return float(audio.master_lin)
		1:
			return float(audio.music_lin)
		2:
			return float(audio.sfx_lin)
	return 1.0


func _set_vol(i: int, v: float) -> void:
	v = clampf(v, 0.0, 1.0)
	if audio == null:
		return
	match i:
		0:
			audio.set_master(v)
		1:
			audio.set_music(v)
		2:
			audio.set_sfx(v)
			audio.set_ui(v)
	KIT.cue(cabin.sfx if cabin else null, &"cabin.radio_knob")
	KIT.cue(cabin.sfx if cabin else null, &"ui.slider_tick")
	_refresh_knob(i)
	## Mute / volume changes drive the firefly power-flow.
	_power_on = _music_powered()
	if _conduit != null:
		_conduit.flowing = _power_on
	_refresh_track_styles()


func _refresh() -> void:
	for i in _knobs.size():
		_refresh_knob(i)
	_place_needle()
	var st: int = int(cabin.radio_station) if cabin else 0
	var name_txt: String = KIT.copy_text("radio.station.%d" % st)
	if _station_lab != null:
		_station_lab.text = name_txt
	if _now_playing != null:
		_now_playing.text = name_txt
	if _title_lab != null:
		_title_lab.text = KIT.copy_text("radio.title")
	_refresh_track_styles()
	_power_on = _music_powered()
	if _conduit != null:
		_conduit.flowing = _power_on


func _refresh_knob(i: int) -> void:
	var frame: int = clampi(int(round(_vol(i) * 8.0)), 0, 8)
	var hovered: bool = _flag(_knob_hover.get(i, false))
	var rel: String = "overlays/radio_knob_hover_f%d.png" % frame if hovered else "overlays/radio_knob_f%d.png" % frame
	var tex: Texture2D = KIT.load_tex(rel)
	if tex == null and hovered:
		tex = KIT.load_tex("overlays/radio_knob_f%d.png" % frame)
	(_knobs[i] as TextureRect).texture = tex
	var v: float = _vol(i)
	## Always show 0–100.
	if i < _knob_vals.size() and _knob_vals[i] is Label:
		(_knob_vals[i] as Label).text = str(clampi(int(round(v * 100.0)), 0, 100))
	if i < _minus.size():
		(_minus[i] as Button).disabled = v <= 0.001
	if i < _plus.size():
		(_plus[i] as Button).disabled = v >= 0.999


func _nudge(i: int, dir: float) -> void:
	## 1% per click (0–100). Shift = 5%.
	var step: float = 0.05 if Input.is_key_pressed(KEY_SHIFT) else 0.01
	_set_vol(i, _vol(i) + dir * step)


func _place_needle(animate: bool = false) -> void:
	var local: Array = _body.get_meta("station_dial_local", [Chrome.TRACK_POS.x + 80.0, Chrome.TRACK_POS.y + Chrome.TRACK_SIZE.y + 96.0, Chrome.TRACK_SIZE.x - 160.0, 26.0 * PX])
	var st: int = int(cabin.radio_station) if cabin else 0
	var x: float = float(local[0]) + 6.0 + float(st) * (float(local[2]) - 12.0) / 3.0
	var dest: Vector2 = Vector2(x, float(local[1]))
	if not animate or _needle == null:
		_needle.position = dest
		return
	var rm := JuiceUi.reduce_motion_enabled(self) or _cabin_flag("reduce_motion")
	var tw := JuiceUi.process_tween(self)
	if tw == null:
		_needle.position = dest
		return
	if rm:
		tw.tween_property(_needle, "position:x", dest.x, 0.1).set_trans(Tween.TRANS_LINEAR)
	else:
		## 0.28 BACK with 2px overshoot.
		var over: float = dest.x + (2.0 if dest.x >= _needle.position.x else -2.0)
		tw.tween_property(_needle, "position:x", over, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_needle, "position:x", dest.x, 0.06)
	_needle.position.y = dest.y


func _knob_input(i: int, ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var dir: float = 1.0 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else (-1.0 if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN else 0.0)
		if _cabin_flag("invert_scroll"):
			dir = -dir
		if dir != 0.0:
			_nudge(i, dir)


func _hum_static(db: float, fade_s: float) -> void:
	_static_gen += 1
	if cabin and cabin.sfx and cabin.sfx.has_method("loop_start"):
		cabin.sfx.loop_start(&"amb.radio_static", fade_s, db)


func _burst_static() -> void:
	_hum_static(-18.0, 0.05)
	var gen: int = _static_gen
	get_tree().create_timer(0.6).timeout.connect(func() -> void:
		if gen != _static_gen or not visible:
			return
		_hum_static(-34.0, 0.3)
	)


func _select_station(st: int) -> void:
	if cabin == null:
		return
	st = clampi(st, 0, STATION_COUNT - 1)
	if int(cabin.radio_station) == st:
		return
	## Direct track-card pick — same bed swap / static / needle as L/R tuners.
	cabin.radio_station = st
	cabin._save()
	KIT.cue(cabin.sfx if cabin else null, &"cabin.radio_tune")
	_burst_static()
	_place_needle(true)
	var name_txt: String = KIT.copy_text("radio.station.%d" % cabin.radio_station)
	_station_lab.text = name_txt
	if _now_playing != null:
		_now_playing.text = name_txt
	_refresh_track_styles()
	if not (JuiceUi.reduce_motion_enabled(self) or _cabin_flag("reduce_motion")):
		var tw := JuiceUi.process_tween(self)
		if tw != null and _now_playing != null:
			tw.tween_property(_now_playing, "modulate:a", 0.3, 0.05)
			tw.tween_property(_now_playing, "modulate:a", 1.0, 0.05)
			tw.tween_property(_now_playing, "modulate:a", 0.5, 0.07)
			tw.tween_property(_now_playing, "modulate:a", 1.0, 0.07)
	if cabin.sfx and cabin.sfx.has_method("music_to"):
		cabin.sfx.music_to(StringName(BEDS[cabin.radio_station]), 0.6)


func _apply_track_style(card: Button, idx: int, selected: bool) -> void:
	var muted: bool = not _music_powered()
	var state := "idle"
	if muted:
		state = "muted"
	elif selected:
		state = "selected"
	card.add_theme_stylebox_override("normal", Chrome.track_style(state))
	card.add_theme_stylebox_override("hover", Chrome.track_style("hover" if not selected else "selected"))
	card.add_theme_stylebox_override("pressed", Chrome.track_style("selected"))
	card.add_theme_stylebox_override("focus", Chrome.track_style("hover"))
	## Unlock state meta — all beds unlocked in the live cabin.
	card.set_meta("unlocked", true)
	card.set_meta("selected", selected)
	card.disabled = false
	if selected and not muted:
		card.add_theme_color_override("font_color", Chrome.FIREFLY)
	else:
		card.add_theme_color_override("font_color", Chrome.CREAM_SOFT if muted else Chrome.CREAM)


func _refresh_track_styles() -> void:
	var st: int = int(cabin.radio_station) if cabin else 0
	for i in _track_cards.size():
		_apply_track_style(_track_cards[i] as Button, i, i == st)


func _step_station(dir: int) -> void:
	if cabin == null:
		return
	cabin.radio_station = (int(cabin.radio_station) + int(dir)) % 4
	if cabin.radio_station < 0:
		cabin.radio_station += 4
	cabin._save()
	KIT.cue(cabin.sfx if cabin else null, &"cabin.radio_tune")
	_burst_static()
	_place_needle(true)
	var name_txt: String = KIT.copy_text("radio.station.%d" % cabin.radio_station)
	_station_lab.text = name_txt
	if _now_playing != null:
		_now_playing.text = name_txt
	_refresh_track_styles()
	## Station label static flicker synced to burst (skip on RM).
	if not (JuiceUi.reduce_motion_enabled(self) or _cabin_flag("reduce_motion")):
		var tw := JuiceUi.process_tween(self)
		if tw != null and _now_playing != null:
			tw.tween_property(_now_playing, "modulate:a", 0.3, 0.05)
			tw.tween_property(_now_playing, "modulate:a", 1.0, 0.05)
			tw.tween_property(_now_playing, "modulate:a", 0.5, 0.07)
			tw.tween_property(_now_playing, "modulate:a", 1.0, 0.07)
	if cabin.sfx and cabin.sfx.has_method("music_to"):
		cabin.sfx.music_to(StringName(BEDS[cabin.radio_station]), 0.6)


## Godot 4.7.2: `bool(Variant)` is not a valid constructor for null/loose Variants.
func _flag(v: Variant) -> bool:
	match typeof(v):
		TYPE_BOOL:
			return v
		TYPE_NIL:
			return false
		TYPE_INT, TYPE_FLOAT:
			return int(v) != 0
		TYPE_STRING:
			return str(v) != "" and str(v) != "0" and str(v).to_lower() != "false"
		_:
			return v != null


func _cabin_flag(key: String) -> bool:
	return cabin != null and _flag(cabin.get(key))


func _next_station() -> void:
	_step_station(1)


## Brass power conduit: oak-dark tube with firefly glow marching jar → mechanism while playing.
class _BrassConduit extends Control:
	var from_pt: Vector2 = Vector2.ZERO
	var to_pt: Vector2 = Vector2.ZERO
	var flowing: bool = false
	var _t: float = 0.0

	func _process(dt: float) -> void:
		if flowing:
			_t += dt
			queue_redraw()

	func _draw() -> void:
		## Curved brass pipe from lantern to track well.
		var mid := Vector2((from_pt.x + to_pt.x) * 0.5, from_pt.y - 36.0)
		var pts: PackedVector2Array = PackedVector2Array()
		var n := 24
		for i in n + 1:
			var u: float = float(i) / float(n)
			var a: Vector2 = from_pt.lerp(mid, u)
			var b: Vector2 = mid.lerp(to_pt, u)
			pts.append(a.lerp(b, u))
		## Outer brass rim.
		if pts.size() >= 2:
			draw_polyline(pts, Chrome.BRASS_DIM, 14.0, true)
			draw_polyline(pts, Chrome.BRASS_PIPE, 8.0, true)
			draw_polyline(pts, Chrome.BRASS_HOT, 3.0, true)
		## Power-flow glow pips march along the tube while Music is powered.
		if flowing and pts.size() >= 2:
			var glow_n := 5
			for g in glow_n:
				var phase: float = fmod(_t * 0.55 + float(g) / float(glow_n), 1.0)
				var gi: int = clampi(int(phase * float(pts.size() - 1)), 0, pts.size() - 1)
				var p: Vector2 = pts[gi]
				var a: float = 0.35 + 0.45 * sin(phase * TAU)
				draw_circle(p, 9.0, Color(Chrome.FIREFLY.r, Chrome.FIREFLY.g, Chrome.FIREFLY.b, a * 0.35))
				draw_circle(p, 4.5, Color(Chrome.FIREFLY.r, Chrome.FIREFLY.g, Chrome.FIREFLY.b, a))


## Decorative brass horn flourishes beside the Crimson jukebox title.
class _HornTrim extends Control:
	func _draw() -> void:
		var w: float = size.x
		## Left horn.
		_horn(Vector2(36, 48), 1.0)
		## Right horn (mirrored).
		_horn(Vector2(w - 36, 48), -1.0)

	func _horn(origin: Vector2, facing: float) -> void:
		var pts := PackedVector2Array([
			origin + Vector2(0, 0),
			origin + Vector2(facing * 28, -18),
			origin + Vector2(facing * 72, -10),
			origin + Vector2(facing * 96, 8),
			origin + Vector2(facing * 70, 22),
			origin + Vector2(facing * 24, 14),
			origin + Vector2(0, 0),
		])
		draw_colored_polygon(pts, Chrome.BRASS_DIM)
		draw_polyline(pts, Chrome.BRASS_HOT, 2.5, true)
