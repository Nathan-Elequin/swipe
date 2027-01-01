extends SceneTree
## Source + constant checks for the telescope-fan dungeon intro (concept A).
## Run: godot --headless --path . -s res://scripts/dev/telescope_fan_intro_selftest.gd

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	var intro_src := FileAccess.get_file_as_string("res://scripts/wheel/wheel_intro.gd")
	var wrap_src := FileAccess.get_file_as_string("res://scripts/main_wheel_intro.gd")
	var wheel_src := FileAccess.get_file_as_string("res://scripts/boss_wheel.gd")
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var shader_src := FileAccess.get_file_as_string("res://shaders/wheel_intro_fan.gdshader")
	var tscn_src := FileAccess.get_file_as_string("res://scenes/main.tscn")

	failed = _check(failed, "intro_script", intro_src.find("DURATION_S := 2.0") >= 0)
	failed = _check(failed, "wedge0_radial", intro_src.find("0.04") >= 0 and intro_src.find("0.18") >= 0)
	failed = _check(failed, "hub_keystone", intro_src.find("1.66") >= 0 and intro_src.find("0.35") >= 0)
	failed = _check(failed, "brass_chase", intro_src.find("1.46") >= 0 and intro_src.find("1.84") >= 0)
	failed = _check(failed, "dust_assets", intro_src.find("stone_dust_puff_") >= 0)
	failed = _check(failed, "no_stone_crunch_cue", intro_src.find("big_boulder") < 0 and intro_src.find("STONE_SLAM") < 0)
	failed = _check(failed, "sfx_slide", intro_src.find("board.slide") >= 0)
	failed = _check(failed, "sfx_chink", intro_src.find("board.land.silver") >= 0)
	failed = _check(failed, "sfx_rivet", intro_src.find("wheel.tick") >= 0)
	failed = _check(failed, "sfx_hub", intro_src.find("anchor_use_thunk") >= 0)
	failed = _check(failed, "reduce_motion", intro_src.find("reduce_motion_on") >= 0)
	failed = _check(failed, "live_capture", intro_src.find("_capture_live_slices") >= 0)
	failed = _check(failed, "sfx_gaps_helper", intro_src.find("static_sfx_gaps") >= 0)

	failed = _check(failed, "wrapper_extends_main", wrap_src.find('extends "res://scripts/main.gd"') >= 0)
	failed = _check(failed, "wrapper_overrides_nest", wrap_src.find("func _nest_wheel()") >= 0)
	failed = _check(failed, "wrapper_overrides_release", wrap_src.find("func _phantom_release_enters()") >= 0)
	failed = _check(failed, "wrapper_uses_intro", wrap_src.find("wheel/wheel_intro.gd") >= 0)
	failed = _check(failed, "tscn_points_wrapper", tscn_src.find("main_wheel_intro.gd") >= 0)

	failed = _check(failed, "wheel_intro_blank", wheel_src.find("var intro_blank") >= 0)
	failed = _check(failed, "wheel_hubless_flag", wheel_src.find("var intro_hubless_draw") >= 0)
	failed = _check(failed, "spin_untouched", wheel_src.find("const SPIN_DURATION := 1.56") >= 0)
	failed = _check(failed, "hub_sprout_137", wheel_src.find("hub_sprout_draw_px") >= 0)

	## main.gd still has legacy stone-slam helpers (untouched); wrapper replaces the call path.
	failed = _check(failed, "main_untouched_has_legacy", main_src.find("func _stone_slam_launch_seat") >= 0)
	failed = _check(failed, "shader_exists", shader_src.find("hubless_tex") >= 0)
	failed = _check(failed, "shader_no_flash", shader_src.find("brass_rgb") >= 0)

	var cap_src := FileAccess.get_file_as_string("res://scripts/dev/telescope_fan_intro_capture.gd")
	failed = _check(failed, "capture_stem", cap_src.find("telescope_fan_intro_staged") >= 0)
	failed = _check(failed, "fixed_crop", cap_src.find("CROP_X0 := 493") >= 0 and cap_src.find("CROP_Y1 := 660") >= 0)
	failed = _check(failed, "min_gif_assert", cap_src.find("MIN_GIF_W := 400") >= 0)
	failed = _check(failed, "duration_assert", cap_src.find("DURATION_S := 2.0") >= 0 or cap_src.find("2.00") >= 0)

	for i in 6:
		var dust_path := "res://assets/fx/wheel/victory_seal/stone_dust_puff_%d.png" % i
		failed = _check(failed, "dust_%d" % i, FileAccess.file_exists(dust_path))

	## Print SFX gaps for the PR report (not a failure).
	print("TELESCOPE_FAN_SFX_GAPS")
	for g in [
		"metallic slide → board.slide (wooden; no dedicated metal slide)",
		"brass chink → board.land.silver",
		"rivet tick → wheel.tick",
		"hub thunk → anchor_use_thunk",
	]:
		print("  gap: %s" % g)

	if failed:
		print("TELESCOPE_FAN_INTRO_SELFTEST_FAIL")
		quit(1)
	else:
		print("TELESCOPE_FAN_INTRO_SELFTEST_OK")
		quit(0)


func _check(failed: bool, name: String, ok: bool) -> bool:
	if ok:
		print("ok %s" % name)
		return failed
	push_error("FAIL %s" % name)
	print("FAIL %s" % name)
	return true
