extends SceneTree
## A run no person is playing must not report to the playtest inbox. Self-tests once sent
## thousands of "session_start" events, which pushed every real play off the dashboard.
##   godot --headless --path . --script res://scripts/dev/play_data_robot_selftest.gd

const TELEMETRY := preload("res://scripts/playtest_telemetry.gd")


func _initialize() -> void:
	var t = TELEMETRY.new()
	root.add_child(t)
	t.setup()
	t.capture("run_start", {})
	var ok: bool = TELEMETRY.automated() and not t._enabled and t._queue.is_empty()
	## The switch must be the only thing holding it back, or this test proves nothing.
	ok = ok and PlaytestFlag.on() and bool(t._cfg.get("telemetry", false))
	print("PLAY_DATA_ROBOT_OK" if ok else "PLAY_DATA_ROBOT_FAIL")
	quit(0 if ok else 1)
