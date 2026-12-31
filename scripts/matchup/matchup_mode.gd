extends Control
## Matchup Mode shell — menu + pick flow + results/board host.
## Sibling modules load at runtime; built-in fallbacks keep the flow playable alone.

signal closed

const CATALOG_PATH := "res://scripts/matchup/matchup_catalog.gd"
const ENGINE_PATH := "res://scripts/matchup/matchup_engine.gd"
const DATA_PATH := "res://scripts/matchup/matchup_data.gd"
const FX_PATH := "res://scripts/matchup/matchup_fx.gd"
const RESULTS_PATH := "res://scripts/matchup/matchup_results.gd"
const BOARD_PATH := "res://scripts/matchup/matchup_board.gd"
const SAVE_PATH := "res://scripts/matchup/matchup_save.gd"
const COPY_PATH := "res://scripts/player_copy.gd"

const PROMPT := "On its own, which is generally stronger in most games?"
const FORCE_NOTE := "No ties, no skips. Somebody has to win! Torn? Hold Shift for a Close win."
const CLOSE_HINT := "Hold Shift: Close win (it only just edges out the other one)"
const DOUBLE_CLICK_MS := 280
const BOARD_DEBOUNCE_S := 0.65
const TOAST_S := 1.35
const ROWS: PackedStringArray = ["S", "A", "B", "C", "D", "F"]
const RANK_COLORS_PATH := "res://scripts/ui/rank_colors.gd"
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const Live := preload("res://scripts/matchup/matchup_live.gd")
## Cool teal veil while Shift arms a Close win — sits over the table behind the cards.
## Softened ~⅓ from the first Close-win pass so the table stays readable.
const CLOSE_TINT := Color(0.18, 0.72, 0.78, 0.39)
const CLOSE_OUTLINE := Color(0.55, 0.90, 0.95, 1.0)
const CLOSE_HINT_IDLE := Color("1a2830f2")
const CLOSE_HINT_LIT := Color("2a4a52f5")
const CLOSE_HINT_BORDER_IDLE := Color("4a6a72")
const CLOSE_HINT_BORDER_LIT := Color("7ec8d4")
## Preferred Pick-2 scale; equalize may shrink this so tall text still fits the arena.
const PAIR_CARD_SCALE := 1.55
const PAIR_SCALE_MIN := 0.72
## Hand-picked menu mascots (well-known, visually distinct). Fall back if an id is missing.
const ITEM_MASCOTS: Dictionary = {1: "shield", 2: "longbow", 3: "sledgehammer"}
const MONSTER_MASCOTS: Dictionary = {1: "goblin", 2: "ogre", 3: "dragon"}
const ITEM_MASCOT_FALLBACK: Dictionary = {1: "net", 2: "crossbow", 3: "breastplate"}
const MONSTER_MASCOT_FALLBACK: Dictionary = {1: "skeleton", 2: "wraith", 3: "lich"}

var _items: Dictionary = {}
var _mons: Dictionary = {}
var _art = null
var _copy = null
var _Save = null
## Optional: Callable(kind: String, card: Dictionary) -> Control from Main (Pick 2 item cards).
## When unset / returns null, FX fallback cards are used (headless tests).
var card_factory: Callable = Callable()

var _catalog = null
var _engine = null
var _data: Node = null
var _fx: Node = null
var _results: Control = null
var _board: Control = null

var _kind: String = "item"
var _mode: String = "" ## "quick" | "full"
var _group: int = 1
var _pair: Dictionary = {}
var _pick_ms: int = 0
var _busy: bool = false
var _last_pick_ms: int = -99999
var _seeded_rows: Dictionary = {}
var _board_open: bool = false
var _popup_open: bool = false
var _confirm_reset: bool = false
var _run_seed: int = 0
var _resuming: bool = false
var _shift_held: bool = false
var _hover_left: bool = false
var _hover_right: bool = false

var _layer_menu: Control
var _layer_play: Control
var _layer_host: Control
var _layer_popup: Control
var _prompt_lab: Label
var _force_note_lab: Label
var _progress_wrap: Control
var _progress_bar: ProgressBar
var _progress_lab: Label
var _esc_hint: Label
var _leave_btn: Button
var _toast_lab: Label
var _popup_bar: ProgressBar
var _popup_progress: Label
var _popup_body: Label
var _left_slot: Control
var _right_slot: Control
var _left_view: Control
var _right_view: Control
var _emblem: Control
var _point_lab: Label
var _menu_body: VBoxContainer
var _board_debounce: Timer
var _backdrop: Control
var _toast_timer: Timer
var _close_veil: ColorRect
var _close_hint: PanelContainer
var _close_hint_lab: Label
var _close_hint_sb: StyleBoxFlat
var _left_close_tag: Control
var _right_close_tag: Control
var _left_close_rim: Panel
var _right_close_rim: Panel
var _force_note_plate: PanelContainer
var _popup_panel: PanelContainer
var _popup_points: VBoxContainer
var _rank_row: HBoxContainer
var _menu_panel: PanelContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 140
	visible = false
	name = "matchup_mode"
	add_to_group("key_modal")
	_build_shell()
	## Consume Esc in _input so the pause menu never opens underneath.
	set_process_input(true)
	set_process_unhandled_input(true)


func open_mode(items_by_id: Dictionary, monsters_by_id: Dictionary, art, factory: Callable = Callable()) -> void:
	_items = items_by_id if items_by_id != null else {}
	_mons = monsters_by_id if monsters_by_id != null else {}
	_art = art
	if factory.is_valid():
		card_factory = factory
	_busy = false
	_board_open = false
	_popup_open = false
	_confirm_reset = false
	_resuming = false
	_mode = ""
	_pair = {}
	_seeded_rows = _empty_rows()
	_clear_shift_arm()
	_ensure_modules()
	if _catalog != null and _catalog.has_method("setup"):
		_catalog.setup(_items, _mons, _art)
	_prefetch_community()
	_apply_backdrop()
	_hide_popup()
	_hide_toast()
	_show_menu_root()
	visible = true
	move_to_front()
	## Sync if Shift was already down when the mode opened.
	_set_shift_held(Input.is_key_pressed(KEY_SHIFT))


## Main hands in the live Pick 2 / monster card builder so matchup cards match the game.
func set_card_factory(factory: Callable) -> void:
	card_factory = factory


## Ctrl+F9 / tests: open Items → Quick 10 straight into a run when the menu is up.
func review_open_quick_items() -> void:
	if not visible:
		return
	_start_run("item", "quick", 0)


## Which sibling scripts are live (not shell fallbacks). For integration selftests.
func modules_report() -> Dictionary:
	return {
		"catalog": _script_is(CATALOG_PATH, _catalog),
		"engine": _script_is(ENGINE_PATH, _engine),
		"data": _script_is(DATA_PATH, _data),
		"fx": _script_is(FX_PATH, _fx),
		"results": _script_is(RESULTS_PATH, _results),
		"board": _script_is(BOARD_PATH, _board),
	}


func _script_is(path: String, node) -> bool:
	if node == null:
		return false
	var scr: Script = node.get_script() as Script
	if scr == null:
		return false
	return str(scr.resource_path) == path


func _ensure_modules() -> void:
	if _Save == null and ResourceLoader.exists(SAVE_PATH):
		_Save = load(SAVE_PATH)
	if _copy == null and ResourceLoader.exists(COPY_PATH):
		_copy = load(COPY_PATH)
	if _catalog == null:
		_catalog = _load_ref(CATALOG_PATH)
	if _engine == null:
		_engine = _load_ref(ENGINE_PATH)
	if _data == null:
		_data = _make_data()
		if _data.get_parent() == null:
			add_child(_data)
		if _data.has_signal("community_ready") and not _data.community_ready.is_connected(_on_community_ready):
			_data.community_ready.connect(_on_community_ready)
	if _fx == null:
		_fx = _make_fx()
		if _fx.get_parent() == null:
			add_child(_fx)
	if _results == null:
		_results = _make_results()
		if _results.get_parent() == null:
			_layer_host.add_child(_results)
		if _results.has_signal("play_again") and not _results.play_again.is_connected(_on_play_again):
			_results.play_again.connect(_on_play_again)
		if _results.has_signal("back") and not _results.back.is_connected(_on_results_back):
			_results.back.connect(_on_results_back)
	if _board == null:
		_board = _make_board()
		if _board.get_parent() == null:
			_layer_host.add_child(_board)
		if _board.has_signal("board_changed") and not _board.board_changed.is_connected(_on_board_changed):
			_board.board_changed.connect(_on_board_changed)
		if _board.has_signal("finished") and not _board.finished.is_connected(_on_board_finished):
			_board.finished.connect(_on_board_finished)
		if _board.has_signal("back") and not _board.back.is_connected(_on_board_back):
			_board.back.connect(_on_board_back)


func _prefetch_community() -> void:
	if _data == null or not _data.has_method("fetch_community"):
		return
	for kind in ["item", "monster"]:
		for g in [1, 2, 3]:
			_data.fetch_community(str(kind), int(g))


func _on_community_ready(kind: String, group: int, community: Dictionary) -> void:
	if str(kind) != _kind:
		return
	if _results != null and _results.visible and _results.has_method("update_community"):
		_results.update_community(int(group), community)


func _load_ref(path: String):
	if not ResourceLoader.exists(path):
		return null
	var scr: Script = load(path) as Script
	if scr == null:
		return null
	return scr.new()


func _make_data() -> Node:
	if ResourceLoader.exists(DATA_PATH):
		var scr: Script = load(DATA_PATH) as Script
		if scr != null:
			var n: Node = scr.new()
			n.name = "matchup_data"
			return n
	var fb := _FallbackData.new()
	fb.name = "matchup_data_fallback"
	return fb


func _make_fx() -> Node:
	if ResourceLoader.exists(FX_PATH):
		var scr: Script = load(FX_PATH) as Script
		if scr != null:
			var n: Node = scr.new()
			n.name = "matchup_fx"
			return n
	var fb := _FallbackFx.new()
	fb.name = "matchup_fx_fallback"
	return fb


func _make_results() -> Control:
	if ResourceLoader.exists(RESULTS_PATH):
		var scr: Script = load(RESULTS_PATH) as Script
		if scr != null:
			var c: Control = scr.new()
			c.name = "matchup_results"
			c.visible = false
			return c
	var fb := _FallbackResults.new()
	fb.name = "matchup_results_fallback"
	fb.visible = false
	return fb


func _make_board() -> Control:
	if ResourceLoader.exists(BOARD_PATH):
		var scr: Script = load(BOARD_PATH) as Script
		if scr != null:
			var c: Control = scr.new()
			c.name = "matchup_board"
			c.visible = false
			return c
	var fb := _FallbackBoard.new()
	fb.name = "matchup_board_fallback"
	fb.visible = false
	return fb


