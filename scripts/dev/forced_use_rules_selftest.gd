extends SceneTree
## Oligarch's forced item use never picks an item that would end the run.
## Run: godot --headless --path . --script res://scripts/dev/forced_use_rules_selftest.gd
## Expect FORCED_USE_RULES_OK.

const R := preload("res://scripts/forced_use_rules.gd")

var failed := false


func _init() -> void:
	## --- What a use costs. ---
	_check("plain Attack costs nothing", R.self_hp_cost("sword", "atk", {"n": 3}) == 0)
	_check("Arrow Head costs 2", R.self_hp_cost("arrow_head", "atk", {"n": 6}) == 2)
	_check("Rust costs 1", R.self_hp_cost("rust", "blk", {"n": 2}) == 1)
	_check("Exhaustion costs 2", R.self_hp_cost("exhaustion", "exhaustion", {}) == 2)
	_check("Blood Pact costs its number", R.self_hp_cost("blood_pact", "blood_pact", {"n": 2}) == 2)
	_check("Lucky Nickel's bad side counts", R.self_hp_cost("lucky_nickel", "blk_coin_keep", {"lo": 2, "hi": 6, "hp": 2}) == 2)
	_check("Ofuda costs its bleed", R.self_hp_cost("ofuda", "atk_both_neighbors", {"n": 2, "bleed": 1}) == 1)
	_check("Energy Drink costs 1", R.self_hp_cost("energy_drink", "player_flee_keep", {}) == 1)
	_check("Scary Mask is free when safe", R.self_hp_cost("scary_mask", "scary_mask", {}, {"scary_lethal": false}) == 0)
	_check("Scary Mask costs 1 when facing lethal", R.self_hp_cost("scary_mask", "scary_mask", {}, {"scary_lethal": true}) == 1)
	_check("Echo of Arrow Head costs 2", R.self_hp_cost("echo_bell", "atk", {}, {"arrow_head": true}) == 2)

	## --- When it kills. ---
	_check("cost equal to HP kills", R.would_kill(2, 2, false))
	_check("cost above HP kills", R.would_kill(2, 1, false))
	_check("cost below HP is safe", not R.would_kill(2, 3, false))
	_check("free use is safe at 1 HP", not R.would_kill(0, 1, false))
	_check("Toll at 1 makes every use lethal", R.would_kill(0, 6, true))

	## --- Picking from a hand: only safe items, none if all kill. ---
	var hand := [
		{"uid": 1, "id": "arrow_head", "kind": "atk", "ops": {"n": 6}},
		{"uid": 2, "id": "sword", "kind": "atk", "ops": {"n": 3}},
		{"uid": 3, "id": "exhaustion", "kind": "exhaustion", "ops": {}},
	]
	_check("at 2 HP only the free item is left", _safe(hand, 2, false) == [2])
	_check("at 3 HP all three are fine", _safe(hand, 3, false) == [1, 2, 3])
	var all_bad := [hand[0], hand[2]]
	_check("all lethal: Oligarch picks none", _safe(all_bad, 2, false).is_empty())
	_check("Toll at 1: Oligarch picks none", _safe(hand, 6, true).is_empty())

	if failed:
		print("FORCED_USE_RULES_FAIL")
		quit(1)
		return
	print("FORCED_USE_RULES_OK")
	quit(0)


func _safe(hand: Array, hp: int, toll_at_one: bool) -> Array:
	var out: Array = []
	for row in hand:
		var cost: int = R.self_hp_cost(str(row.id), str(row.kind), row.ops)
		if not R.would_kill(cost, hp, toll_at_one):
			out.append(int(row.uid))
	return out


func _check(what: String, ok: bool) -> void:
	if ok:
		print("  ok  " + what)
	else:
		print("  FAIL " + what)
		failed = true
