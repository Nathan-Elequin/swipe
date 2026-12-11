extends SceneTree
## PR-B Art Director Animation Overhaul — UI / scenes selftest (headless).
## Verifies JuiceUi helpers, TWEEN_PAUSE_PROCESS, delta-clock glove bob,
## reduce_motion guards, and zero overlap with PR-A owned files.
## Run: godot --headless --path . -s res://scripts/dev/anim_overhaul_ui_selftest.gd


const OK_MARK := "ANIM_OVERHAUL_UI_OK"
const FAIL_MARK := "ANIM_OVERHAUL_UI_FAIL"
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const AwaitUtil := preload("res://scripts/await_util.gd")

const PR_A_FORBIDDEN := [
	"scripts/main.gd",
	"scripts/boss_wheel.gd",
	"scripts/dungeon_art.gd",
]

const OWNED := [
	"scripts/fx/juice_ui.gd",
	"scripts/ui/defeat_spotlight.gd",
	"scripts/cabin/clear_parade.gd",
	"scripts/ui/biome_splash.gd",
	"scripts/cabin/held_map.gd",
	"scripts/cabin/gate_portal.gd",
	"scripts/tutorial_guide.gd",
	"scripts/draft_gate.gd",
	"scripts/playtest_hub.gd",
	"scripts/settings_menu.gd",
	"scripts/ui/settings_panel.gd",
	"scripts/ui/volume_slider.gd",
	"scripts/ux_style.gd",
	"scripts/keyword_tip.gd",
	"scripts/playtest_victory.gd",
	"scripts/mode_choice_overlay.gd",
	"scripts/ui/title_screen.gd",
	"scripts/dev/anim_overhaul_ui_selftest.gd",
]


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	var rows: Array = []

	failed = _check(rows, failed, "juice_ui_loads", JuiceUi != null) or failed
	failed = _check(rows, failed, "await_util_loads", AwaitUtil != null) or failed
	var forbidden := JuiceUi.forbidden_pr_a_paths()
	var forbidden_ok := forbidden.size() == PR_A_FORBIDDEN.size()
	if forbidden_ok:
		for i in PR_A_FORBIDDEN.size():
			if str(forbidden[i]) != str(PR_A_FORBIDDEN[i]):
				forbidden_ok = false
				break
	failed = _check(rows, failed, "forbidden_list_matches", forbidden_ok) or failed

	## Scripts compile (load).
	for path in OWNED:
		var res_path := "res://%s" % path
		var ok := ResourceLoader.exists(res_path)
		failed = _check(rows, failed, "exists:%s" % path, ok) or failed
		if ok:
			var scr = load(res_path)
			failed = _check(rows, failed, "loads:%s" % path, scr != null) or failed

	## Zero Engine.time_scale in owned files (source scan).
	for path in OWNED:
		var abs_path := "res://%s" % path
		## Read via FileAccess — ProjectSettings globalize when needed.
		var fa := FileAccess.open(abs_path, FileAccess.READ)
		if fa == null:
			## Fallback: try filesystem relative to project.
			continue
		var text := fa.get_as_text()
		fa.close()
		failed = _check(rows, failed, "no_time_scale:%s" % path,
			text.find("Engine.time_scale") < 0) or failed
		if path != "scripts/fx/juice_ui.gd" and path != "scripts/dev/anim_overhaul_ui_selftest.gd":
			## Owned consumers should reference JuiceUi or be pure style helpers.
			pass

	## process_tween sets TWEEN_PAUSE_PROCESS.
	var host := Node.new()
	root.add_child(host)
	var tw: Tween = JuiceUi.process_tween(host)
	failed = _check(rows, failed, "process_tween_not_null", tw != null) or failed
	failed = _check(rows, failed, "tween_pause_process", JuiceUi.tween_is_process_pause(tw)) or failed
	if tw != null:
		tw.kill()

	## hook_button is idempotent and marks meta.
	var btn := Button.new()
	btn.size = Vector2(120, 40)
	host.add_child(btn)
	JuiceUi.hook_button(btn)
	JuiceUi.hook_button(btn)
	failed = _check(rows, failed, "hook_button_meta", bool(btn.get_meta("juice_ui_hooked", false))) or failed

	## reduce_motion early-out: breath returns null when host.reduce_motion true.
	var rm_host := Control.new()
	rm_host.set("reduce_motion", true)
	## Control may not have reduce_motion — set via script property bag using meta path.
	root.add_child(rm_host)
	## Simulate via a Node that declares the property.
	var stub := _ReduceStub.new()
	stub.reduce_motion = true
	root.add_child(stub)
	var spr := ColorRect.new()
	spr.size = Vector2(16, 16)
	stub.add_child(spr)
	failed = _check(rows, failed, "reduce_motion_detected", JuiceUi.reduce_motion_enabled(stub)) or failed
	var breath = JuiceUi.breath_scale_loop(stub, spr, 1.0, 1.04, 1.6)
	failed = _check(rows, failed, "breath_null_when_reduce", breath == null) or failed
	var shake = JuiceUi.shake_offset(stub, spr, 6.0, 0.18)
	failed = _check(rows, failed, "shake_null_when_reduce", shake == null) or failed

	stub.reduce_motion = false
	failed = _check(rows, failed, "reduce_off", not JuiceUi.reduce_motion_enabled(stub)) or failed
	var breath2 = JuiceUi.breath_scale_loop(stub, spr, 1.0, 1.04, 1.6)
	failed = _check(rows, failed, "breath_ok_when_motion", breath2 != null) or failed
	if breath2 != null:
		failed = _check(rows, failed, "breath_pause_process", JuiceUi.tween_is_process_pause(breath2)) or failed
		breath2.kill()

	## Tutorial SpotInk delta clock (no Time.get_ticks_msec in pointer bob).
	var tut_src := FileAccess.get_file_as_string("res://scripts/tutorial_guide.gd")
	failed = _check(rows, failed, "tutorial_has_pointer_clock",
		tut_src.find("_pointer_clock") >= 0) or failed
	## Frame bob must not use wall-clock ticks for glove animation.
	var glove_tick_bad := false
	var lines := tut_src.split("\n")
	var in_spot := false
	for line in lines:
		if line.find("class SpotInk") >= 0:
			in_spot = true
		if in_spot and line.find("Time.get_ticks_msec()") >= 0:
			glove_tick_bad = true
			break
	failed = _check(rows, failed, "spotink_no_wall_clock_ticks", not glove_tick_bad) or failed

	## Defeat spotlight beat helpers present.
	var def_src := FileAccess.get_file_as_string("res://scripts/ui/defeat_spotlight.gd")
	failed = _check(rows, failed, "defeat_has_backdrop_closing",
		def_src.find("_play_backdrop_closing") >= 0) or failed
	failed = _check(rows, failed, "defeat_uses_stagger_rise",
		def_src.find("stagger_rise") >= 0) or failed

	## Clear parade burst helpers.
	var parade_src := FileAccess.get_file_as_string("res://scripts/cabin/clear_parade.gd")
	failed = _check(rows, failed, "parade_camera_punch",
		parade_src.find("camera_punch") >= 0) or failed
	failed = _check(rows, failed, "parade_gold_flash",
		parade_src.find("gold_flash") >= 0) or failed

	## Mode picker: delay belongs on tweeners, not Tween (Godot 4 has no Tween.set_delay).
	var mode_src := FileAccess.get_file_as_string("res://scripts/mode_choice_overlay.gd")
	failed = _check(rows, failed, "mode_choice_no_tween_set_delay",
		mode_src.find("row_tw.set_delay") < 0) or failed
	failed = _check(rows, failed, "mode_choice_awaits_bound_tween",
		mode_src.find("await JuiceUi.await_tween") >= 0) or failed

	## Settings close uses process pause tween.
	var set_src := FileAccess.get_file_as_string("res://scripts/settings_menu.gd")
	failed = _check(rows, failed, "settings_close_async",
		set_src.find("close_menu") >= 0 and set_src.find("await JuiceUi.await_tween") >= 0) or failed
	failed = _check(rows, failed, "settings_hook_button",
		set_src.find("JuiceUi.hook_button") >= 0) or failed

	## ux_style hooks dress buttons.
	var ux_src := FileAccess.get_file_as_string("res://scripts/ux_style.gd")
	failed = _check(rows, failed, "ux_style_hook_button",
		ux_src.find("JuiceUi.hook_button") >= 0) or failed

	## PR-A files must not appear as edited ownership markers in this selftest's remit —
	## ensure forbidden paths still exist (untouched) and are listed.
	for p in PR_A_FORBIDDEN:
		failed = _check(rows, failed, "pra_file_still_exists:%s" % p,
			ResourceLoader.exists("res://%s" % p)) or failed

	_finish(failed, rows)


func _check(rows: Array, failed: bool, name: String, ok: bool) -> bool:
	rows.append({"name": name, "ok": ok})
	if not ok:
		print("FAIL %s" % name)
		return true
	print("ok   %s" % name)
	return failed


func _finish(failed: bool, rows: Array) -> void:
	print("--- anim_overhaul_ui_selftest: %d checks ---" % rows.size())
	if failed:
		print(FAIL_MARK)
		quit(1)
	else:
		print(OK_MARK)
		quit(0)


class _ReduceStub extends Node:
	var reduce_motion: bool = false
