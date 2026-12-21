extends SceneTree
## "Hold to skip" on story scenes: a tap never skips, a hold does, and both scenes use it.
## Run: godot --headless --path . --script res://scripts/dev/hold_skip_selftest.gd
## Expect HOLD_SKIP_OK.

const HOLD := preload("res://scripts/ui/hold_skip.gd")
const COPY := preload("res://scripts/player_copy.gd")

var failed := false


func _init() -> void:
	COPY.reload()
	_check("a tap shows nothing", HOLD.hold_progress(0.2) == 0.0)
	_check("half a second is part way", HOLD.hold_progress(0.5) > 0.0 and HOLD.hold_progress(0.5) < 1.0)
	_check("a long hold fills the ring", HOLD.hold_progress(HOLD.GRACE_S + HOLD.FILL_S) >= 1.0)
	_check("the whole hold is under a second and a half", HOLD.GRACE_S + HOLD.FILL_S <= 1.5)
	_check("the label has words", COPY.text("intro.hold_skip", "") != "")
	var w = HOLD.new()
	root.add_child(w)
	_check("not armed until a scene arms it", not w.is_armed())
	w.arm()
	_check("armed shows the ring", w.visible and w.is_armed())
	w.disarm()
	_check("disarmed hides it", not w.visible and not w.is_armed())
	w.queue_free()
	for path in ["res://scripts/cabin/cutscene_player.gd", "res://scripts/ui/biome_splash.gd"]:
		var src := FileAccess.get_file_as_string(path)
		_check("uses hold to skip: " + path.get_file(), src.find("hold_skip.gd") >= 0 and src.find("completed.connect") >= 0)
	print("HOLD_SKIP_FAIL" if failed else "HOLD_SKIP_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
