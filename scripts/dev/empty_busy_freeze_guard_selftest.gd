extends SceneTree
## SPI-5 empty-wheel draft/busy freeze guard (headless source locks).
## Asserts the Rank-1 softlock guards exist and arm Spin before awaits.
## Run: godot --headless --path . --script res://scripts/dev/empty_busy_freeze_guard_selftest.gd
## Does not boot main gameplay (cloud / CI friendly).

const OK_MARK := "EMPTY_BUSY_FREEZE_GUARD_OK"
const FAIL_MARK := "EMPTY_BUSY_FREEZE_GUARD_FAIL"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var metrics_src := FileAccess.get_file_as_string("res://scripts/frame_metrics.gd")
	failed = _check(failed, "main loads", main_src != "") or failed
	failed = _check(failed, "metrics loads", metrics_src != "") or failed

	failed = _check(
		failed,
		"watchdog const 3s",
		main_src.find("const EMPTY_BUSY_WATCHDOG_SEC := 3.0") >= 0
	) or failed
	failed = _check(
		failed,
		"setup inflight flag",
		main_src.find("var _challenge_setup_inflight: bool = false") >= 0
	) or failed
	failed = _check(
		failed,
		"ensure wheel playable",
		main_src.find("func _challenge_ensure_wheel_playable") >= 0
	) or failed
	failed = _check(
		failed,
		"refill empty seats",
		main_src.find("func _challenge_refill_empty_seats") >= 0
	) or failed
	failed = _check(
		failed,
		"abort to cabin",
		main_src.find("func _challenge_abort_to_cabin") >= 0
	) or failed
	failed = _check(
		failed,
		"stranded predicate",
		main_src.find("func _challenge_is_empty_busy_stranded") >= 0
	) or failed
	failed = _check(
		failed,
		"recover stranded",
		main_src.find("func _challenge_recover_stranded") >= 0
	) or failed
	failed = _check(
		failed,
		"mill_seq bail hook",
		main_src.find("func _challenge_on_mill_seq_bail") >= 0
	) or failed
	failed = _check(
		failed,
		"setup calls ensure after seat",
		main_src.find("await _challenge_ensure_wheel_playable(seq)") >= 0
	) or failed
	failed = _check(
		failed,
		"watchdog recovers in _process",
		main_src.find('_challenge_recover_stranded("watchdog_3s")') >= 0
	) or failed

	## `_challenge_begin_play` must arm ready + first Spin before any await.
	var begin_i: int = main_src.find("func _challenge_begin_play")
	failed = _check(failed, "begin_play exists", begin_i >= 0) or failed
	if begin_i >= 0:
		var begin_fn: String = main_src.substr(begin_i, 1200)
		var await_i: int = begin_fn.find("await ")
		var ready_i: int = begin_fn.find('phase = "ready"')
		var spin_i: int = begin_fn.find("_await_first_spin = true")
		failed = _check(failed, "begin_play sets ready", ready_i >= 0) or failed
		failed = _check(failed, "begin_play sets first spin", spin_i >= 0) or failed
		failed = _check(failed, "begin_play has await", await_i >= 0) or failed
		failed = _check(
			failed,
			"ready before await",
			ready_i >= 0 and await_i >= 0 and ready_i < await_i
		) or failed
		failed = _check(
			failed,
			"first spin before await",
			spin_i >= 0 and await_i >= 0 and spin_i < await_i
		) or failed

	failed = _check(
		failed,
		"F8 sticky breadcrumb",
		metrics_src.find("static var last_breadcrumb: String = \"\"") >= 0
		or metrics_src.find("static var last_breadcrumb: String = ''") >= 0
	) or failed
	failed = _check(
		failed,
		"note_tag keeps freeze_guard crumb",
		metrics_src.find('tag.begins_with("freeze_guard")') >= 0
	) or failed

	## Pure logic: stranded predicate shape (phase/draft/empty).
	failed = _check(
		failed,
		"stranded checks draft busy",
		main_src.find('phase != "draft" or draft_action != "busy"') >= 0
	) or failed
	failed = _check(
		failed,
		"stranded skips setup inflight",
		main_src.find("if _empty_busy_recovering or _challenge_setup_inflight:") >= 0
	) or failed

	if failed:
		print(FAIL_MARK)
		quit(1)
	else:
		print(OK_MARK)
		quit(0)


func _check(failed: bool, label: String, ok: bool) -> bool:
	print(("PASS " if ok else "FAIL ") + label)
	return failed or not ok
