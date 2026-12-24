extends CanvasLayer
## Defeat spotlight sequence: hard blackout → soft warm cone → existing Sprout defeat
## anim (mirrored) → journal quote + wax seal (intact→broken by B.S.) → Limp home /
## Quick start. No Undo.
## Copy keys: defeat.journal.01–50 + defeat.journal.attrib + defeat.home / defeat.quick.

signal home_pressed
signal quick_pressed
signal sequence_ready
## Wave 2: Report bug / Leave feedback (was "Was that fair?"). Once per defeat.
signal fair_answered(answer: String)
signal feedback_wanted(kind: String)

const PLAYER_COPY := preload("res://scripts/player_copy.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const DEFEAT_LOG_VIEW := preload("res://scripts/ui/defeat_log_view.gd")

const DESIGN := Vector2(1680.0, 1040.0)
const QUOTE_FADE_S := 2.0
const QUOTE_DRIFT_PX := 12.0
const BUTTON_FADE_S := 0.45
const SPOT_DROP_S := 0.30
const SEAL_BREAK_S := 0.40
const SEAL_SIZE := Vector2(56.0, 52.0)
## Wave 2: Sprout ~2× larger on the death screen.
const SPROUT_DRAW := Vector2(280.0, 280.0)
const SLUGS: Array[String] = ["verdant", "crystal", "ashen", "cinder", "shadow"]
const WAX_SEAL_INTACT := "res://assets/dungeon/home/overlays/wax_seal.png"
const WAX_SEAL_BROKEN := "res://assets/dungeon/home/overlays/wax_seal_broken.png"

var _root: Control
var _black: ColorRect
var _vignette: TextureRect
var _spot: ColorRect
var _death_plate: TextureRect = null
var _shadow: ColorRect
var _sprout: TextureRect
var _quote_box: Control
var _quote: RichTextLabel
var _rule: ColorRect
var _attrib_row: HBoxContainer
var _seal: Control
var _seal_intact: TextureRect
var _seal_broken: TextureRect
var _attrib: Label
var _btn_row: HBoxContainer
var _btn_home: Button
var _btn_quick: Button
var _input_lock: Control
var _built: bool = false
var _buttons_live: bool = false
var _quote_tweening: bool = false
var _seq: int = 0
var _wheel: Node = null
var _art = null
var _quote_y: float = 0.0
var _endless: bool = false
var _endless_n: int = 1
var _depth: Label
## Plain run report under the quote (see scripts/defeat_report.gd). Empty = hidden.
var _report: Label
var _report_lines: Array = []
## "How it went": the last few HP changes, oldest first (see scripts/defeat_recap.gd),
## with "Was that fair?" under them. Sits left of the quote, clear of the report.
var _recap_box: VBoxContainer
var _recap_title: Label
var _recap_list: VBoxContainer
var _recap_lines: Array = []
var _recap_killer: bool = false
var _fair_ask: Label
var _fair_row: HBoxContainer
var _fair_btns: Array = []
var _fair_done: bool = false
var _killer_sil: TextureRect
var _killer_label: Label
var _track: Control
var _track_nodes: Array = []
var _mini_sprout: TextureRect
var _lost_icons: HBoxContainer
var _die_biome: int = 0
var _killer_name: String = ""
var _killer_kind: String = "" ## monster | poison | scroll | other
var _lost_icons_names: Array = []

const RECAP_W := 420.0
const DEATH_PLATE := "res://assets/ui/mj_preview/death/bg_death.png"
## "Fight log" corner button and its panel (scripts/ui/defeat_log_view.gd). Made on first use.
var _log_view = null


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	name = "DefeatSpotlight"
	visible = false


func is_active() -> bool:
	return visible and _built


func buttons_ready() -> bool:
	return _buttons_live


## Lines for the report under the quote. Call before play_sequence; dismiss clears them.
func configure_report(lines: Array) -> void:
	_report_lines = lines.duplicate()
	_apply_report()


func report_text() -> String:
	return _report.text if _report != null else ""


func _apply_report() -> void:
	if _report == null:
		return
	var parts: PackedStringArray = PackedStringArray()
	for l in _report_lines:
		var t: String = str(l).strip_edges()
		if t != "":
			parts.append(t)
	_report.text = "\n".join(parts)
	_report.visible = not parts.is_empty()


## The recap lines, oldest first. `ends_on_killer` marks the last one as the thing that
## took the last HP, so it is drawn larger and brighter. Call before play_sequence.
func configure_recap(lines: Array, ends_on_killer: bool = false) -> void:
	_recap_lines = lines.duplicate()
	_recap_killer = ends_on_killer
	_fair_done = false
	_apply_recap()


func recap_texts() -> Array[String]:
	var out: Array[String] = []
	if _recap_list != null:
		for c in _recap_list.get_children():
			if c is Label and not c.is_queued_for_deletion():
				out.append((c as Label).text)
	return out


func fair_buttons() -> Array:
	return _fair_btns


func _apply_recap() -> void:
	if _recap_box == null:
		return
	for c in _recap_list.get_children():
		_recap_list.remove_child(c)
		c.queue_free()
	var n: int = 0
	for l in _recap_lines:
		var t: String = str(l).strip_edges()
		if t != "":
			n += 1
	var i: int = 0
	for l in _recap_lines:
		var t: String = str(l).strip_edges()
		if t == "":
			continue
		i += 1
		var last: bool = _recap_killer and i == n
		var lab := Label.new()
		lab.text = t
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lab.custom_minimum_size = Vector2(RECAP_W, 0)
		lab.add_theme_font_override("font", ThemeDB.fallback_font)
		lab.add_theme_font_size_override("font_size", 24 if last else 19)
		lab.add_theme_color_override("font_color", Color("ffd98a") if last else Color("cdbb96"))
		lab.add_theme_color_override("font_outline_color", Color("100e0c"))
		lab.add_theme_constant_override("outline_size", 4 if last else 3)
		lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_recap_list.add_child(lab)
	_recap_title.visible = n > 0
	_recap_list.visible = n > 0
	_fair_ask.visible = false
	_fair_row.visible = not _fair_done


func _on_fair(answer: String) -> void:
	if not _buttons_live or _fair_done:
		return
	_fair_done = true
	_fair_row.visible = false
	## Wave 2: open Feedback framed as a bug or as general/balance notes.
	fair_answered.emit(answer)
	feedback_wanted.emit(answer)


func _set_fair_live(on: bool) -> void:
	for b in _fair_btns:
		(b as Button).disabled = not on
## Offer the fight log once the buttons can be pressed. `lines` is the combat log's
## `shown_lines()`. Does nothing if the screen was dismissed before it settled.
func offer_log(lines: Array) -> void:
	if not _buttons_live or not visible:
		return
	if _log_view == null:
		_log_view = DEFEAT_LOG_VIEW.new()
		add_child(_log_view)
	move_child(_log_view, get_child_count() - 1)
	_log_view.configure(lines)
	_log_view.set_live(true)


func log_view() -> Node:
	return _log_view


func configure_endless(dungeon_n: int) -> void:
	_endless = true
	_endless_n = maxi(1, dungeon_n)


## Wave 2 Cuphead/Mario death drama: which biome node to stop on, and who killed you.
func configure_death_drama(biome_index: int = 0, killer_name: String = "", killer_kind: String = "monster", lost_item_names: Array = []) -> void:
	_die_biome = clampi(biome_index, 0, 4)
	_killer_name = killer_name.strip_edges()
	_killer_kind = killer_kind if killer_kind != "" else "monster"
	_lost_icons_names = lost_item_names.duplicate()


func dismiss() -> void:
	_seq += 1
	_buttons_live = false
	_quote_tweening = false
	_endless = false
	_report_lines = []
	_apply_report()
	_recap_lines = []
	_recap_killer = false
	_fair_done = false
	_apply_recap()
	_set_fair_live(false)
	if _recap_box:
		_recap_box.modulate.a = 0.0
	visible = false
	_wheel = null
	if _death_plate != null:
		_death_plate.modulate.a = 0.0
		_death_plate.visible = false
	if _spot != null:
		_spot.modulate.a = 0.0
	if _sprout:
		_sprout.texture = null
	if _quote_box:
		_quote_box.modulate.a = 0.0
	if _report:
		_report.modulate.a = 0.0
	_reset_seal(false)
	if _btn_row:
		_btn_row.modulate.a = 0.0
		_btn_row.visible = false
	if _btn_home:
		_btn_home.disabled = true
	if _btn_quick:
		_btn_quick.disabled = true
	if _input_lock:
		_input_lock.mouse_filter = Control.MOUSE_FILTER_STOP
	if _log_view != null:
		_log_view.configure([])
		_log_view.set_live(false)


## Audit / shot harness: skip anim waits and show the settled D3 state.
func debug_show_settled(wheel: Node = null, art = null) -> void:
	_seq += 1
	_wheel = wheel
	_art = art
	_build()
	_pick_quote()
	_quote_y = _quote_home_y()
	_quote_tweening = false
	_layout()
	visible = true
	_black.modulate.a = 1.0
	_spot.modulate.a = 1.0
	if _death_plate != null:
		_death_plate.visible = true
		_death_plate.modulate.a = 1.0
		_spot.visible = false
	_quote_box.modulate.a = 1.0
	_apply_report()
	_report.modulate.a = 1.0
	_apply_recap()
	_recap_box.modulate.a = 1.0
	_set_fair_live(true)
	_reset_seal(true)
	_btn_row.visible = true
	_btn_row.modulate.a = 1.0
	_btn_home.modulate.a = 1.0
	_btn_quick.modulate.a = 1.0
	_btn_home.disabled = false
	_btn_quick.disabled = false
	_buttons_live = true
	_input_lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sync_sprout_frame()
	# Hold last defeat frame.
	if _art != null and _art.has_method("sprout_anim"):
		var frames: Array = _art.sprout_anim("defeat")
		if not frames.is_empty():
			_sprout.texture = frames[frames.size() - 1]


## Hard blackout immediately. Soft spotlight drops in. Mirrors existing hub defeat
## frames from `wheel` while they play. After anim ends: quote, then buttons.
func play_sequence(wheel: Node, art) -> void:
	_seq += 1
	var token: int = _seq
	_wheel = wheel
	_art = art
	_buttons_live = false
	_build()
	_pick_quote()
	_quote_y = _quote_home_y() + QUOTE_DRIFT_PX
	_quote_tweening = false
	_layout()
	visible = true
	_black.modulate.a = 1.0
	_spot.modulate.a = 0.0
	if _death_plate != null:
		_death_plate.visible = true
		_death_plate.modulate.a = 0.0
		_spot.visible = false
	_apply_endless_chrome()
	if _endless:
		_punch_endless_depth()
	_quote_box.modulate.a = 0.0
	_apply_report()
	_report.modulate.a = 0.0
	_apply_recap()
	_recap_box.modulate.a = 0.0
	_set_fair_live(false)
	_reset_seal(false)
	_btn_row.visible = false
	_btn_row.modulate.a = 0.0
	_btn_home.disabled = true
	_btn_quick.disabled = true
	_input_lock.mouse_filter = Control.MOUSE_FILTER_STOP
	_sync_sprout_frame()
	# Soft cone / painted plate drops onto Sprout (~0.3s). Timing unchanged.
	var spot_tw := JuiceUi.process_tween(self)
	spot_tw.set_trans(Tween.TRANS_SINE)
	spot_tw.set_ease(Tween.EASE_OUT)
	if _death_plate != null:
		spot_tw.tween_property(_death_plate, "modulate:a", 1.0, SPOT_DROP_S)
	else:
		spot_tw.tween_property(_spot, "modulate:a", 1.0, SPOT_DROP_S)
	# Wait for the existing hub death anim to finish (music already started by caller).
	if _wheel != null and _wheel.has_method("wait_hero_done"):
		await _wheel.wait_hero_done()
	else:
		await get_tree().create_timer(0.85).timeout
	if token != _seq:
		return
	_sync_sprout_frame()
	# Hold on the death pose, then crush color + vignette (no wheel motion).
	await _wait_hold(0.35)
	if token != _seq:
		return
	await _play_backdrop_closing(0.5)
	if token != _seq:
		return
	await _play_death_drama()
	if token != _seq:
		return
	# Title quote stamps in; seal rides with the box.
	_quote_y = _quote_home_y()
	_quote_box.modulate.a = 1.0
	_reset_seal(false)
	_quote_box.scale = Vector2.ONE
	_quote_box.pivot_offset = _quote_box.size * 0.5
	if _quote_box.size.length_squared() < 1.0:
		_quote_box.pivot_offset = Vector2(320.0, 90.0)
	_quote_tweening = false
	var stamp_tw := JuiceUi.stamp_overshoot(self, _quote_box, 1.15, 0.10, 0.12)
	if stamp_tw != null:
		await JuiceUi.await_tween(self, stamp_tw)
	else:
		_quote_box.scale = Vector2.ONE
	if token != _seq:
		return
	await _play_seal_break()
	if token != _seq:
		return
	# The report fades in under the quote as the buttons rise.
	if _report.visible:
		var rep_tw := JuiceUi.process_tween(self)
		rep_tw.tween_property(_report, "modulate:a", 1.0, BUTTON_FADE_S)
	var recap_tw := JuiceUi.process_tween(self)
	recap_tw.tween_property(_recap_box, "modulate:a", 1.0, BUTTON_FADE_S)
	# Buttons rise in staggered.
	_btn_row.visible = true
	_btn_row.modulate.a = 1.0
	_btn_home.modulate.a = 0.0
	_btn_quick.modulate.a = 0.0
	var btn_nodes: Array = [_btn_home, _btn_quick]
	var rise_tw := JuiceUi.stagger_rise(self, btn_nodes, 16.0, 0.18, 0.08, true)
	if rise_tw != null:
		await JuiceUi.await_tween(self, rise_tw)
	else:
		for n in btn_nodes:
			if n is CanvasItem:
				(n as CanvasItem).modulate.a = 1.0
	if token != _seq:
		return
	_btn_home.disabled = false
	_btn_quick.disabled = false
	_buttons_live = true
	_set_fair_live(true)
	_input_lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sequence_ready.emit()


func _process(_delta: float) -> void:
	if not visible or not _built:
		return
	_sync_sprout_frame()
	_layout()


func _build() -> void:
	if _built:
		return
	_built = true
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_black = ColorRect.new()
	_black.name = "Blackout"
	_black.color = Color(0, 0, 0, 1)
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_black)

	_vignette = TextureRect.new()
	_vignette.name = "Vignette"
	_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vignette.stretch_mode = TextureRect.STRETCH_SCALE
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette.texture = _make_edge_vignette()
	_vignette.modulate = Color(1, 1, 1, 0.0)
	_vignette.pivot_offset = DESIGN * 0.5
	_vignette.scale = Vector2(1.35, 1.35)
	_root.add_child(_vignette)

	_spot = ColorRect.new()
	_spot.name = "Spotlight"
	_spot.color = Color(1, 1, 1, 1)
	_spot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/defeat_spotlight.gdshader")
	mat.set_shader_parameter("warm", Color(1.0, 0.925, 0.745, 1.0))
	mat.set_shader_parameter("cone_strength", 0.20)
	mat.set_shader_parameter("pool_strength", 0.32)
	mat.set_shader_parameter("soft", 0.14)
	_spot.material = mat
	_root.add_child(_spot)

	## Painted death plate above Blackout+Spotlight, below Sprout. Hides procedural cone.
	if ResourceLoader.exists(DEATH_PLATE):
		_death_plate = TextureRect.new()
		_death_plate.name = "DeathPlate"
		_death_plate.texture = load(DEATH_PLATE) as Texture2D
		_death_plate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_death_plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_death_plate.stretch_mode = TextureRect.STRETCH_SCALE
		_death_plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_death_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_death_plate.modulate.a = 0.0
		_death_plate.visible = false
		_root.add_child(_death_plate)
		_spot.visible = false

	_shadow = ColorRect.new()
	_shadow.name = "SproutShadow"
	_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shadow.color = Color(0, 0, 0, 0)
	_root.add_child(_shadow)
	_apply_shadow_tex()

	_sprout = TextureRect.new()
	_sprout.name = "Sprout"
	_sprout.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprout.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sprout.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sprout.custom_minimum_size = SPROUT_DRAW
	_root.add_child(_sprout)

	_depth = Label.new()
	_depth.name = "EndlessDepth"
	_depth.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_depth.add_theme_font_override("font", ThemeDB.fallback_font)
	_depth.add_theme_font_size_override("font_size", 72)
	_depth.add_theme_color_override("font_color", Color("e8c36a"))
	_depth.add_theme_color_override("font_outline_color", Color("100e0c"))
	_depth.add_theme_constant_override("outline_size", 10)
	_depth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_depth.visible = false
	_root.add_child(_depth)

	_quote_box = Control.new()
	_quote_box.name = "QuoteBox"
	_quote_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quote_box.custom_minimum_size = Vector2(640, 160)
	_root.add_child(_quote_box)

	_quote = RichTextLabel.new()
	_quote.name = "Quote"
	_quote.bbcode_enabled = true
	_quote.fit_content = true
	_quote.scroll_active = false
	_quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quote.add_theme_font_override("normal_font", ThemeDB.fallback_font)
	_quote.add_theme_font_override("italics_font", ThemeDB.fallback_font)
	_quote.add_theme_font_size_override("normal_font_size", 26)
	_quote.add_theme_font_size_override("italics_font_size", 26)
	_quote.add_theme_color_override("default_color", Color("e8d6b0"))
	if _quote.has_method("set_horizontal_alignment"):
		_quote.set_horizontal_alignment(HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quote.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quote.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quote_box.add_child(_quote)

	_rule = ColorRect.new()
	_rule.name = "Rule"
	_rule.color = Color("8a6a3a")
	_rule.custom_minimum_size = Vector2(60, 1)
	_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quote_box.add_child(_rule)

	_attrib_row = HBoxContainer.new()
	_attrib_row.name = "AttribRow"
	_attrib_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_attrib_row.add_theme_constant_override("separation", 10)
	_attrib_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quote_box.add_child(_attrib_row)

	_seal = Control.new()
	_seal.name = "Seal"
	_seal.custom_minimum_size = SEAL_SIZE
	_seal.size = SEAL_SIZE
	_seal.pivot_offset = SEAL_SIZE * 0.5
	_seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_attrib_row.add_child(_seal)

	_seal_intact = TextureRect.new()
	_seal_intact.name = "SealIntact"
	_seal_intact.texture = load(WAX_SEAL_INTACT) as Texture2D
	_seal_intact.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_seal_intact.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_seal_intact.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_seal_intact.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seal_intact.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_seal.add_child(_seal_intact)

	_seal_broken = TextureRect.new()
	_seal_broken.name = "SealBroken"
	_seal_broken.texture = load(WAX_SEAL_BROKEN) as Texture2D
	_seal_broken.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_seal_broken.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_seal_broken.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_seal_broken.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seal_broken.modulate.a = 0.0
	_seal_broken.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_seal.add_child(_seal_broken)

	_attrib = Label.new()
	_attrib.name = "Attrib"
	_attrib.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_attrib.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_attrib.add_theme_font_override("font", ThemeDB.fallback_font)
	_attrib.add_theme_font_size_override("font_size", 18)
	_attrib.add_theme_color_override("font_color", Color("c9a46a"))
	_attrib.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_attrib_row.add_child(_attrib)

	_report = Label.new()
	_report.name = "Report"
	_report.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_report.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_report.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_report.add_theme_font_override("font", ThemeDB.fallback_font)
	_report.add_theme_font_size_override("font_size", 20)
	_report.add_theme_constant_override("line_spacing", 8)
	_report.add_theme_color_override("font_color", Color("cdbb96"))
	_report.add_theme_color_override("font_outline_color", Color("100e0c"))
	_report.add_theme_constant_override("outline_size", 3)
	_report.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_report.modulate.a = 0.0
	_report.visible = false
	_root.add_child(_report)

	_recap_box = VBoxContainer.new()
	_recap_box.name = "Recap"
	_recap_box.add_theme_constant_override("separation", 8)
	_recap_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_recap_box.modulate.a = 0.0
	_root.add_child(_recap_box)

	_recap_title = _recap_label(PLAYER_COPY.text("defeat.recap.title"), 17, Color("8a6a3a"))
	_recap_box.add_child(_recap_title)

	_recap_list = VBoxContainer.new()
	_recap_list.name = "Lines"
	_recap_list.add_theme_constant_override("separation", 6)
	_recap_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_recap_box.add_child(_recap_list)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_recap_box.add_child(gap)

	_fair_ask = _recap_label("", 19, Color("e8d6b0"))
	_fair_ask.name = "FairAsk"
	_fair_ask.visible = false
	_recap_box.add_child(_fair_ask)

	_fair_row = HBoxContainer.new()
	_fair_row.name = "FairButtons"
	_fair_row.add_theme_constant_override("separation", 12)
	_fair_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_recap_box.add_child(_fair_row)
	## Wave 2: Report bug + Leave feedback (replaces Was that fair? Yes/No/Not sure).
	for pair in [["bug", "defeat.feedback.bug"], ["leave", "defeat.feedback.leave"]]:
		var answer: String = str(pair[0])
		var fb := _make_btn(PLAYER_COPY.text(str(pair[1]), "Report bug" if answer == "bug" else "Leave feedback"), false, _on_fair.bind(answer))
		fb.name = "Fair_" + answer
		fb.custom_minimum_size = Vector2(160, 44)
		fb.add_theme_font_size_override("font_size", 18)
		for st in ["normal", "hover", "focus", "pressed", "disabled"]:
			var box := fb.get_theme_stylebox(st).duplicate() as StyleBoxFlat
			if box != null:
				box.content_margin_left = 16
				box.content_margin_right = 16
				box.content_margin_top = 6
				box.content_margin_bottom = 6
				box.set_corner_radius_all(9)
				fb.add_theme_stylebox_override(st, box)
		_plank_button(fb, false, true)
		_fair_row.add_child(fb)
		_fair_btns.append(fb)

	_killer_sil = TextureRect.new()
	_killer_sil.name = "KillerSilhouette"
	_killer_sil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_killer_sil.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_killer_sil.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_killer_sil.modulate = Color(0, 0, 0, 0.92)
	_killer_sil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_killer_sil.visible = false
	_root.add_child(_killer_sil)

	_killer_label = Label.new()
	_killer_label.name = "KillerText"
	_killer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_killer_label.add_theme_font_size_override("font_size", 42)
	_killer_label.add_theme_color_override("font_color", Color("e8d6b0"))
	_killer_label.add_theme_color_override("font_outline_color", Color("100e0c"))
	_killer_label.add_theme_constant_override("outline_size", 4)
	_killer_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_killer_label.visible = false
	_root.add_child(_killer_label)

	_track = Control.new()
	_track.name = "BiomeTrack"
	_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_track)
	_track_nodes.clear()
	for i in range(5):
		var node := Panel.new()
		node.name = "TrackNode_%d" % i
		node.custom_minimum_size = Vector2(28, 28)
		node.size = Vector2(28, 28)
		var nsb := StyleBoxFlat.new()
		nsb.bg_color = Color("2a1c14")
		nsb.border_color = Color("e8c36a")
		nsb.set_border_width_all(2)
		nsb.set_corner_radius_all(999)
		node.add_theme_stylebox_override("panel", nsb)
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_track.add_child(node)
		_track_nodes.append(node)
	_mini_sprout = TextureRect.new()
	_mini_sprout.name = "MiniSprout"
	_mini_sprout.custom_minimum_size = Vector2(40, 40)
	_mini_sprout.size = Vector2(40, 40)
	_mini_sprout.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mini_sprout.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mini_sprout.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_mini_sprout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_track.add_child(_mini_sprout)

	_lost_icons = HBoxContainer.new()
	_lost_icons.name = "LostIcons"
	_lost_icons.alignment = BoxContainer.ALIGNMENT_CENTER
	_lost_icons.add_theme_constant_override("separation", 10)
	_lost_icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_lost_icons)

	_btn_row = HBoxContainer.new()
	_btn_row.name = "Buttons"
	_btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_btn_row.add_theme_constant_override("separation", 28)
	_btn_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_btn_row)

	_btn_home = _make_btn(
		PLAYER_COPY.text("defeat.home", "Limp home"),
		false,
		func() -> void:
			if _buttons_live:
				home_pressed.emit()
	)
	_btn_quick = _make_btn(
		PLAYER_COPY.text("defeat.quick", "Quick start"),
		true,
		func() -> void:
			if _buttons_live:
				quick_pressed.emit()
	)
	_btn_row.add_child(_btn_home)
	_btn_row.add_child(_btn_quick)

	_input_lock = Control.new()
	_input_lock.name = "InputLock"
	_input_lock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_input_lock.mouse_filter = Control.MOUSE_FILTER_STOP
	_input_lock.z_index = 20
	_root.add_child(_input_lock)