func _build_shell() -> void:
	_backdrop = ColorRect.new()
	_backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	## Opaque base so the game never shows through before/without the table texture.
	_backdrop.color = Color("100e0c", 1.0)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_backdrop)

	## Teal Shift veil over the table only — sibling above backdrop, under menu/play UI.
	_close_veil = ColorRect.new()
	_close_veil.name = "CloseVeil"
	_close_veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_close_veil.color = CLOSE_TINT
	_close_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_close_veil.visible = false
	add_child(_close_veil)

	_layer_menu = Control.new()
	_layer_menu.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_layer_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_layer_menu)

	var menu_center := CenterContainer.new()
	menu_center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_layer_menu.add_child(menu_center)
	_menu_panel = PanelContainer.new()
	_menu_panel.custom_minimum_size = Vector2(980, 620)
	_style_panel(_menu_panel)
	menu_center.add_child(_menu_panel)
	var menu_pad := MarginContainer.new()
	menu_pad.add_theme_constant_override("margin_left", 28)
	menu_pad.add_theme_constant_override("margin_right", 28)
	menu_pad.add_theme_constant_override("margin_top", 22)
	menu_pad.add_theme_constant_override("margin_bottom", 22)
	_menu_panel.add_child(menu_pad)
	_menu_body = VBoxContainer.new()
	_menu_body.add_theme_constant_override("separation", 16)
	menu_pad.add_child(_menu_body)

	_layer_play = Control.new()
	_layer_play.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_layer_play.visible = false
	_layer_play.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_layer_play)

	var play_col := VBoxContainer.new()
	play_col.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	play_col.offset_left = 40
	play_col.offset_right = -40
	play_col.offset_top = 18
	play_col.offset_bottom = -18
	play_col.add_theme_constant_override("separation", 10)
	_layer_play.add_child(play_col)

	_progress_wrap = _build_progress_tracker()
	play_col.add_child(_progress_wrap)

	## Prompt sits on a readable wood plate (not bare gold on the table).
	var prompt_plate := PanelContainer.new()
	prompt_plate.name = "PromptPlate"
	prompt_plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var plate_sb := StyleBoxFlat.new()
	plate_sb.bg_color = Color("1a1410f0")
	plate_sb.border_color = Color("c4a574")
	plate_sb.set_border_width_all(2)
	plate_sb.set_corner_radius_all(8)
	plate_sb.content_margin_left = 22
	plate_sb.content_margin_right = 22
	plate_sb.content_margin_top = 8
	plate_sb.content_margin_bottom = 8
	prompt_plate.add_theme_stylebox_override("panel", plate_sb)
	play_col.add_child(prompt_plate)
	_prompt_lab = Label.new()
	_prompt_lab.text = PROMPT
	_prompt_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt_lab.add_theme_font_size_override("font_size", 22)
	_prompt_lab.add_theme_color_override("font_color", Color("f0e6d8"))
	_prompt_lab.add_theme_color_override("font_outline_color", Color("100e0c"))
	_prompt_lab.add_theme_constant_override("outline_size", 2)
	_prompt_lab.custom_minimum_size = Vector2(720, 0)
	prompt_plate.add_child(_prompt_lab)

	## Cards + VS sit as one content-sized group, centered in the leftover play area.
	var arena_host := CenterContainer.new()
	arena_host.name = "ArenaHost"
	arena_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arena_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play_col.add_child(arena_host)

	var arena := HBoxContainer.new()
	arena.name = "Arena"
	arena.alignment = BoxContainer.ALIGNMENT_CENTER
	arena.add_theme_constant_override("separation", 28)
	arena_host.add_child(arena)

	_left_slot = _card_slot(true)
	_right_slot = _card_slot(false)
	arena.add_child(_left_slot)
	_emblem = CenterContainer.new()
	_emblem.custom_minimum_size = Vector2(260, 230)
	_emblem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arena.add_child(_emblem)
	arena.add_child(_right_slot)

	_point_lab = Label.new()
	_point_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_point_lab.add_theme_font_size_override("font_size", 20)
	_point_lab.add_theme_color_override("font_color", Color("8dcb8d"))
	_point_lab.text = ""
	play_col.add_child(_point_lab)

	## Forced-choice note folded into one short line near the bottom chrome.
	_force_note_plate = PanelContainer.new()
	_force_note_plate.name = "ForceNotePlate"
	_force_note_plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var force_sb := StyleBoxFlat.new()
	force_sb.bg_color = Color("1a1410f5")
	force_sb.border_color = Color("8a7050")
	force_sb.set_border_width_all(2)
	force_sb.set_corner_radius_all(8)
	force_sb.content_margin_left = 16
	force_sb.content_margin_right = 16
	force_sb.content_margin_top = 6
	force_sb.content_margin_bottom = 6
	_force_note_plate.add_theme_stylebox_override("panel", force_sb)
	play_col.add_child(_force_note_plate)
	_force_note_lab = Label.new()
	_force_note_lab.name = "ForceNote"
	_force_note_lab.text = FORCE_NOTE
	_force_note_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_force_note_lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_force_note_lab.add_theme_font_size_override("font_size", 18)
	_force_note_lab.add_theme_color_override("font_color", Color("f0e6d8"))
	_force_note_lab.add_theme_color_override("font_outline_color", Color("100e0c"))
	_force_note_lab.add_theme_constant_override("outline_size", 2)
	_force_note_lab.custom_minimum_size = Vector2(900, 0)
	_force_note_plate.add_child(_force_note_lab)

	## Close-win hint (left) + Esc leave (right) — kept apart so they never overlap cards.
	_esc_hint = null
	var leave_row := HBoxContainer.new()
	leave_row.name = "BottomChrome"
	leave_row.alignment = BoxContainer.ALIGNMENT_CENTER
	leave_row.add_theme_constant_override("separation", 18)
	play_col.add_child(leave_row)
	_close_hint = _build_close_hint()
	leave_row.add_child(_close_hint)
	_leave_btn = _mk_btn("Esc: Save & quit", false, func() -> void: _save_and_quit_run())
	leave_row.add_child(_leave_btn)

	_layer_host = Control.new()
	_layer_host.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_layer_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_layer_host)

	_build_explainer_popup()
	_build_toast()

	_board_debounce = Timer.new()
	_board_debounce.one_shot = true
	_board_debounce.wait_time = BOARD_DEBOUNCE_S
	_board_debounce.timeout.connect(_flush_board_send)
	add_child(_board_debounce)

	_toast_timer = Timer.new()
	_toast_timer.one_shot = true
	_toast_timer.wait_time = TOAST_S
	_toast_timer.timeout.connect(_hide_toast)
	add_child(_toast_timer)


func _card_slot(is_left: bool) -> Control:
	## Content-sized host — ArenaHost centers the card+VS group vertically.
	var slot := MarginContainer.new()
	slot.name = "LeftSlot" if is_left else "RightSlot"
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	## Small top margin so the Close-win badge on the plate isn't clipped.
	slot.add_theme_constant_override("margin_top", 14)
	var body := Control.new()
	body.name = "Body"
	body.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	body.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.clip_contents = false
	slot.add_child(body)
	return slot


func _build_progress_tracker() -> Control:
	var wrap := PanelContainer.new()
	wrap.name = "ProgressTracker"
	wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	wrap.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	wrap.gui_input.connect(_on_progress_gui)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("1a1410f5")
	sb.border_color = Color("c4a574")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	wrap.add_theme_stylebox_override("panel", sb)
	## One compact row: count · bar · S–F motif (hidden in Quick 10).
	var row := HBoxContainer.new()
	row.name = "ProgressRow"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	wrap.add_child(row)
	_progress_lab = Label.new()
	_progress_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_progress_lab.add_theme_font_size_override("font_size", 18)
	_progress_lab.add_theme_color_override("font_color", Color("e8c36a"))
	_progress_lab.add_theme_color_override("font_outline_color", Color("100e0c"))
	_progress_lab.add_theme_constant_override("outline_size", 2)
	_progress_lab.text = "0 / 0"
	_progress_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_progress_lab)
	_progress_bar = ProgressBar.new()
	_progress_bar.custom_minimum_size = Vector2(360, 20)
	_progress_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress_bar.show_percentage = false
	_progress_bar.max_value = 100.0
	_progress_bar.value = 0.0
	_progress_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_progress_bar(_progress_bar)
	row.add_child(_progress_bar)
	_rank_row = _make_sf_motif_row(22.0)
	row.add_child(_rank_row)
	return wrap


func _style_progress_bar(bar: ProgressBar) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("241c18")
	bg.set_corner_radius_all(8)
	bg.content_margin_top = 3
	bg.content_margin_bottom = 3
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("8dcb8d")
	fill.set_corner_radius_all(8)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)


func _make_sf_motif_row(icon_px: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "SfMotif"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for key in ROWS:
		var path := "res://assets/matchup/row_%s.png" % key
		var tex: Texture2D = null
		if ResourceLoader.exists(path):
			var loaded: Variant = load(path)
			if loaded is Texture2D:
				tex = loaded as Texture2D
		if tex != null:
			var tr := TextureRect.new()
			tr.texture = tex
			tr.custom_minimum_size = Vector2(icon_px, icon_px)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(tr)
		else:
			var lab := Label.new()
			lab.text = key
			lab.add_theme_font_size_override("font_size", int(icon_px * 0.55))
			lab.add_theme_color_override("font_color", Color("e8c36a"))
			lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(lab)
	return row


func _build_close_hint() -> PanelContainer:
	var pan := PanelContainer.new()
	pan.name = "CloseHint"
	pan.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pan.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_close_hint_sb = StyleBoxFlat.new()
	_close_hint_sb.bg_color = CLOSE_HINT_IDLE
	_close_hint_sb.border_color = CLOSE_HINT_BORDER_IDLE
	_close_hint_sb.set_border_width_all(2)
	_close_hint_sb.set_corner_radius_all(8)
	_close_hint_sb.content_margin_left = 16
	_close_hint_sb.content_margin_right = 16
	_close_hint_sb.content_margin_top = 10
	_close_hint_sb.content_margin_bottom = 10
	pan.add_theme_stylebox_override("panel", _close_hint_sb)
	_close_hint_lab = Label.new()
	_close_hint_lab.text = CLOSE_HINT
	_close_hint_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_close_hint_lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_close_hint_lab.add_theme_font_size_override("font_size", 20)
	_close_hint_lab.add_theme_color_override("font_color", Color("f0fafc"))
	_close_hint_lab.add_theme_color_override("font_outline_color", Color("100e0c"))
	_close_hint_lab.add_theme_constant_override("outline_size", 3)
	_close_hint_lab.custom_minimum_size = Vector2(520, 0)
	pan.add_child(_close_hint_lab)
	return pan


func _build_explainer_popup() -> void:
	_layer_popup = Control.new()
	_layer_popup.name = "ExplainerPopup"
	_layer_popup.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_layer_popup.visible = false
	_layer_popup.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer_popup.z_index = 20
	add_child(_layer_popup)
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	dim.color = Color("100e0ccc")
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer_popup.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer_popup.add_child(center)
	_popup_panel = PanelContainer.new()
	_popup_panel.custom_minimum_size = Vector2(640, 0)
	_style_panel(_popup_panel)
	center.add_child(_popup_panel)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 22)
	pad.add_theme_constant_override("margin_right", 22)
	pad.add_theme_constant_override("margin_top", 18)
	pad.add_theme_constant_override("margin_bottom", 18)
	_popup_panel.add_child(pad)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	pad.add_child(col)
	var title := Label.new()
	title.name = "ExplainerTitle"
	title.text = "Your ranking takes a few sittings"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color("e8c36a"))
	title.add_theme_color_override("font_outline_color", Color("100e0c"))
	title.add_theme_constant_override("outline_size", 3)
	col.add_child(title)
	_popup_progress = Label.new()
	_popup_progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_popup_progress.add_theme_font_size_override("font_size", 20)
	_popup_progress.add_theme_color_override("font_color", Color("f0e6d8"))
	col.add_child(_popup_progress)
	_popup_bar = ProgressBar.new()
	_popup_bar.custom_minimum_size = Vector2(0, 22)
	_popup_bar.show_percentage = false
	_popup_bar.max_value = 100.0
	_style_progress_bar(_popup_bar)
	col.add_child(_popup_bar)
	col.add_child(_make_sf_motif_row(32.0))
	_popup_points = VBoxContainer.new()
	_popup_points.name = "ExplainerPoints"
	_popup_points.add_theme_constant_override("separation", 10)
	col.add_child(_popup_points)
	## Hidden twin of the point list for older readers of _popup_body.text.
	_popup_body = Label.new()
	_popup_body.visible = false
	_popup_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_popup_body.add_theme_font_size_override("font_size", 16)
	_popup_body.add_theme_color_override("font_color", Color("d8cbb8"))
	_popup_body.text = ""
	col.add_child(_popup_body)
	col.add_child(_mk_btn("Continue", true, _on_popup_continue))


func _build_toast() -> void:
	_toast_lab = Label.new()
	_toast_lab.name = "SaveToast"
	_toast_lab.visible = false
	_toast_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_lab.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	_toast_lab.offset_top = -72
	_toast_lab.offset_bottom = -36
	_toast_lab.offset_left = -220
	_toast_lab.offset_right = 220
	_toast_lab.add_theme_font_size_override("font_size", 16)
	_toast_lab.add_theme_color_override("font_color", Color("8dcb8d"))
	_toast_lab.add_theme_color_override("font_outline_color", Color("100e0c"))
	_toast_lab.add_theme_constant_override("outline_size", 3)
	_toast_lab.z_index = 30
	_toast_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast_lab)


func _show_menu_root() -> void:
	_hide_overlays()
	_hide_popup()
	_confirm_reset = false
	_layer_play.visible = false
	_layer_menu.visible = true
	_apply_backdrop()
	_clear_menu()
	if _menu_panel != null:
		_menu_panel.custom_minimum_size = Vector2(1000, 560)
	_menu_title("Matchup")
	_menu_blurb("Pick which card is stronger. No ties — one has to win.")
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	_menu_body.add_child(row)
	row.add_child(_make_kind_choice_tile(
		"Items",
		_mascot_tex("item", 1),
		_mascot_tex("item", 3),
		func() -> void: _show_menu_kind("item")
	))
	row.add_child(_make_kind_choice_tile(
		"Monsters",
		_mascot_tex("monster", 1),
		_mascot_tex("monster", 3),
		func() -> void: _show_menu_kind("monster")
	))
	_menu_btn("Close", false, _leave)
	_stagger_menu_entrance()


