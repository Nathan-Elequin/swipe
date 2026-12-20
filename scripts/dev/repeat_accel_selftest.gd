extends SceneTree
## Repeating-sequence animation acceleration (50% faster per repeat).
## Verifies JuiceCombat helpers, ability_slash dur_scale, multi-hit wiring,
## and hard rules: ANIM_TIME_SCALE / SPIN_DURATION untouched, no Engine.time_scale writes
## in juice helpers.
## Run: godot --headless --path . --script res://scripts/dev/repeat_accel_selftest.gd


const JUICE := preload("res://scripts/fx/juice_combat.gd")
const ABILITY_SLASH := preload("res://scripts/ability_slash.gd")
const BOSS_WHEEL := preload("res://scripts/boss_wheel.gd")
const COMBAT_STAGE := preload("res://scripts/combat_stage.gd")
const JUICE_ITEMS := preload("res://scripts/fx/juice_items.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _check_scale_math() or failed
	failed = _check_slash_dur_scale() or failed
	failed = _check_wiring() or failed
	failed = _check_hard_rules() or failed
	if failed:
		print("repeat_accel_selftest: FAIL")
		quit(1)
		return
	print("repeat_accel_selftest: OK")
	quit(0)


func _check(failed: bool, name: String, ok: bool) -> bool:
	if ok:
		print("  ok  ", name)
		return failed
	print("  FAIL ", name)
	return true


func _src(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _check_scale_math() -> bool:
	var failed := false
	failed = _check(failed, "repeat_dur_scale(0) == 1.0", is_equal_approx(JUICE.repeat_dur_scale(0), 1.0)) or failed
	failed = _check(failed, "repeat_dur_scale(1) == 0.5", is_equal_approx(JUICE.repeat_dur_scale(1), 0.5)) or failed
	failed = _check(failed, "repeat_dur_scale(2) == 0.25", is_equal_approx(JUICE.repeat_dur_scale(2), 0.25)) or failed
	failed = _check(failed, "repeat_dur_scale(3) == 0.125", is_equal_approx(JUICE.repeat_dur_scale(3), 0.125)) or failed
	failed = _check(failed, "repeat_dur_scale(10) floor holds", is_equal_approx(JUICE.repeat_dur_scale(10), 0.125)) or failed
	failed = _check(failed, "scaled_beat(0.2, 1) == 0.1", is_equal_approx(JUICE.scaled_beat(0.2, 1), 0.1)) or failed
	failed = _check(failed, "scaled_beat respects min_s", is_equal_approx(JUICE.scaled_beat(0.02, 3, 0.04), 0.04)) or failed
	## Instance form of has_method (never Class.has_method on a class directly).
	var juice_inst := JUICE.new()
	failed = _check(failed, "JuiceCombat instance has repeat_dur_scale", juice_inst.has_method("repeat_dur_scale")) or failed
	failed = _check(failed, "JuiceCombat instance has scaled_beat", juice_inst.has_method("scaled_beat")) or failed
	failed = _check(failed, "JuiceCombat instance has should_announce_multi_swing", juice_inst.has_method("should_announce_multi_swing")) or failed
	failed = _check(failed, "goblin_riot_evasive_dur_scale(0) == 1.0", is_equal_approx(JUICE.goblin_riot_evasive_dur_scale(0), 1.0)) or failed
	failed = _check(failed, "goblin_riot_evasive_dur_scale(1) == 0.4", is_equal_approx(JUICE.goblin_riot_evasive_dur_scale(1), 0.4)) or failed
	failed = _check(failed, "goblin_riot_evasive_dur_scale(2) == 0.16", is_equal_approx(JUICE.goblin_riot_evasive_dur_scale(2), 0.16)) or failed
	failed = _check(failed, "goblin_riot_evasive_speed_scale(1) == 2.5", is_equal_approx(JUICE.goblin_riot_evasive_speed_scale(1), 2.5)) or failed
	return failed


func _check_slash_dur_scale() -> bool:
	var failed := false
	var slash_src: String = _src("res://scripts/ability_slash.gd")
	failed = _check(failed, "ability_slash _dur accepts dur_scale", slash_src.find("func _dur(ms: float, fast: bool, dur_scale: float = 1.0)") >= 0) or failed
	failed = _check(failed, "ability_slash reads payload dur_scale", slash_src.find("payload.get(\"dur_scale\"") >= 0 or slash_src.find("payload.get('dur_scale'") >= 0) or failed
	failed = _check(failed, "ability_slash clamps phase min 0.025", slash_src.find("maxf(0.025") >= 0) or failed
	var slash = ABILITY_SLASH.new()
	failed = _check(failed, "ability_slash instance has play", slash.has_method("play")) or failed
	failed = _check(failed, "ability_slash instance has _dur", slash.has_method("_dur")) or failed
	if slash.has_method("_dur"):
		var full: float = float(slash.call("_dur", 120.0, false, 1.0))
		var half: float = float(slash.call("_dur", 120.0, false, 0.5))
		failed = _check(failed, "_dur(120ms, 1.0) ~= 0.12", is_equal_approx(full, 0.12)) or failed
		failed = _check(failed, "_dur(120ms, 0.5) ~= 0.06", is_equal_approx(half, 0.06)) or failed
		var tiny: float = float(slash.call("_dur", 10.0, false, 0.125))
		failed = _check(failed, "_dur clamps to >= 0.025", tiny >= 0.025 - 0.0001) or failed
	var stage = COMBAT_STAGE.new()
	failed = _check(failed, "combat_stage.lunge accepts dur_scale", stage.has_method("lunge")) or failed
	var stage_src: String = _src("res://scripts/combat_stage.gd")
	failed = _check(failed, "lunge signature has dur_scale", stage_src.find("func lunge(fast: bool = false, dur_scale: float = 1.0)") >= 0) or failed
	return failed


func _check_wiring() -> bool:
	var failed := false
	var main_src: String = _src("res://scripts/main.gd")
	var needles := [
		"JUICE.repeat_dur_scale",
		"JUICE.scaled_beat",
		"func _announce_slice(index: int, to: Vector2 = Vector2.INF, fast: bool = false, release_early: bool = true, dur_scale: float = 1.0)",
		"func _play_causal_beat(",
		"dur_scale: float = 1.0",
		"combat_stage.lunge(false, swing_ds)",
		"_announce_multi_swing",
		"_shark_attack_player",
		"_damsel_resolve",
		"_resolve_fan_knives",
		"fan_knife_shot(self, from_pos, dest, art, knife_ds)",
		"_sandbag_after_spin",
		"_grow_vampires",
		"_minotaur_on_full_block",
		"_snitch_on_attack",
		"_apply_death_bell_on_spin",
		"_phantom_shroud_beam",
		"_leech_pulse",
	]
	for needle in needles:
		failed = _check(failed, "main wires %s" % needle.substr(0, mini(48, needle.length())), main_src.find(needle) >= 0) or failed
	var items_src: String = _src("res://scripts/fx/juice_items.gd")
	failed = _check(failed, "fan_knife_shot has dur_scale", items_src.find("dur_scale: float = 1.0") >= 0) or failed
	failed = _check(failed, "bell_shockwaves has dur_scale", items_src.find("func bell_shockwaves(host: Node, at: Vector2, dur_scale: float = 1.0)") >= 0) or failed
	## Instance has_method for juice_items (never Class.has_method).
	var items = JUICE_ITEMS.new()
	failed = _check(failed, "JuiceItems instance has fan_knife_shot", items.has_method("fan_knife_shot")) or failed
	failed = _check(failed, "JuiceItems instance has bell_shockwaves", items.has_method("bell_shockwaves")) or failed
	return failed


func _check_hard_rules() -> bool:
	var failed := false
	var main_src: String = _src("res://scripts/main.gd")
	failed = _check(failed, "ANIM_TIME_SCALE stays 0.675", main_src.find("const ANIM_TIME_SCALE := 0.675") >= 0) or failed
	var wheel_src: String = _src("res://scripts/boss_wheel.gd")
	failed = _check(failed, "SPIN_DURATION stays 1.56", wheel_src.find("const SPIN_DURATION := 1.56") >= 0) or failed
	var wheel = BOSS_WHEEL.new()
	failed = _check(failed, "BOSS_WHEEL.SPIN_DURATION == 1.56", is_equal_approx(float(wheel.SPIN_DURATION), 1.56)) or failed
	var juice_src: String = _src("res://scripts/fx/juice_combat.gd")
	failed = _check(
		failed,
		"juice_combat never assigns Engine.time_scale",
		juice_src.find("Engine.time_scale =") < 0 and juice_src.find("Engine.time_scale=") < 0
	) or failed
	var slash_src: String = _src("res://scripts/ability_slash.gd")
	failed = _check(
		failed,
		"ability_slash never assigns Engine.time_scale",
		slash_src.find("Engine.time_scale =") < 0 and slash_src.find("Engine.time_scale=") < 0
	) or failed
	var items_src: String = _src("res://scripts/fx/juice_items.gd")
	failed = _check(
		failed,
		"juice_items never assigns Engine.time_scale",
		items_src.find("Engine.time_scale =") < 0 and items_src.find("Engine.time_scale=") < 0
	) or failed
	## Reduce Motion still honored in slash / combat helpers.
	failed = _check(failed, "ability_slash still calls reduce_motion_on", slash_src.find("reduce_motion_on") >= 0) or failed
	failed = _check(failed, "juice_items still calls reduce_motion_on", items_src.find("reduce_motion_on") >= 0) or failed
	return failed
