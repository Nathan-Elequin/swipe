extends SceneTree
## Shambling Mound: slash portrait once per Self Deconstruct chain, then hit beats only.
## Asserts portrait beat fires once while hit beats fire N times with accelerating
## durations (1.0 → 0.5 → 0.25 → 0.125 floor). Hornet / Shark stay per-swing.
## Hard rules: ANIM_TIME_SCALE / SPIN_DURATION untouched; no Engine.time_scale writes.
## Run: godot --headless --path . --script res://scripts/dev/shambling_portrait_once_selftest.gd


const JUICE := preload("res://scripts/fx/juice_combat.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _check_flag_table() or failed
	failed = _check_chain_sim() or failed
	failed = _check_wiring() or failed
	failed = _check_hard_rules() or failed
	if failed:
		print("shambling_portrait_once_selftest: FAIL")
		quit(1)
		return
	print("shambling_portrait_once_selftest: OK")
	quit(0)


func _check(failed: bool, name: String, ok: bool) -> bool:
	if ok:
		print("  ok  ", name)
		return failed
	print("  FAIL ", name)
	return true


func _src(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _check_flag_table() -> bool:
	var failed := false
	var juice_inst := JUICE.new()
	failed = _check(failed, "JuiceCombat instance has portrait_once_per_chain", juice_inst.has_method("portrait_once_per_chain")) or failed
	failed = _check(failed, "JuiceCombat instance has should_announce_multi_swing", juice_inst.has_method("should_announce_multi_swing")) or failed
	failed = _check(failed, "JuiceCombat instance has sim_multi_hit_chain", juice_inst.has_method("sim_multi_hit_chain")) or failed
	failed = _check(failed, "shambling_mound is portrait_once", JUICE.portrait_once_per_chain("shambling_mound")) or failed
	failed = _check(failed, "hornet_swarm is portrait_once", JUICE.portrait_once_per_chain("hornet_swarm")) or failed
	failed = _check(failed, "shark is not portrait_once", not JUICE.portrait_once_per_chain("shark")) or failed
	failed = _check(failed, "hydra is not portrait_once", not JUICE.portrait_once_per_chain("hydra")) or failed
	failed = _check(failed, "unknown id is not portrait_once", not JUICE.portrait_once_per_chain("goblin")) or failed
	return failed


func _check_chain_sim() -> bool:
	var failed := false
	## Single swing: no multi-announce (other paths own that slash).
	failed = _check(failed, "single hit never announces via multi", not JUICE.should_announce_multi_swing("shambling_mound", 0, 1)) or failed
	## Shambling 6-hit Self Deconstruct chain.
	var mound: Dictionary = JUICE.sim_multi_hit_chain("shambling_mound", 6)
	failed = _check(failed, "mound portraits == 1", int(mound.get("portraits", -1)) == 1) or failed
	failed = _check(failed, "mound attacks == 6", int(mound.get("attacks", -1)) == 6) or failed
	var hit_scales: Array = mound.get("hit_scales", []) as Array
	failed = _check(failed, "mound has 6 hit scales", hit_scales.size() == 6) or failed
	if hit_scales.size() >= 4:
		failed = _check(failed, "hit0 scale 1.0", is_equal_approx(float(hit_scales[0]), 1.0)) or failed
		failed = _check(failed, "hit1 scale 0.5", is_equal_approx(float(hit_scales[1]), 0.5)) or failed
		failed = _check(failed, "hit2 scale 0.25", is_equal_approx(float(hit_scales[2]), 0.25)) or failed
		failed = _check(failed, "hit3 scale 0.125", is_equal_approx(float(hit_scales[3]), 0.125)) or failed
		failed = _check(failed, "hit5 stays at floor", is_equal_approx(float(hit_scales[5]), 0.125)) or failed
	var gap_scales: Array = mound.get("gap_scales", []) as Array
	failed = _check(failed, "mound has 5 gap scales", gap_scales.size() == 5) or failed
	## Inter-hit gaps use scaled_beat(0.04, h+1) with min_s 0.04, so they stay at the floor.
	## Acceleration that the player feels is on the hit beat (lunge / FX) via repeat_dur_scale.
	if gap_scales.size() >= 1:
		failed = _check(failed, "gaps respect min_s 0.04", is_equal_approx(float(gap_scales[0]), 0.04)) or failed
		failed = _check(failed, "all gaps stay at floor", is_equal_approx(float(gap_scales[gap_scales.size() - 1]), 0.04)) or failed
	## Per-swing announce decisions.
	failed = _check(failed, "mound hit0 announces", JUICE.should_announce_multi_swing("shambling_mound", 0, 6)) or failed
	failed = _check(failed, "mound hit1 skips portrait", not JUICE.should_announce_multi_swing("shambling_mound", 1, 6)) or failed
	failed = _check(failed, "mound hit5 skips portrait", not JUICE.should_announce_multi_swing("shambling_mound", 5, 6)) or failed
	## Wave 2: Hornet ×2 plays one slash portrait, then both attacks.
	var hornet: Dictionary = JUICE.sim_multi_hit_chain("hornet_swarm", 2)
	failed = _check(failed, "hornet portraits == 1", int(hornet.get("portraits", -1)) == 1) or failed
	failed = _check(failed, "hornet attacks == 2", int(hornet.get("attacks", -1)) == 2) or failed
	failed = _check(failed, "hornet hit1 does not announce", not JUICE.should_announce_multi_swing("hornet_swarm", 1, 2)) or failed
	## Hydra heads (3 swings) still per-swing. Four or more is slash-once.
	var hydra: Dictionary = JUICE.sim_multi_hit_chain("hydra", 3)
	failed = _check(failed, "hydra portraits == 3", int(hydra.get("portraits", -1)) == 3) or failed
	var four: Dictionary = JUICE.sim_multi_hit_chain("hydra", 4)
	failed = _check(failed, "4-hit hydra portraits == 1", int(four.get("portraits", -1)) == 1) or failed
	return failed


func _check_wiring() -> bool:
	var failed := false
	var main_src: String = _src("res://scripts/main.gd")
	var juice_src: String = _src("res://scripts/fx/juice_combat.gd")
	failed = _check(failed, "main calls should_announce_multi_swing", main_src.find("JUICE.should_announce_multi_swing") >= 0) or failed
	failed = _check(failed, "juice defines PORTRAIT_ONCE_PER_CHAIN", juice_src.find("PORTRAIT_ONCE_PER_CHAIN") >= 0) or failed
	failed = _check(failed, "juice lists shambling_mound", juice_src.find("\"shambling_mound\": true") >= 0) or failed
	## _announce_multi_swing still the shared gate for resolve / damsel / neighbor paths.
	failed = _check(failed, "main still has _announce_multi_swing", main_src.find("func _announce_multi_swing(") >= 0) or failed
	failed = _check(failed, "_apply_resolve_hits uses _announce_multi_swing", main_src.find("await _announce_multi_swing(facing_index") >= 0) or failed
	## Accel on hit beats remains wired in _owner_attack / resolve gaps.
	failed = _check(failed, "owner_attack still uses swing_ds", main_src.find("combat_stage.lunge(false, swing_ds)") >= 0) or failed
	failed = _check(failed, "resolve gaps still use scaled_beat", main_src.find("JUICE.scaled_beat(0.04, h + 1)") >= 0) or failed
	## Shark / Damsel paths unchanged (still call announce every retry / neighbor slash).
	failed = _check(failed, "shark still announces each retry", main_src.find("await _announce_slice(index, _hub_hp_pos(), false, true, ds)") >= 0) or failed
	return failed


func _check_hard_rules() -> bool:
	var failed := false
	var main_src: String = _src("res://scripts/main.gd")
	failed = _check(failed, "ANIM_TIME_SCALE stays 0.675", main_src.find("const ANIM_TIME_SCALE := 0.675") >= 0) or failed
	var wheel_src: String = _src("res://scripts/boss_wheel.gd")
	failed = _check(failed, "SPIN_DURATION stays 1.56", wheel_src.find("const SPIN_DURATION := 1.56") >= 0) or failed
	var juice_src: String = _src("res://scripts/fx/juice_combat.gd")
	failed = _check(
		failed,
		"juice_combat never assigns Engine.time_scale",
		juice_src.find("Engine.time_scale =") < 0 and juice_src.find("Engine.time_scale=") < 0
	) or failed
	failed = _check(failed, "juice_combat still honors reduce_motion_on", juice_src.find("reduce_motion_on") >= 0) or failed
	## Pause-safe timers stay process_always=false in slash (create_timer second arg).
	var slash_src: String = _src("res://scripts/ability_slash.gd")
	failed = _check(failed, "ability_slash uses pause-safe create_timer", slash_src.find("create_timer(_dur(SNAP_MS, fast, dur_scale), false)") >= 0) or failed
	return failed
