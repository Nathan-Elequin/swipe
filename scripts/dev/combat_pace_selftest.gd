extends SceneTree
## Headless Slice 2 combat_pace familiarity + impact freeze math.
##   godot --headless --path . --script res://scripts/dev/combat_pace_selftest.gd

const PACE := preload("res://scripts/combat_pace.gd")

var fails: int = 0


func _check(ok: bool, msg: String) -> void:
	if ok:
		print("PASS ", msg)
	else:
		fails += 1
		print("FAIL ", msg)


func _initialize() -> void:
	var pace = PACE.new()
	_check(pace != null, "combat_pace constructs")
	_check(not pace.is_ability_familiar("hydra"), "hydra unfamiliar at start")
	_check(pace.note_ability("hydra") == true, "first hydra note returns first")
	_check(pace.is_ability_familiar("hydra"), "hydra familiar after note")
	_check(pace.note_ability("hydra") == false, "second hydra note is not first")
	_check(is_equal_approx(pace.ability_dur_scale("hydra", 1.0), PACE.REPEAT_DUR_SCALE), "repeat dur scale")
	_check(is_equal_approx(pace.ability_dur_scale("fairweather", 1.0), 1.0), "unseen stays 1.0")

	pace.begin_chain()
	pace.chain_step("hydra")
	pace.chain_step("fairweather")
	_check(pace.chain_signature() == "hydra|fairweather", "chain signature")
	_check(pace.finish_chain() == true, "first chain finish is first")
	pace.begin_chain()
	pace.chain_step("hydra")
	pace.chain_step("fairweather")
	_check(pace.current_chain_familiar(), "same signature familiar while open")
	_check(pace.inter_source_pause_s() < PACE.CHAIN_INTER_FIRST_S, "repeat pause shorter")
	_check(pace.finish_chain() == false, "second identical chain not first")

	## announce_slice arms a step before the beam; log must not double-append.
	pace.begin_chain()
	pace.chain_step("hydra", true)
	_check(pace.chain_signature() == "hydra", "armed step recorded")
	pace.chain_step_from_log("hydra")
	_check(pace.chain_signature() == "hydra", "log consumes arm without duplicate")
	pace.chain_step("fairweather", true)
	pace.chain_step_from_log("fairweather")
	_check(pace.chain_signature() == "hydra|fairweather", "second armed step appends once")
	## Prefix familiarity: after finishing once, opening with only hydra is already snappy.
	pace.finish_chain()
	pace.begin_chain()
	pace.chain_step("hydra", true)
	_check(pace.current_chain_familiar(), "prefix hydra familiar after full chain seen")
	_check(pace.causal_travel_s() < PACE.CAUSAL_TRAVEL_FIRST_S, "repeat travel shorter on prefix")
	pace.finish_chain()

	pace.reset()
	_check(not pace.is_ability_familiar("hydra"), "reset clears abilities")
	_check(not pace.is_chain_familiar("hydra|fairweather"), "reset clears chains")

	_check(PACE.impact_freeze_s("full_block", true) == 0.0, "reduce motion kills freeze")
	_check(PACE.impact_freeze_s("full_block", false) > 0.0, "full block freeze > 0")
	_check(PACE.impact_freeze_s("exact_kill", false) >= PACE.impact_freeze_s("heavy", false), "exact >= heavy")
	_check(PACE.swing_impact_kind(4, 0, false, 5) == "full_block", "full block kind")
	_check(PACE.swing_impact_kind(8, 3, false, 0) == "heavy", "heavy kind")
	_check(PACE.exact_kill_kind(5, 5) == "exact_kill", "exact kind")
	_check(PACE.exact_kill_kind(5, 4) == "", "non-exact empty")

	## Scripts load (including dev playlist) without parse errors via ResourceLoader.
	_check(ResourceLoader.exists("res://scripts/combat_pace.gd"), "combat_pace path")
	_check(ResourceLoader.exists("res://scripts/dev/review_reel_causal_clarity_playlist.gd"), "causal playlist path")
	var pl: Script = load("res://scripts/dev/review_reel_causal_clarity_playlist.gd") as Script
	_check(pl != null and pl.STOPS.size() >= 6, "causal playlist has 6 stops")

	print("FAILS=", fails)
	quit(0 if fails == 0 else 1)