func _show_menu_kind(kind: String) -> void:
	_kind = kind
	_confirm_reset = false
	_clear_menu()
	if _menu_panel != null:
		_menu_panel.custom_minimum_size = Vector2(1120, 640)
	var title: String = "Items" if kind == "item" else "Monsters"
	_menu_title(title)
	_menu_blurb("Full run ranks one group. Quick 10 mixes all three.")
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	_menu_body.add_child(row)
	for g in [1, 2, 3]:
		row.add_child(_make_group_panel(kind, g))
	var secondary := HBoxContainer.new()
	secondary.alignment = BoxContainer.ALIGNMENT_CENTER
	secondary.add_theme_constant_override("separation", 12)
	_menu_body.add_child(secondary)
	var quick := _mk_btn("Quick 10", false, func() -> void: _start_run(kind, "quick", 0))
	quick.custom_minimum_size = Vector2(160, 40)
	secondary.add_child(quick)
	secondary.add_child(_mk_btn("Back", false, _show_menu_root))
	_stagger_menu_entrance()


func _ask_start_over(kind: String, group: int) -> void:
	if not _confirm_reset:
		_confirm_reset = true
		_clear_menu()
		var gname: String = _group_name(kind, group)
		_menu_title("Start over?")
		_menu_blurb("This clears your saved %s progress. You cannot undo it." % gname)
		_menu_btn("Yes, start over", true, func() -> void:
			_clear_run_save(kind, group)
			_confirm_reset = false
			_show_menu_kind(kind)
		)
		_menu_btn("Keep my progress", false, func() -> void:
			_confirm_reset = false
			_show_menu_kind(kind)
		)
		return
	_clear_run_save(kind, group)
	_confirm_reset = false
	_show_menu_kind(kind)


func _start_run(kind: String, mode: String, group: int, resume: bool = false) -> void:
	_kind = kind
	_mode = mode
	_group = group
	_busy = false
	_popup_open = false
	_confirm_reset = false
	_point_lab.text = ""
	_seeded_rows = _empty_rows()
	_hide_overlays()
	_hide_popup()
	_layer_menu.visible = false
	_layer_play.visible = true
	_apply_backdrop()
	if mode == "quick":
		_resuming = false
		_update_esc_chrome()
		_engine_start_quick(kind)
		_pick_ms = Time.get_ticks_msec()
		_show_next_pair()
		return
	_resuming = false
	_update_esc_chrome()
	var ids: Array = _ids_for(kind, int(group))
	var save: Dictionary = {}
	if resume:
		save = _valid_save(kind, group, ids)
	if resume and not save.is_empty():
		if not _engine_resume_full(kind, group, ids, save):
			_clear_run_save(kind, group)
			_engine_start_full(kind, group)
			_resuming = false
		else:
			_resuming = true
			## Pending pair already restored — do not call next_pair again.
			_pair = _engine_pending()
			if _pair.is_empty():
				_pair = _engine_next_pair()
	else:
		if resume:
			_clear_run_save(kind, group)
		_engine_start_full(kind, group)
	if _pair.is_empty() and not _engine_done():
		_pair = _engine_next_pair()
	if _engine_done() or _pair.is_empty():
		_busy = false
		_finish_run()
		return
	## Save the offered pair so Esc mid-first-matchup still resumes here.
	_persist_run_save()
	_pick_ms = Time.get_ticks_msec()
	_refresh_progress_ui(true)
	_busy = true
	_prompt_lab.text = PROMPT
	_paint_pair()
	## Explainer covers the cards — Continue unlocks picks.
	_show_explainer_popup()


func _engine_start_quick(kind: String) -> void:
	## Engine looks up groups with int keys — keep them typed as int, never "1".
	var pool: Dictionary = {}
	var community: Dictionary = {}
	for g in [1, 2, 3]:
		pool[int(g)] = _ids_for(kind, int(g))
		community[int(g)] = _cached_community(kind, int(g))
	if _engine != null and _engine.has_method("start_quick"):
		_engine.start_quick(kind, pool, 10, community, 0)
		_run_seed = int(_engine.seed_value()) if _engine.has_method("seed_value") else 0
		return
	_fb_engine_start_quick(kind, pool, 10)


func _engine_start_full(kind: String, group: int) -> void:
	var ids: Array = _ids_for(kind, int(group))
	var community: Dictionary = _cached_community(kind, int(group))
	if _engine != null and _engine.has_method("start_full"):
		_engine.start_full(kind, int(group), ids, community, 0)
		_run_seed = int(_engine.seed_value()) if _engine.has_method("seed_value") else 0
		return
	_fb_engine_start_full(kind, int(group), ids)


func _engine_resume_full(kind: String, group: int, ids: Array, save: Dictionary) -> bool:
	if _engine == null or not _engine.has_method("resume_full"):
		return false
	var community: Dictionary = _cached_community(kind, int(group))
	var ok: bool = bool(_engine.resume_full(
		kind,
		int(group),
		ids,
		community,
		int(save.get("seed", 0)),
		str(save.get("session", "")),
		save.get("picks", []),
		save.get("pending", {}) if typeof(save.get("pending", {})) == TYPE_DICTIONARY else {}
	))
	if ok:
		_run_seed = int(save.get("seed", 0))
	return ok


func _show_next_pair() -> void:
	if _engine_done():
		_busy = false
		_finish_run()
		return
	_pair = _engine_next_pair()
	if _pair.is_empty():
		_busy = false
		_finish_run()
		return
	## Persist the offered pair so quit/resume returns to the same matchup.
	if _mode == "full":
		_persist_run_save()
	## Stay busy through paint + awaited pop_in so clicks cannot interrupt FX mid-flight.
	_busy = true
	_pick_ms = Time.get_ticks_msec()
	_refresh_progress_ui(false)
	_prompt_lab.text = PROMPT
	_paint_pair()
	await _run_pop_in()
	if not is_instance_valid(self):
		return
	if _popup_open:
		_busy = true


func _paint_pair() -> void:
	_clear_slot(_left_slot)
	_clear_slot(_right_slot)
	_hover_left = false
	_hover_right = false
	_left_close_tag = null
	_right_close_tag = null
	_left_close_rim = null
	_right_close_rim = null
	var left_id: String = str(_pair.get("left", ""))
	var right_id: String = str(_pair.get("right", ""))
	var left_card: Dictionary = _card(_kind, left_id)
	var right_card: Dictionary = _card(_kind, right_id)
	_left_view = _build_pair_card(left_card)
	_right_view = _build_pair_card(right_card)
	_wire_card_pick(_left_view, true)
	_wire_card_pick(_right_view, false)
	var left_badge: Control = _make_close_badge()
	var right_badge: Control = _make_close_badge()
	_left_close_tag = left_badge
	_right_close_tag = right_badge
	## Chrome lives on the host Control (not inside ItemCard PanelContainer layout).
	_left_close_rim = _ensure_close_rim(_left_view)
	_right_close_rim = _ensure_close_rim(_right_view)
	_attach_close_badge(_left_view, left_badge)
	_attach_close_badge(_right_view, right_badge)
	var lb := _slot_body(_left_slot)
	var rb := _slot_body(_right_slot)
	if lb != null:
		lb.add_child(_left_view)
		lb.custom_minimum_size = _left_view.custom_minimum_size
	if rb != null:
		rb.add_child(_right_view)
		rb.custom_minimum_size = _right_view.custom_minimum_size
	for c in _emblem.get_children():
		c.queue_free()
	var emb: Control = _fx_vs_emblem()
	_emblem.add_child(emb)
	_refresh_close_visuals()
	call_deferred("_equalize_pair_cards")
	## ItemCard fit runs on tree_entered — re-lock shared size after it settles.
	get_tree().create_timer(0.05).timeout.connect(_equalize_pair_cards, CONNECT_ONE_SHOT)
	get_tree().create_timer(0.18).timeout.connect(_equalize_pair_cards, CONNECT_ONE_SHOT)
	get_tree().create_timer(0.40).timeout.connect(_equalize_pair_cards, CONNECT_ONE_SHOT)


func _build_pair_card(card: Dictionary) -> Control:
	var built: Control = null
	var from_factory := false
	if card_factory.is_valid():
		var made: Variant = card_factory.call(_kind, card)
		built = Live.control(made)
		from_factory = built != null
	if built == null:
		built = _fx_card_view(card, false)
		from_factory = false
	## Host keeps scale + close rim/badge without clipping.
	var host := Control.new()
	host.name = "MatchupCardHost_%s" % str(card.get("id", "card"))
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.clip_contents = false
	host.set_meta("matchup_card_id", str(card.get("id", "")))
	host.set_meta("matchup_visual", built)
	host.set_meta("matchup_base_scale", Vector2.ONE)
	host.set_meta("matchup_factory", from_factory)
	## Factory relic slabs (~210×300) and matching monster plates scale up together.
	var scale_mul: float = PAIR_CARD_SCALE if from_factory else (PAIR_CARD_SCALE if _kind == "monster" else 1.0)
	if not from_factory and _kind == "item":
		scale_mul = PAIR_CARD_SCALE
	var content_scale := Vector2(scale_mul, scale_mul)
	built.scale = content_scale
	built.set_meta("matchup_content_scale", content_scale)
	host.set_meta("matchup_content_scale", content_scale)
	built.position = Vector2.ZERO
	host.add_child(built)
	var base: Vector2 = built.custom_minimum_size
	if base.x < 8.0 or base.y < 8.0:
		base = built.get_combined_minimum_size()
	if base.x < 8.0:
		base = Vector2(210.0, 300.0)
	## Lock both factory and fallback to the Pick-2 relic footprint when possible.
	if from_factory or base.x <= 240.0:
		base = Vector2(maxi(base.x, 210.0), maxi(base.y, 300.0))
		built.custom_minimum_size = base
	host.custom_minimum_size = Vector2(base.x * scale_mul, base.y * scale_mul)
	built.set_meta("matchup_pick_target", true)
	return host


func _wire_card_pick(view: Variant, is_left: bool) -> void:
	view = Live.control(view)
	if view == null:
		return
	var target: Control = view
	var visual := Live.control(view.get_meta("matchup_visual", null) if view.has_meta("matchup_visual") else null)
	if visual != null:
		target = visual
	target.mouse_filter = Control.MOUSE_FILTER_STOP
	target.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	## Real ItemCard / monster plates emit `picked`. Fallback FX cards use gui_input.
	## User signals (monster PanelContainer) need string connect — `.picked` only works on declared signals.
	if target.has_signal("picked"):
		var pick_cb: Callable = _on_factory_picked.bind(is_left)
		if not target.is_connected("picked", pick_cb):
			target.connect("picked", pick_cb)
	else:
		var gui_cb: Callable = _on_slot_gui.bind(is_left)
		if not target.gui_input.is_connected(gui_cb):
			target.gui_input.connect(gui_cb)
	var enter_cb: Callable = _on_card_mouse_enter.bind(is_left)
	if not target.mouse_entered.is_connected(enter_cb):
		target.mouse_entered.connect(enter_cb)
	var exit_cb: Callable = _on_card_mouse_exit.bind(is_left)
	if not target.mouse_exited.is_connected(exit_cb):
		target.mouse_exited.connect(exit_cb)


func _on_factory_picked(is_left: bool) -> void:
	_try_pick(is_left)


func _on_card_mouse_enter(is_left: bool) -> void:
	_hover_slot(is_left, true)


func _on_card_mouse_exit(is_left: bool) -> void:
	_hover_slot(is_left, false)


func _make_close_badge() -> Control:
	var badge := PanelContainer.new()
	badge.name = "CloseWinBadge"
	badge.visible = false
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.custom_minimum_size = Vector2(148, 30)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("143840f8")
	sb.border_color = Color("9ae0ec")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	badge.add_theme_stylebox_override("panel", sb)
	var lab := Label.new()
	lab.text = "Close win"
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.add_theme_font_size_override("font_size", 18)
	lab.add_theme_color_override("font_color", Color("f2fcff"))
	lab.add_theme_color_override("font_outline_color", Color("061820"))
	lab.add_theme_constant_override("outline_size", 3)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(lab)
	return badge


