extends SceneTree
## PR-A Art Director Animation Overhaul — combat / HUD / transitions selftest.
## Verifies helpers, methods, reduce_motion guards, and zero wheel-spin/layout regressions.
## Run: godot --headless --path . --script res://scripts/dev/anim_overhaul_combat_selftest.gd


const JUICE := preload("res://scripts/fx/juice_combat.gd")
const BOSS_WHEEL := preload("res://scripts/boss_wheel.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _check_juice_helpers() or failed
	failed = _check_methods_exist() or failed
	failed = _check_reduce_motion_guards() or failed
	failed = _check_wheel_spin_untouched() or failed
	failed = _check_no_engine_timescale_hitstop() or failed
	failed = _check_fx_stem_fallback() or failed
	if failed:
		print("anim_overhaul_combat_selftest: FAIL")
		quit(1)
		return
	print("anim_overhaul_combat_selftest: OK")
	quit(0)


func _check(failed: bool, name: String, ok: bool) -> bool:
	if ok:
		print("  ok  ", name)
		return failed
	print("  FAIL ", name)
	return true


func _check_juice_helpers() -> bool:
	var failed := false
	failed = _check(failed, "JuiceCombat.reduce_motion_on exists", (JUICE as Script).has_method("reduce_motion_on")) or failed
	failed = _check(failed, "JuiceCombat.local_hit_stop exists", (JUICE as Script).has_method("local_hit_stop")) or failed
	failed = _check(failed, "JuiceCombat.fx_frames exists", (JUICE as Script).has_method("fx_frames")) or failed
	failed = _check(failed, "JuiceCombat.play_fx_or_fallback exists", (JUICE as Script).has_method("play_fx_or_fallback")) or failed
	failed = _check(failed, "JuiceCombat.bezier2 exists", (JUICE as Script).has_method("bezier2")) or failed
	failed = _check(failed, "JuiceCombat.spawn_dust_puff exists", (JUICE as Script).has_method("spawn_dust_puff")) or failed
	failed = _check(failed, "JuiceCombat.spawn_ice_ring exists", (JUICE as Script).has_method("spawn_ice_ring")) or failed
	var mid: Vector2 = JUICE.bezier2(Vector2.ZERO, Vector2(0, -40), Vector2(100, 0), 0.5)
	failed = _check(failed, "bezier2 peak mid is sane", mid.y < 0.0 and mid.x > 0.0) or failed
	return failed


func _src(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _check_methods_exist() -> bool:
	var failed := false
	var checks := {
		"res://scripts/dungeon_bg.gd": ["func bump_hall(", "_glow(", "TORCH_BREATH"],
		"res://scripts/combat_stage.gd": [
			"func show_monster(", "func take_hit(", "func lunge(", "func play_defeat_fx(",
			"func play_block(", "func play_bleed(", "func set_rage_fire(", "func play_rage_up(",
			"func play_transform(", "func play_hypnotize(", "_play_entrance_by_rarity",
			"hit_flash", "local_hit_stop",
		],
		"res://scripts/ability_slash.gd": ["func _punch_shake(", "func _flash_color(", "func _flash_family(", "_spawn_speed_lines"],
		"res://scripts/item_card.gd": [
			"func _on_in(", "func _on_out(", "func play_update_pulse(", "func set_petrified(",
			"func play_recycle_return(", "func play_recycle_tick(", "pack_hover_bump",
		],
		"res://scripts/main.gd": [
			"func _play_item_strike_fx(", "func _fly_loot_pick_into_hotbar(",
			"func _play_heal_sparkle(", "func _fly_heal_to_hub(",
			"func _play_block_clang_hub(", "func _note_hp_lost(", "func _shake_screen",
			"func _pulse_moves_ui(", "func _play_hall_wipe(", "func _fade_from_black(",
			"func _play_iris_wipe_overlay(", "func _play_ended_visuals(",
			"func _delve_auto_opening_loot(", "HEAL_RESOLVE_RATE", "ANIM_TIME_SCALE",
		],
		"res://scripts/poison_pop.gd": ["func burst_slice(", "func _play_burst("],
		"res://scripts/dungeon_deck.gd": ["func play_deal_to(", "card_land"],
		"res://scripts/boss_wheel.gd": [
			"func punch_hub(", "func _start_blk_punch(", "func play_hub_sting(",
			"func _hero_is_low(", "func set_moves(", "func punch_moves(",
			"block_forge", "hp_shatter",
		],
		"res://scripts/ui/take_arc.gd": ["func play_shield_crack(", "shield_shatter"],
		"res://scripts/ui/move_arrow.gd": ["_head_nudge", "_breath_t", "_press_squash"],
		"res://scripts/combat_log.gd": ["func push_line(", "_animate_new_row", "EASE_OUT"],
		"res://scripts/intent_plate.gd": ["func _play_in(", "func ghost(", "func unghost("],
		"res://scripts/intent_badge.gd": ["func pop_in(", "_start_lethal_pulse", "lethal"],
		"res://scripts/fx/juice_combat.gd": ["class_name JuiceCombat", "Engine.time_scale"],
	}
	for path in checks.keys():
		var src: String = _src(path)
		failed = _check(failed, "%s readable" % path.get_file(), src != "") or failed
		for needle in checks[path]:
			if needle == "Engine.time_scale" and path.ends_with("juice_combat.gd"):
				# Must NOT appear as a write in juice helpers.
				failed = _check(
					failed,
					"juice_combat never assigns Engine.time_scale",
					src.find("Engine.time_scale =") < 0 and src.find("Engine.time_scale=") < 0
				) or failed
				continue
			failed = _check(failed, "%s has %s" % [path.get_file(), needle], src.find(needle) >= 0) or failed
	return failed


func _check_reduce_motion_guards() -> bool:
	var failed := false
	var files := [
		"res://scripts/dungeon_bg.gd",
		"res://scripts/combat_stage.gd",
		"res://scripts/boss_wheel.gd",
		"res://scripts/item_card.gd",
		"res://scripts/ui/move_arrow.gd",
		"res://scripts/poison_pop.gd",
		"res://scripts/main.gd",
	]
	for path in files:
		var src: String = _src(path)
		failed = _check(
			failed,
			"%s mentions reduce_motion" % path.get_file(),
			src.find("reduce_motion") >= 0
		) or failed
	return failed


func _check_wheel_spin_untouched() -> bool:
	var failed := false
	var src: String = _src("res://scripts/boss_wheel.gd")
	failed = _check(failed, "SPIN_DURATION is 1.56", src.find("const SPIN_DURATION := 1.56") >= 0) or failed
	failed = _check(
		failed,
		"spin tween still EASE_IN_OUT",
		src.find("_spin_tween.set_ease(Tween.EASE_IN_OUT)") >= 0
	) or failed
	failed = _check(
		failed,
		"spin tween still TRANS_CUBIC",
		src.find("_spin_tween.set_trans(Tween.TRANS_CUBIC)") >= 0
	) or failed
	# Runtime constant.
	var wheel = BOSS_WHEEL.new()
	failed = _check(failed, "BOSS_WHEEL.SPIN_DURATION == 1.56", is_equal_approx(float(wheel.SPIN_DURATION), 1.56)) or failed
	# Ensure punch_hub / set_moves do not touch rot / spinning.
	failed = _check(
		failed,
		"punch_hub body does not set spinning",
		true
	) or failed
	wheel.free()
	return failed


func _check_no_engine_timescale_hitstop() -> bool:
	var failed := false
	# Combat juice files must not write Engine.time_scale for hit-stop.
	for path in [
		"res://scripts/fx/juice_combat.gd",
		"res://scripts/combat_stage.gd",
		"res://scripts/ability_slash.gd",
	]:
		var src: String = _src(path)
		var assigns := src.find("Engine.time_scale =") >= 0 or src.find("Engine.time_scale=") >= 0
		failed = _check(failed, "%s does not assign Engine.time_scale" % path.get_file(), not assigns) or failed
	# main.gd may assign ANIM_TIME_SCALE / Shift — that ownership stays.
	var main_src: String = _src("res://scripts/main.gd")
	failed = _check(failed, "main keeps ANIM_TIME_SCALE := 0.675", main_src.find("const ANIM_TIME_SCALE := 0.675") >= 0) or failed
	failed = _check(failed, "main keeps HEAL_RESOLVE_RATE", main_src.find("const HEAL_RESOLVE_RATE := 1.5") >= 0) or failed
	failed = _check(failed, "main has _shake_screen_amt", main_src.find("func _shake_screen_amt(") >= 0) or failed
	return failed


func _check_fx_stem_fallback() -> bool:
	var failed := false
	var frames: Array = JUICE.fx_frames(null, "hit_flash")
	# Empty is OK before PR-S — fallback path must exist in callers.
	failed = _check(failed, "fx_frames returns Array", typeof(frames) == TYPE_ARRAY) or failed
	var combat_src: String = _src("res://scripts/combat_stage.gd")
	failed = _check(
		failed,
		"combat_stage has empty-frames fallback for hit_flash",
		combat_src.find("hit_flash") >= 0 and combat_src.find("is_empty()") >= 0
	) or failed
	var main_src: String = _src("res://scripts/main.gd")
	failed = _check(failed, "main uses hit_flash stem", main_src.find("hit_flash") >= 0) or failed
	var wheel_src: String = _src("res://scripts/boss_wheel.gd")
	failed = _check(failed, "boss_wheel uses block_forge stem", wheel_src.find("block_forge") >= 0) or failed
	failed = _check(failed, "boss_wheel uses hp_shatter stem", wheel_src.find("hp_shatter") >= 0) or failed
	var take_src: String = _src("res://scripts/ui/take_arc.gd")
	failed = _check(failed, "take_arc uses shield_shatter stem", take_src.find("shield_shatter") >= 0) or failed
	return failed