## Polish (batch 4): defeat buttons on the shared wooden plank. Same sizes. Look only.
const PLANK_CARD := preload("res://scripts/ui/parchment_card.gd")

func _plank_button(b: Button, primary: bool, keep_size: bool) -> void:
	var keep := b.custom_minimum_size
	PLANK_CARD.dress_button(b, 0.0, primary, b.get_theme_font_size("font_size"))
	if keep_size:
		b.custom_minimum_size = keep
		for state in ["normal", "hover", "pressed", "disabled"]:
			var sb := b.get_theme_stylebox(state)
			if sb is StyleBoxTexture:
				# small 40 px buttons: half-size plank so the 9-slice border fits
				var hp: String = (sb.texture.resource_path as String).replace(".png", "_half.png")
				if ResourceLoader.exists(hp):
					sb.texture = load(hp) as Texture2D
					sb.texture_margin_left = 8
					sb.texture_margin_right = 8
					sb.texture_margin_top = 8
					sb.texture_margin_bottom = 10
				sb.content_margin_left = 10
				sb.content_margin_right = 10
				sb.content_margin_top = 4
				sb.content_margin_bottom = 6

func _make_btn(label: String, primary: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(230, 56)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", ThemeDB.fallback_font)
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_constant_override("outline_size", 0)
	var up := StyleBoxFlat.new()
	var hover := StyleBoxFlat.new()
	var down := StyleBoxFlat.new()
	for s in [up, hover, down]:
		s.set_border_width_all(4)
		s.set_corner_radius_all(12)
		s.content_margin_left = 28
		s.content_margin_right = 28
		s.content_margin_top = 12
		s.content_margin_bottom = 12
		s.border_color = Color("1d1107")
	if primary:
		# Quick start — warm cream (mock D3).
		up.bg_color = Color("e7c27a")
		hover.bg_color = Color("f0d090")
		down.bg_color = Color("d4b06a")
		up.shadow_color = Color("fff2c8")
		up.shadow_size = 0
		# Inner rim via expand margin trick: second border feel.
		up.set_border_width_all(4)
		b.add_theme_color_override("font_color", Color("2c1a0d"))
		b.add_theme_color_override("font_hover_color", Color("1c1008"))
		b.add_theme_color_override("font_pressed_color", Color("1c1008"))
		b.add_theme_color_override("font_disabled_color", Color(0.2, 0.12, 0.06, 0.45))
		# Soft inner highlight.
		up.border_color = Color("1d1107")
		hover.border_color = Color("1d1107")
		down.border_color = Color("1d1107")
	else:
		# Limp home — dark brown with warm rim.
		up.bg_color = Color("3a2414")
		hover.bg_color = Color("4a3020")
		down.bg_color = Color("2a180c")
		up.border_color = Color("8a5d34")
		hover.border_color = Color("a07040")
		down.border_color = Color("6a4528")
		up.set_border_width_all(3)
		hover.set_border_width_all(3)
		down.set_border_width_all(3)
		b.add_theme_color_override("font_color", Color("f3e3c3"))
		b.add_theme_color_override("font_hover_color", Color("ffffff"))
		b.add_theme_color_override("font_pressed_color", Color("e8c36a"))
		b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.35))
	b.add_theme_stylebox_override("normal", up)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("pressed", down)
	b.add_theme_stylebox_override("disabled", up)
	b.pressed.connect(cb)
	b.disabled = true
	_plank_button(b, primary, true)
	b.add_theme_color_override("font_disabled_color", Color("3a2414"))
	return b