func _attach_close_badge(host: Variant, badge: Variant) -> void:
	host = Live.control(host)
	badge = Live.control(badge)
	if host == null or badge == null:
		return
	## Host is sized to the scaled plate — badge sits on the top edge.
	badge.set_anchors_preset(Control.PRESET_CENTER_TOP)
	badge.anchor_left = 0.5
	badge.anchor_right = 0.5
	badge.anchor_top = 0.0
	badge.anchor_bottom = 0.0
	badge.grow_horizontal = Control.GROW_DIRECTION_BOTH
	badge.offset_left = -74
	badge.offset_right = 74
	## Sit clearly above the rarity ribbon (not over it).
	badge.offset_top = -56
	badge.offset_bottom = -26
	badge.z_index = 4
	host.add_child(badge)


func _ensure_close_rim(host: Variant) -> Panel:
	host = Live.control(host)
	if host == null:
		return null
	var rim := Panel.new()
	rim.name = "CloseRim"
	rim.visible = false
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	## Hug the host (sized to the scaled plate).
	rim.offset_left = -2
	rim.offset_top = -2
	rim.offset_right = 2
	rim.offset_bottom = 2
	rim.z_index = 3
	var sb := StyleBoxFlat.new()
	## Outline only — never wash the card face.
	sb.bg_color = Color(0, 0, 0, 0)
	sb.draw_center = false
	sb.border_color = CLOSE_OUTLINE
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(12)
	rim.add_theme_stylebox_override("panel", sb)
	host.add_child(rim)
	host.move_child(rim, 0)
	return rim


func _set_shift_held(on: bool) -> void:
	var next: bool = bool(on)
	if _shift_held == next:
		if next:
			_refresh_close_visuals()
		return
	_shift_held = next
	_refresh_close_visuals()
	## After releasing Shift, restore normal hover scale on the card under the mouse.
	if not _shift_held:
		if _hover_left and _left_view != null and is_instance_valid(_left_view):
			if _fx != null and _fx.has_method("hover"):
				_fx.hover(_left_view, true)
		elif _hover_right and _right_view != null and is_instance_valid(_right_view):
			if _fx != null and _fx.has_method("hover"):
				_fx.hover(_right_view, true)


func _clear_shift_arm() -> void:
	_shift_held = false
	_hover_left = false
	_hover_right = false
	_refresh_close_visuals()


func _refresh_close_visuals() -> void:
	if _close_veil != null:
		_close_veil.visible = _shift_held and _layer_play != null and _layer_play.visible
	if _close_hint_sb != null:
		_close_hint_sb.bg_color = CLOSE_HINT_LIT if _shift_held else CLOSE_HINT_IDLE
		_close_hint_sb.border_color = CLOSE_HINT_BORDER_LIT if _shift_held else CLOSE_HINT_BORDER_IDLE
	if _close_hint_lab != null:
		_close_hint_lab.add_theme_color_override(
			"font_color",
			Color("e8f8fc") if _shift_held else Color("d0e8f0")
		)
	## Keep card art/text crisp — teal only on backdrop veil + card outline rim.
	if _left_view != null and is_instance_valid(_left_view):
		_left_view.modulate = Color.WHITE
	if _right_view != null and is_instance_valid(_right_view):
		_right_view.modulate = Color.WHITE
	if _left_close_rim != null and is_instance_valid(_left_close_rim):
		_left_close_rim.visible = _shift_held and _layer_play != null and _layer_play.visible
	if _right_close_rim != null and is_instance_valid(_right_close_rim):
		_right_close_rim.visible = _shift_held and _layer_play != null and _layer_play.visible
	_refresh_close_tags()


func _refresh_close_tags() -> void:
	if _left_close_tag != null and is_instance_valid(_left_close_tag):
		_left_close_tag.visible = _shift_held and _hover_left and _layer_play.visible
	if _right_close_tag != null and is_instance_valid(_right_close_tag):
		_right_close_tag.visible = _shift_held and _hover_right and _layer_play.visible


func _run_pop_in() -> void:
	## Headless / Reduce Motion: skip juicy pop so selftests stay snappy. Awaited path always returns.
	if not _skip_fx_waits() and _fx != null and _fx.has_method("pop_in"):
		var emblem_n: Variant = Live.control(_emblem)
		var emb := Live.control(_emblem)
		if emb != null and emb.get_child_count() > 0:
			emblem_n = emb.get_child(0)
		await _fx.pop_in(_left_view, _right_view, emblem_n)
	elif _fx != null and _fx.has_method("sfx"):
		_fx.sfx("pop")
	if is_instance_valid(self):
		_busy = false


func _finish_run() -> void:
	_hide_popup()
	_clear_shift_arm()
	_layer_play.visible = false
	if _mode == "full":
		_clear_run_save(_kind, _group)
	if _mode == "quick":
		_open_results()
	else:
		_seeded_rows = _engine_rows()
		_open_board(_seeded_rows)


func _open_results() -> void:
	_hide_overlays()
	var picks: Array = _engine_picks()
	## Int keys so results.update_community / crowd lookup match contract group:int.
	var community_by_group: Dictionary = {}
	for g in [1, 2, 3]:
		community_by_group[int(g)] = _cached_community(_kind, int(g))
	if _results != null and _results.has_method("show_results"):
		_results.show_results(_kind, picks, _catalog, community_by_group, _fx)
	_results.visible = true
	_results.move_to_front()
	if _fx != null and _fx.has_method("sfx"):
		_fx.sfx("done")


func _open_board(rows: Dictionary) -> void:
	_hide_overlays()
	_board_open = true
	if _board != null and _board.has_method("open_board"):
		_board.open_board(_kind, _group, rows.duplicate(true), _catalog, _fx)
	_board.visible = true
	_board.move_to_front()
	_schedule_board_send()


func _on_play_again() -> void:
	_hide_overlays()
	_show_menu_kind(_kind)


func _on_results_back() -> void:
	_hide_overlays()
	_show_menu_root()


func _on_board_changed(rows: Dictionary) -> void:
	_schedule_board_send()


func _on_board_finished(rows: Dictionary) -> void:
	_flush_board_send()
	_data_flush()
	_board_open = false
	_hide_overlays()
	_show_menu_root()


func _on_board_back() -> void:
	_flush_board_send()
	_data_flush()
	_board_open = false
	_hide_overlays()
	_show_menu_root()


func _schedule_board_send() -> void:
	if not _board_open:
		return
	_board_debounce.start(BOARD_DEBOUNCE_S)


func _flush_board_send() -> void:
	if not _board_open or _data == null:
		return
	var final_rows: Dictionary = _board_rows()
	var session: String = _engine_session()
	if _data.has_method("send_board"):
		_data.send_board(_kind, _group, session, _seeded_rows.duplicate(true), final_rows.duplicate(true))


func _leave() -> void:
	if _board_open:
		_flush_board_send()
	_data_flush()
	_board_open = false
	_busy = false
	_popup_open = false
	_clear_shift_arm()
	_hide_popup()
	_hide_overlays()
	_layer_play.visible = false
	_layer_menu.visible = false
	visible = false
	## Pause restore belongs to Main (_on_matchup_mode_closed) so title / Feedback
	## / cabin return to the exact pause state they had when Matchup opened.
	closed.emit()


func _save_and_quit_run() -> void:
	## Full run: persist progress, toast, then leave the mode entirely.
	if _mode == "full" and _layer_play.visible:
		_persist_run_save()
		_show_toast("Progress saved — come back anytime")
		## Brief beat so the toast is readable, then close.
		if not _skip_fx_waits() and is_inside_tree():
			await get_tree().create_timer(0.55).timeout
		if is_instance_valid(self):
			_leave()
		return
	_leave()


func _handle_escape() -> void:
	## Always consume Esc while Matchup Mode is open (pause menu must not open).
	if _popup_open and _layer_play.visible and _mode == "full":
		_save_and_quit_run()
		return
	if _layer_play.visible:
		if _mode == "full":
			_save_and_quit_run()
		else:
			## Quick 10: leave without a progress save (future undecided).
			_leave()
		return
	if _board_open:
		## Leave the ranking board cleanly — do not open pause underneath.
		_on_board_back()
		return
	if _results != null and _results.visible:
		_on_results_back()
		return
	if _layer_menu.visible:
		## Climb menu, or close the mode from the root.
		if _menu_body != null and _menu_body.get_child_count() > 0:
			## Heuristic: if Close is not the only path, prefer root then leave.
			pass
		_leave()
		return
	_leave()


func _data_flush() -> void:
	if _data != null and _data.has_method("flush"):
		_data.flush()


func _hide_overlays() -> void:
	if _results != null:
		_results.visible = false
	if _board != null:
		_board.visible = false


func _notification(what: int) -> void:
	## Clear Close-win arming when the window blurs or the app loses focus.
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_clear_shift_arm()
	elif what == NOTIFICATION_VISIBILITY_CHANGED:
		if not visible:
			_clear_shift_arm()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	## Track Shift in _input (capture at click time uses _shift_held).
	if event is InputEventKey:
		var key_shift := event as InputEventKey
		if key_shift.keycode == KEY_SHIFT or key_shift.physical_keycode == KEY_SHIFT:
			_set_shift_held(key_shift.pressed)
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		if key.keycode == KEY_ESCAPE:
			_handle_escape()
			get_viewport().set_input_as_handled()
			return
		## Keyboard picks must live in _input — Main eats A/D/arrows before _unhandled_input.
		if _popup_open:
			get_viewport().set_input_as_handled()
			return
		if _layer_play.visible and not _busy and not _pair.is_empty():
			if key.keycode == KEY_LEFT or key.keycode == KEY_A:
				_try_pick(true)
				get_viewport().set_input_as_handled()
				return
			if key.keycode == KEY_RIGHT or key.keycode == KEY_D:
				_try_pick(false)
				get_viewport().set_input_as_handled()
				return
	if event.is_action_pressed("ui_cancel"):
		_handle_escape()
		get_viewport().set_input_as_handled()
		return


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	## Safety net if something bypasses _input (Esc / leftover pick keys).
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		if key.keycode == KEY_ESCAPE:
			_handle_escape()
			get_viewport().set_input_as_handled()
			return
		if _popup_open:
			get_viewport().set_input_as_handled()
			return
		if _layer_play.visible and not _busy and not _pair.is_empty():
			if key.keycode == KEY_LEFT or key.keycode == KEY_A:
				_try_pick(true)
				get_viewport().set_input_as_handled()
				return
			if key.keycode == KEY_RIGHT or key.keycode == KEY_D:
				_try_pick(false)
				get_viewport().set_input_as_handled()
				return
	if event.is_action_pressed("ui_cancel"):
		_handle_escape()
		get_viewport().set_input_as_handled()
		return


func _on_slot_gui(event: InputEvent, is_left: bool) -> void:
	if not _layer_play.visible or _busy or _pair.is_empty() or _popup_open:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			## Ignore double-clicks — second click within the window is dropped.
			if mb.double_click:
				return
			var now: int = Time.get_ticks_msec()
			if now - _last_pick_ms < DOUBLE_CLICK_MS:
				return
			_try_pick(is_left)


func _try_pick(left_wins: bool) -> void:
	if _busy or _pair.is_empty() or _popup_open:
		return
	## Capture Shift at the click/key moment — release afterward must not flip the result.
	var close_pick: bool = _shift_held
	_busy = true
	_last_pick_ms = Time.get_ticks_msec()
	var winner: String = str(_pair.get("left" if left_wins else "right", ""))
	var loser: String = str(_pair.get("right" if left_wins else "left", ""))
	var ms: int = maxi(0, Time.get_ticks_msec() - _pick_ms)
	var win_view: Variant = _left_view if left_wins else _right_view
	var lose_view: Variant = _right_view if left_wins else _left_view
	if not close_pick and _fx != null and _fx.has_method("sfx"):
		_fx.sfx("pick")
	## Headless / Reduce Motion: skip juicy resolve so selftests and web-safe paths stay snappy.
	if not _skip_fx_waits():
		if _fx != null and _fx.has_method("resolve"):
			await _fx.resolve(win_view, lose_view, _point_lab, close_pick)
		else:
			if Live.control(_point_lab) != null:
				_point_lab.text = "+1" if not close_pick else "~"
			if is_inside_tree():
				await get_tree().create_timer(0.2).timeout
	else:
		if Live.control(_point_lab) != null:
			_point_lab.text = "+1" if not close_pick else "~"
	if not is_instance_valid(self):
		return
	var pick: Dictionary = _engine_record(winner, ms, close_pick)
	if pick.is_empty():
		pick = {
			"winner": winner,
			"loser": loser,
			"kind": _kind,
			"group": int(_pair.get("group", _group)),
			"mode": _mode,
			"round": int(_pair.get("round", 1)),
			"ms": ms,
			"session": _engine_session(),
		}
		if close_pick:
			pick["close"] = true
	if _data != null and _data.has_method("queue_pick"):
		_data.queue_pick(pick)
	## Save after every full-run pick (pair slot cleared until next offer).
	if _mode == "full":
		_persist_run_save()
	if Live.control(_point_lab) != null:
		_point_lab.text = ""
	_show_next_pair()


