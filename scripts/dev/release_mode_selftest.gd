extends SceneTree
## ReleaseConfig + PlaytestFlag.chrome(): playtest vs release HUD chrome.
## Instantiates the goal badge and a Feedback-sized corner control in both modes
## and asserts visibility + zero script errors. Does not boot main.gd.
## Run: godot --headless --path . --script res://scripts/dev/release_mode_selftest.gd

const OK_MARK := "RELEASE_MODE_OK"
const FAIL_MARK := "RELEASE_MODE_FAIL"
const GOAL := preload("res://scripts/playtest_goal_icon.gd")
const C := preload("res://scripts/playtest_commitment.gd")
const COPY := preload("res://scripts/player_copy.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	COPY.reload()
	var failed := false
	failed = _source_locks() or failed
	failed = _api_defaults() or failed
	failed = await _hud_playtest_mode() or failed
	failed = await _hud_release_mode() or failed
	ReleaseConfig.clear_test_override()
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _source_locks() -> bool:
	var failed := false
	var cfg := FileAccess.get_file_as_string("res://scripts/release_config.gd")
	var flag := FileAccess.get_file_as_string("res://scripts/playtest_flag.gd")
	var main := FileAccess.get_file_as_string("res://scripts/main.gd")
	var settings := FileAccess.get_file_as_string("res://scripts/ui/settings_panel.gd")
	failed = _check(failed, "release_config.exists", cfg.find("class_name ReleaseConfig") >= 0) or failed
	failed = _check(failed, "release_config.force_default_false", cfg.find("const FORCE_RELEASE := false") >= 0) or failed
	failed = _check(failed, "playtest_flag.chrome", flag.find("func chrome()") >= 0) or failed
	failed = _check(failed, "playtest_flag.chrome_honors_release", flag.find("ReleaseConfig.playtest_chrome()") >= 0) or failed
	failed = _check(failed, "main.fab_uses_chrome", main.find("PLAYTEST_FLAG.chrome()") >= 0) or failed
	failed = _check(failed, "main.goal_uses_chrome", main.find("playtest_goal_icon.visible = goal_ok") >= 0 and main.find("PLAYTEST_FLAG.chrome() and playtest_commitment.tier") >= 0) or failed
	failed = _check(failed, "settings.play_data_uses_chrome", settings.find("PlaytestFlag.chrome()") >= 0) or failed
	failed = _check(
		failed,
		"tip_smoke.wired",
		FileAccess.get_file_as_string("res://tools/qa/run_tip_smoke.sh").find("release_mode_selftest") >= 0
	) or failed
	return failed


func _api_defaults() -> bool:
	var failed := false
	ReleaseConfig.clear_test_override()
	failed = _check(failed, "force_release_const_false", ReleaseConfig.FORCE_RELEASE == false) or failed
	## Headless editor feature is on in CI/local --script runs.
	failed = _check(failed, "default.playtest_chrome_in_editor", ReleaseConfig.playtest_chrome() == true) or failed
	failed = _check(failed, "default.flag_chrome_matches", PlaytestFlag.chrome() == PlaytestFlag.on()) or failed
	ReleaseConfig.force_release_for_test(true)
	failed = _check(failed, "override.release.is_release", ReleaseConfig.is_release()) or failed
	failed = _check(failed, "override.release.no_chrome", not PlaytestFlag.chrome()) or failed
	ReleaseConfig.force_release_for_test(false)
	failed = _check(failed, "override.playtest.chrome", PlaytestFlag.chrome()) or failed
	ReleaseConfig.clear_test_override()
	return failed


func _hud_playtest_mode() -> bool:
	ReleaseConfig.force_release_for_test(false)
	return await _instantiate_hud("playtest", true)


func _hud_release_mode() -> bool:
	ReleaseConfig.force_release_for_test(true)
	return await _instantiate_hud("release", false)


func _instantiate_hud(tag: String, expect_chrome: bool) -> bool:
	var failed := false
	var host := Node2D.new()
	host.name = "ReleaseModeHost_%s" % tag
	root.add_child(host)

	var goal_layer := CanvasLayer.new()
	goal_layer.name = "PlaytestGoalLayer"
	goal_layer.layer = 220
	host.add_child(goal_layer)

	var goal = GOAL.new()
	goal_layer.add_child(goal)
	goal.setup()
	var commitment := C.new()
	commitment.tier = C.TIER_QUICK
	## Mirror main._sync_playtest_chrome goal gate.
	var goal_ok: bool = PlaytestFlag.chrome() and commitment.tier > C.TIER_NONE
	goal.visible = goal_ok

	var fab := Button.new()
	fab.name = "FeedbackFab"
	fab.text = COPY.text("playtest.feedback", "Feedback")
	fab.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	fab.offset_left = -220
	fab.offset_top = -72
	fab.offset_right = -16
	fab.offset_bottom = -16
	fab.visible = PlaytestFlag.chrome()
	host.add_child(fab)

	## One frame so Control layout settles without script errors.
	await process_frame
	await process_frame

	failed = _check(failed, "%s.chrome_api" % tag, PlaytestFlag.chrome() == expect_chrome) or failed
	failed = _check(failed, "%s.goal_visible" % tag, goal.visible == expect_chrome) or failed
	failed = _check(failed, "%s.fab_visible" % tag, fab.visible == expect_chrome) or failed
	failed = _check(failed, "%s.goal_sized" % tag, goal.size.x > 0.0 and goal.size.y > 0.0) or failed
	## Release mode must not leave a zero-size hole; hide the nodes, keep them valid.
	failed = _check(failed, "%s.nodes_alive" % tag, is_instance_valid(goal) and is_instance_valid(fab)) or failed

	host.queue_free()
	await process_frame
	return failed


func _check(failed: bool, label: String, ok: bool) -> bool:
	if ok:
		print("ok: ", label)
		return failed
	print("FAIL: ", label)
	return true
