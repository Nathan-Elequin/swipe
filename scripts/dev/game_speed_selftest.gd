extends SceneTree
## Fight speed setting (1x / 1.5x / 2x) and hold-to-fast-forward.
## Default must leave the game's pace exactly as it was; the setting applies in fights only.
## Run: godot --headless --path . --script res://scripts/dev/game_speed_selftest.gd
## Expect GAME_SPEED_OK.

const MAIN_SCENE := "res://scenes/main.tscn"
const SPEED := preload("res://scripts/game_speed.gd")
const PANEL := preload("res://scripts/ui/settings_panel.gd")

var main: Node
var failed := false


func _initialize() -> void:
	_unit()
	await _boot()
	if main == null:
		_check("main boots", false)
	else:
		_in_game()
		_panel()
	_spin_and_collapse()
	print("GAME_SPEED_FAIL" if failed else "GAME_SPEED_OK")
	quit(1 if failed else 0)


func _unit() -> void:
	_check("clean snaps to a step", is_equal_approx(SPEED.clean(1.4), 1.5) and is_equal_approx(SPEED.clean(0.0), 1.0) and is_equal_approx(SPEED.clean(9.0), 2.0))
	_check("next cycles 1 -> 1.5 -> 2 -> 1", is_equal_approx(SPEED.next(1.0), 1.5) and is_equal_approx(SPEED.next(1.5), 2.0) and is_equal_approx(SPEED.next(2.0), 1.0))
	_check("labels", SPEED.label(1.0) == "Normal 1x" and SPEED.label(1.5) == "Fast 1.5x" and SPEED.label(2.0) == "Turbo 2x")
	_check("short labels", SPEED.short_label(1.0) == "1x" and SPEED.short_label(1.5) == "1.5x" and SPEED.short_label(2.0) == "2x")
	_check("draft and rest use speed", SPEED.phase_uses_speed("draft") and SPEED.phase_uses_speed("rest"))
	_check("title does not use speed", not SPEED.phase_uses_speed("title"))
	_check("1x is the old pace", is_equal_approx(SPEED.fight_scale(0.675, 1.0, false), 0.675))
	_check("1x fast-forward is the old x3", is_equal_approx(SPEED.fight_scale(0.675, 1.0, true), 2.025))
	_check("2x doubles", is_equal_approx(SPEED.fight_scale(0.675, 2.0, false), 1.35))
	_check("2x fast-forward stays under 4", SPEED.fight_scale(0.675, 2.0, true) < 4.0 and SPEED.fight_scale(0.675, 2.0, true) > 3.0)


func _spin_and_collapse() -> void:
	var wheel_src := FileAccess.get_file_as_string("res://scripts/boss_wheel.gd")
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	_check("full spin length is unchanged", wheel_src.find("const SPIN_DURATION := 1.56") >= 0)
	_check("spin shortens only by the speed setting", wheel_src.find("SPIN_DURATION / maxf(1.0, spin_speed)") >= 0)
	_check("main hands the setting to the wheel", main_src.find("wheel_view.spin_speed = _fight_speed()") >= 0)
	_check("settle wobble is skipped when a Spin follows", main_src.find("await wheel_view.collapse_slice(index, -1, not spin_follows)") >= 0)
	_check("collapse keeps its wobble by default", wheel_src.find("func collapse_slice(index: int, pin: int = -1, settle: bool = true)") >= 0)
	if main != null and main.wheel_view != null:
		_check("wheel starts at full spin length", is_equal_approx(float(main.wheel_view.spin_speed), 1.0))


func _boot() -> void:
	change_scene_to_file(MAIN_SCENE)
	for i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	for i in 30:
		await process_frame
	paused = false


