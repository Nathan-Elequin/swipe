extends SceneTree
## Source lock: a Spin-stack death (Hungry Heads → Prism Refract) must not
## hand control back until empty seats fill or collapse.
## Run: godot --headless --path . --script res://scripts/dev/hole_fill_on_control_selftest.gd

const OK_MARK := "HOLE_FILL_ON_CONTROL_OK"
const FAIL_MARK := "HOLE_FILL_ON_CONTROL_FAIL"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	failed = _check(failed, "main loads", src != "") or failed

	failed = _check(
		failed,
		"defer helper",
		src.find("func _should_defer_hole_fill") >= 0
		and src.find("if _spin_inflight:") >= 0
		and src.find("if _defer_slay > 0:") >= 0
	) or failed

	failed = _check(
		failed,
		"kill_neighbor uses defer helper",
		src.find("phase == \"fighting\" and _should_defer_hole_fill()") >= 0
		and src.find("var defer_holes: bool = phase == \"fighting\" and _should_defer_hole_fill()") >= 0
		and src.find("if defer_holes:") >= 0
	) or failed

	failed = _check(
		failed,
		"flush can force past stale item hold",
		src.find("func _flush_midfight_holes(refresh: bool = true, force: bool = false)") >= 0
		and src.find("if force and _item_resolve_depth > 0:") >= 0
	) or failed

	failed = _check(
		failed,
		"unlock sweeps then force-fills",
		src.find("await _run_dead_sweep()") >= 0
		and src.find("await _flush_midfight_holes(not item_tail, _item_resolve_depth <= 0)") >= 0
	) or failed

	failed = _check(
		failed,
		"prism does not unlock mid-packet",
		src.find("func _refract_from_prism") >= 0
		and not _refract_calls_unlock(src)
	) or failed

	failed = _check(
		failed,
		"crossbow re-finds seat after share slay",
		src.find("func _apply_mark_inner") >= 0
		and src.find("index = _index_of_seat(aim_uid)") >= 0
	) or failed

	failed = _check(
		failed,
		"spin inflight covers hydra",
		_spin_flag_before_hydra(src)
	) or failed

	failed = _check(
		failed,
		"outer hit tree flushes even mid-spin",
		src.find("func _hit_tree_leave") >= 0
		and _hit_tree_leave_flushes_without_spin_gate(src)
	) or failed

	if failed:
		push_error(FAIL_MARK)
		print(FAIL_MARK)
		quit(1)
	else:
		print(OK_MARK)
		quit(0)


func _refract_calls_unlock(src: String) -> bool:
	var i: int = src.find("func _refract_from_prism")
	if i < 0:
		return true
	var nxt: int = src.find("\nfunc ", i + 10)
	var body: String = src.substr(i, nxt - i if nxt > i else 2500)
	return body.find("_unlock_if_fighting") >= 0


func _spin_flag_before_hydra(src: String) -> bool:
	var flag_i: int = src.find("_spin_inflight = true")
	var hydra_i: int = src.find("await _apply_hydra_on_spin()")
	return flag_i >= 0 and hydra_i >= 0 and flag_i < hydra_i


func _hit_tree_leave_flushes_without_spin_gate(src: String) -> bool:
	var i: int = src.find("func _hit_tree_leave")
	if i < 0:
		return false
	var nxt: int = src.find("\nfunc ", i + 10)
	var body: String = src.substr(i, nxt - i if nxt > i else 900)
	if body.find("await _flush_midfight_holes(true, true)") < 0:
		return false
	## Must not gate the fill on `_spin_inflight` — monster-ability kills refill
	## when the Attack packet ends, including Hungry Heads mid-Spin.
	return body.find("not _spin_inflight") < 0


func _check(failed: bool, name: String, ok: bool) -> bool:
	if ok:
		print("PASS ", name)
		return failed
	print("FAIL ", name)
	return true