func _skip_fx_waits() -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	if ResourceLoader.exists("res://scripts/fx/juice_ui.gd"):
		var juice = load("res://scripts/fx/juice_ui.gd")
		if juice != null and juice.has_method("reduce_motion_enabled"):
			return bool(juice.reduce_motion_enabled(self))
	return false


## Integration / headless: resolve the current pair without click FX.
func test_resolve_left(close: bool = false) -> void:
	if _pair.is_empty() or _busy or _popup_open:
		return
	_busy = true
	var winner: String = str(_pair.get("left", ""))
	var ms: int = maxi(0, Time.get_ticks_msec() - _pick_ms)
	var pick: Dictionary = _engine_record(winner, ms, close)
	if not pick.is_empty() and _data != null and _data.has_method("queue_pick"):
		_data.queue_pick(pick)
	if _mode == "full":
		_persist_run_save()
	_busy = false
	_show_next_pair()


## Headless / shots: dismiss the start/resume explainer if it is up.
func test_dismiss_popup() -> void:
	if _popup_open:
		_on_popup_continue()


## Shots / selftests: arm or clear Close win without a real Shift key.
func test_set_shift_held(on: bool) -> void:
	_set_shift_held(on)


## Shots: pretend the mouse is over the left or right card.
func test_set_hover(is_left: bool, on: bool) -> void:
	_hover_slot(is_left, on)


func _hover_slot(is_left: bool, on: bool) -> void:
	if is_left:
		_hover_left = on
	else:
		_hover_right = on
	var view := Live.control(_left_view if is_left else _right_view)
	if view == null:
		return
	## Shift: show badge/rim only — never muddy the card face with a tint.
	if _shift_held:
		_refresh_close_visuals()
	elif _fx != null and _fx.has_method("hover"):
		_fx.hover(view, on)
	elif on:
		view.modulate = Color(1.08, 1.05, 0.95, 1.0)
	else:
		view.modulate = Color.WHITE
	_refresh_close_tags()


func _apply_backdrop() -> void:
	## Wooden table fills the screen under menu, play, results, and board — fully opaque.
	if _backdrop is ColorRect:
		(_backdrop as ColorRect).color = Color("100e0c", 1.0)
	if _fx != null and _fx.has_method("backdrop"):
		var bg: Control = _fx.backdrop()
		if bg != null:
			if bg.get_parent() != null:
				bg.get_parent().remove_child(bg)
			bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
			bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			## Clear any prior FX table children, then attach one full-bleed table.
			for c in _backdrop.get_children():
				_backdrop.remove_child(c)
				c.queue_free()
			_backdrop.add_child(bg)
	## Table at back, teal Shift veil next, then menu/play UI above.
	move_child(_backdrop, 0)
	if _close_veil != null and is_instance_valid(_close_veil):
		move_child(_close_veil, 1)


func _equalize_pair_cards() -> void:
	if not is_instance_valid(self):
		return
	var left := Live.control(_left_view)
	var right := Live.control(_right_view)
	if left == null or right == null:
		return
	var lv := Live.control(left.get_meta("matchup_visual", left) if left.has_meta("matchup_visual") else left)
	var rv := Live.control(right.get_meta("matchup_visual", right) if right.has_meta("matchup_visual") else right)
	if lv == null:
		lv = left
	if rv == null:
		rv = right
	## Full content height for each plate (no clip). Shared height = taller card.
	_matchup_unwrap_plate_for_measure(lv)
	_matchup_unwrap_plate_for_measure(rv)
	var lh: float = _matchup_plate_natural_h(lv)
	var rh: float = _matchup_plate_natural_h(rv)
	var lw: float = maxf(lv.custom_minimum_size.x, maxf(lv.size.x, 210.0))
	var rw: float = maxf(rv.custom_minimum_size.x, maxf(rv.size.x, 210.0))
	var inner_w: float = maxf(lw, rw)
	var inner_h: float = maxf(lh, rh)
	inner_w = maxf(inner_w, 210.0)
	inner_h = maxf(inner_h, 300.0)
	if inner_w < 8.0 or inner_h < 8.0:
		return
	## Preferred scale, then shrink uniformly if the pair won't fit between header and footer.
	var sc: float = PAIR_CARD_SCALE
	var avail: Vector2 = _matchup_arena_avail()
	if avail.y > 40.0 and inner_h * sc > avail.y:
		sc = clampf(avail.y / inner_h, PAIR_SCALE_MIN, PAIR_CARD_SCALE)
	if avail.x > 40.0:
		## Two plates + VS emblem (~260) + gaps.
		var pair_w: float = inner_w * 2.0 * sc + 260.0 + 56.0
		if pair_w > avail.x:
			sc = clampf((avail.x - 316.0) / (inner_w * 2.0), PAIR_SCALE_MIN, sc)
	## Lock both plates to the same unscaled footprint (tops stay aligned).
	for plate in [lv, rv]:
		if plate == null or not is_instance_valid(plate):
			continue
		plate.clip_contents = false
		plate.custom_minimum_size = Vector2(inner_w, inner_h)
		plate.size = Vector2(inner_w, inner_h)
		plate.scale = Vector2(sc, sc)
		plate.set_meta("matchup_content_scale", Vector2(sc, sc))
	var shared := Vector2(inner_w * sc, inner_h * sc)
	left.custom_minimum_size = shared
	right.custom_minimum_size = shared
	left.set_meta("matchup_content_scale", Vector2(sc, sc))
	right.set_meta("matchup_content_scale", Vector2(sc, sc))
	var lb := _slot_body(_left_slot)
	var rb := _slot_body(_right_slot)
	if lb != null:
		lb.custom_minimum_size = shared
		lb.size = shared
	if rb != null:
		rb.custom_minimum_size = shared
		rb.size = shared


func _matchup_unwrap_plate_for_measure(plate: Variant) -> void:
	plate = Live.control(plate)
	if plate == null:
		return
	plate.clip_contents = false
	plate.scale = Vector2.ONE
	for n in plate.find_children("*", "RichTextLabel", true, false):
		var rtl := n as RichTextLabel
		if rtl == null:
			continue
		rtl.fit_content = true
		rtl.scroll_active = false
		rtl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if plate.has_method("_fit_showcase_height"):
		plate.call("_fit_showcase_height")
	plate.reset_size()


func _matchup_plate_natural_h(plate: Variant) -> float:
	plate = Live.control(plate)
	if plate == null:
		return 300.0
	var h: float = maxf(plate.custom_minimum_size.y, plate.size.y)
	h = maxf(h, plate.get_combined_minimum_size().y)
	## Prefer measured ability + Pick so Long text is never under-counted.
	var ability: RichTextLabel = null
	for n in plate.find_children("*", "RichTextLabel", true, false):
		var rtl := n as RichTextLabel
		if rtl == null or not rtl.visible:
			continue
		ability = rtl
		break
	var pick: Button = plate.find_child("PickButton", true, false) as Button
	if ability != null:
		ability.reset_size()
		var content_h: float = ability.get_content_height()
		var top: float = ability.position.y if ability.position.y > 0.0 else 120.0
		var under: float = 56.0
		if pick != null and is_instance_valid(pick):
			under = maxf(pick.custom_minimum_size.y, 36.0) + 20.0
		h = maxf(h, top + content_h + under)
	return maxf(h, 300.0)


func _matchup_arena_avail() -> Vector2:
	## Space between header and footer for the two-card arena.
	var left_slot := Live.control(_left_slot)
	if left_slot != null:
		var arena := Live.control(left_slot.get_parent())
		if arena != null:
			if arena.size.y > 8.0:
				return arena.size
			var host := Live.control(arena.get_parent())
			if host != null and host.size.y > 8.0:
				return host.size
	if _layer_play != null and is_instance_valid(_layer_play) and _layer_play.size.y > 8.0:
		## Rough fallback: play layer minus tracker/prompt/footer chrome.
		return Vector2(maxi(_layer_play.size.x - 80.0, 400.0), maxf(_layer_play.size.y - 220.0, 320.0))
	return Vector2(1200.0, 560.0)


func _sync_host_size(host: Variant) -> void:
	host = Live.control(host)
	if host == null:
		return
	var card := Live.control(host.get_meta("matchup_visual", null) if host.has_meta("matchup_visual") else null)
	if card == null:
		return
	var sc: float = maxf(card.scale.x, 1.0)
	var base: Vector2 = card.custom_minimum_size
	if base.x < 8.0 or base.y < 8.0:
		base = card.get_combined_minimum_size()
	if base.x < 8.0:
		return
	host.custom_minimum_size = Vector2(base.x * sc, base.y * sc)


## --- catalog / engine / data wrappers ---

func _ids_for(kind: String, group: int) -> Array:
	var cards: Array = _cards(kind, group)
	var ids: Array = []
	for c in cards:
		if typeof(c) == TYPE_DICTIONARY:
			var id: String = str(c.get("id", ""))
			if id != "":
				ids.append(id)
	return ids


func _cards(kind: String, group: int) -> Array:
	if _catalog != null and _catalog.has_method("cards"):
		return _catalog.cards(kind, group)
	return _fb_cards(kind, group)


func _card(kind: String, id: String) -> Dictionary:
	if _catalog != null and _catalog.has_method("card"):
		return _catalog.card(kind, id)
	return _fb_card(kind, id)


func _group_name(kind: String, group: int) -> String:
	if _catalog != null and _catalog.has_method("group_name"):
		return str(_catalog.group_name(kind, group))
	return _fb_group_name(kind, group)


func _full_budget(n: int) -> int:
	## full_budget is static on the engine script — call via the Script resource.
	if ResourceLoader.exists(ENGINE_PATH):
		var Eng = load(ENGINE_PATH)
		if Eng != null:
			return int(Eng.full_budget(n))
	return _fb_full_budget(n)


func _engine_next_pair() -> Dictionary:
	if _engine != null and _engine.has_method("next_pair"):
		var p = _engine.next_pair()
		return p if typeof(p) == TYPE_DICTIONARY else {}
	return _fb_next_pair()


func _engine_record(winner: String, ms: int, close: bool = false) -> Dictionary:
	if _engine != null and _engine.has_method("record"):
		var p = _engine.record(winner, ms, close)
		return p if typeof(p) == TYPE_DICTIONARY else {}
	return _fb_record(winner, ms, close)


func _engine_done() -> bool:
	if _engine != null and _engine.has_method("is_done"):
		return bool(_engine.is_done())
	return _fb_done()


func _engine_picks() -> Array:
	if _engine != null and _engine.has_method("picks"):
		return _engine.picks()
	return _fb_picks()


func _engine_rows() -> Dictionary:
	if _engine != null and _engine.has_method("rows"):
		var r = _engine.rows()
		return r if typeof(r) == TYPE_DICTIONARY else _empty_rows()
	return _fb_rows()


func _engine_session() -> String:
	if _engine != null and _engine.has_method("session"):
		return str(_engine.session())
	return _fb_session


func _engine_pending() -> Dictionary:
	if _engine != null and _engine.has_method("pending_pair"):
		var p = _engine.pending_pair()
		return p if typeof(p) == TYPE_DICTIONARY else {}
	return _pair.duplicate(true) if not _pair.is_empty() else {}


func _engine_ids() -> Array:
	if _engine != null and _engine.has_method("ids"):
		return _engine.ids()
	return _ids_for(_kind, _group)


func _cached_community(kind: String, group: int) -> Dictionary:
	if _data != null and _data.has_method("cached_community"):
		var c = _data.cached_community(kind, group)
		return c if typeof(c) == TYPE_DICTIONARY else {}
	return {}


func _board_rows() -> Dictionary:
	if _board != null and _board.has_method("current_rows"):
		var r = _board.current_rows()
		return r if typeof(r) == TYPE_DICTIONARY else _empty_rows()
	return _empty_rows()


