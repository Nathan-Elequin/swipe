extends SceneTree
## Slice 2: two consecutive real Spins in one dungeon with Hydra + Fairweather.
## Measures first vs repeat On-Spin durations and asserts the chain closes.
##
## Setup (retest in F5):
##   1. Wheel: Golem, Hydra, Ogre, Fairweather, Bushido, Bandit
##   2. Face / Spin onto Fairweather both times (qa_spin_idx / editor Spin)
##   3. Player HP 12, Block 4; Neighbors keep catalog HP so Hydra does not wipe
##   4. combat_pace.reset() before Spin 1; no forced phase changes between spins
##   5. Engine.time_scale = 1; qa_instant off so FX/pauses actually run
##
##   godot --headless --path . --script res://scripts/dev/combat_pace_chain_timing_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const PACE := preload("res://scripts/combat_pace.gd")

var lib
var fails: int = 0


func _check(ok: bool, msg: String) -> void:
	if ok:
		print("PASS ", msg)
	else:
		fails += 1
		print("FAIL ", msg)


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("BOOT_FAIL")
		quit(1)
		return
	var main: Node = lib.main
	## Real pacing: no QA instant, normal game speed.
	if main.wheel_view != null and main.wheel_view.has_meta("qa_instant"):
		main.wheel_view.remove_meta("qa_instant")
	Engine.time_scale = 1.0
	lib.stage(
		["golem", "hydra", "ogre", "fairweather", "bushido", "bandit"],
		"fairweather",
		["cleaver", "shield"]
	)
	main.in_delve = true
	main.hp = 12
	main.blk = 4
	if main.combat_pace != null and main.combat_pace.has_method("reset"):
		main.combat_pace.reset()
	if main.ability_slash != null and main.ability_slash.has_method("reset_slash_seen"):
		main.ability_slash.reset_slash_seen()

	var pause_first: float = float(main.combat_pace.inter_source_pause_s()) if main.combat_pace else -1.0
	var travel_first: float = float(main.combat_pace.causal_travel_s()) if main.combat_pace else -1.0
	print("MEASURE before_spin1 pause_s=", pause_first, " travel_s=", travel_first)

	var t0: int = Time.get_ticks_msec()
	var stuck1: String = await lib.spin_onto("fairweather", 60.0)
	var ms1: int = Time.get_ticks_msec() - t0
	print("MEASURE spin1_ms=", ms1, " stuck=", stuck1)
	_check(stuck1 == "", "spin1 completed")
	_check(not bool(main.get("_on_spin_stack_open")), "spin1 stack closed")
	## Live On-Spin order is the faced monster first: Fairweather, then Hydra.
	_check(
		main.combat_pace != null and bool(main.combat_pace.is_chain_familiar("fairweather|hydra")),
		"spin1 recorded fairweather|hydra"
	)
	## Ability slash for hydra/fairweather should now be familiar.
	_check(main.combat_pace.is_ability_familiar("hydra") or main.combat_pace.is_ability_familiar("fairweather"),
		"spin1 marked at least one On-Spin ability seen")

	var pause_between: float = float(main.combat_pace.inter_source_pause_s())
	var travel_between: float = float(main.combat_pace.causal_travel_s())
	## Chain is closed here; pause/travel fall back to first-time constants until the
	## next spin opens and steps. Re-open a prefix to read the snappy values.
	main.combat_pace.begin_chain()
	main.combat_pace.chain_step("fairweather")
	var pause_repeat_peek: float = float(main.combat_pace.inter_source_pause_s())
	var travel_repeat_peek: float = float(main.combat_pace.causal_travel_s())
	main.combat_pace.finish_chain()
	## finish_chain after peek would re-mark; signature already seen so OK.
	print("MEASURE peek_repeat pause_s=", pause_repeat_peek, " travel_s=", travel_repeat_peek,
		" (closed defaults pause=", pause_between, " travel=", travel_between, ")")
	_check(pause_repeat_peek < pause_first or pause_first < 0.0, "repeat peek pause shorter than first")
	_check(travel_repeat_peek < travel_first or travel_first < 0.0, "repeat peek travel shorter than first")

	## Second Spin — same dungeon, no phase forcing beyond spin_onto's ready→_on_spin.
	var t1: int = Time.get_ticks_msec()
	var stuck2: String = await lib.spin_onto("fairweather", 60.0)
	var ms2: int = Time.get_ticks_msec() - t1
	print("MEASURE spin2_ms=", ms2, " stuck=", stuck2)
	_check(stuck2 == "", "spin2 completed")
	_check(not bool(main.get("_on_spin_stack_open")), "spin2 stack closed")
	_check(
		main.combat_pace == null or not bool(main.combat_pace.is_chain_open()),
		"spin2 left combat_pace chain closed"
	)
	## Wall clock: when FX actually ran, spin2 should not be clearly slower than spin1.
	print("MEASURE compare ms1=", ms1, " ms2=", ms2)
	if ms1 >= 400:
		_check(ms2 <= int(float(ms1) * 1.20) + 100, "spin2 wall-clock not slower than spin1 (ms1=%d ms2=%d)" % [ms1, ms2])
	else:
		print("NOTE spin1 short (ms1=", ms1, "); relying on combat_pace constant checks")

	## Playlist still asks for a live spin_onto on both chain stops.
	var pl: Script = load("res://scripts/dev/review_reel_causal_clarity_playlist.gd") as Script
	_check(pl != null, "causal playlist loads")
	if pl != null:
		var first_stop: Dictionary = {}
		var repeat_stop: Dictionary = {}
		for s in pl.STOPS:
			if str(s.get("id", "")) == "causal_chain_first":
				first_stop = s
			elif str(s.get("id", "")) == "causal_chain_repeat":
				repeat_stop = s
		_check(_steps_have(first_stop.get("after", []), "spin_onto"), "first stop after includes spin_onto")
		_check(_steps_have(repeat_stop.get("after", []), "spin_onto"), "repeat stop after includes spin_onto")
		_check(_steps_have(repeat_stop.get("after", []), "causal_mark_chain_seen"), "repeat stop marks chain seen")

	print("FAILS=", fails)
	print("COMBAT_PACE_CHAIN_TIMING_OK" if fails == 0 else "COMBAT_PACE_CHAIN_TIMING_FAIL")
	quit(0 if fails == 0 else 1)


func _steps_have(steps: Array, do_name: String) -> bool:
	for raw in steps:
		if typeof(raw) == TYPE_DICTIONARY and str(raw.get("do", "")) == do_name:
			return true
	return false
