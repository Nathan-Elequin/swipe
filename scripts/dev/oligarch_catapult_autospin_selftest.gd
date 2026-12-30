extends SceneTree
## Source lock: Wealth Tax no longer force-uses items (Dec 24 2026 Petrify rework).
## Keep the auto-spin-after-holes helpers that Catapult / hole-fill still need, and
## assert Oligarch On Spin is petrify (not `_use_item`).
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
		src.find("if _spin_inflight or _walker_busy or _wheel_busy() or _beggar_busy():") >= 0
	) or failed

	failed = _check(
		failed,
		"oligarch call passes spin_token",
		src.find("await _apply_oligarch_on_spin(spin_token)") >= 0
	) or failed

	var olig := _fn_body(src, "func _apply_oligarch_on_spin")
	failed = _check(
		failed,
		"oligarch on spin claims once (no force-use)",
		olig.find("_oligarch_taxed_spin_gen = _spin_gen") >= 0
		and olig.find("await _use_item(") < 0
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


func _fn_body(src: String, header: String) -> String:
	var at := src.find(header)
	if at < 0:
		return ""
	var rest := src.substr(at)
	var next := rest.find("\nfunc ", 1)
	if next < 0:
		return rest
	return rest.substr(0, next)


func _check(failed: bool, name: String, ok: bool) -> bool:
	if ok:
		print("PASS ", name)
		return failed
	print("FAIL ", name)
	return true
