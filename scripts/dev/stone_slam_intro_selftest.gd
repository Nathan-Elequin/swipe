extends SceneTree
## Source + constant checks for the stone-slam dungeon intro.
## Run: godot --headless --path . -s res://scripts/dev/stone_slam_intro_selftest.gd

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var wheel_src := FileAccess.get_file_as_string("res://scripts/boss_wheel.gd")

	failed = _check(failed, "nest_outline_only_flag", wheel_src.find("var nest_outline_only") >= 0)
	failed = _check(failed, "seat_slam_dict", wheel_src.find("var seat_slam") >= 0)
	failed = _check(failed, "seat_inertia_dict", wheel_src.find("var seat_inertia") >= 0)
	failed = _check(failed, "slam_ease", wheel_src.find("func _slam_ease") >= 0)
	failed = _check(failed, "outline_draw_gate", wheel_src.find("if nest_outline_only:") >= 0)
	failed = _check(failed, "spin_untouched", wheel_src.find("const SPIN_DURATION := 1.56") >= 0)
	failed = _check(failed, "hub_sprout_137", wheel_src.find("hub_sprout_draw_px") >= 0)

	failed = _check(failed, "stone_slam_hit_const", main_src.find("STONE_SLAM_HIT_SFX") >= 0)
	failed = _check(failed, "stone_slam_gap_025", main_src.find("STONE_SLAM_GAP_S := 0.25") >= 0)
	failed = _check(failed, "nest_total_tight", main_src.find("NEST_TOTAL_S := 0.47") >= 0)
	failed = _check(failed, "phantom_uses_slam", main_src.find("seat_slam[si] = 0.0") >= 0 or main_src.find("seat_slam[seat]") >= 0)
	failed = _check(failed, "no_pop_tick_in_phantom", _phantom_body_has_no_tick(main_src))
	failed = _check(failed, "bg_shake_helper", main_src.find("func _shake_dungeon_bg") >= 0)
	failed = _check(failed, "inertia_helper", main_src.find("func _stone_slam_start_inertia") >= 0)
	failed = _check(failed, "set_nest_outline_only", main_src.find("set_nest_outline_only(true)") >= 0)

	var cap_src := FileAccess.get_file_as_string("res://scripts/dev/stone_slam_intro_capture.gd")
	failed = _check(failed, "fixed_crop_x0", cap_src.find("CROP_X0 := 493") >= 0)
	failed = _check(failed, "fixed_crop_y1", cap_src.find("CROP_Y1 := 660") >= 0)
	failed = _check(failed, "min_gif_assert", cap_src.find("MIN_GIF_W := 400") >= 0 and cap_src.find("MIN_GIF_H := 400") >= 0)
	failed = _check(failed, "assert_gif_dims_fn", cap_src.find("func _assert_gif_dims") >= 0)
	failed = _check(failed, "contact_sheet", cap_src.find("SHEET_STEM") >= 0)

	if failed:
		print("STONE_SLAM_INTRO_SELFTEST_FAIL")
		quit(1)
	else:
		print("STONE_SLAM_INTRO_SELFTEST_OK")
		quit(0)


func _phantom_body_has_no_tick(src: String) -> bool:
	var start: int = src.find("func _phantom_release_enters()")
	if start < 0:
		return false
	var nxt: int = src.find("\nfunc ", start + 10)
	var body: String = src.substr(start, nxt - start if nxt > start else 2500)
	## Seat pop ticks must be gone from the slam path.
	if body.find("wheel.tick") >= 0:
		return false
	if body.find("TRANS_BACK") >= 0:
		return false
	return body.find("STONE_SLAM") >= 0 or body.find("seat_slam") >= 0


func _check(failed: bool, name: String, ok: bool) -> bool:
	if ok:
		print("ok %s" % name)
		return failed
	push_error("FAIL %s" % name)
	print("FAIL %s" % name)
	return true
