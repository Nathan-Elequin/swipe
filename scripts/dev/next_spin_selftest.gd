extends SceneTree
## What the next Spin does for certain: the HP it takes, whether it would finish the
## player, what it hands them, and the one line the strip shows. Also that the Spin
## hover still marks the same six threats now that it reads the same facts.
## Run: godot --headless --path . --script res://scripts/dev/next_spin_selftest.gd
## Expect NEXT_SPIN_OK.

const R := preload("res://scripts/next_spin.gd")
const HOVER := preload("res://scripts/fx/hover_telegraph.gd")
const COPY := preload("res://scripts/player_copy.gd")

const NAMES := {"cursed_scroll": "Cursed Scroll", "spider_egg": "Spider Egg", "oligarch": "Oligarch"}

var failed := false


func _init() -> void:
	COPY.reload()

	## --- Nothing to say. ---
	var calm: Dictionary = R.facts([_mon("cleric"), _mon("lurker")], [_it("boomerang", 1), _it("hex", 2)], 0, 3, 6, 6)
	_check("a quiet wheel has no news", not R.has_news(calm) and R.line(calm, _name) == "")
	_check("a quiet wheel is not lethal", not bool(calm.lethal) and int(calm.hp_after) == 6)

	## --- HP taken: Poison first, then 1 for each Cursed Scroll. ---
	var f: Dictionary = R.facts([_mon("goblin")], [_it("cursed_scroll", 1)], 2, 0, 6, 6)
	_check("Poison 2 and one Scroll take 3", int(f.poison) == 2 and int(f.hp_loss) == 3 and int(f.hp_after) == 3 and not bool(f.lethal))
	_check("the line names both and adds them up", R.line(f, _name) == "Next Spin: Poison 2, Cursed Scroll 1. That is 3 HP.")
	var two: Dictionary = R.facts([_mon("goblin")], [_it("cursed_scroll", 1), _it("cursed_scroll", 2), _it("cursed_scroll", 3, true)], 0, 0, 6, 6)
	_check("a spent Scroll takes nothing", int(two.hp_loss) == 2 and (two.scroll_uids as Array) == [1, 2])

	## --- Lethal. ---
	var dead: Dictionary = R.facts([_mon("goblin")], [_it("cursed_scroll", 1)], 2, 0, 3, 6)
	_check("3 HP, Poison 2 and a Scroll: finished", bool(dead.lethal) and int(dead.hp_after) == 0)
	_check("the lethal line says so", R.line(dead, _name) == "Next Spin: Poison 2, Cursed Scroll 1. That is all your HP.")
	_check("one HP to spare is not lethal", not bool(R.facts([], [_it("cursed_scroll", 1)], 2, 0, 4, 6).lethal))
	_check("Poison alone can finish you", bool(R.facts([], [], 5, 0, 5, 6).lethal))
	_check("the last HP and one Scroll", bool(R.facts([], [_it("cursed_scroll", 1)], 0, 0, 1, 6).lethal))
	_check("with no HP given, never lethal", not bool(R.facts([], [_it("cursed_scroll", 1)], 9, 0).lethal))

	## --- The potion saves you; Pacemaker gives 1 back after a hit of exactly 2. ---
	var saved: Dictionary = R.facts([], [_it("cursed_scroll", 1), _it("healing_potion", 2)], 2, 0, 2, 6)
	_check("the potion catches the Poison, then the Scroll bites", not bool(saved.lethal) and int(saved.hp_after) == 3)
	_check("a spent potion saves nobody", bool(R.facts([], [_it("healing_potion", 2, true)], 2, 0, 2, 6).lethal))
	_check("one potion, two deaths", bool(R.facts([], [_it("cursed_scroll", 1), _it("cursed_scroll", 3), _it("cursed_scroll", 4), _it("cursed_scroll", 5), _it("healing_potion", 2)], 1, 0, 1, 6).lethal))
	var paced: Dictionary = R.facts([], [_it("cursed_scroll", 1), _it("pacemaker", 2)], 2, 0, 3, 6)
	_check("Pacemaker keeps you up", not bool(paced.lethal) and int(paced.hp_after) == 1)
	_check("Pacemaker is no save from a killing 2", bool(R.facts([], [_it("pacemaker", 2)], 2, 0, 2, 6).lethal))
	_check("Pacemaker ignores a hit of 3", bool(R.facts([], [_it("cursed_scroll", 1), _it("pacemaker", 2)], 3, 0, 4, 6).lethal))

	## --- What the wheel hands you. ---
	var wheel: Array = [_mon("speed_demon"), _mon("plague_doctor"), _mon("spider_queen"), _mon("spider_queen"), _mon("oligarch"), _mon("collector")]
	var g: Dictionary = R.facts(wheel, [_it("dagger", 1)], 0, 3, 6, 6)
	_check("Speed Demon turns 3 Moves into Poison, Plague Doctor adds 1", int(g.poison_gain) == 4)
	_check("two Queens, two Eggs", int(g.eggs) == 2)
	_check("Oligarch petrifies lower-rarity items", bool(g.forced))
	_check("none of it costs HP on this Spin", int(g.hp_loss) == 0 and not bool(g.lethal))
	_check("the line lists what you are handed", R.line(g, _name) == "Next Spin: +4 Poison, +2 Spider Egg, Oligarch petrifies lower-rarity items.")
	var both: Dictionary = R.facts([_mon("spider_queen")], [], 1, 0, 6, 6)
	_check("HP first, then the rest", R.line(both, _name) == "Next Spin: Poison 1. That is 1 HP. Then +1 Spider Egg.")
	_check("two Speed Demons: 2 Moves, then 4", int(R.facts([_mon("speed_demon"), _mon("speed_demon")], [], 0, 2, 6, 6).poison_gain) == 6)
	_check("no Moves, no Poison from Speed Demon", int(R.facts([_mon("speed_demon")], [], 0, 0, 6, 6).poison_gain) == 0)
	_check("Oligarch with an empty hand warns nothing", not bool(R.facts([_mon("oligarch")], [], 0, 0, 6, 6).forced))
	_check("Oligarch with any item still warns", bool(R.facts([_mon("oligarch")], [_it("tithe_lantern", 1)], 0, 0, 6, 6).forced))

	## --- Silenced or beaten monsters do nothing. ---
	var hush: Array = [_mon("spider_queen", {"silenced": true}), _mon("plague_doctor", {"hp": 0}), _mon("oligarch", {"kiss_lifelink": true}), _mon("speed_demon", {"quiet_bell": true})]
	var q: Dictionary = R.facts(hush, [_it("dagger", 1)], 0, 3, 6, 6)
	_check("silenced and beaten monsters are left out", (q.seats as Dictionary).is_empty() and not R.has_news(q))
	_check("which monster the wheel lands on is not certain", not R.has_news(R.facts([_mon("collector"), _mon("poison_frog"), _mon("glass_asp"), _mon("quicksand_crab")], [_it("dagger", 1)], 0, 3, 6, 6)))

	## --- The Spin hover reads the same facts and still marks the same things. ---
	var threat: Dictionary = HOVER.spin_threat_ids(wheel, [_it("cursed_scroll", 7)], 2, 3)
	var kinds: Dictionary = threat.get("kinds", {})
	var all_six := true
	for id in ["speed_demon", "plague_doctor", "spider_queen", "oligarch", "collector", "cursed_scroll", "player_poison"]:
		all_six = all_six and kinds.has(id)
	_check("hover: six threats and your own Poison", all_six)
	_check("hover: seats in wheel order", (threat.get("seats", []) as Array) == [0, 1, 2, 3, 4, 5])
	_check("hover: the Scroll is marked in hand", (kinds.get("cursed_scroll", {}).get("hand_uids", []) as Array) == [7])
	_check("hover: Speed Demon shows the Moves", str(kinds.get("speed_demon", {}).get("label", "")) == "+3 Pois")
	_check("hover: a quiet wheel marks nothing", (HOVER.spin_threat_ids(hush, [], 0, 3).get("kinds", {}) as Dictionary).is_empty())

	## --- Words come from the copy file; the game holds the wheel in the right place. ---
	var copy_ok := true
	for key in ["lead", "poison", "item", "total", "total_last", "then", "gain_poison", "gain_item", "forced", "hold"]:
		copy_ok = copy_ok and COPY.has_key("next_spin." + key)
	_check("every line is in the copy file", copy_ok)
	var main_src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	var auto_i: int = main_src.find("func _maybe_auto_spin()")
	var hold_i: int = main_src.find("if _next_spin_hold():", auto_i)
	var go_i: int = main_src.find("await _on_spin()", auto_i)
	_check("the automatic Spin asks before it goes", auto_i >= 0 and hold_i > auto_i and hold_i < go_i)
	var fn_i: int = main_src.find("func _next_spin_hold()")
	var fn: String = main_src.substr(fn_i, main_src.find("\nfunc ", fn_i + 8) - fn_i) if fn_i >= 0 else ""
	_check("a held wheel shows Spin again, the same way a new dungeon does", fn.find("_await_first_spin = true") >= 0 and fn.find("_sync_buttons()") >= 0)
	_check("a run with no screen is never held", fn.find("headless") >= 0)

	print("NEXT_SPIN_FAIL" if failed else "NEXT_SPIN_OK")
	quit(1 if failed else 0)


func _name(card_id: String) -> String:
	return str(NAMES.get(card_id, card_id))


func _mon(card_id: String, extra: Dictionary = {}) -> Dictionary:
	var m := {"kind": "monster", "card_id": card_id, "hp": 3, "atk": 1}
	m.merge(extra, true)
	return m


func _it(card_id: String, uid: int, spent: bool = false) -> Dictionary:
	return {"card_id": card_id, "uid": uid, "spent": spent}


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
	print("%s %s" % ["PASS" if ok else "FAIL", label])
