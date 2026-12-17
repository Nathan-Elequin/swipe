extends SceneTree
## Hammock Flee without Scaredcrow — must stay immediate (one Spin, same as playtest/latest).
## Run: godot --headless --path . --script res://scripts/dev/hammock_no_scaredcrow_selftest.gd

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var i: int = src.find('"heal_then_flee":')
	failed = _check(failed, "heal_then_flee_case", i >= 0) or failed
	var j: int = src.find('"flee_then_blk":', i) if i >= 0 else -1
	var block: String = src.substr(i, j - i if j > i else 1600) if i >= 0 else ""
	## Immediate Flee path still present for the non-Scaredcrow branch.
	failed = _check(failed, "immediate_flee_spin", block.find("await _flee_spin()") >= 0) or failed
	## Defer only behind the Scaredcrow gate (not unconditional pending).
	failed = _check(failed, "scaredcrow_gate", block.find("hammock_face_sc") >= 0) or failed
	failed = _check(
		failed,
		"defer_only_when_scaredcrow",
		block.find("if hammock_face_sc:") >= 0
		and block.find("_pending_item_flee = true") >= 0
		and block.find("else:") >= 0
	) or failed
	## Gate checks live non-silenced Scaredcrow with HP.
	failed = _check(failed, "gate_card_id", block.find('"scaredcrow"') >= 0) or failed
	failed = _check(failed, "gate_silence", block.find("_is_silenced") >= 0) or failed
	failed = _check(failed, "gate_hp", block.find('get("hp", 0)') >= 0) or failed
	## Shared after-use gate still collapses item + Scaredcrow Flee into one Spin.
	failed = _check(
		failed,
		"shared_one_spin_gate",
		src.find("var flee_due: bool = _pending_item_flee or _pending_scaredcrow_flee") >= 0
	) or failed
	if failed:
		push_error("HAMMOCK_NO_SCAREDCROW_SELFTEST_FAIL")
		print("HAMMOCK_NO_SCAREDCROW_SELFTEST_FAIL")
		quit(1)
	else:
		print("HAMMOCK_NO_SCAREDCROW_SELFTEST_OK")
		quit(0)


func _check(failed: bool, name: String, ok: bool) -> bool:
	if ok:
		print("ok ", name)
		return failed
	push_error("FAIL %s" % name)
	print("FAIL ", name)
	return true
