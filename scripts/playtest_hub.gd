extends ColorRect
## Playtest title hub — hosts Pixel's Living trophy room (`title_screen`) and owns menu flow.
## Copy keys: title.menu.* / title.start_over.* (Pixel visual layer). Visual nodes stay Pixel's.
## Between-dungeon Continue stays on title.continue — do not reuse title.menu.continue there.

signal brand_new
signal middle_progress
signal continue_save
## The player chose to pick up a descent left at the soup room.
signal descent_wanted
signal feedback_wanted
signal settings_wanted
signal start_over_confirmed
## "Replay tutorial" under Start over: Nib's full tutorial, then the cabin.
signal tutorial_wanted
## Title menu Matchup button / Ctrl+Shift+M while the hub is up.
signal matchup_wanted

const COPY := preload("res://scripts/player_copy.gd")
const TITLE_SCREEN_SCENE := preload("res://scenes/ui/title_screen.tscn")
const BIOME := preload("res://scripts/ui/biome_progress.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")

var _title_screen: Control = null
var _has_save: bool = false
var _audio = null
var _built: bool = false
var _option_ids: Array[StringName] = []
var _hub_tw: Tween = null
## Editor-only notes column. Loaded by path; never preloaded (web export drops scripts/dev).
var _f5_board: Node = null


func setup() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	color = Color(0, 0, 0, 0) ## Title screen paints its own backdrop.
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 125
	visible = false
	name = "playtest_hub"
	_build()
	_built = true


func set_audio(audio) -> void:
	_audio = audio
	if _title_screen and _title_screen.has_method("set_audio"):
		_title_screen.set_audio(audio)


func open_hub(can_continue: bool, _see_through: bool = false) -> void:
	_has_save = bool(can_continue)
	_apply_menu_state(_has_save)
	if _title_screen and _title_screen.has_method("set_progress"):
		_title_screen.set_progress(BIOME.snapshot())
	if _title_screen and _title_screen.has_method("close_settings"):
		_title_screen.close_settings()
	if _title_screen and _title_screen.has_method("close_start_over_confirm"):
		_title_screen.close_start_over_confirm()
	visible = true
	move_to_front()
	if _hub_tw != null and is_instance_valid(_hub_tw):
		_hub_tw.kill()
		_hub_tw = null
	if _title_screen:
		if _title_screen.has_method("hub_prepare_open"):
			_title_screen.hub_prepare_open()
		_title_screen.modulate.a = 0.0
		_hub_tw = JuiceUi.process_tween(self)
		_hub_tw.tween_property(_title_screen, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		if _title_screen.has_method("hub_stagger_in"):
			_title_screen.hub_stagger_in(self)
	_show_f5_board()
	call_deferred("_focus_default")


## Editor mid-run dump button removed from the title screen (Batch 4 B1-18).
## Kept as a no-op contract so older selftests / main wiring still compile.
static func middle_progress_allowed() -> bool:
	return false


## Pure menu-visibility contract for selftests (no node tree required).
## `allow_middle` stays in the signature for older callers; the title button is gone.
static func menu_visibility(has_save: bool, allow_middle: bool = false) -> Dictionary:
	return {
		"new_game": not has_save,
		"continue": has_save,
		"start_over": has_save,
		"tutorial": has_save,
		"middle": bool(allow_middle),
		"settings": true,
		"matchup": true,
		"feedback": true,
		"default_focus": "continue" if has_save else "new_game",
	}


func close_hub() -> void:
	if _title_screen and _title_screen.has_method("close_settings"):
		_title_screen.close_settings()
	if _title_screen and _title_screen.has_method("close_start_over_confirm"):
		_title_screen.close_start_over_confirm()
	if _hub_tw != null and is_instance_valid(_hub_tw):
		_hub_tw.kill()
		_hub_tw = null
	if _title_screen == null:
		visible = false
		_hide_f5_board()
		return
	var tw := JuiceUi.process_tween(self)
	_hub_tw = tw
	tw.tween_property(_title_screen, "modulate:a", 0.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		visible = false
		_title_screen.modulate.a = 1.0
		_hide_f5_board()
	)


func visible_action_ids() -> Array:
	var out: Array = []
	for id in _option_ids:
		out.append(String(id))
	return out


func default_focus_id() -> String:
	if _has_save:
		return "continue"
	return "new_game"


func open_title_settings() -> void:
	if _title_screen and _title_screen.has_method("open_settings"):
		_title_screen.open_settings()


func close_title_settings() -> void:
	if _title_screen and _title_screen.has_method("close_settings"):
		_title_screen.close_settings()


func settings_panel_node():
	if _title_screen and _title_screen.has_method("settings_panel_node"):
		return _title_screen.settings_panel_node()
	return null


func sync_settings_toggles(sparkles_on: bool, invert_scroll: bool, reduce_motion: bool) -> void:
	var panel = settings_panel_node()
	if panel == null:
		return
	if "sparkles_on" in panel:
		panel.sparkles_on = sparkles_on
	if "invert_scroll" in panel:
		panel.invert_scroll = invert_scroll
	if "reduce_motion" in panel:
		panel.reduce_motion = reduce_motion
	if panel.has_method("apply_toggle_labels"):
		panel.apply_toggle_labels()
	if _title_screen and "reduce_motion" in _title_screen:
		_title_screen.reduce_motion = reduce_motion


## Set by main before the hub opens: a descent is waiting at the soup room.
var descent_waiting: bool = false


func _apply_menu_state(has_save: bool) -> void:
	_has_save = has_save
	_option_ids.clear()
	## title.menu.{new_game|continue|settings|matchup|feedback|start_over}
	if has_save and descent_waiting:
		## Takes the Continue row: the descent can still be walked home from there.
		_option_ids.append(&"descent")
	elif has_save:
		_option_ids.append(&"continue")
	else:
		_option_ids.append(&"new_game")
	_option_ids.append(&"settings")
	_option_ids.append(&"matchup")
	_option_ids.append(&"feedback")
	if has_save:
		_option_ids.append(&"start_over")
	## Not while a descent waits at the soup room: the tutorial would end that run.
	if has_save and not descent_waiting:
		_option_ids.append(&"tutorial")
	if _title_screen and _title_screen.has_method("set_options"):
		_title_screen.set_options(_option_ids.duplicate())


func _show_f5_board() -> void:
	if OS.has_feature("web"):
		return
	if not OS.has_feature("editor"):
		return
	const BOARD_PATH := "res://scripts/dev/f5_test_board.gd"
	if not ResourceLoader.exists(BOARD_PATH):
		return
	if _f5_board == null or not is_instance_valid(_f5_board):
		var scr: Script = load(BOARD_PATH) as Script
		if scr == null:
			return
		_f5_board = scr.call("attach", self) as Node
	if _f5_board != null and _f5_board.has_method("show_board"):
		_f5_board.call("show_board")


func _hide_f5_board() -> void:
	if _f5_board != null and is_instance_valid(_f5_board) and _f5_board.has_method("hide_board"):
		_f5_board.call("hide_board")


func _build() -> void:
	_title_screen = TITLE_SCREEN_SCENE.instantiate() as Control
	if _title_screen == null:
		push_error("playtest_hub: title_screen scene missing")
		return
	_title_screen.name = "TitleScreen"
	_title_screen.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_title_screen.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_title_screen)
	if _title_screen.has_method("set_audio"):
		_title_screen.set_audio(_audio)
	if _title_screen.has_signal("option_activated"):
		_title_screen.option_activated.connect(_on_option_activated)


