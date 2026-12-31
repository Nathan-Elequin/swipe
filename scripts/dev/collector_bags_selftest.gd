extends SceneTree
## Collector bag-on-Spin: source locks. No self-tax on bagging; Spin dumps loaded Bags into Collector.
## Run: godot --headless --path . --script res://scripts/dev/collector_bags_selftest.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var cat_txt := FileAccess.get_file_as_string("res://data/catalog.json")
	failed = _check(failed, "main loads", main_src != "") or failed
	failed = _check(
		failed,
		"dump helper",
		main_src.find("func _apply_collector_bags_on_spin") >= 0
	) or failed
	failed = _check(
		failed,
		"spin calls dump",
		main_src.find("await _apply_collector_bags_on_spin()") >= 0
	) or failed
	failed = _check(
		failed,
		"no bag self-cost helper",
		main_src.find("func _collector_bag_self_cost") < 0
	) or failed
	var dump_i: int = main_src.find("func _apply_collector_bags_on_spin")
	if dump_i >= 0:
		var dump_fn: String = main_src.substr(dump_i, 2800)
		failed = _check(failed, "dump uses loaded bags", dump_fn.find("_bag_is_loaded") >= 0) or failed
		failed = _check(failed, "dump chips Collector", dump_fn.find("await _chip_hp") >= 0) or failed
		failed = _check(failed, "dump does not hit player hp", dump_fn.find("hp -= ") < 0) or failed
	failed = _check(
		failed,
		"ability dumps bags",
		cat_txt.find("When you Spin me, Discard all Bags") >= 0
	) or failed
	failed = _check(
		failed,
		"ability has no lose 3 HP tax",
		cat_txt.find("When you Defeat any other enemy, I Bag it for you, lose 3 HP, and lose 2 Attack.") < 0
	) or failed
	failed = _check(
		failed,
		"dump leftover bag skips wood atlas",
		main_src.find("func _hand_will_refill_empty_wheel") >= 0
		and main_src.find("func _resume_live_wheel_after_hand_dump") >= 0
	) or failed
	var delve_i: int = main_src.find("func _delve_after_fight")
	if delve_i >= 0:
		var delve_fn: String = main_src.substr(delve_i, 4200)
		failed = _check(
			failed,
			"last-kill capture skips when bag remains",
			delve_fn.find("if not _hand_will_refill_empty_wheel()") >= 0
			and delve_fn.find("capture_live_wood_atlas") >= 0
		) or failed
	var bag_i: int = main_src.find("func _try_release_bag")
	if bag_i >= 0:
		var bag_fn: String = main_src.substr(bag_i, 1800)
		failed = _check(
			failed,
			"bag dump clears wood atlas hold",
			bag_fn.find("_resume_live_wheel_after_hand_dump") >= 0
		) or failed
	if failed:
		print("collector_bags_selftest: FAIL")
		quit(1)
		return
	print("collector_bags_selftest: OK")
	quit(0)


func _check(failed: bool, name: String, ok: bool) -> bool:
	if ok:
		print("  ok  ", name)
		return failed
	print("  FAIL ", name)
	return true