func _recap_label(text: String, font_size: int, color: Color) -> Label:
	var lab := Label.new()
	lab.text = text
	lab.custom_minimum_size = Vector2(RECAP_W, 0)
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.add_theme_font_override("font", ThemeDB.fallback_font)
	lab.add_theme_font_size_override("font_size", font_size)
	lab.add_theme_color_override("font_color", color)
	lab.add_theme_color_override("font_outline_color", Color("100e0c"))
	lab.add_theme_constant_override("outline_size", 3)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lab


func _apply_shadow_tex() -> void:
	var img := Image.create(128, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in 48:
		for x in 128:
			var nx: float = (float(x) + 0.5) / 128.0 * 2.0 - 1.0
			var ny: float = (float(y) + 0.5) / 48.0 * 2.0 - 1.0
			var d: float = sqrt(nx * nx + ny * ny * 1.15)
			var a: float = 1.0 - smoothstep(0.35, 1.0, d)
			img.set_pixel(x, y, Color(0, 0, 0, a * 0.92))
	var tex := ImageTexture.create_from_image(img)
	# ColorRect has no texture — swap to TextureRect-like via child.
	# Replace _shadow ColorRect usage: parent a TextureRect.
	var tr := TextureRect.new()
	tr.name = "ShadowTex"
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shadow.color = Color(0, 0, 0, 0)
	_shadow.add_child(tr)


func _pick_quote() -> void:
	var picks: Array = []
	for i in range(1, 51):
		var key := "defeat.journal.%02d" % i
		if PLAYER_COPY.has_key(key):
			picks.append(key)
	var key_pick := "defeat.journal.01"
	if not picks.is_empty():
		key_pick = str(picks[randi() % picks.size()])
	var body: String = PLAYER_COPY.text(key_pick, "A setback is just a setback with better lighting.")
	var mono: String = PLAYER_COPY.text("defeat.journal.attrib", "B.S.")
	_quote.clear()
	_quote.append_text("[center][i]“%s”[/i][/center]" % body.replace("[", "").replace("]", ""))
	_attrib.text = "— %s" % mono
	if _btn_home:
		_btn_home.text = PLAYER_COPY.text("defeat.home", "Limp home")
	if _btn_quick:
		if _endless:
			_btn_quick.text = PLAYER_COPY.text("endless.death.try_again", "Try Again")
		else:
			_btn_quick.text = PLAYER_COPY.text("defeat.quick", "Quick start")


func _apply_endless_chrome() -> void:
	if _depth == null:
		return
	_depth.visible = _endless
	if _endless:
		_depth.text = PLAYER_COPY.fill("endless.death.n", {"n": _endless_n}, "Dungeon %s" % _endless_n)


func _punch_endless_depth() -> void:
	if _depth == null:
		return
	_depth.scale = Vector2(2.6, 2.6)
	_depth.modulate.a = 0.0
	var tw := JuiceUi.process_tween(self)
	tw.set_trans(Tween.TRANS_BACK)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(_depth, "scale", Vector2.ONE, 0.5)
	tw.parallel().tween_property(_depth, "modulate:a", 1.0, 0.2)


func _quote_home_y() -> float:
	var h: float = maxf(1.0, _root.size.y if _root else DESIGN.y)
	return h * 0.22


func _set_quote_y(y: float) -> void:
	_quote_y = y
	if _quote_box:
		_quote_box.position.y = y


## Intact for quote fade-in; broken for the settled / post-break beat.
func _reset_seal(broken: bool) -> void:
	if _seal == null:
		return
	_seal.scale = Vector2.ONE
	_seal.pivot_offset = SEAL_SIZE * 0.5
	if _seal_intact:
		_seal_intact.modulate.a = 0.0 if broken else 1.0
	if _seal_broken:
		_seal_broken.modulate.a = 1.0 if broken else 0.0


func _play_seal_break() -> void:
	if _seal == null or _seal_intact == null or _seal_broken == null:
		return
	_seal.pivot_offset = SEAL_SIZE * 0.5
	_seal.scale = Vector2.ONE
	_seal_intact.modulate.a = 1.0
	_seal_broken.modulate.a = 0.0
	var seal_tw := JuiceUi.process_tween(self)
	seal_tw.set_parallel(true)
	seal_tw.set_trans(Tween.TRANS_SINE)
	seal_tw.set_ease(Tween.EASE_IN_OUT)
	seal_tw.tween_property(_seal_intact, "modulate:a", 0.0, SEAL_BREAK_S)
	seal_tw.tween_property(_seal_broken, "modulate:a", 1.0, SEAL_BREAK_S)
	var punch := JuiceUi.punch_scale(self, _seal, 1.08, SEAL_BREAK_S * 0.45, SEAL_BREAK_S * 0.55, 1.0)
	await JuiceUi.await_tween(self, seal_tw)
	if punch != null and punch.is_valid():
		await JuiceUi.await_tween(self, punch)


func _wait_hold(seconds: float) -> void:
	if seconds <= 0.0:
		return
	var tree := get_tree()
	if tree == null:
		return
	var left := seconds
	while left > 0.0:
		await tree.process_frame
		left -= get_process_delta_time() if get_process_delta_time() > 0.0 else 0.016


## Wave 2: Cuphead-style biome hop + killer silhouette / poison text + lost-item shatter.
func _play_death_drama() -> void:
	_layout()
	## Killer: silhouette for a monster, crisp text on black for poison / Cursed Scroll.
	var poisonish: bool = _killer_kind == "poison" or _killer_kind == "scroll" or _killer_kind == "curse"
	if _killer_label != null:
		if poisonish and _killer_name != "":
			_killer_label.text = _killer_name.to_upper()
			_killer_label.visible = true
			_killer_label.modulate.a = 0.0
			var twl := JuiceUi.process_tween(self)
			if twl:
				twl.tween_property(_killer_label, "modulate:a", 1.0, 0.35)
		else:
			_killer_label.visible = false
	if _killer_sil != null:
		if not poisonish:
			_killer_sil.visible = true
			_killer_sil.modulate = Color(0, 0, 0, 0.0)
			var tws := JuiceUi.process_tween(self)
			if tws:
				tws.tween_property(_killer_sil, "modulate:a", 0.92, 0.4)
		else:
			_killer_sil.visible = false
	## Mini Sprout hops across biome nodes, stops where he died, then falls.
	if _mini_sprout != null and _art != null and _art.has_method("sprout_anim"):
		var frames: Array = _art.sprout_anim("idle")
		if not frames.is_empty():
			_mini_sprout.texture = frames[0]
	if _mini_sprout != null and not JuiceUi.reduce_motion_enabled(self):
		_mini_sprout.position = Vector2(14.0, 4.0)
		_mini_sprout.rotation = 0.0
		_mini_sprout.modulate.a = 1.0
		var hop := JuiceUi.process_tween(self)
		if hop != null:
			for i in range(_die_biome + 1):
				var x: float = 20.0 + float(i) * 110.0 - 6.0
				hop.tween_property(_mini_sprout, "position", Vector2(x, -6.0), 0.12).set_trans(Tween.TRANS_SINE)
				hop.tween_property(_mini_sprout, "position", Vector2(x, 4.0), 0.12).set_trans(Tween.TRANS_BOUNCE)
			hop.tween_property(_mini_sprout, "rotation", deg_to_rad(70.0), 0.28).set_trans(Tween.TRANS_BACK)
			hop.tween_property(_mini_sprout, "position:y", 48.0, 0.28)
			await JuiceUi.await_tween(self, hop)
	## Lost items: appear, shake, slash, shatter, fall.
	if _lost_icons != null:
		for c in _lost_icons.get_children():
			_lost_icons.remove_child(c)
			c.queue_free()
		for i in mini(_lost_icons_names.size(), 6):
			var cell := ColorRect.new()
			cell.custom_minimum_size = Vector2(40, 40)
			cell.size = Vector2(40, 40)
			cell.color = Color(0.55, 0.5, 0.45, 1.0)
			cell.tooltip_text = str(_lost_icons_names[i])
			_lost_icons.add_child(cell)
			if not JuiceUi.reduce_motion_enabled(self):
				var shake := JuiceUi.process_tween(self)
				if shake:
					var base := cell.position
					shake.tween_property(cell, "position:x", base.x + 4.0, 0.04)
					shake.tween_property(cell, "position:x", base.x - 4.0, 0.04)
					shake.tween_property(cell, "position:x", base.x, 0.04)
					shake.tween_property(cell, "modulate", Color(1, 0.2, 0.15, 1), 0.08)
					shake.tween_property(cell, "rotation", deg_to_rad(25.0), 0.2)
					shake.tween_property(cell, "position:y", cell.position.y + 80.0, 0.35)
					shake.tween_property(cell, "modulate:a", 0.0, 0.35)
		if not JuiceUi.reduce_motion_enabled(self) and _lost_icons.get_child_count() > 0:
			await _wait_hold(0.55)


func _play_backdrop_closing(dur_s: float) -> void:
	var reduce := JuiceUi.reduce_motion_enabled(self)
	var desat := Color(0.55, 0.52, 0.48, 1.0)
	if reduce:
		_set_backdrop_desat(desat)
		if _vignette:
			_vignette.modulate.a = 0.72
			_vignette.scale = Vector2.ONE
		return
	var tw := JuiceUi.process_tween(self)
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for node in [_death_plate, _spot, _sprout]:
		if node == null or not is_instance_valid(node):
			continue
		var ci := node as CanvasItem
		var from_c: Color = ci.modulate
		var to_c := Color(desat.r, desat.g, desat.b, from_c.a)
		tw.tween_method(
			func(c: Color) -> void:
				if is_instance_valid(ci):
					ci.modulate = c,
			from_c,
			to_c,
			dur_s
		)
	if _vignette:
		tw.tween_property(_vignette, "modulate:a", 0.78, dur_s)
		tw.tween_property(_vignette, "scale", Vector2.ONE, dur_s).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await JuiceUi.await_tween(self, tw)


func _set_backdrop_desat(c: Color) -> void:
	for node in [_death_plate, _spot, _sprout]:
		if node == null or not is_instance_valid(node):
			continue
		var m: Color = node.modulate
		node.modulate = Color(c.r, c.g, c.b, m.a)


func _make_edge_vignette() -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([
		Color(0, 0, 0, 0.0),
		Color(0, 0, 0, 0.0),
		Color(0, 0, 0, 0.55),
		Color(0, 0, 0, 0.92),
	])
	g.offsets = PackedFloat32Array([0.0, 0.42, 0.72, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 256
	tex.height = 256
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.48)
	tex.fill_to = Vector2(1.0, 0.48)
	return tex


func _layout() -> void:
	if not _built or _root == null:
		return
	var sz: Vector2 = _root.size
	if sz.x < 8.0 or sz.y < 8.0:
		sz = DESIGN
	# Sprout sits in the warm pool (mock: lower center) — Wave 2 ~2× size.
	var sprout_sz := SPROUT_DRAW
	var sprout_pos := Vector2((sz.x - sprout_sz.x) * 0.5, sz.y * 0.58)
	_sprout.position = sprout_pos
	_sprout.size = sprout_sz
	if _killer_sil != null:
		_killer_sil.position = Vector2(sz.x * 0.5 - 160.0, sz.y * 0.18)
		_killer_sil.size = Vector2(320, 280)
	if _killer_label != null:
		_killer_label.position = Vector2(sz.x * 0.5 - 320.0, sz.y * 0.28)
		_killer_label.size = Vector2(640, 80)
	if _track != null:
		_track.position = Vector2(sz.x * 0.5 - 280.0, sz.y * 0.08)
		_track.size = Vector2(560, 56)
		for i in _track_nodes.size():
			var node: Control = _track_nodes[i]
			node.position = Vector2(20.0 + float(i) * 110.0, 12.0)
		if _mini_sprout != null:
			var stop: float = 20.0 + float(_die_biome) * 110.0
			_mini_sprout.position = Vector2(stop - 6.0, 4.0)
	if _lost_icons != null:
		_lost_icons.position = Vector2(sz.x * 0.5 - 200.0, sz.y * 0.48)
		_lost_icons.size = Vector2(400, 56)
	var shadow_sz := Vector2(170, 34)
	_shadow.position = Vector2((sz.x - shadow_sz.x) * 0.5, sprout_pos.y + sprout_sz.y - 18.0)
	_shadow.size = shadow_sz
	# Quote block upper cone.
	var q_w := 640.0
	_quote_box.size = Vector2(q_w, 180.0)
	if not _quote_tweening:
		_quote_box.position = Vector2((sz.x - q_w) * 0.5, _quote_y)
	else:
		_quote_box.position.x = (sz.x - q_w) * 0.5
		_quote_box.position.y = _quote_y
	_quote.position = Vector2(0, 0)
	_quote.size = Vector2(q_w, 110.0)
	_rule.size = Vector2(60, 1)
	_rule.position = Vector2((q_w - 60.0) * 0.5, 118.0)
	# Wax seal left of B.S., centered under the quote.
	_attrib_row.position = Vector2(0, 124.0)
	_attrib_row.size = Vector2(q_w, SEAL_SIZE.y)
	_seal.custom_minimum_size = SEAL_SIZE
	_seal.size = SEAL_SIZE
	_seal.pivot_offset = SEAL_SIZE * 0.5
	# Run report: between the quote block and Sprout.
	if _report:
		var r_w := 820.0
		_report.size = Vector2(r_w, 120.0)
		_report.position = Vector2((sz.x - r_w) * 0.5, _quote_home_y() + 204.0)
	# Recap and "Was that fair?": a left-hand column, below the report's height.
	if _recap_box:
		_recap_box.position = Vector2(maxf(40.0, sz.x * 0.5 - 780.0), sz.y * 0.53)
		_recap_box.size = Vector2(RECAP_W, 0.0)
	# Buttons near floor of the cone.
	_btn_row.size = Vector2(520, 64)
	_btn_row.position = Vector2((sz.x - 520.0) * 0.5, sz.y * 0.86)
	if _depth:
		_depth.size = Vector2(900, 90)
		_depth.pivot_offset = Vector2(450, 45)
		_depth.position = Vector2((sz.x - 900.0) * 0.5, sz.y * 0.08)


func _sync_sprout_frame() -> void:
	if _sprout == null:
		return
	var tex: Texture2D = null
	var frames: Array = []
	if _art != null and _art.has_method("sprout_anim"):
		frames = _art.sprout_anim("defeat")
	var fi: int = 0
	if _wheel != null and is_instance_valid(_wheel) and _wheel.get("hero_frame") != null:
		fi = int(_wheel.hero_frame)
	if typeof(frames) == TYPE_ARRAY and not frames.is_empty():
		fi = clampi(fi, 0, frames.size() - 1)
		tex = frames[fi]
	_sprout.texture = tex
