extends SceneTree
## One costly way out: when it can be used, what it costs, and what it does.
## Run: godot --headless --path . --script res://scripts/dev/way_out_rules_selftest.gd
## Expect WAY_OUT_RULES_OK.

const R := preload("res://scripts/way_out_rules.gd")
const COACH := preload("res://scripts/run_coach.gd")
const COPY := preload("res://scripts/player_copy.gd")

var failed := false


func _init() -> void:
	COPY.reload()
	## --- Can use. ---
	_check("open with a monster faced, 2 Moves and a deck", R.can_use(_f()))
	_check("open with more Moves than it costs", R.can_use(_f({"moves": 5})))
	_check("closed with nobody faced", R.why_not(_f({"facing": false})) == R.WHY_NOT_FACING)
	_check("closed with 1 Move", R.why_not(_f({"moves": 1})) == R.WHY_MOVES)
	_check("closed with no Moves", R.why_not(_f({"moves": 0})) == R.WHY_MOVES)
	_check("closed with an empty deck", R.why_not(_f({"deck": 0})) == R.WHY_DECK)
	_check("no Moves is said before the empty deck", R.why_not(_f({"moves": 0, "deck": 0})) == R.WHY_MOVES)
	_check("nothing faced is said first", R.why_not({"facing": false, "moves": 0, "deck": 0}) == R.WHY_NOT_FACING)
	_check("missing facts close it", not R.can_use({}))

	## --- Cost. ---
	_check("it costs 2 Moves", R.COST == 2)
	_check("4 Moves leave 2", R.moves_after(4) == 2)
	_check("2 Moves leave none", R.moves_after(2) == 0)
	_check("Moves never go below none", R.moves_after(1) == 0)

	## --- Result. ---
	var deck: Array = ["rat", {"id": "ogre", "hp": 3}, "bat"]
	var sent := {"id": "dragon", "hp": 7, "hp_max": 9, "atk": 5, "poison": 1}
	var out: Dictionary = R.result(_f({"moves": 3, "deck": deck.size()}), deck, sent)
	_check("a legal use is ok", bool(out.get("ok", false)))
	_check("3 Moves leave 1", int(out.get("moves", -1)) == 1)
	var after: Array = out.get("deck", [])
	_check("the deck grows by one", after.size() == deck.size() + 1)
	_check("the monster is at the bottom", after.size() == 4 and typeof(after[3]) == TYPE_DICTIONARY and str(after[3].get("id", "")) == "dragon")
	_check("it keeps its wounds", after.size() == 4 and int(after[3].get("hp", 0)) == 7 and int(after[3].get("poison", 0)) == 1)
	_check("the cards above keep their order", after.size() == 4 and str(after[0]) == "rat" and str(after[2]) == "bat")
	_check("the deck handed in is untouched", deck.size() == 3)
	_check("it is not a Defeat, pays no loot and takes no hit", not bool(out.get("defeated", true)) and not bool(out.get("loot", true)) and not bool(out.get("attacks", true)))
	var shut: Dictionary = R.result(_f({"moves": 1}), deck, sent)
	_check("a closed use changes nothing", not bool(shut.get("ok", true)) and str(shut.get("why", "")) == R.WHY_MOVES and not shut.has("deck"))

	## --- Hover lines. ---
	_check("the open line", R.tip_key(R.OK) == "combat.way_out_tip")
	_check("the no-Moves line", R.tip_key(R.WHY_MOVES) == "combat.way_out_no_moves")
	_check("the empty-deck line", R.tip_key(R.WHY_DECK) == "combat.way_out_no_deck")
	_check("nobody faced reads the plain line", R.tip_key(R.WHY_NOT_FACING) == "combat.way_out_tip")
	for key in ["combat.way_out", "combat.way_out_tip", "combat.way_out_no_moves", "combat.way_out_no_deck", "rules.way_out", "nib.coach.way_out"]:
		var line: String = COPY.text(key, "")
		_check("the copy file has " + key, line.length() > 8)
		_check("no long dash in " + key, line.find("—") < 0)
	_check("the button names its price", COPY.text("combat.way_out", "").find(str(R.COST)) >= 0)

	## --- Nib's lesson. ---
	_check("lesson when the hit would end the run", R.lesson_due(_f({"hit": 6, "hp": 6})))
	_check("lesson when the hit is bigger than HP", R.lesson_due(_f({"hit": 9, "hp": 2})))
	_check("no lesson when the hit leaves 1 HP", not R.lesson_due(_f({"hit": 5, "hp": 6})))
	_check("no lesson when Block soaks it all", not R.lesson_due(_f({"hit": 0, "hp": 1})))
	_check("no lesson twice", not R.lesson_due(_f({"hit": 6, "hp": 6, "said": true})))
	_check("no lesson with 1 Move", not R.lesson_due(_f({"hit": 6, "hp": 6, "moves": 1})))
	_check("no lesson with an empty deck", not R.lesson_due(_f({"hit": 6, "hp": 6, "deck": 0})))
	_check("Nib has the line", COACH.keys("way_out").size() == 1 and str(COACH.keys("way_out")[0]) == "nib.coach.way_out" and COACH.target("nib.coach.way_out") == "way_out")
	_check("the run coach never picks it by itself", COACH.due({"said": {}, "tutorial_done": true, "spins": 40, "hovered": true, "blocked": true, "moved": true, "undone": true, "moves_left": 4}) == "")

	print("WAY_OUT_RULES_FAIL" if failed else "WAY_OUT_RULES_OK")
	quit(1 if failed else 0)


func _f(over: Dictionary = {}) -> Dictionary:
	var f := {"facing": true, "moves": 2, "deck": 3}
	for k in over.keys():
		f[k] = over[k]
	return f


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
	print("%s %s" % ["PASS" if ok else "FAIL", label])
