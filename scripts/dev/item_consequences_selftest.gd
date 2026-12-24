extends SceneTree
## What an item use sets off: the cost to you, then each monster's answer, in order,
## and whether the list ends with you at 0 HP.
## Run: godot --headless --path . --script res://scripts/dev/item_consequences_selftest.gd
## Expect ITEM_CONSEQUENCES_OK.

const R := preload("res://scripts/item_consequences.gd")

var failed := false


func _init() -> void:
	## --- What the item costs you. ---
	var r: Dictionary = R.list(_snap({"hp": 2, "item": _item("arrow_head", "atk"), "hits": {0: -6}}))
	_check("Arrow Head at 2 HP costs 2 and kills", _kinds(r) == ["cost"] and int(r.facts[0].amount) == 2 and bool(r.facts[0].lethal) and r.verdict == "kills" and int(r.hp) == 0)
	r = R.list(_snap({"hp": 2, "blk": 9, "item": _item("arrow_head", "atk")}))
	_check("Block does not stop Arrow Head's cost", r.verdict == "kills")
	r = R.list(_snap({"hp": 3, "item": _item("arrow_head", "atk")}))
	_check("Arrow Head at 3 HP leaves 1", r.verdict == "" and int(r.hp) == 1)
	r = R.list(_snap({"hp": 2, "potion": true, "item": _item("arrow_head", "atk")}))
	_check("a Healing Potion catches the fall once", _kinds(r) == ["cost", "potion"] and r.verdict == "" and int(r.hp) == 4)
	r = R.list(_snap({"hp": 1, "item": _item("rust", "blk"), "blk_gain": 2}))
	_check("Rust at 1 HP kills", r.verdict == "kills")
	r = R.list(_snap({"hp": 5, "item": _item("exhaustion", "exhaustion")}))
	_check("Exhaustion costs 2", _kinds(r) == ["cost"] and int(r.hp) == 3)
	r = R.list(_snap({"hp": 1, "item": _item("ofuda", "atk_both_neighbors")}))
	_check("Ofuda at 1 HP kills before it attacks", r.verdict == "kills" and _kinds(r) == ["cost"])
	r = R.list(_snap({"hp": 5, "item": _item("napalm", "napalm")}))
	_check("Napalm leaves you at 1", _kinds(r) == ["set_hp"] and int(r.hp) == 1 and r.verdict == "")
	r = R.list(_snap({"hp": 4, "item": _item("sword", "atk"), "hits": {0: -3}}))
	_check("a plain item on a plain wheel lists nothing", r.facts.is_empty() and r.verdict == "" and R.lines(r).is_empty())

	## --- Lucky Nickel: a coin decides. ---
	var coin := {"lo": 2, "hi": 6, "hp": 2}
	r = R.list(_snap({"hp": 3, "item": _item("lucky_nickel", "blk_coin_keep"), "coin": coin}))
	_check("Lucky Nickel is a maybe, hearts show the worse side", _kinds(r) == ["coin"] and bool(r.facts[0].maybe) and int(r.hp) == 1 and r.verdict == "")
	r = R.list(_snap({"hp": 2, "item": _item("lucky_nickel", "blk_coin_keep"), "coin": coin}))
	_check("Lucky Nickel at 2 HP might kill", r.verdict == "may_kill")

	## --- Wrecking Ball's leftover. ---
	r = R.list(_snap({"hp": 2, "blk": 1, "item": _item("wrecking_ball", "atk_wrecking"), "kills": [0], "overkill": 3}))
	_check("Wrecking Ball's leftover 3 through 1 Block kills at 2 HP", _kinds(r) == ["overkill"] and int(r.facts[0].amount) == 2 and r.verdict == "kills")
	r = R.list(_snap({"hp": 2, "blk": 3, "item": _item("wrecking_ball", "atk_wrecking"), "kills": [0], "overkill": 3}))
	_check("Block soaks Wrecking Ball's leftover", int(r.hp) == 2 and int(r.blk) == 0 and r.verdict == "")

	## --- Signpost: you pick who hits you, after the Block. ---
	var two := [_m("bat", 3, 2), _m("ogre", 9, 9, {"take": 9}), _m("rat", 2, 1), _m("imp", 4, 8, {"take": 8})]
	r = R.list(_snap({"hp": 2, "wheel": two, "facing": 0, "item": _item("signpost", "signpost"), "blk_gain": 7, "picks": [1, 3]}))
	_check("Signpost lists each pick with its own damage", _kinds(r) == ["pick", "pick"] and int(r.facts[0].amount) == 2 and int(r.facts[1].amount) == 1 and r.verdict == "may_kill")
	r = R.list(_snap({"hp": 3, "wheel": two, "facing": 0, "item": _item("signpost", "signpost"), "blk_gain": 7, "picks": [3]}))
	_check("one Signpost pick is exact", _kinds(r) == ["pick"] and not bool(r.facts[0].maybe) and int(r.hp) == 2 and int(r.blk) == 0)
	var odd := [_m("bat", 3, 2), _m("shark", 9, 4, {"take": 99})]
	r = R.list(_snap({"wheel": odd, "item": _item("signpost", "signpost"), "blk_gain": 7, "picks": [1]}))
	_check("a pick the simple sum cannot trust shows no number", bool(r.facts[0].get("unsure", false)))

	## --- Goblin Queen answers from anywhere on the wheel. ---
	var court := [_m("bat", 3, 2), _m("goblin_queen", 14, 2), _m("goblin", 1, 3, {"immune": true})]
	r = R.list(_snap({"hp": 6, "wheel": court, "item": _item("sword", "atk"), "hits": {0: -1}}))
	_check("Goblin Queen riots and hits you for her Attack", _kinds(r) == ["riot"] and int(r.facts[0].amount) == 2 and int(r.hp) == 4 and r.facts[0].cause == "goblin_queen")
	r = R.list(_snap({"hp": 2, "wheel": court, "item": _item("sword", "atk")}))
	_check("the Riot kills at 2 HP", r.verdict == "kills" and bool(r.facts[0].lethal))
	r = R.list(_snap({"hp": 2, "blk": 1, "wheel": court, "item": _item("sword", "atk")}))
	_check("Block counts against the Riot", int(r.hp) == 1 and int(r.blk) == 0 and r.verdict == "")
	r = R.list(_snap({"hp": 2, "wheel": court, "item": _item("shield", "blk"), "blk_gain": 3}))
	_check("Block from the item itself counts too", int(r.hp) == 2 and int(r.blk) == 1)
	r = R.list(_snap({"hp": 2, "wheel": court, "item": _item("big_boulder", "atk")}))
	_check("a card that fires by itself starts no Riot", r.facts.is_empty())
	var hushed := [_m("bat", 3, 2), _m("goblin_queen", 14, 2, {"quiet": true})]
	_check("a silenced Queen stays quiet", R.list(_snap({"wheel": hushed, "item": _item("sword", "atk")})).facts.is_empty())
	var frail := [_m("bat", 3, 2), _m("goblin_queen", 2, 2)]
	r = R.list(_snap({"hp": 1, "wheel": frail, "item": _item("sword", "atk")}))
	_check("a Queen who knocks herself out skips you", _kinds(r) == ["riot_self"] and int(r.hp) == 1 and r.verdict == "")
	var dead_queen := [_m("goblin_queen", 3, 2), _m("bat", 3, 2)]
	r = R.list(_snap({"hp": 1, "wheel": dead_queen, "item": _item("sword", "atk"), "kills": [0]}))
	_check("a Queen the item defeats does not riot", r.facts.is_empty())
	var two_queens := [_m("bat", 9, 2), _m("goblin_queen", 14, 2), _m("goblin_queen", 14, 2)]
	r = R.list(_snap({"hp": 4, "wheel": two_queens, "item": _item("sword", "atk")}))
	_check("two Queens riot one after the other", _kinds(r) == ["riot", "riot"] and r.verdict == "kills")

	## --- Harpy, Amalgam, Scaredcrow: only while you face them. ---
	var nest := [_m("harpy", 5, 3), _m("bat", 3, 2)]
	r = R.list(_snap({"hp": 6, "wheel": nest, "item": _item("sword", "atk"), "hits": {0: -2}}))
	_check("Harpy faced hits after the item", _kinds(r) == ["hit"] and int(r.facts[0].amount) == 3 and int(r.facts[0].attack) == 3 and int(r.hp) == 3)
	r = R.list(_snap({"hp": 3, "wheel": nest, "item": _item("sword", "atk")}))
	_check("Harpy kills at 3 HP", r.verdict == "kills")
	r = R.list(_snap({"hp": 3, "wheel": nest, "item": _item("shield", "blk"), "blk_gain": 3}))
	_check("Block from the item stops Harpy", int(r.hp) == 3 and int(r.blk) == 0 and int(r.facts[0].amount) == 0)
	r = R.list(_snap({"hp": 3, "wheel": nest, "item": _item("sword", "atk"), "kills": [0]}))
	_check("a Harpy the item defeats does not hit", r.facts.is_empty())
	r = R.list(_snap({"hp": 3, "wheel": nest, "facing": 1, "item": _item("sword", "atk")}))
	_check("Harpy does nothing from the side", r.facts.is_empty())
	r = R.list(_snap({"hp": 5, "wheel": nest, "item": _item("arrow_head", "atk"), "hits": {0: -4}}))
	_check("cost first, then Harpy: 5 HP ends at 0", _kinds(r) == ["cost", "hit"] and r.verdict == "kills" and not bool(r.facts[0].lethal) and bool(r.facts[1].lethal))
	var both := [_m("harpy", 5, 3), _m("goblin_queen", 14, 2)]
	r = R.list(_snap({"hp": 6, "wheel": both, "item": _item("sword", "atk")}))
	_check("the Riot comes before Harpy", _kinds(r) == ["riot", "hit"] and int(r.hp) == 1)
	var weak_harpy := [_m("harpy", 2, 3), _m("goblin_queen", 14, 2)]
	r = R.list(_snap({"hp": 6, "wheel": weak_harpy, "item": _item("shield", "blk")}))
	_check("a Harpy the Riot turns into a Goblin does not hit", _kinds(r) == ["riot"])
	var lab := [_m("amalgam", 6, 5), _m("bat", 3, 2)]
	r = R.list(_snap({"wheel": lab, "item": _item("sword", "atk"), "hits": {0: -2}}))
	_check("Amalgam doubles what is left", _kinds(r) == ["double"] and int(r.facts[0].hp) == 8 and int(r.facts[0].attack) == 10 and r.facts[0].target == "monster")
	var field := [_m("scaredcrow", 6, 4), _m("bat", 3, 2)]
	r = R.list(_snap({"wheel": field, "item": _item("sword", "atk")}))
	_check("Scaredcrow gains 2 Attack and flees", _kinds(r) == ["flee"] and int(r.facts[0].attack) == 6)

	## --- Lifelink sets your HP when the monster is defeated. ---
	var crypt := [_m("wraith", 2, 4, {"lifelink": true}), _m("bat", 3, 2)]
	r = R.list(_snap({"hp": 6, "wheel": crypt, "item": _item("sword", "atk"), "kills": [0]}))
	_check("defeating Wraith drops you to its HP", _kinds(r) == ["lifelink"] and int(r.hp) == 2 and r.verdict == "")
	r = R.list(_snap({"hp": 6, "wheel": crypt, "item": _item("arrow_head", "atk"), "kills": [0]}))
	_check("Arrow Head on Wraith: set to 2, then lose 2", _kinds(r) == ["lifelink", "cost"] and r.verdict == "kills")
	r = R.list(_snap({"hp": 2, "wheel": crypt, "item": _item("sword", "atk"), "kills": [0]}))
	_check("Lifelink to the HP you already have is nothing", r.facts.is_empty())

	## --- Glass Cannon and Hired Hand. ---
	r = R.list(_snap({"hp": 6, "wheel": nest, "glass": 1, "item": _item("sword", "atk")}))
	_check("losing HP splits a Glass Cannon in hand", _kinds(r) == ["hit", "glass"])
	r = R.list(_snap({"hp": 6, "blk": 5, "wheel": nest, "glass": 1, "item": _item("sword", "atk")}))
	_check("a blocked hit leaves the Glass Cannon whole", _kinds(r) == ["hit"])
	var hire := [_m("hired_hand", 4, 3), _m("bat", 3, 2)]
	r = R.list(_snap({"hp": 1, "wheel": hire, "bribe": true, "item": _item("arrow_head", "atk")}))
	_check("an item handed to Hired Hand is not used", _kinds(r) == ["bribe"] and int(r.hp) == 1)

	## --- The lines the player reads. ---
	var text: Array = R.lines(R.list(_snap({"hp": 2, "item": _item("arrow_head", "atk")})))
	_check("Arrow Head at 2 HP reads as two lines, the last one red", text.size() == 2 and not bool(text[0].red) and bool(text[1].red))
	_check("the cost line carries its number", str(text[0].text).contains("2") and not str(text[0].text).contains("{"))
	_check("the red line is written", str(text[1].text).length() > 4)
	var every: Array = []
	every.append(_snap({"hp": 6, "wheel": both, "item": _item("sword", "atk")}))
	every.append(_snap({"hp": 6, "blk": 1, "wheel": both, "item": _item("sword", "atk")}))
	every.append(_snap({"hp": 6, "blk": 9, "wheel": both, "item": _item("sword", "atk")}))
	every.append(_snap({"hp": 6, "blk": 1, "wheel": nest, "item": _item("sword", "atk")}))
	every.append(_snap({"hp": 3, "wheel": both, "item": _item("lucky_nickel", "blk_coin_keep"), "coin": coin}))
	every.append(_snap({"hp": 2, "wheel": two, "item": _item("signpost", "signpost"), "blk_gain": 7, "picks": [1, 3]}))
	every.append(_snap({"hp": 6, "wheel": two, "item": _item("signpost", "signpost"), "blk_gain": 9, "picks": [3]}))
	every.append(_snap({"wheel": odd, "item": _item("signpost", "signpost"), "blk_gain": 7, "picks": [1]}))
	every.append(_snap({"hp": 6, "wheel": crypt, "item": _item("wrecking_ball", "atk_wrecking"), "kills": [0], "overkill": 3}))
	every.append(_snap({"hp": 6, "blk": 1, "item": _item("wrecking_ball", "atk_wrecking"), "kills": [0], "overkill": 3}))
	every.append(_snap({"hp": 6, "blk": 5, "item": _item("wrecking_ball", "atk_wrecking"), "kills": [0], "overkill": 3}))
	every.append(_snap({"hp": 2, "potion": true, "glass": 1, "wheel": lab, "item": _item("arrow_head", "atk")}))
	every.append(_snap({"hp": 6, "wheel": field, "item": _item("napalm", "napalm")}))
	every.append(_snap({"hp": 6, "wheel": frail, "item": _item("sword", "atk")}))
	every.append(_snap({"hp": 6, "wheel": hire, "bribe": true, "item": _item("sword", "atk")}))
	var blank := ""
	var seen := {}
	for sn in every:
		var res: Dictionary = R.list(sn)
		var rows: Array = R.lines(res)
		if rows.size() != res.facts.size() + (1 if res.verdict != "" else 0):
			blank = "a fact with no line"
		for i in rows.size():
			var line: String = str(rows[i].text)
			if line.strip_edges() == "" or line.contains("{") or line.contains("ATK"):
				blank = "bad line for %s" % (str(res.facts[i].kind) if i < res.facts.size() else str(res.verdict))
			seen[line] = true
	_check("every kind of fact has a finished line", blank == "")
	if blank != "":
		print("  ", blank)
	_check("the lines differ from one another", seen.size() >= 20)

	print("ITEM_CONSEQUENCES_FAIL" if failed else "ITEM_CONSEQUENCES_OK")
	quit(1 if failed else 0)


func _snap(over: Dictionary) -> Dictionary:
	var s := {
		"hp": 6,
		"hp_max": 6,
		"blk": 0,
		"facing": 0,
		"wheel": [_m("bat", 3, 2), _m("rat", 2, 1)],
		"item": _item("sword", "atk"),
		"blk_gain": 0,
		"heal_to": -1,
		"hits": {},
		"kills": [],
		"overkill": 0,
		"picks": [],
		"coin": {},
		"bribe": false,
		"potion": false,
		"glass": 0,
	}
	for k in over.keys():
		s[k] = over[k]
	return s


func _m(id: String, hp: int, atk: int, more: Dictionary = {}) -> Dictionary:
	var m := {"id": id, "name": id.capitalize(), "hp": hp, "atk": atk, "quiet": false, "immune": false, "pierce": false, "hits": 1, "take": -1, "lifelink": false}
	for k in more.keys():
		m[k] = more[k]
	return m


func _item(id: String, kind: String) -> Dictionary:
	return {"id": id, "kind": kind, "used": true, "loud": true}


func _kinds(r: Dictionary) -> Array:
	var out: Array = []
	for f in r.facts:
		out.append(str(f.kind))
	return out


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
	print("%s %s" % ["PASS" if ok else "FAIL", label])
