extends SceneTree
## Stone-slam capture retired. Use telescope_fan_intro_capture.gd for staged GIFs.

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var ok := FileAccess.file_exists("res://scripts/dev/telescope_fan_intro_capture.gd")
	ok = ok and FileAccess.file_exists("res://scripts/wheel/wheel_intro.gd")
	if ok:
		print("STONE_SLAM_INTRO_CAPTURE_OK retired→telescope_fan_intro_capture.gd")
		print("Run: xvfb-run -a godot --path . --rendering-driver opengl3 -s res://scripts/dev/telescope_fan_intro_capture.gd")
		quit(0)
	else:
		print("STONE_SLAM_INTRO_CAPTURE_FAIL missing telescope replacement")
		quit(1)