func _on_option_activated(id: StringName) -> void:
	var sid := String(id)
	if sid == "new_game" or sid == "continue" or sid == "descent":
		if _title_screen and _title_screen.has_method("pulse_option_row"):
			var pulse_tw: Tween = _title_screen.pulse_option_row(self, id)
			if pulse_tw != null:
				await JuiceUi.await_tween(self, pulse_tw, 45)
	match sid:
		"new_game":
			brand_new.emit()
		"continue":
			continue_save.emit()
		"descent":
			descent_wanted.emit()
		"feedback":
			feedback_wanted.emit()
		"matchup":
			matchup_wanted.emit()
		"settings":
			## title_screen already opens its SettingsScreen; sync cabin → panel via main.
			settings_wanted.emit()
		"start_over":
			## Confirm UI is owned by title_screen; wait for wipe.
			pass
		"start_over_wipe":
			start_over_confirmed.emit()
		"tutorial":
			tutorial_wanted.emit()
		_:
			pass


func _unhandled_input(event: InputEvent) -> void:
	## Title hub keeps PROCESS_MODE_ALWAYS while the tree is paused — so Ctrl+Shift+M
	## still opens Matchup from the title screen.
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		if (key.keycode == KEY_M or key.physical_keycode == KEY_M) and key.ctrl_pressed \
				and key.shift_pressed and not key.alt_pressed:
			matchup_wanted.emit()
			get_viewport().set_input_as_handled()


func _focus_default() -> void:
	if _title_screen == null:
		return
	var want := default_focus_id()
	var row_count := 4
	for i in range(row_count):
		var row: Control = _title_screen.find_child("Row_%d" % i, true, false) as Control
		if row == null or not row.visible:
			continue
		var tag: Button = row.find_child("Tag", true, false) as Button
		if tag == null:
			continue
		## Tag text is player copy (title.menu.new_game / title.menu.continue / …).
		var label := COPY.text("title.menu.%s" % want, "")
		if label != "" and tag.text == label:
			tag.grab_focus()
			return
	## Fallback: first visible row tag.
	for i in range(row_count):
		var row2: Control = _title_screen.find_child("Row_%d" % i, true, false) as Control
		if row2 and row2.visible:
			var tag2: Button = row2.find_child("Tag", true, false) as Button
			if tag2:
				tag2.grab_focus()
				return
