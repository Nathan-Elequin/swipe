extends SceneTree
## "This will kill you. Do it anyway?": which clicks surely end the run.
## Run: godot --headless --path . --script res://scripts/dev/death_ask_selftest.gd
## Expect DEATH_ASK_OK.

const D := preload("res://scripts/death_ask.gd")
const COPY := preload("res://scripts/player_copy.gd")

var failed := false


func _init() -> void:
	## What items cost.
	_check("Arrow Head costs 2", D.item_hp_cost("atk", "arrow_head", {}) == 2)
	_check("Rust costs 1", D.item_hp_cost("blk", "rust", {}) == 1)
	_check("Energy Drink costs 1", D.item_hp_cost("player_flee_keep", "energy_drink", {}) == 1)
	_check("Exhaustion costs 2", D.item_hp_cost("exhaustion", "exhaustion", {}) == 2)
	_check("Blood Pact costs its n", D.item_hp_cost("blood_pact", "blood_pact", {"n": 3}) == 3)
	_check("Ofuda costs its bleed", D.item_hp_cost("atk_both_neighbors", "ofuda", {"bleed": 1}) == 1)
	_check("Scary Mask costs 1 only when Take would kill", D.item_hp_cost("scary_mask", "scary_mask", {}, true) == 1 and D.item_hp_cost("scary_mask", "scary_mask", {}, false) == 0)
	_check("a plain Attack item costs nothing", D.item_hp_cost("atk", "dagger", {"n": 3}) == 0)
	## When it kills.
	_check("2 HP cost at 2 HP kills", D.kills(2, 2))
	_check("2 HP cost at 3 HP does not", not D.kills(2, 3))
	_check("no cost never kills", not D.kills(0, 1))
	_check("Take 3 at 3 HP kills", D.take_kills(3, 3))
	_check("Take 2 at 3 HP does not", not D.take_kills(2, 3))
	_check("Take 0 never kills", not D.take_kills(0, 1))
	## The words exist.
	for key in ["death_ask.title", "death_ask.item", "death_ask.take", "death_ask.go", "death_ask.back", "death_ask.foot", "settings.death_ask.on", "settings.death_ask.off"]:
		_check("copy %s" % key, COPY.has_key(key) and COPY.text(key) != "")
	if failed:
		print("DEATH_ASK_FAIL")
		quit(1)
		return
	print("DEATH_ASK_OK")
	quit(0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL %s" % label)