func _in_game() -> void:
	var base: float = float(main.ANIM_TIME_SCALE)
	var sfx = main.sfx
	if sfx == null:
		_check("sound settings exist", false)
		return
	var was: float = float(sfx.game_speed)
	var was_tut: bool = bool(main.in_tutorial)
	var was_phase: String = str(main.phase)
	var cabin_was: bool = main.home_cabin != null and main.home_cabin.visible
	main.in_tutorial = false
	main._walker_busy = false
	main._set_time_scale(base)

	sfx.game_speed = 1.0
	main.phase = "fighting"
	if main.home_cabin != null:
		main.home_cabin.visible = false
	main._sync_cascade_ff()
	_check("default leaves the pace alone", is_equal_approx(Engine.time_scale, base))

	sfx.game_speed = 2.0
	main._sync_cascade_ff()
	_check("2x applies in a fight", is_equal_approx(Engine.time_scale, base * 2.0))

	main.phase = "spinning"
	main._sync_cascade_ff()
	_check("2x applies to the Spin", is_equal_approx(Engine.time_scale, base * 2.0))

	main.phase = "title"
	main._sync_cascade_ff()
	_check("normal pace outside a fight", is_equal_approx(Engine.time_scale, base))

	main.phase = "draft"
	main._sync_cascade_ff()
	_check("2x applies during draft", is_equal_approx(Engine.time_scale, base * 2.0))

	main.phase = "rest"
	main._sync_cascade_ff()
	_check("2x applies in the Rest Area", is_equal_approx(Engine.time_scale, base * 2.0))

	main.phase = "fighting"
	main.in_tutorial = true
	main._sync_cascade_ff()
	_check("normal pace in the tutorial", is_equal_approx(Engine.time_scale, base))
	main.in_tutorial = false

	if main.home_cabin != null:
		main.home_cabin.visible = true
		main.phase = "title"
		main._sync_cascade_ff()
		_check("normal pace while free-roaming the cabin", is_equal_approx(Engine.time_scale, base))
		main.home_cabin.visible = false

	## In a cascade: fast-forward stacks and is capped.
	main.phase = "fighting"
	main._sync_cascade_ff()
	_check("2x restored for fight before cascade", is_equal_approx(Engine.time_scale, base * 2.0))
	main._walker_busy = true
	main.set_meta("qa_force_shift", true)
	main._sync_cascade_ff()
	_check("fast-forward at 2x is capped under 4", Engine.time_scale > base * 2.0 and Engine.time_scale < 4.0)
	main.set_meta("qa_force_shift", false)
	main._sync_cascade_ff()
	_check("releasing returns to 2x", is_equal_approx(Engine.time_scale, base * 2.0))
	sfx.game_speed = 1.0
	main.set_meta("qa_force_shift", true)
	main._sync_cascade_ff()
	_check("fast-forward at 1x is the old x3", is_equal_approx(Engine.time_scale, base * 3.0))
	main.remove_meta("qa_force_shift")
	main._walker_busy = false
	main._sync_cascade_ff()
	_check("cascade end restores the pace", is_equal_approx(Engine.time_scale, base))

	## A harness that sets its own time scale outside a cascade is left alone.
	main.phase = "title"
	main._sync_cascade_ff()
	Engine.time_scale = 8.0
	sfx.game_speed = 2.0
	main._sync_cascade_ff()
	_check("an outside time scale is not overwritten", is_equal_approx(Engine.time_scale, 8.0))

	sfx.game_speed = was
	main.in_tutorial = was_tut
	main.phase = was_phase
	if main.home_cabin != null:
		main.home_cabin.visible = cabin_was
	main._set_time_scale(base)


func _panel() -> void:
	var sfx = main.sfx
	var was: float = float(sfx.game_speed)
	sfx.game_speed = 1.0
	var panel = PANEL.new()
	root.add_child(panel)
	panel.setup(sfx, true)
	_check("panel has an Animation speed row", panel._btn_speed != null and str(panel._btn_speed.text).find("1x") >= 0)
	panel.show_page("video")
	_check("row shows on the video page", panel._btn_speed.visible)
	panel.show_page("sound")
	_check("row hides on the sound page", not panel._btn_speed.visible)
	panel._on_speed()
	_check("one press gives Fast 1.5x", is_equal_approx(float(sfx.game_speed), 1.5) and str(panel._btn_speed.text).find("1.5x") >= 0)
	panel._on_speed()
	panel._on_speed()
	_check("three presses come back to Normal 1x", is_equal_approx(float(sfx.game_speed), 1.0))
	sfx.set_game_speed(was)
	panel.queue_free()

	## The title screen builds its own panel before the sound store exists. It must be
	## handed the store afterwards, or the row (and the volume sliders) do nothing there.
	var hub = main.playtest_hub
	var title = hub._title_screen if hub != null and "_title_screen" in hub else null
	if title == null and hub != null and hub.has_method("open_hub"):
		hub.open_hub(false)
		title = hub._title_screen
	_check("title screen exists", title != null)
	if title != null:
		var tp = title.settings_panel_node()
		_check("title settings panel has the settings store", tp != null and tp.has_audio())
		if tp != null:
			sfx.game_speed = 1.0
			tp._btn_speed.pressed.emit()
			_check("title: pressing Animation speed changes it", is_equal_approx(float(sfx.game_speed), 1.5) and str(tp._btn_speed.text).find("1.5x") >= 0)
			sfx.set_game_speed(1.0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
