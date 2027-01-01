extends SceneTree
## Compatibility shim: stone-slam intro was replaced by telescope fan (concept A).

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _check(failed, "replacement_selftest", FileAccess.file_exists("res://scripts/dev/telescope_fan_intro_selftest.gd"))
	failed = _check(failed, "replacement_capture", FileAccess.file_exists("res://scripts/dev/telescope_fan_intro_capture.gd"))
	failed = _check(failed, "wheel_intro", FileAccess.file_exists("res://scripts/wheel/wheel_intro.gd"))
	failed = _check(failed, "wrapper", FileAccess.file_exists("res://scripts/main_wheel_intro.gd"))
	var tscn := FileAccess.get_file_as_string("res://scenes/main.tscn")
	failed = _check(failed, "tscn_wrapper", tscn.find("main_wheel_intro.gd") >= 0)
	var intro := FileAccess.get_file_as_string("res://scripts/wheel/wheel_intro.gd")
	failed = _check(failed, "no_stone_crunch", intro.find("big_boulder") < 0)
	failed = _check(failed, "duration_2s", intro.find("DURATION_S := 2.0") >= 0)
	if failed:
		print("STONE_SLAM_INTRO_SELFTEST_FAIL")
		quit(1)
	else:
		print("STONE_SLAM_INTRO_SELFTEST_OK (shim → telescope fan)")
		quit(0)


func _check(failed: bool, name: String, ok: bool) -> bool:
	if ok:
		print("ok %s" % name)
		return failed
	push_error("FAIL %s" % name)
	print("FAIL %s" % name)
	return true
