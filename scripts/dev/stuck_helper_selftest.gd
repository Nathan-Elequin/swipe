extends SceneTree
## Slice 5 stuck helper: seven scenarios, negatives, Off, Minimal thresholds.
## Run: godot --headless --path . --script res://scripts/dev/stuck_helper_selftest.gd
## Expect STUCK_HELPER_OK.

const H := preload("res://scripts/stuck_helper.gd")
const COPY := preload("res://scripts/player_copy.gd")

var failed := false


func _init() -> void:
	COPY.reload()
	_levels()
	_thresholds()
	_scenario_full_block()
	_scenario_lethal_move()
	_scenario_oneshot()
	_scenario_evasive()
	_scenario_flee_heal()
	_scenario_rest()
	_scenario_cabin_map()
	_off_suppresses()
	_adaptive_stops()
	_negatives()
	_copy_keys()
	if failed:
		print("STUCK_HELPER_FAIL")
		quit(1)
		return
	print("STUCK_HELPER_OK")
	quit(0)


func _levels() -> void:
	_check("auto + tutorial → full", H.effective_level("", false) == "full")
	_check("auto + done → minimal", H.effective_level("", true) == "minimal")
	_check("chosen off wins in tutorial", H.effective_level("off", false) == "off")
	_check("chosen full after tutorial", H.effective_level("full", true) == "full")
	_check("next from auto → full", H.next_level("") == "full")
	_check("next full → minimal", H.next_level("full") == "minimal")
	_check("next minimal → off", H.next_level("minimal") == "off")
	_check("next off → full", H.next_level("off") == "full")
	_check("label has no tier", H.level_label("full").to_lower().find("tier") < 0)


func _thresholds() -> void:
	_check("full pulse 15", is_equal_approx(float(H.thresholds("full").pulse), 15.0))
	_check("full hint 28", is_equal_approx(float(H.thresholds("full").hint), 28.0))
	_check("minimal slower than full", float(H.thresholds("minimal").pulse) > float(H.thresholds("full").pulse))
	_check("off never pulses", H.due_stage(9999.0, "off") == "")
	_check("full at 15 → pulse", H.due_stage(15.0, "full") == "pulse")
	_check("full at 28 → lamp", H.due_stage(28.0, "full") == "lamp")
	_check("full at 14 → quiet", H.due_stage(14.0, "full") == "")
	_check("minimal at 15 still quiet", H.due_stage(15.0, "minimal") == "")


func _base_fight(over: Dictionary = {}) -> Dictionary:
	var s := {
		"scene": "fight",
		"help_level": "full",
		"in_tutorial": false,
		"animating": false,
		"phase": "fighting",
		"await_first_spin": false,
		"hp": 4,
		"hp_max": 10,
		"blk": 0,
		"moves_left": 0,
		"blocked": false,
		"moved": false,
		"undone": false,
		"hovered": false,
		"facing": {"id": "mouse", "name": "Mouse", "hp": 2, "atk": 1, "immune_attacks": false, "alive": true},
		"incoming": 1,
		"hand": [],
	}
	for k in over.keys():
		s[k] = over[k]
	return s


func _scenario_full_block() -> void:
	var snap := _base_fight({
		"hp": 2,
		"incoming": 4,
		"facing": {"id": "dragon", "name": "Dragon", "hp": 6, "atk": 4, "immune_attacks": false, "alive": true},
		"hand": [{"id": "shield", "name": "Shield", "kind": "blk", "n": 4, "playable": true, "card_color": "blk"}],
	})
	var h: Dictionary = H.hint(snap)
	_check("full_block id", str(h.get("id", "")) == H.SC_FULL_BLOCK)
	_check("full_block names Shield", str(h.get("text", "")).find("Shield") >= 0)
	_check("full_block names Dragon", str(h.get("text", "")).find("Dragon") >= 0)
	_check("full_block no tier", str(h.get("text", "")).to_lower().find("tier") < 0)
	## Too little Block → no hint.
	snap.hand = [{"id": "rust", "name": "Rust", "kind": "blk", "n": 2, "playable": true, "card_color": "blk"}]
	_check("full_block negative under-block", H.hint(snap).is_empty())


