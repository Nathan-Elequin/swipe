extends SceneTree
## Source lock: Oligarch Wealth Tax using Catapult must end the fight the same
## way a player Catapult does — fill holes and auto-spin. Nested auto-spin
## while `_auto_spin_lock` is held used to leave Adventure on Ready with no
## Spin button.
## Run: godot --headless --path . --script res://scripts/dev/oligarch_catapult_autospin_selftest.gd

const OK_MARK := "OLIGARCH_CATAPULT_AUTOSPIN_OK"
const FAIL_MARK := "OLIGARCH_CATAPULT_AUTOSPIN_FAIL"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	failed = _check(failed, "main loads", src != "") or failed

	failed = _check(
		failed,
		"kick helper queues when lock held",
		src.find("func _kick_spin_after_holes") >= 0
		and src.find("_auto_spin_again = true") >= 0
		and src.find("auto-spin queued (holes; lock)") >= 0
	) or failed

	failed = _check(
		failed,
		"flush uses kick helper",
		src.find("await _kick_spin_after_holes(spin_after)") >= 0
	) or failed

	failed = _check(
		failed,
		"lock also queues when wheel busy",
		src.find("if _spin_inflight or _walker_busy or _wheel_busy() or _beggar_mark_busy():") >= 0
	) or failed

	var olig_i: int = src.find("await _apply_oligarch_on_spin(spin_token)")
	if olig_i < 0:
		olig_i = src.find("await _apply_oligarch_on_spin()")
	failed = _check(failed, "oligarch on spin exists", olig_i >= 0) or failed
	failed = _check(
		failed,
		"oligarch call passes spin_token",
		src.find("await _apply_oligarch_on_spin(spin_token)") >= 0
	) or failed
	if olig_i >= 0:
		var after: String = src.substr(olig_i, 900)
		failed = _check(
			failed,
			"oligarch catapult unlocks when fight ended",
			after.find("if phase != \"fighting\"") >= 0
			and after.find("await _unlock_if_fighting()") >= 0
		) or failed

	failed = _check(
		failed,
		"catapult still requests spin after holes",
		src.find("func _apply_catapult") >= 0
		and src.find("_spin_after_holes = true") >= 0
	) or failed

	if failed:
		push_error(FAIL_MARK)
		print(FAIL_MARK)
		quit(1)
	else:
		print(OK_MARK)
		quit(0)


func _check(failed: bool, name: String, ok: bool) -> bool:
	if ok:
		print("PASS ", name)
		return failed
	print("FAIL ", name)
	return true
