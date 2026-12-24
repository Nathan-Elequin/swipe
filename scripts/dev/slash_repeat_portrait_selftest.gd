extends SceneTree
## Long-repeat slash portraits: if the same follow-up would play more than 3 times,
## the cut-in plays once then stays off. Hornet Swarm is portrait-once; Hydra ×3 still
## plays every slash. Wave 2 Batch C-2.
## Run: godot --headless --path . --script res://scripts/dev/slash_repeat_portrait_selftest.gd


const JUICE := preload("res://scripts/fx/juice_combat.gd")
const ABILITY_SLASH := preload("res://scripts/ability_slash.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _check_juice() or failed
	failed = _check_slash_node() or failed
	failed = _check_wiring() or failed
	if failed:
		print("slash_repeat_portrait_selftest: FAIL")
		quit(1)
		return
	print("slash_repeat_portrait_selftest: OK")
	quit(0)


func _check(failed: bool, name: String, ok: bool) -> bool:
	if ok:
		print("  ok  ", name)
		return failed
	print("  FAIL ", name)
	return true


func _src(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _check_juice() -> bool:
	var failed := false
	failed = _check(failed, "3 repeats still full slashes", not JUICE.slash_once_when_long_repeat(3)) or failed
	failed = _check(failed, "4 repeats slash-once", JUICE.slash_once_when_long_repeat(4)) or failed
	failed = _check(failed, "wrecking cap 10 slash-once", JUICE.slash_once_when_long_repeat(10)) or failed
	failed = _check(failed, "hornet 2 skips hit1 portrait", not JUICE.should_announce_multi_swing("hornet_swarm", 1, 2)) or failed
	failed = _check(failed, "hornet 2 announces hit0", JUICE.should_announce_multi_swing("hornet_swarm", 0, 2)) or failed
	failed = _check(failed, "hydra 3 still announces hit2", JUICE.should_announce_multi_swing("hydra", 2, 3)) or failed
	failed = _check(failed, "4-hit chain skips hit1", not JUICE.should_announce_multi_swing("goblin", 1, 4)) or failed
	failed = _check(failed, "4-hit chain announces hit0", JUICE.should_announce_multi_swing("goblin", 0, 4)) or failed
	var four: Dictionary = JUICE.sim_multi_hit_chain("goblin", 4)
	failed = _check(failed, "sim 4-hit portraits == 1", int(four.get("portraits", -1)) == 1) or failed
	failed = _check(failed, "sim 4-hit attacks == 4", int(four.get("attacks", -1)) == 4) or failed
	var hornet: Dictionary = JUICE.sim_multi_hit_chain("hornet_swarm", 2)
	failed = _check(failed, "sim hornet portraits == 1", int(hornet.get("portraits", -1)) == 1) or failed
	failed = _check(failed, "sim hornet attacks == 2", int(hornet.get("attacks", -1)) == 2) or failed
	return failed


func _check_slash_node() -> bool:
	var failed := false
	var slash = ABILITY_SLASH.new()
	failed = _check(failed, "begin_long_repeat exists", slash.has_method("begin_long_repeat")) or failed
	failed = _check(failed, "should_skip_monster_slash exists", slash.has_method("should_skip_monster_slash")) or failed
	slash.begin_long_repeat(10)
	failed = _check(failed, "first goblin slash plays", not slash.should_skip_monster_slash("goblin")) or failed
	failed = _check(failed, "second goblin slash skips", slash.should_skip_monster_slash("goblin")) or failed
	failed = _check(failed, "third goblin slash still skips", slash.should_skip_monster_slash("goblin")) or failed
	failed = _check(failed, "item banner never skips", not slash.should_skip_monster_slash("wrecking_ball", true)) or failed
	slash.end_long_repeat()
	failed = _check(failed, "after end, goblin plays again", not slash.should_skip_monster_slash("goblin")) or failed
	slash.begin_long_repeat(3)
	failed = _check(failed, "expected 3: first plays", not slash.should_skip_monster_slash("goblin")) or failed
	failed = _check(failed, "expected 3: second still plays", not slash.should_skip_monster_slash("goblin")) or failed
	slash.free()
	return failed


func _check_wiring() -> bool:
	var failed := false
	var main_src: String = _src("res://scripts/main.gd")
	var slash_src: String = _src("res://scripts/ability_slash.gd")
	failed = _check(failed, "wrecking begins long repeat", main_src.find("_slash_long_repeat_begin(cap)") >= 0) or failed
	failed = _check(failed, "shark begins long repeat", main_src.find("_slash_long_repeat_begin(5)") >= 0) or failed
	failed = _check(failed, "resolve hits begin long repeat", main_src.find("_slash_long_repeat_begin(hits)") >= 0) or failed
	failed = _check(failed, "goblin riot begins long repeat", main_src.find("_slash_long_repeat_begin(goblin_hits)") >= 0) or failed
	failed = _check(failed, "play() skips long-repeat slashes", slash_src.find("should_skip_monster_slash(") >= 0) or failed
	return failed