func _fx_card_view(card: Dictionary, compact: bool) -> Control:
	if _fx != null and _fx.has_method("card_view"):
		return _fx.card_view(card, compact)
	return _FallbackFx.static_card_view(card, compact)


func _fx_vs_emblem() -> Control:
	if _fx != null and _fx.has_method("vs_emblem"):
		return _fx.vs_emblem()
	return _FallbackFx.static_vs_emblem()


## --- fallback catalog ---

func _fb_cards(kind: String, group: int) -> Array:
	var src: Dictionary = _items if kind == "item" else _mons
	var out: Array = []
	for id in src.keys():
		var raw = src[id]
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var card: Dictionary = raw
		var st: String = str(card.get("status", "live"))
		if st == "hold" or st == "retired":
			continue
		if int(card.get("tier", 1)) != group:
			continue
		out.append(_fb_card(kind, str(id)))
	out.sort_custom(func(a, b): return str(a.get("name", "")) < str(b.get("name", "")))
	return out


func _fb_card(kind: String, id: String) -> Dictionary:
	var src: Dictionary = _items if kind == "item" else _mons
	var raw: Dictionary = src.get(id, {})
	var tex: Texture2D = null
	if _art != null:
		if kind == "item" and _art.has_method("item_tex"):
			tex = _art.item_tex(id)
		elif kind == "monster" and _art.has_method("monster_still"):
			tex = _art.monster_still(id)
	var stats := ""
	if kind == "monster":
		stats = "%s/%s" % [str(raw.get("hp_base", raw.get("hp", "?"))), str(raw.get("atk_base", raw.get("atk", "?")))]
	var group: int = int(raw.get("tier", 1))
	return {
		"id": id,
		"kind": kind,
		"group": group,
		"name": str(raw.get("name", id)),
		"text": str(raw.get("ability", "")),
		"stats": stats,
		"rarity": _fb_group_name(kind, group),
		"tex": tex,
	}


func _fb_group_name(kind: String, group: int) -> String:
	if _copy != null and _copy.has_method("rank_name"):
		return str(_copy.rank_name(group, kind))
	if kind == "item":
		return ["", "Common", "Uncommon", "Rare"][clampi(group, 1, 3)]
	return ["", "Minion", "Elite", "Boss"][clampi(group, 1, 3)]


## --- fallback engine (simple sequential pairs) ---

var _fb_kind: String = "item"
var _fb_mode: String = "quick"
var _fb_group: int = 1
var _fb_queue: Array = []
var _fb_index: int = 0
var _fb_picks_arr: Array = []
var _fb_wins: Dictionary = {}
var _fb_session: String = ""
var _fb_total: int = 10


func _fb_full_budget(n: int) -> int:
	if n <= 1:
		return 0
	return maxi(6, n + int(n / 2))


func _fb_engine_start_quick(kind: String, pool: Dictionary, rounds: int) -> void:
	_fb_kind = kind
	_fb_mode = "quick"
	_fb_group = 0
	_fb_picks_arr.clear()
	_fb_wins.clear()
	_fb_session = "fb-%d" % Time.get_ticks_msec()
	_fb_queue.clear()
	_fb_index = 0
	_fb_total = rounds
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for r in range(1, rounds + 1):
		var g: int = int([1, 2, 3][rng.randi() % 3])
		var ids: Array = pool.get(g, [])
		if ids.size() < 2:
			for alt in [1, 2, 3]:
				ids = pool.get(alt, [])
				if ids.size() >= 2:
					g = alt
					break
		if ids.size() < 2:
			continue
		var a: String = str(ids[rng.randi() % ids.size()])
		var b: String = str(ids[rng.randi() % ids.size()])
		var guard := 0
		while b == a and guard < 12:
			b = str(ids[rng.randi() % ids.size()])
			guard += 1
		if a == b:
			continue
		_fb_queue.append({"left": a, "right": b, "group": g, "round": r, "total": rounds})


func _fb_engine_start_full(kind: String, group: int, ids: Array) -> void:
	_fb_kind = kind
	_fb_mode = "full"
	_fb_group = group
	_fb_picks_arr.clear()
	_fb_wins.clear()
	_fb_session = "fb-%d" % Time.get_ticks_msec()
	_fb_queue.clear()
	_fb_index = 0
	var budget: int = _fb_full_budget(ids.size())
	_fb_total = budget
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var list: Array = ids.duplicate()
	if list.size() < 2:
		return
	for r in range(1, budget + 1):
		var a: String = str(list[rng.randi() % list.size()])
		var b: String = str(list[rng.randi() % list.size()])
		var guard := 0
		while b == a and guard < 12:
			b = str(list[rng.randi() % list.size()])
			guard += 1
		if a == b:
			continue
		_fb_queue.append({"left": a, "right": b, "group": group, "round": r, "total": budget})


func _fb_next_pair() -> Dictionary:
	if _fb_index >= _fb_queue.size():
		return {}
	var p: Dictionary = _fb_queue[_fb_index]
	return p


func _fb_record(winner: String, ms: int, close: bool = false) -> Dictionary:
	if _fb_index >= _fb_queue.size():
		return {}
	var p: Dictionary = _fb_queue[_fb_index]
	_fb_index += 1
	var loser: String = str(p.get("right" if str(p.get("left", "")) == winner else "left", ""))
	if str(p.get("left", "")) != winner and str(p.get("right", "")) != winner:
		winner = str(p.get("left", ""))
		loser = str(p.get("right", ""))
	_fb_wins[winner] = int(_fb_wins.get(winner, 0)) + 1
	var pick := {
		"winner": winner,
		"loser": loser,
		"kind": _fb_kind,
		"group": int(p.get("group", _fb_group)),
		"mode": _fb_mode,
		"round": int(p.get("round", _fb_index)),
		"ms": ms,
		"session": _fb_session,
	}
	if close:
		pick["close"] = true
	_fb_picks_arr.append(pick)
	return pick


func _fb_done() -> bool:
	return _fb_index >= _fb_queue.size()


func _fb_picks() -> Array:
	return _fb_picks_arr.duplicate(true)


func _fb_rows() -> Dictionary:
	var ranked: Array = _fb_wins.keys()
	ranked.sort_custom(func(a, b): return int(_fb_wins.get(a, 0)) > int(_fb_wins.get(b, 0)))
	## Also include losers with 0 wins so the board is seeded.
	var seen: Dictionary = {}
	for id in ranked:
		seen[id] = true
	for p in _fb_picks_arr:
		for key in ["winner", "loser"]:
			var id2: String = str(p.get(key, ""))
			if id2 != "" and not seen.has(id2):
				ranked.append(id2)
				seen[id2] = true
	var rows := _empty_rows()
	var labels: Array = ["S", "A", "B", "C", "D", "F"]
	if ranked.is_empty():
		return rows
	var bucket: int = maxi(1, int(ceil(float(ranked.size()) / float(labels.size()))))
	for i in ranked.size():
		var row: String = labels[mini(labels.size() - 1, int(i / bucket))]
		rows[row].append(ranked[i])
	return rows


func _empty_rows() -> Dictionary:
	var rows := {}
	for r in ROWS:
		rows[r] = []
	return rows


## --- full-run save / progress / explainer ---

func _valid_save(kind: String, group: int, live_ids: Array) -> Dictionary:
	_ensure_modules()
	if _Save == null:
		return {}
	var data: Dictionary = _Save.load_save(kind, group)
	if data.is_empty():
		return {}
	if not _Save.ids_match(data, live_ids):
		_Save.clear(kind, group)
		return {}
	var budget: int = int(data.get("budget", 0))
	if budget != _full_budget(live_ids.size()):
		_Save.clear(kind, group)
		return {}
	var picks: Array = data.get("picks", [])
	if picks.size() >= budget:
		_Save.clear(kind, group)
		return {}
	## pending may be {} for a brief post-pick window; resume regenerates the next pair.
	return data


func _persist_run_save() -> void:
	if _mode != "full" or _Save == null:
		return
	if _engine_done():
		_clear_run_save(_kind, _group)
		return
	var ids: Array = _engine_ids()
	if ids.is_empty():
		ids = _ids_for(_kind, _group)
	var picks: Array = _engine_picks()
	var pending: Dictionary = _pair.duplicate(true) if not _pair.is_empty() else _engine_pending()
	var budget: int = int(_pair.get("total", 0))
	if budget <= 0 and _engine != null and _engine.has_method("total"):
		budget = int(_engine.total())
	if budget <= 0:
		budget = _full_budget(ids.size())
	var seed: int = _run_seed
	if seed == 0 and _engine != null and _engine.has_method("seed_value"):
		seed = int(_engine.seed_value())
	if seed == 0 or budget <= 0 or ids.is_empty():
		return
	var blob: Dictionary = _Save.make_blob(
		_kind,
		_group,
		_engine_session(),
		seed,
		budget,
		ids,
		picks,
		pending
	)
	_Save.write_save(blob)


func _clear_run_save(kind: String, group: int) -> void:
	_ensure_modules()
	if _Save != null:
		_Save.clear(kind, group)


func _progress_counts() -> Vector2i:
	var done := 0
	var total := 10
	if _engine != null and _engine.has_method("completed"):
		done = int(_engine.completed())
	elif not _pair.is_empty():
		done = maxi(0, int(_pair.get("round", 1)) - 1)
	if _engine != null and _engine.has_method("total"):
		total = int(_engine.total())
	elif not _pair.is_empty():
		total = int(_pair.get("total", total))
	return Vector2i(done, maxi(total, 1))