func _scenario_lethal_move() -> void:
	var snap := _base_fight({
		"hp": 2,
		"incoming": 6,
		"moves_left": 2,
		"facing": {"id": "dragon", "name": "Dragon", "hp": 6, "atk": 6, "immune_attacks": false, "alive": true},
		"hand": [],
	})
	var h: Dictionary = H.hint(snap)
	_check("lethal_move id", str(h.get("id", "")) == H.SC_LETHAL_MOVE)
	_check("lethal_move says 2", str(h.get("text", "")).find("2") >= 0)
	snap.moves_left = 0
	_check("lethal_move negative no moves", H.hint(snap).is_empty() or str(H.hint(snap).get("id", "")) != H.SC_LETHAL_MOVE)
	snap.moves_left = 2
	snap.hp = 10
	snap.incoming = 1
	_check("lethal_move negative not lethal", str(H.hint(snap).get("id", "")) != H.SC_LETHAL_MOVE)


func _scenario_oneshot() -> void:
	var snap := _base_fight({
		"hp": 8,
		"incoming": 1,
		"facing": {"id": "mouse", "name": "Mouse", "hp": 2, "atk": 1, "immune_attacks": false, "alive": true},
		"hand": [{"id": "sai", "name": "Sai", "kind": "atk", "n": 2, "playable": true, "card_color": "atk"}],
	})
	var h: Dictionary = H.hint(snap)
	_check("oneshot id", str(h.get("id", "")) == H.SC_ONESHOT)
	_check("oneshot names Sai", str(h.get("text", "")).find("Sai") >= 0)
	## Boot vs low-HP facing.
	snap.hand = [{"id": "da_boot", "name": "The Boot", "kind": "defeat_hp", "playable": true}]
	snap.facing = {"id": "mouse", "name": "Mouse", "hp": 2, "atk": 1, "immune_attacks": false, "alive": true}
	snap.hp = 4
	h = H.hint(snap)
	_check("oneshot boot", str(h.get("id", "")) == H.SC_ONESHOT)
	## Attack too small.
	snap.hand = [{"id": "dagger", "name": "Dagger", "kind": "atk", "n": 1, "playable": true, "card_color": "atk"}]
	snap.facing = {"id": "dragon", "name": "Dragon", "hp": 6, "atk": 1, "immune_attacks": false, "alive": true}
	_check("oneshot negative weak atk", str(H.hint(snap).get("id", "")) != H.SC_ONESHOT)


func _scenario_evasive() -> void:
	var snap := _base_fight({
		"facing": {"id": "goblin", "name": "Goblin", "hp": 4, "atk": 2, "immune_attacks": true, "alive": true},
		"incoming": 2,
		"hand": [{"id": "sai", "name": "Sai", "kind": "atk", "n": 2, "playable": true, "card_color": "atk"}],
	})
	var h: Dictionary = H.hint(snap)
	_check("evasive id", str(h.get("id", "")) == H.SC_EVASIVE)
	_check("evasive names Goblin", str(h.get("text", "")).find("Goblin") >= 0)
	_check("evasive says Attacks", str(h.get("text", "")).find("Attack") >= 0)
	## Hand already has Block → not the evasive lean.
	snap.hand = [
		{"id": "sai", "name": "Sai", "kind": "atk", "n": 2, "playable": true, "card_color": "atk"},
		{"id": "shield", "name": "Shield", "kind": "blk", "n": 4, "playable": true, "card_color": "blk"},
	]
	## Full-block wins first when Block covers — that's fine; evasive must not fire alone.
	snap.incoming = 1
	h = H.hint(snap)
	_check("evasive yields to better hint when Block covers", str(h.get("id", "")) != H.SC_EVASIVE or str(h.get("id", "")) == H.SC_FULL_BLOCK)


func _scenario_flee_heal() -> void:
	var snap := _base_fight({
		"hp": 2,
		"hp_max": 10,
		"incoming": 1,
		"facing": {"id": "mouse", "name": "Mouse", "hp": 2, "atk": 1, "immune_attacks": false, "alive": true},
		"hand": [{"id": "fairy_in_a_bottle", "name": "Fairy in a Bottle", "kind": "heal", "n": 2, "playable": true}],
	})
	var h: Dictionary = H.hint(snap)
	_check("flee_heal id", str(h.get("id", "")) == H.SC_FLEE_HEAL)
	_check("flee_heal shows HP", str(h.get("text", "")).find("2") >= 0)
	_check("flee_heal names Fairy", str(h.get("text", "")).find("Fairy") >= 0)
	## Full HP → no flee/heal hint.
	snap.hp = 10
	snap.incoming = 0
	_check("flee_heal negative full hp", str(H.hint(snap).get("id", "")) != H.SC_FLEE_HEAL)


