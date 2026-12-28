extends SceneTree
## Pillar 1 — Causal Resolution & Pacing (Tier A).
## Source locks for shared causal helper, `_announce_slice` target-line wiring,
## Speed Demon all-modes enter wipe, Minotaur full-block beam + uptick, and
## hard rules (no Engine.time_scale, wheel spin untouched).
## Run: godot --headless --path . --script res://scripts/dev/clarity_pillar1_selftest.gd

const OK_MARK := "CLARITY_PILLAR1_OK"
const FAIL_MARK := "CLARITY_PILLAR1_FAIL"

const JUICE := preload("res://scripts/fx/juice_combat.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _check_shared_plumbing() or failed
	failed = _check_tier_a_monsters() or failed
	failed = _check_tier_a_items() or failed
	failed = _check_hard_rules() or failed
	failed = _check_gdscript_syntax_markers() or failed
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _check(failed: bool, name: String, ok: bool) -> bool:
	if ok:
		print("  ok  ", name)
		return failed
	print("  FAIL ", name)
	return true


func _src(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _func_body(src: String, fname: String, length: int = 1800) -> String:
	var i: int = src.find("func %s" % fname)
	if i < 0:
		return ""
	return src.substr(i, length)


func _check_shared_plumbing() -> bool:
	var failed := false
	var main_src := _src("res://scripts/main.gd")
	failed = _check(failed, "main loads", main_src != "") or failed
	failed = _check(
		failed,
		"_play_causal_beat helper exists",
		main_src.find("func _play_causal_beat(") >= 0
	) or failed
	failed = _check(
		failed,
		"_radiate_causal helper exists",
		main_src.find("func _radiate_causal(") >= 0
	) or failed
	failed = _check(
		failed,
		"inter-source pause helper exists",
		main_src.find("func _pause_between_on_spin_sources(") >= 0
	) or failed
	failed = _check(
		failed,
		"causal travel/hold constants",
		main_src.find("CAUSAL_LINE_TRAVEL_S") >= 0 and main_src.find("CAUSAL_LINE_HOLD_S") >= 0
	) or failed
	## Domino-beat anticipation lives above the causal travel lines; keep the
	## window large enough that CAUSAL_LINE_* still falls inside the extract.
	var announce := _func_body(main_src, "_announce_slice", 4500)
	failed = _check(failed, "_announce_slice exists", announce != "") or failed
	failed = _check(
		failed,
		"_announce_slice draws target line when to is set",
		announce.find("to.is_finite()") >= 0 and announce.find("await _radiate_line") >= 0
	) or failed
	failed = _check(
		failed,
		"_announce_slice uses readable causal travel",
		announce.find("CAUSAL_LINE_TRAVEL_S") >= 0 and announce.find("CAUSAL_LINE_HOLD_S") >= 0
	) or failed
	var radiate := _func_body(main_src, "_radiate_line", 1600)
	failed = _check(
		failed,
		"_radiate_line accepts travel_s override",
		radiate.find("travel_s: float = -1.0") >= 0
	) or failed
	failed = _check(
		failed,
		"JuiceCombat causal constants",
		JUICE.CAUSAL_LINE_TRAVEL_S > 0.19 and JUICE.CAUSAL_LINE_HOLD_S > 0.13
	) or failed
	failed = _check(
		failed,
		"JuiceCombat.skip_causal_motion exists",
		(JUICE as Script).has_method("skip_causal_motion")
	) or failed
	failed = _check(
		failed,
		"on-spin inter-source pauses wired",
		main_src.find("await _pause_between_on_spin_sources()") >= 0
	) or failed
	return failed


func _check_tier_a_monsters() -> bool:
	var failed := false
	var main_src := _src("res://scripts/main.gd")
	failed = _check(
		failed,
		"Speed Demon enter wipe removed",
		main_src.find("func _maybe_speed_demon_enter") < 0
	) or failed
	failed = _check(
		failed,
		"Speed Demon enter not called from enter gains",
		main_src.find("await _maybe_speed_demon_enter") < 0
	) or failed
	failed = _check(
		failed,
		"Speed Demon ability text has no Enter Moves wipe",
		main_src.find("When I Enter, lose all your") < 0
		and main_src.find("_add_monster_poison(seat, n)") >= 0
	) or failed
	var spin := _func_body(main_src, "_speed_demon_on_spin", 2800)
	failed = _check(
		failed,
		"Speed Demon spin sequenced poison then moves",
		spin.find("_gain_player_poison") >= 0
		and spin.find("await _crab_move_rays") >= 0
		and spin.find("moves_left += 2") >= 0
	) or failed
	failed = _check(
		failed,
		"Speed Demon spin shows nitrous droplet after +2",
		spin.find("await _nitrous_drop_appear") >= 0
	) or failed
	var mino := _func_body(main_src, "_minotaur_on_full_block", 1800)
	failed = _check(
		failed,
		"Minotaur full-block beam + uptick",
		mino.find("await _radiate_causal") >= 0
		and mino.find("await _play_stat_count") >= 0
		and mino.find("_hub_blk_pos") >= 0
	) or failed
	failed = _check(
		failed,
		"Minotaur / Snitch / Lurker no fast=true Tier A portraits",
		_func_body(main_src, "_minotaur_on_full_block", 1800).find(", true, true)") < 0
		and _func_body(main_src, "_snitch_on_attack", 2000).find(", true, true)") < 0
		and _func_body(main_src, "_apply_lurker_on_spin", 2200).find(", true, true)") < 0
		and _func_body(main_src, "_flush_lurker_exhaustion", 900).find(", true, true)") < 0
	) or failed
	for pair in [
		["_apply_glass_asp_on_spin", "_player_poison_pos"],
		["_apply_poison_frog_on_spin", "_player_poison_pos"],
		["_apply_lifelink", "_hub_hp_pos"],
		["_amalgam_after_use", "_play_stat_count"],
		["_eel_on_blk", "_radiate_causal"],
		["_cube_eat_highest", "_fly_courier"],
		["_fungal_infect", "_announce_slice"],
		["_telegraph_pass", "_radiate_causal"],
		["_twins_causal_fx", "_announce_slice"],
	]:
		var fname: String = str(pair[0])
		var needle: String = str(pair[1])
		var body: String = _func_body(main_src, fname, 2200)
		failed = _check(
			failed,
			"%s wires %s" % [fname, needle],
			body.find(needle) >= 0
		) or failed
	return failed


func _check_tier_a_items() -> bool:
	var failed := false
	var main_src := _src("res://scripts/main.gd")
	## Exhaustion use path: HP bleed before moves gain.
	var exh_i: int = main_src.find("var exh_uid: int = int(it.get(\"uid\", -1))")
	failed = _check(failed, "exhaustion ops branch", exh_i >= 0) or failed
	if exh_i >= 0:
		var exh: String = main_src.substr(exh_i, 1600)
		failed = _check(
			failed,
			"exhaustion HP beat before moves",
			exh.find("await _bleed(2)") >= 0
			and exh.find("await _bleed(2)") < exh.find("moves_left += 1")
		) or failed
		failed = _check(
			failed,
			"exhaustion moves beam/pop",
			exh.find("await _radiate_causal") >= 0 and exh.find("await _crab_pop_move_count") >= 0
		) or failed
	var wheel := _func_body(main_src, "_captain_wheel_on_left_step", 1200)
	failed = _check(
		failed,
		"Captain's Wheel beam from move arrow",
		wheel.find("_moves_count_pos") >= 0 and wheel.find("await _radiate_causal") >= 0
	) or failed
	return failed


func _check_hard_rules() -> bool:
	var failed := false
	var main_src := _src("res://scripts/main.gd")
	var juice_src := _src("res://scripts/fx/juice_combat.gd")
	var wheel_src := _src("res://scripts/boss_wheel.gd")
	failed = _check(
		failed,
		"SPIN_DURATION stays 1.56",
		wheel_src.find("const SPIN_DURATION := 1.56") >= 0
	) or failed
	## Pillar 1 helpers must not introduce new Engine.time_scale writes.
	for fname in [
		"_play_causal_beat",
		"_radiate_causal",
		"_announce_slice",
		"_speed_demon_on_spin",
		"_nitrous_drop_appear",
		"_minotaur_on_full_block",
		"_snitch_on_attack",
		"_apply_lurker_on_spin",
		"_captain_wheel_on_left_step",
	]:
		var body: String = _func_body(main_src, fname, 2400)
		failed = _check(
			failed,
			"%s never writes Engine.time_scale" % fname,
			body.find("Engine.time_scale =") < 0
		) or failed
	failed = _check(
		failed,
		"juice_combat never writes Engine.time_scale",
		juice_src.find("Engine.time_scale =") < 0
	) or failed
	failed = _check(
		failed,
		"Reduce Motion honored on causal beams",
		main_src.find("JUICE.reduce_motion_on(self)") >= 0
	) or failed
	return failed


func _check_gdscript_syntax_markers() -> bool:
	## Lightweight parse guards — catch trailing commas in common lambda arg lists
	## and ensure new helpers are well-formed function decls.
	var failed := false
	var main_src := _src("res://scripts/main.gd")
	## Any parameter list is fine as long as its last character is not a comma.
	var beat_decl := RegEx.create_from_string("func _play_causal_beat\\([^)]*[^,\\s]\\s*\\) -> void:")
	failed = _check(
		failed,
		"no trailing comma before close-paren in _play_causal_beat decl",
		beat_decl.search(main_src) != null
	) or failed
	## Trailing-comma-in-lambda smell: `,)` inside tween_method lambdas we added.
	var pulse := _func_body(main_src, "_pulse_moves_ui", 900)
	failed = _check(
		failed,
		"_pulse_moves_ui lambda has no trailing comma arg",
		pulse.find(",)") < 0
	) or failed
	return failed