func _refresh_progress_ui(animate: bool) -> void:
	var counts: Vector2i = _progress_counts()
	var done: int = counts.x
	var total: int = counts.y
	var left: int = maxi(0, total - done)
	if _mode == "full":
		_progress_lab.text = "%d / %d · %d left" % [done, total, left]
	else:
		_progress_lab.text = "Round %d / %d" % [mini(done + 1, total), total]
	## S–F ranking motif is the full-run goal — hide it in Quick 10.
	if _rank_row != null:
		_rank_row.visible = _mode == "full"
	if _progress_bar != null:
		_progress_bar.max_value = float(total)
		var target := float(done)
		if animate and not _skip_fx_waits() and _progress_bar.value != target:
			var tw: Tween = create_tween()
			tw.tween_property(_progress_bar, "value", target, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		else:
			_progress_bar.value = target
	if _popup_open:
		_fill_explainer_progress()


func _update_esc_chrome() -> void:
	var label: String = "Esc: Save & quit" if _mode == "full" else "Esc: Leave"
	if _leave_btn != null:
		_leave_btn.text = label
		_leave_btn.visible = true


func _on_progress_gui(event: InputEvent) -> void:
	if not _layer_play.visible or _mode != "full":
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_show_explainer_popup()


func _show_explainer_popup() -> void:
	if _mode != "full":
		return
	_popup_open = true
	_busy = true
	_fill_explainer_progress()
	_rebuild_explainer_points(_resuming)
	if _layer_popup != null:
		_layer_popup.visible = true
		_layer_popup.move_to_front()
	_pop_in_explainer()
	## Headless selftests: auto-continue so pick loops are not blocked.
	if DisplayServer.get_name() == "headless":
		call_deferred("_on_popup_continue")


func _fill_explainer_progress() -> void:
	var counts: Vector2i = _progress_counts()
	var done: int = counts.x
	var total: int = counts.y
	var left: int = maxi(0, total - done)
	if _popup_progress != null:
		_popup_progress.text = "%d of %d done — %d left" % [done, total, left]
	if _popup_bar != null:
		_popup_bar.max_value = float(total)
		_popup_bar.value = float(done)


func _explainer_copy(resuming: bool) -> String:
	var counts: Vector2i = _progress_counts()
	var total: int = counts.y
	var lead: String
	if resuming:
		lead = "Welcome back."
	else:
		lead = "This run is %d matchups — you can spread them out." % total
	return "%s\n\nEach card faces about three others. Winners meet winners, and beating a strong card counts extra. When you finish, the game weighs every result and builds your ranking — you can drag cards afterward.\n\nNo ties, no skips. Somebody has to win! Torn? Hold Shift for a Close win.\n\nLeave anytime with Esc — your progress is saved." % lead


func _rebuild_explainer_points(resuming: bool) -> void:
	if _popup_points == null:
		return
	for c in _popup_points.get_children():
		c.queue_free()
	var counts: Vector2i = _progress_counts()
	var total: int = counts.y
	var lead: String = "Welcome back — pick up where you left off." if resuming \
		else "This run is %d matchups — take them in one sitting or many." % total
	var rows: Array = [
		{"icon": "res://assets/icons/heart_full.png", "text": lead},
		{"icon": "res://assets/ui/keyword/kw_attack.png", "text": "Each card faces about three others. Winners meet winners, and beating a strong card counts extra."},
		{"icon": "res://assets/matchup/row_S.png", "text": "When you finish, the game builds your S–F ranking — you can drag cards afterward."},
		{"icon": "res://assets/ui/keyword/kw_block.png", "text": "No ties, no skips. Somebody has to win! Torn? Hold Shift for a Close win."},
		{"icon": "res://assets/ui/keyword/kw_keep.png", "text": "Leave anytime with Esc — your progress is saved."},
	]
	for row in rows:
		_popup_points.add_child(_make_explainer_point(str(row.get("icon", "")), str(row.get("text", ""))))
	if _popup_body != null:
		_popup_body.text = _explainer_copy(resuming)


func _make_explainer_point(icon_path: String, text: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(40, 40)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if icon_path != "" and ResourceLoader.exists(icon_path):
		var loaded: Variant = load(icon_path)
		if loaded is Texture2D:
			icon.texture = _trimmed_tex(loaded as Texture2D)
	row.add_child(icon)
	var lab := Label.new()
	lab.text = text
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lab.add_theme_font_size_override("font_size", 18)
	lab.add_theme_color_override("font_color", Color("f0e6d8"))
	lab.add_theme_color_override("font_outline_color", Color("100e0c"))
	lab.add_theme_constant_override("outline_size", 2)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lab)
	return row


func _pop_in_explainer() -> void:
	if _popup_panel == null or not is_instance_valid(_popup_panel):
		return
	if JuiceUi.reduce_motion_enabled(self) or DisplayServer.get_name() == "headless":
		_popup_panel.scale = Vector2.ONE
		_popup_panel.modulate = Color.WHITE
		return
	_popup_panel.pivot_offset = _popup_panel.size * 0.5
	_popup_panel.scale = Vector2(0.86, 0.86)
	_popup_panel.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(_popup_panel, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_popup_panel, "modulate:a", 1.0, 0.18)


func _on_popup_continue() -> void:
	if not _popup_open:
		return
	_hide_popup()
	_pick_ms = Time.get_ticks_msec()
	## Allow pop-in / picks now that the explainer is gone.
	if _skip_fx_waits():
		_busy = false
	else:
		_busy = true
		await _run_pop_in()
		if not is_instance_valid(self):
			return


func _hide_popup() -> void:
	_popup_open = false
	if _layer_popup != null:
		_layer_popup.visible = false
	if _popup_panel != null and is_instance_valid(_popup_panel):
		_popup_panel.scale = Vector2.ONE
		_popup_panel.modulate = Color.WHITE


func _show_toast(text: String) -> void:
	if _toast_lab == null:
		return
	_toast_lab.text = text
	_toast_lab.visible = true
	if _toast_timer != null:
		_toast_timer.start(TOAST_S)


func _hide_toast() -> void:
	if _toast_lab != null:
		_toast_lab.visible = false


## --- menu helpers ---

func _clear_menu() -> void:
	for c in _menu_body.get_children():
		c.queue_free()


func _menu_title(text: String) -> void:
	var lab := Label.new()
	lab.text = text
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.add_theme_font_size_override("font_size", 32)
	lab.add_theme_color_override("font_color", Color("e8c36a"))
	lab.add_theme_color_override("font_outline_color", Color("100e0c"))
	lab.add_theme_constant_override("outline_size", 3)
	_menu_body.add_child(lab)


func _menu_blurb(text: String) -> void:
	var lab := Label.new()
	lab.text = text
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.add_theme_font_size_override("font_size", 16)
	lab.add_theme_color_override("font_color", Color("d8cbb8"))
	_menu_body.add_child(lab)


func _menu_btn(text: String, primary: bool, cb: Callable) -> void:
	_menu_body.add_child(_mk_btn(text, primary, cb))


func _group_metal(group: int) -> Color:
	if ResourceLoader.exists(RANK_COLORS_PATH):
		var RC = load(RANK_COLORS_PATH)
		if RC != null and RC.has_method("metal"):
			return RC.metal(clampi(group, 1, 3))
	match clampi(group, 1, 3):
		2:
			return Color("c5cdd8")
		3:
			return Color("e8c36a")
		_:
			return Color("c08050")


func _mascot_id(kind: String, group: int) -> String:
	var primary: Dictionary = ITEM_MASCOTS if kind == "item" else MONSTER_MASCOTS
	var fallback: Dictionary = ITEM_MASCOT_FALLBACK if kind == "item" else MONSTER_MASCOT_FALLBACK
	var id: String = str(primary.get(group, ""))
	if id != "" and not _card(kind, id).is_empty():
		return id
	var fb: String = str(fallback.get(group, ""))
	if fb != "" and not _card(kind, fb).is_empty():
		return fb
	var ids: Array = _ids_for(kind, group)
	return str(ids[0]) if not ids.is_empty() else ""


func _mascot_tex(kind: String, group: int) -> Texture2D:
	var id: String = _mascot_id(kind, group)
	if id == "":
		return null
	var c: Dictionary = _card(kind, id)
	var tex: Variant = c.get("tex", null)
	if tex is Texture2D:
		return _trimmed_tex(tex as Texture2D)
	return null


## Crop transparent padding so dragons / tall sprites fill the menu tile.
func _trimmed_tex(tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	var img: Image = tex.get_image()
	if img == null or img.get_width() < 2 or img.get_height() < 2:
		return tex
	if img.is_compressed():
		var err: Error = img.decompress()
		if err != OK:
			return tex
	var w: int = img.get_width()
	var h: int = img.get_height()
	var min_x := w
	var min_y := h
	var max_x := -1
	var max_y := -1
	for y in range(h):
		for x in range(w):
			if img.get_pixel(x, y).a > 0.08:
				min_x = mini(min_x, x)
				min_y = mini(min_y, y)
				max_x = maxi(max_x, x)
				max_y = maxi(max_y, y)
	if max_x < min_x or max_y < min_y:
		return tex
	## Small pad so the crop doesn't kiss the edge.
	min_x = maxi(0, min_x - 1)
	min_y = maxi(0, min_y - 1)
	max_x = mini(w - 1, max_x + 1)
	max_y = mini(h - 1, max_y + 1)
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	atlas.region = Rect2(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)
	return atlas


func _warm_panel_style(metal: Color, group: int = 1) -> StyleBoxFlat:
	## Warm cabin fills. Panel chrome stays wood-gold; rarity color is for titles only
	## (Common metal reads too orange as a full border).
	var fill := Color("322418f8")
	match clampi(group, 1, 3):
		2:
			fill = Color("2a3038f8")
		3:
			fill = Color("342818f8")
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	## Soft rarity tint on the border without going full orange on Common.
	var border: Color = Color("c4a574")
	if group == 2:
		border = metal.lerp(Color("c4a574"), 0.35)
	elif group == 3:
		border = metal.lerp(Color("c4a574"), 0.25)
	else:
		## Common: muted bronze, not copper-orange.
		border = Color("a89070")
	sb.border_color = border
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 8
	return sb


func _rarity_title_color(group: int) -> Color:
	## Real rarity metals for Uncommon/Rare. Common metal (bronze) reads orange on menus —
	## use parchment cream so Common is not the orange tile.
	match clampi(group, 1, 3):
		2:
			return _group_metal(2) ## silver
		3:
			return _group_metal(3) ## gold
		_:
			return Color("e8dcc8")


func _make_kind_choice_tile(title: String, tex_a: Texture2D, tex_b: Texture2D, cb: Callable) -> Control:
	var pan := PanelContainer.new()
	pan.custom_minimum_size = Vector2(400, 300)
	pan.mouse_filter = Control.MOUSE_FILTER_STOP
	pan.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var group: int = 2 if title == "Monsters" else 1
	var metal: Color = _group_metal(group)
	pan.add_theme_stylebox_override("panel", _warm_panel_style(metal, group))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pan.add_child(col)
	var art_row := HBoxContainer.new()
	art_row.alignment = BoxContainer.ALIGNMENT_CENTER
	art_row.add_theme_constant_override("separation", 16)
	art_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(art_row)
	for tex in [tex_a, tex_b]:
		var tr := TextureRect.new()
		tr.custom_minimum_size = Vector2(140, 140)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if tex != null:
			tr.texture = tex
		art_row.add_child(tr)
	var lab := Label.new()
	lab.text = title
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.add_theme_font_size_override("font_size", 30)
	lab.add_theme_color_override("font_color", Color("f0e6d8"))
	lab.add_theme_color_override("font_outline_color", Color("100e0c"))
	lab.add_theme_constant_override("outline_size", 3)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(lab)
	var go := _mk_btn("Open", true, cb)
	go.custom_minimum_size = Vector2(0, 42)
	col.add_child(go)
	_hook_menu_tile(pan, cb)
	return pan


func _make_group_panel(kind: String, group: int) -> Control:
	var ids: Array = _ids_for(kind, group)
	var n: int = ids.size()
	var budget: int = _full_budget(n)
	var gname: String = _group_name(kind, group)
	var save: Dictionary = _valid_save(kind, group, ids)
	var metal: Color = _group_metal(group)
	var pan := PanelContainer.new()
	pan.custom_minimum_size = Vector2(360, 460)
	pan.mouse_filter = Control.MOUSE_FILTER_STOP
	pan.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pan.add_theme_stylebox_override("panel", _warm_panel_style(metal, group))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pan.add_child(col)
	var art := TextureRect.new()
	art.custom_minimum_size = Vector2(220, 220)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex: Texture2D = _mascot_tex(kind, group)
	if tex != null:
		art.texture = tex
	col.add_child(art)
	var name_l := Label.new()
	name_l.text = gname
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.add_theme_font_size_override("font_size", 26)
	name_l.add_theme_color_override("font_color", _rarity_title_color(group))
	name_l.add_theme_color_override("font_outline_color", Color("100e0c"))
	name_l.add_theme_constant_override("outline_size", 3)
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(name_l)
	var count_l := Label.new()
	count_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count_l.add_theme_font_size_override("font_size", 17)
	count_l.add_theme_color_override("font_color", Color("f0e6d8"))
	count_l.add_theme_color_override("font_outline_color", Color("100e0c"))
	count_l.add_theme_constant_override("outline_size", 2)
	count_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(count_l)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 18)
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_progress_bar(bar)
	col.add_child(bar)
	var resume: bool = not save.is_empty()
	if resume:
		var done: int = (save.get("picks", []) as Array).size()
		var total: int = int(save.get("budget", budget))
		count_l.text = "%d matchups · %d / %d done" % [total, done, total]
		bar.max_value = float(maxi(total, 1))
		bar.value = float(done)
		var cont := _mk_btn("Continue", true, func() -> void: _start_run(kind, "full", group, true))
		cont.custom_minimum_size = Vector2(0, 44)
		col.add_child(cont)
		var over := _mk_btn("Start over", false, func() -> void: _ask_start_over(kind, group))
		over.custom_minimum_size = Vector2(0, 34)
		over.add_theme_font_size_override("font_size", 13)
		col.add_child(over)
	else:
		count_l.text = "%d matchups" % budget
		bar.max_value = 1.0
		bar.value = 0.0
		var start := _mk_btn("Start", true, func() -> void: _start_run(kind, "full", group, false))
		start.custom_minimum_size = Vector2(0, 44)
		col.add_child(start)
	return pan


func _hook_menu_tile(pan: Variant, cb: Callable) -> void:
	pan = Live.control(pan)
	if pan == null:
		return
	pan.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				cb.call()
	)
	pan.mouse_entered.connect(func() -> void: _menu_tile_hover(pan, true))
	pan.mouse_exited.connect(func() -> void: _menu_tile_hover(pan, false))


