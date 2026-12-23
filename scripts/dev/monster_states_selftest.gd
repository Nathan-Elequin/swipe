extends SceneTree
## Monster state lines: every state a seat can show has a hover line, and the
## lines come from the player copy.
## Run: godot --headless --path . --script res://scripts/dev/monster_states_selftest.gd
## Expect MONSTER_STATES_OK.

const S := preload("res://scripts/monster_states.gd")
const COPY := preload("res://scripts/player_copy.gd")

var failed := false


func _init() -> void:
	for k in S.ORDER:
		_check("copy line for %s" % k, COPY.has_key(S.copy_key(k)) and S.line(k) != "")
	_check("copy line for shrouded", COPY.has_key(S.copy_key("shrouded")) and S.line("shrouded") != "")
	_check("plain monster has no state", _k({"kind": "monster", "card_id": "golem"}) == "")
	_check("empty seat has no state", _k({"kind": "empty", "silenced": true}) == "")
	_check("silenced from the seat", _k({"card_id": "golem", "silenced": true}) == "silenced")
	_check("silenced from main's table", _k({"card_id": "golem"}, {"silenced": true}) == "silenced")
	_check("Nope'd shows when not Silenced", _k({"card_id": "golem"}, {"noped": true}) == "noped")
	_check("Silenced wins over Nope'd", _k({"card_id": "golem"}, {"silenced": true, "noped": true}) == "silenced")
	_check("kissed", _k({"card_id": "ogre", "kiss_lifelink": true}) == "kissed")
	_check("a kissed Wraith is just a Wraith", _k({"card_id": "wraith", "kiss_lifelink": true}) == "")
	_check("Commander fled once", _k({"card_id": "commander", "fled_once": true}) == "fled_once")
	_check("Blood Diamond immune", _k({"card_id": "blood_diamond", "immune_badge": true}) == "immune")
	## Wave 1: Berserker no longer adds a "Fired up" line.
	_check("Berserker fired up says nothing extra", _k({"card_id": "berserker", "rage_fire": true}) == "")
	_check("beside a Commander", _k({"card_id": "golem", "cmd_buff": true}) == "commanded")
	_check("plate order", _k({"card_id": "berserker", "rage_fire": true, "cmd_buff": true, "kiss_lifelink": true}, {"noped": true}) == "noped,kissed,commanded")
	_check("lines match keys", S.lines_for({"card_id": "golem", "cmd_buff": true}).size() == 1)
	print("MONSTER_STATES_FAIL" if failed else "MONSTER_STATES_OK")
	quit(1 if failed else 0)


func _k(s: Dictionary, facts: Dictionary = {}) -> String:
	return ",".join(PackedStringArray(S.keys_for(s, facts)))


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
