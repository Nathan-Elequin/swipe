extends SceneTree
## What ended a run, as the playtest board is told it (scripts/run_end_cause.gd).
## Run: godot --headless --path . --script res://scripts/dev/run_end_cause_selftest.gd
## Expect RUN_END_CAUSE_OK.

const R := preload("res://scripts/run_end_cause.gd")

var failed := false


func _init() -> void:
	_check("the monster faced is the killer by default",
		R.describe("", "goblin") == {"cause": "monster", "killer": "goblin", "fight": "goblin"})
	_check("no monster and no cause is unknown", R.describe("", "").cause == "unknown")
	_check("poison names no killer but keeps the fight",
		R.describe("poison", "dragon") == {"cause": "poison", "killer": "", "fight": "dragon"})
	_check("an item's cost names the item",
		R.describe("item:blood_pact", "goblin") == {"cause": "item_cost", "killer": "blood_pact", "fight": "goblin"})
	_check("a Curse is told apart from an item cost", R.describe("item:toll", "goblin", true).cause == "curse")
	_check("a named monster beats the one faced",
		R.describe("monster:wraith", "goblin") == {"cause": "monster", "killer": "wraith", "fight": "goblin"})
	_check("a blank monster name falls back to the one faced", R.describe("monster:", "goblin").killer == "goblin")
	_check("plain bleed", R.describe("bleed", "").cause == "bleed")
	_check("a blank item name is plain bleed", R.describe("item:", "goblin").cause == "bleed")
	_check("anything else is unknown", R.describe("lightning", "goblin").cause == "unknown")
	for c in ["", "poison", "item:x", "monster:y", "bleed", "zzz"]:
		_check("cause word is one the board knows: %s" % c, R.CAUSES.has(str(R.describe(c, "goblin").cause)))
	_check("item_of reads the item", R.item_of("item:toll") == "toll" and R.item_of("poison") == "")
	var closed: Dictionary = R.closed_props({"active": true, "biome_index": 2, "endless": false})
	_check("a closed tab is sent as closed, at boot, with its area",
		closed.outcome == "closed" and closed.at_boot == true and closed.area == 2 and closed.endless == false)
	_check("an old save with no fields still gives a record", R.closed_props({}).area == 0)
	print("RUN_END_CAUSE_FAIL" if failed else "RUN_END_CAUSE_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
	print("%s %s" % ["PASS" if ok else "FAIL", label])