func _menu_tile_hover(pan: Variant, on: bool) -> void:
	pan = Live.control(pan)
	if pan == null:
		return
	if JuiceUi.reduce_motion_enabled(self):
		pan.modulate = Color(1.06, 1.04, 0.96, 1.0) if on else Color.WHITE
		return
	pan.pivot_offset = pan.size * 0.5
	var tw: Tween = pan.create_tween()
	var target: Vector2 = Vector2(1.045, 1.045) if on else Vector2.ONE
	tw.tween_property(pan, "scale", target, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if on and _fx != null and _fx.has_method("sfx"):
		_fx.sfx("hover")


func _stagger_menu_entrance() -> void:
	if JuiceUi.reduce_motion_enabled(self) or DisplayServer.get_name() == "headless":
		return
	var i := 0
	for c in _menu_body.get_children():
		var node := Live.control(c)
		if node == null:
			continue
		node.modulate.a = 0.0
		node.pivot_offset = Vector2(node.size.x * 0.5, node.size.y * 0.5)
		node.scale = Vector2(0.94, 0.94)
		var tw: Tween = create_tween()
		tw.tween_interval(0.05 * float(i))
		tw.set_parallel(true)
		tw.tween_property(node, "modulate:a", 1.0, 0.2)
		tw.tween_property(node, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		i += 1


func _mk_btn(text: String, primary: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 44)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if _fx != null and _fx.has_method("style_button"):
		_fx.style_button(b, primary)
	else:
		_FallbackFx.static_style_button(b, primary)
	b.pressed.connect(cb)
	return b


func _style_panel(p: Variant) -> void:
	p = Live.control(p)
	if p == null:
		return
	if _fx != null and _fx.has_method("style_panel"):
		_fx.style_panel(p)
	else:
		_FallbackFx.static_style_panel(p)


func _slot_body(slot: Variant) -> Control:
	slot = Live.control(slot)
	if slot == null:
		return null
	var body := Live.control(slot.get_node_or_null("Body"))
	if body != null:
		return body
	if slot.get_child_count() > 0:
		var first := Live.control(slot.get_child(0))
		if first != null:
			return first
	return slot


func _clear_slot(slot: Variant) -> void:
	var body := _slot_body(slot)
	if body == null:
		return
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()


## --- fallback modules ---

class _FallbackData extends Node:
	signal community_ready(kind: String, group: int, community: Dictionary)
	signal sent(ok: bool)
	var _q: Array = []

	func queue_pick(pick: Dictionary) -> void:
		_q.append(pick)

	func flush() -> void:
		_q.clear()
		sent.emit(true)

	func send_board(_kind: String, _group: int, _session: String, _seeded: Dictionary, _final: Dictionary) -> void:
		sent.emit(true)

	func fetch_community(kind: String, group: int) -> void:
		community_ready.emit(kind, group, {})

	func cached_community(_kind: String, _group: int) -> Dictionary:
		return {}


class _FallbackFx extends Node:
	const Live := preload("res://scripts/matchup/matchup_live.gd")

	func backdrop() -> Control:
		var c := ColorRect.new()
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.color = Color("2a1c12")
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return c

	func card_view(card: Dictionary, compact: bool = false) -> Control:
		return static_card_view(card, compact)

	func vs_emblem() -> Control:
		return static_vs_emblem()

	func pop_in(left: Variant = null, right: Variant = null, emblem: Variant = null) -> void:
		if DisplayServer.get_name() == "headless":
			return
		var nodes: Array = []
		for raw in [left, right, emblem]:
			var n := Live.control(raw)
			if n != null:
				nodes.append(n)
		for n in nodes:
			n.pivot_offset = n.size * 0.5
			n.scale = Vector2(0.85, 0.85)
			n.modulate.a = 0.0
			var tw: Tween = n.create_tween()
			tw.tween_property(n, "modulate:a", 1.0, 0.12)
			tw.parallel().tween_property(n, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if is_inside_tree() and get_tree() != null:
			await get_tree().create_timer(0.18).timeout

	func hover(view: Variant, on: bool) -> void:
		view = Live.control(view)
		if view == null:
			return
		view.modulate = Color(1.08, 1.05, 0.95, 1.0) if on else Color.WHITE

	func resolve(winner: Variant = null, loser: Variant = null, counter: Variant = null, close: bool = false) -> void:
		counter = Live.control(counter)
		if counter != null:
			counter.text = "~" if close else "+1"
		if DisplayServer.get_name() == "headless":
			return
		winner = Live.control(winner)
		if winner != null:
			var tw: Tween = winner.create_tween()
			var peak: float = 1.04 if close else 1.08
			tw.tween_property(winner, "scale", Vector2(peak, peak), 0.08)
			tw.tween_property(winner, "scale", Vector2.ONE, 0.1)
		loser = Live.control(loser)
		if loser != null:
			var tw2: Tween = loser.create_tween()
			tw2.tween_property(loser, "modulate:a", 0.35, 0.15)
		if is_inside_tree() and get_tree() != null:
			await get_tree().create_timer(0.18 if close else 0.22).timeout

	func celebrate(_host: Variant = null) -> void:
		pass

	func sfx(_name: String) -> void:
		pass

	func style_button(b: Variant, primary: bool = false) -> void:
		static_style_button(b, primary)

	func style_panel(p: Variant) -> void:
		static_style_panel(p)

	static func static_card_view(card: Dictionary, compact: bool = false) -> Control:
		var col := VBoxContainer.new()
		col.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 8)
		var tex: Texture2D = card.get("tex", null) as Texture2D
		if tex != null:
			var icon := TextureRect.new()
			icon.texture = tex
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.custom_minimum_size = Vector2(96, 96) if not compact else Vector2(48, 48)
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			col.add_child(icon)
		var name_l := Label.new()
		name_l.text = str(card.get("name", "?"))
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_l.add_theme_font_size_override("font_size", 20 if not compact else 14)
		name_l.add_theme_color_override("font_color", Color("ead9b5"))
		col.add_child(name_l)
		var stats := str(card.get("stats", ""))
		if stats != "":
			var st := Label.new()
			st.text = stats
			st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			st.add_theme_font_size_override("font_size", 16)
			st.add_theme_color_override("font_color", Color("c4a574"))
			col.add_child(st)
		var body := Label.new()
		body.text = str(card.get("text", ""))
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		body.add_theme_font_size_override("font_size", 14 if not compact else 12)
		body.add_theme_color_override("font_color", Color("d8cbb8"))
		col.add_child(body)
		return col

	static func static_vs_emblem() -> Control:
		var lab := Label.new()
		lab.text = "VS"
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lab.custom_minimum_size = Vector2(168, 168)
		lab.add_theme_font_size_override("font_size", 28)
		lab.add_theme_color_override("font_color", Color("e8c36a"))
		return lab

	static func static_style_button(b: Variant, primary: bool = false) -> void:
		b = Live.button(b)
		if b == null:
			return
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("3a3220") if primary else Color("241c18")
		sb.border_color = Color("e8c36a") if primary else Color("6a5f52")
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		sb.content_margin_top = 8
		sb.content_margin_bottom = 8
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)
		b.add_theme_color_override("font_color", Color("e8c36a") if primary else Color("d8cbb8"))
		b.add_theme_font_size_override("font_size", 18)

	static func static_style_panel(p: Variant) -> void:
		p = Live.control(p)
		if p == null or not (p is PanelContainer):
			return
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("1c1814")
		sb.border_color = Color("c4a574")
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(10)
		sb.content_margin_left = 18
		sb.content_margin_right = 18
		sb.content_margin_top = 16
		sb.content_margin_bottom = 16
		(p as PanelContainer).add_theme_stylebox_override("panel", sb)


class _FallbackResults extends Control:
	signal play_again
	signal back

	var _body: VBoxContainer

	func _ready() -> void:
		set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		var dim := ColorRect.new()
		dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		dim.color = Color("100e0cf0")
		add_child(dim)
		var center := CenterContainer.new()
		center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		add_child(center)
		var pan := PanelContainer.new()
		pan.custom_minimum_size = Vector2(560, 420)
		_FallbackFx.static_style_panel(pan)
		center.add_child(pan)
		_body = VBoxContainer.new()
		_body.add_theme_constant_override("separation", 10)
		pan.add_child(_body)

	func show_results(kind: String, picks: Array, _catalog, community_by_group: Dictionary, _fx) -> void:
		for c in _body.get_children():
			c.queue_free()
		var title := Label.new()
		title.text = "Your winners"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 24)
		title.add_theme_color_override("font_color", Color("e8c36a"))
		_body.add_child(title)
		var wins := {}
		for p in picks:
			if typeof(p) != TYPE_DICTIONARY:
				continue
			var w: String = str(p.get("winner", ""))
			if w == "":
				continue
			wins[w] = int(wins.get(w, 0)) + 1
		var ranked: Array = wins.keys()
		ranked.sort_custom(func(a, b): return int(wins[a]) > int(wins[b]))
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(0, 220)
		_body.add_child(scroll)
		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(list)
		for id in ranked:
			var lab := Label.new()
			lab.text = "%s  ×%d" % [id, int(wins[id])]
			lab.add_theme_color_override("font_color", Color("d8cbb8"))
			list.add_child(lab)
		if ranked.is_empty():
			var empty := Label.new()
			empty.text = "No picks yet."
			empty.add_theme_color_override("font_color", Color("8a8178"))
			list.add_child(empty)
		var community_n := 0
		for g in community_by_group.keys():
			var c = community_by_group[g]
			if typeof(c) == TYPE_DICTIONARY:
				community_n += int(c.get("total_picks", 0))
		var note := Label.new()
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if community_n <= 0:
			note.text = "Not enough community data yet to compare."
		else:
			note.text = "Community picks on file: %d" % community_n
		note.add_theme_color_override("font_color", Color("c4a574"))
		_body.add_child(note)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 12)
		_body.add_child(row)
		var again := Button.new()
		again.text = "Play again"
		_FallbackFx.static_style_button(again, true)
		again.pressed.connect(func() -> void: play_again.emit())
		row.add_child(again)
		var back_b := Button.new()
		back_b.text = "Back"
		_FallbackFx.static_style_button(back_b, false)
		back_b.pressed.connect(func() -> void: back.emit())
		row.add_child(back_b)

	func update_community(_group: int, _community: Dictionary) -> void:
		pass


class _FallbackBoard extends Control:
	signal board_changed(rows: Dictionary)
	signal finished(rows: Dictionary)
	signal back

	var _rows: Dictionary = {}
	var _kind: String = "item"
	var _group: int = 1
	var _body: VBoxContainer

	func _ready() -> void:
		set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		var dim := ColorRect.new()
		dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		dim.color = Color("100e0cf0")
		add_child(dim)
		var margin := MarginContainer.new()
		margin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		margin.add_theme_constant_override("margin_left", 24)
		margin.add_theme_constant_override("margin_right", 24)
		margin.add_theme_constant_override("margin_top", 20)
		margin.add_theme_constant_override("margin_bottom", 20)
		add_child(margin)
		_body = VBoxContainer.new()
		_body.add_theme_constant_override("separation", 10)
		margin.add_child(_body)

	func open_board(kind: String, group: int, rows: Dictionary, _catalog, _fx) -> void:
		_kind = kind
		_group = group
		_rows = rows.duplicate(true)
		_rebuild()

	func current_rows() -> Dictionary:
		return _rows.duplicate(true)

	func _rebuild() -> void:
		for c in _body.get_children():
			c.queue_free()
		var title := Label.new()
		title.text = "Ranking board"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 24)
		title.add_theme_color_override("font_color", Color("e8c36a"))
		_body.add_child(title)
		var blurb := Label.new()
		blurb.text = "Drag is simplified here — use Finish when the order looks right."
		blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		blurb.add_theme_color_override("font_color", Color("d8cbb8"))
		_body.add_child(blurb)
		var board := HBoxContainer.new()
		board.size_flags_vertical = Control.SIZE_EXPAND_FILL
		board.add_theme_constant_override("separation", 8)
		_body.add_child(board)
		for row_id in ["S", "A", "B", "C", "D", "F"]:
			var col := VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.custom_minimum_size = Vector2(90, 200)
			var head := Label.new()
			head.text = row_id
			head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			head.add_theme_color_override("font_color", Color("e8c36a"))
			col.add_child(head)
			var ids: Array = _rows.get(row_id, [])
			for raw in ids:
				var lab := Label.new()
				lab.text = str(raw)
				lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				lab.add_theme_font_size_override("font_size", 12)
				lab.add_theme_color_override("font_color", Color("d8cbb8"))
				col.add_child(lab)
			board.add_child(col)
		var actions := HBoxContainer.new()
		actions.alignment = BoxContainer.ALIGNMENT_CENTER
		actions.add_theme_constant_override("separation", 12)
		_body.add_child(actions)
		var fin := Button.new()
		fin.text = "Finish"
		_FallbackFx.static_style_button(fin, true)
		fin.pressed.connect(func() -> void: finished.emit(current_rows()))
		actions.add_child(fin)
		var back_b := Button.new()
		back_b.text = "Back"
		_FallbackFx.static_style_button(back_b, false)
		back_b.pressed.connect(func() -> void: back.emit())
		actions.add_child(back_b)
		board_changed.emit(current_rows())
