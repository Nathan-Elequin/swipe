extends SceneTree
## Headless Domino-beat choreography checks (timing math + wiring + review playlist).
##   godot --headless --path . --script res://scripts/dev/domino_beat_selftest.gd

const PACE := preload("res://scripts/combat_pace.gd")
const DOMINO := preload("res://scripts/fx/domino_beat.gd")

var fails: int = 0


func _check(ok: bool, msg: String) -> void:
	if ok:
		print("PASS ", msg)
	else:
		fails += 1
		print("FAIL ", msg)


func _source_has(path: String, needle: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	return f.get_as_text().find(needle) >= 0


func _initialize() -> void:
	## Timing helpers.
	_check(is_equal_approx(DOMINO.anticipate_s(false, false), DOMINO.ANTICIPATE_FIRST_S), "first anticipate")
	_check(is_equal_approx(DOMINO.anticipate_s(true, false), DOMINO.ANTICIPATE_REPEAT_S), "repeat anticipate")
	_check(DOMINO.anticipate_s(false, true) == 0.0, "reduce motion kills anticipate")
	_check(DOMINO.pitch_mul_for_step(0) == 1.0, "pitch step 0 = 1")
	_check(DOMINO.pitch_mul_for_step(1) > 1.0, "pitch step 1 rises")
	_check(DOMINO.pitch_mul_for_step(12) >= DOMINO.pitch_mul_for_step(11), "pitch caps at 12")
	_check(
		DOMINO.repeat_keeps_beats(PACE.CHAIN_INTER_REPEAT_S, PACE.CAUSAL_TRAVEL_REPEAT_S, PACE.ANTICIPATE_REPEAT_S),
		"repeat path keeps distinct beats"
	)

	var pace = PACE.new()
	_check(is_equal_approx(pace.anticipate_s(), PACE.ANTICIPATE_FIRST_S), "pace first anticipate")
	pace.begin_chain()
	pace.chain_step("hydra")
	pace.chain_step("fairweather")
	pace.chain_step("poison_frog")
	_check(pace.chain_signature() == "hydra|fairweather|poison_frog", "3-step signature")
	_check(pace.finish_chain() == true, "first 3-step finish")
	pace.begin_chain()
	pace.chain_step("hydra")
	_check(pace.current_chain_familiar(), "prefix familiar after 3-step")
	_check(is_equal_approx(pace.anticipate_s(), PACE.ANTICIPATE_REPEAT_S), "pace repeat anticipate")
	pace.finish_chain()

	## Wiring in main / audio / wheel (source checks — no Godot scene required).
	_check(_source_has("res://scripts/main.gd", "func _domino_anticipate("), "main has anticipate")
	_check(_source_has("res://scripts/main.gd", "func _cleanup_domino_fx("), "main has cleanup")
	_check(_source_has("res://scripts/main.gd", "func _end_on_spin_stack("), "main ends stack")
	_check(_source_has("res://scripts/main.gd", "spin_chain_begin"), "main begins pitch ladder")
	_check(_source_has("res://scripts/main.gd", "await _domino_anticipate(index)"), "announce awaits anticipate")
	## AbilityLink travel must gate Reduce Motion inside _radiate_line (all callers).
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var rad_i: int = main_src.find("func _radiate_line(")
	var rad_body: String = main_src.substr(rad_i, 2200) if rad_i >= 0 else ""
	_check(
		rad_body.find("skip_causal_motion") >= 0 or rad_body.find("reduce_motion_on") >= 0,
		"_radiate_line skips AbilityLink under Reduce Motion"
	)
	_check(_source_has("res://scripts/audio_fx.gd", "func spin_chain_begin"), "audio spin_chain_begin")
	_check(_source_has("res://scripts/audio_fx.gd", "func spin_chain_end"), "audio spin_chain_end")
	_check(_source_has("res://scripts/boss_wheel.gd", "func pulse_seat("), "wheel pulse_seat")
	_check(not _source_has("res://scripts/main.gd", "preload(\"res://scripts/dev/"), "main never preloads scripts/dev")

	## Review reel playlist append + helpers.
	_check(ResourceLoader.exists("res://scripts/dev/review_reel_domino_beat_playlist.gd"), "domino playlist path")
	var pl: Script = load("res://scripts/dev/review_reel_domino_beat_playlist.gd") as Script
	_check(pl != null and pl.STOPS.size() >= 3, "domino playlist has 3 stops")
	if pl != null:
		var ids: Array = []
		for s in pl.STOPS:
			ids.append(str(s.get("id", "")))
		_check(ids.has("domino_chain_first"), "first stop id")
		_check(ids.has("domino_chain_repeat"), "repeat stop id")
		_check(ids.has("domino_chain_reduce_motion"), "reduce-motion stop id")
		## Real catalog ids only.
		for s in pl.STOPS:
			for mid in s.get("monsters", []):
				_check(str(mid) != "", "monster id non-empty")
	_check(_source_has("res://scripts/dev/review_reel.gd", "DOMINO_BEAT_PLAYLIST_PATH"), "reel knows playlist")
	_check(_source_has("res://scripts/dev/review_reel.gd", "domino_mark_chain_seen"), "reel mark helper")
	_check(_source_has("res://scripts/dev/review_reel.gd", "domino_reduce_motion"), "reel reduce helper")
	## Captions must not say Tier / ATK.
	if pl != null:
		for s in pl.STOPS:
			var look: String = str(s.get("look", "")) + " " + str(s.get("title", ""))
			_check(look.find("Tier") < 0 and look.find("ATK") < 0 and look.find("atk") < 0, "no Tier/ATK in caption")

	print("DOMINO_BEAT_OK" if fails == 0 else "DOMINO_BEAT_FAIL")
	print("FAILS=", fails)
	quit(0 if fails == 0 else 1)