func _scenario_rest() -> void:
	var h: Dictionary = H.hint({"scene": "rest", "help_level": "full", "in_tutorial": false, "animating": false})
	_check("rest id", str(h.get("id", "")) == H.SC_REST)
	_check("rest mentions rope", str(h.get("text", "")).find("rope") >= 0)
	_check("rest mentions portal", str(h.get("text", "")).find("portal") >= 0)


func _scenario_cabin_map() -> void:
	var h: Dictionary = H.hint({"scene": "cabin", "help_level": "full", "in_tutorial": false, "animating": false})
	_check("cabin id", str(h.get("id", "")) == H.SC_CABIN_MAP)
	_check("cabin mentions map", str(h.get("text", "")).find("map") >= 0)
	h = H.hint({"scene": "map", "help_level": "minimal", "in_tutorial": false, "animating": false})
	_check("map scene same hint", str(h.get("id", "")) == H.SC_CABIN_MAP)


func _off_suppresses() -> void:
	var snap := _base_fight({
		"help_level": "off",
		"hp": 1,
		"incoming": 6,
		"moves_left": 3,
		"hand": [{"id": "shield", "name": "Shield", "kind": "blk", "n": 9, "playable": true, "card_color": "blk"}],
	})
	_check("off → no hint", H.hint(snap).is_empty())
	_check("off → no primary", H.primary_action(snap) == "")
	_check("off due_stage empty", H.due_stage(100.0, "off") == "")


func _adaptive_stops() -> void:
	var snap := _base_fight({
		"blocked": true,
		"incoming": 4,
		"facing": {"id": "dragon", "name": "Dragon", "hp": 6, "atk": 4, "immune_attacks": false, "alive": true},
		"hand": [{"id": "shield", "name": "Shield", "kind": "blk", "n": 4, "playable": true, "card_color": "blk"}],
	})
	_check("blocked stops full_block", str(H.hint(snap).get("id", "")) != H.SC_FULL_BLOCK)
	snap = _base_fight({
		"moved": true,
		"hp": 1,
		"incoming": 6,
		"moves_left": 2,
		"facing": {"id": "dragon", "name": "Dragon", "hp": 6, "atk": 6, "immune_attacks": false, "alive": true},
	})
	_check("moved stops lethal_move", str(H.hint(snap).get("id", "")) != H.SC_LETHAL_MOVE)


func _negatives() -> void:
	_check("tutorial suppresses", H.hint(_base_fight({"in_tutorial": true, "hand": [{"id": "shield", "name": "Shield", "kind": "blk", "n": 9, "playable": true}]})).is_empty())
	_check("animating suppresses", H.hint(_base_fight({"animating": true, "scene": "rest"})).is_empty())
	_check("empty fight quiet", H.hint(_base_fight({"hand": [], "incoming": 0, "facing": {}})).is_empty())
	_check("primary spin on ready", H.primary_action(_base_fight({"phase": "ready", "await_first_spin": true})) == "spin")
	_check("primary map in cabin", H.primary_action({"scene": "cabin", "help_level": "full"}) == "map")
	_check("primary rope in rest", H.primary_action({"scene": "rest", "help_level": "full"}) == "rope")


func _copy_keys() -> void:
	## Fallbacks must work even when Jam has not stamped the keys yet.
	for key in [
		"stuck.lamp.prompt", "stuck.hint.full_block", "stuck.hint.lethal_move",
		"stuck.hint.oneshot", "stuck.hint.evasive", "stuck.hint.flee_heal",
		"stuck.hint.rest", "stuck.hint.cabin_map",
		"settings.help_level.full", "settings.help_level.minimal", "settings.help_level.off",
	]:
		var line: String = H.lamp_prompt() if key == "stuck.lamp.prompt" else ""
		if key.begins_with("settings."):
			line = H.level_label(key.get_slice(".", 2))
		elif key == "stuck.lamp.prompt":
			line = H.lamp_prompt()
		else:
			line = COPY.text(key, "fallback")
		_check("copy usable: " + key, line.strip_edges() != "")
		_check("copy no tier: " + key, line.to_lower().find("tier") < 0)
		_check("copy no atk token: " + key, line.find(" ATK") < 0 and line.find("atk") < 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL %s" % label)
