extends SceneTree
## Poison VFX + SFX suite: new cues resolve, monster tick wires poison_tick,
## Venom Veins plays Poison apply, Love Potion no longer plays status.poison.
## Run: godot --headless --path . --script res://scripts/dev/poison_vfx_sfx_suite_selftest.gd
## Expect POISON_VFX_SFX_SUITE_OK.

var failed := false
var _prefix: String = "res://assets/audio/"


func _init() -> void:
	_sfx_map_and_files()
	_source_wiring()
	_poison_pop_api()
	print("POISON_VFX_SFX_SUITE_FAIL" if failed else "POISON_VFX_SFX_SUITE_OK")
	quit(1 if failed else 0)


func _sfx_map_and_files() -> void:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/sfx-map.json"))
	_check("sfx-map loads", typeof(raw) == TYPE_DICTIONARY)
	var sfx: Dictionary = raw if typeof(raw) == TYPE_DICTIONARY else {}
	_prefix = str(sfx.get("path_prefix", "res://assets/audio/"))
	var cues: Dictionary = sfx.get("cues", {})
	for id in ["status.poison", "status.poison_apply", "status.poison_tick", "status.poison_clear"]:
		_check("cue present %s" % id, cues.has(id))
		if not cues.has(id):
			continue
		var files: Array = cues[id].get("files", [])
		_check("cue files %s" % id, not files.is_empty())
		if files.is_empty():
			continue
		var stem: String = str(files[0])
		var ok: bool = FileAccess.file_exists(_prefix + stem + ".ogg") \
			or FileAccess.file_exists(_prefix + stem + ".wav")
		_check("audio file for %s (%s)" % [id, stem], ok)
	## Legacy alias stem stays on status_poison.
	var legacy: Dictionary = cues.get("status.poison", {})
	var leg_files: Array = legacy.get("files", [])
	_check("status.poison still aliases status_poison", not leg_files.is_empty() and str(leg_files[0]) == "status_poison")
	## Dedicated stems.
	_check(
		"apply stem",
		str((cues.get("status.poison_apply", {}) as Dictionary).get("files", [""])[0]) == "status_poison_apply"
	)
	_check(
		"tick stem",
		str((cues.get("status.poison_tick", {}) as Dictionary).get("files", [""])[0]) == "status_poison_tick"
	)
	_check(
		"clear stem",
		str((cues.get("status.poison_clear", {}) as Dictionary).get("files", [""])[0]) == "status_poison_clear"
	)
	## Venom Veins slash cue exists (maps to apply stem) so ability_slash is not a miss.
	_check("mon.ability.venom_veins cue", cues.has("mon.ability.venom_veins"))


func _source_wiring() -> void:
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	_check("monster tick plays poison_tick", main_src.find("&\"status.poison_tick\"") >= 0)
	_check(
		"tick_facing wires poison_tick",
		_func_contains(main_src, "_tick_facing_monster_poison", "&\"status.poison_tick\"")
	)
	_check(
		"tick_player wires poison_tick",
		_func_contains(main_src, "_tick_player_poison", "&\"status.poison_tick\"")
	)
	_check(
		"add_monster_poison plays poison_apply",
		_func_contains(main_src, "_present_monster_poison_apply", "&\"status.poison_apply\"")
	)
	_check(
		"gain_player_poison plays poison_apply",
		_func_contains(main_src, "_gain_player_poison", "&\"status.poison_apply\"")
	)
	_check(
		"clear_monster_poison plays poison_clear",
		_func_contains(main_src, "_clear_monster_poison", "&\"status.poison_clear\"")
	)
	_check(
		"venom veins adds poison via _add_monster_poison",
		_func_contains(main_src, "_apply_venom_veins_on_spin", "_add_monster_poison")
	)
	_check(
		"venom slash mutes snap so apply SFX owns the cue",
		_func_contains(main_src, "_play_venom_veins_slash", "mute_snap_sfx")
	)
	_check(
		"love potion heart blossom uses heal.gain",
		_func_contains(main_src, "_love_heart_blossom", "&\"heal.gain\"")
	)
	_check(
		"love potion no longer plays status.poison",
		not _func_contains(main_src, "_love_heart_blossom", "status.poison")
	)
	_check(
		"miasma uses spread_wave",
		_func_contains(main_src, "_use_miasma", "spread_wave")
	)
	_check(
		"plague doctor uses spread_wave",
		_func_contains(main_src, "_apply_plague_doctor_on_spin", "spread_wave")
	)
	_check(
		"fungal spore uses spread_wave",
		_func_contains(main_src, "_apply_fungal_spore_on_spin", "spread_wave")
	)
	_check(
		"lethal monster burst before defeat",
		_func_contains(main_src, "_tick_facing_monster_poison", "lethal_slice")
	)
	_check(
		"lethal hub before player_down",
		_func_contains(main_src, "_tick_player_poison", "lethal_hub")
	)
	var pop_src := FileAccess.get_file_as_string("res://scripts/poison_pop.gd")
	for api in [
		"apply_to_slice",
		"apply_to_hub",
		"spread_wave",
		"lethal_slice",
		"lethal_hub",
		"clear_puff_slice",
		"clear_puff_hub",
	]:
		_check("poison_pop has %s" % api, pop_src.find("func %s" % api) >= 0)
	var wheel_src := FileAccess.get_file_as_string("res://scripts/boss_wheel.gd")
	_check("hub_poison_badge_gain exists", wheel_src.find("func hub_poison_badge_gain") >= 0)
	## Existing indicator assets stay referenced.
	_check("badge drip frames untouched in wheel", wheel_src.find("poison_badge_drip_f") >= 0)


func _poison_pop_api() -> void:
	## Script loads and exposes the suite API (assert methods after instantiate).
	var pop_script: Script = load("res://scripts/poison_pop.gd") as Script
	_check("poison_pop script loads", pop_script != null)
	if pop_script == null:
		return
	var pop: Node = pop_script.new()
	_check("poison_pop instantiates", pop != null)
	if pop == null:
		return
	## SceneTree is not a Node — parent under the tree root.
	root.add_child(pop)
	## setup(null) still builds travel/mist pools — treat as post-layout API check.
	if pop.has_method("setup"):
		pop.setup(null)
	for method in [
		"burst_slice",
		"mark_slice",
		"burst_hub",
		"apply_to_slice",
		"apply_to_hub",
		"spread_wave",
		"lethal_slice",
		"lethal_hub",
		"clear_puff_slice",
		"clear_puff_hub",
	]:
		_check("after layout has %s" % method, pop.has_method(method))
	pop.queue_free()


func _func_contains(src: String, func_name: String, needle: String) -> bool:
	var start: int = src.find("func %s" % func_name)
	if start < 0:
		return false
	var next_fn: int = src.find("\nfunc ", start + 1)
	var body: String = src.substr(start, next_fn - start if next_fn > start else src.length() - start)
	return body.find(needle) >= 0


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
