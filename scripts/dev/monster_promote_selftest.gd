extends SceneTree
## Promoting dealt monsters a rank (Endless gets harder each loop): lowest ranks first,
## one step each, never a Boss, no repeats while there is a choice, and the Endless caps.
## Also the save side: the loop is recorded beside the depth, and old saves still load.
## Run: godot --headless --path . --script res://scripts/dev/monster_promote_selftest.gd
## Expect MONSTER_PROMOTE_OK.

const P := preload("res://scripts/monster_promote.gd")
const Shell := preload("res://scripts/campaign_shell.gd")

var failed := false


func _init() -> void:
	var pool := _pool(12, 10, 8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20

	## --- Loops. ---
	_check("dungeons 1-5 are loop 1", P.loop_of(1) == 1 and P.loop_of(5) == 1)
	_check("dungeons 6-10 are loop 2", P.loop_of(6) == 2 and P.loop_of(10) == 2)
	_check("dungeon 11 is loop 3", P.loop_of(11) == 3)
	_check("loop 1 promotes nobody, loop 3 promotes 2", P.endless_count(4) == 0 and P.endless_count(12) == 2)

	## --- One promotion: a Minion becomes an Elite, everyone else stays put. ---
	var dealt: Array = ["m0", "m1", "m2", "m3", "e0", "e1", "e2", "b0", "b1", "b2"]
	var one: Dictionary = P.promote(dealt, 1, rng, pool)
	_check("the dealt list is not rewritten", dealt[0] == "m0" and dealt.size() == 10)
	_check("one promoted", (one.promoted as Array).size() == 1)
	_check("the mix went 4/3/3 to 3/4/3", _mix(one.list) == [3, 4, 3])
	var changed := 0
	for i in dealt.size():
		if str(one.list[i]) != str(dealt[i]):
			changed += 1
			_check("the new one is an Elite in a Minion's seat", str(dealt[i]).begins_with("m") and str(one.list[i]).begins_with("e"))
			_check("`from` remembers who left", str(one.from[one.list[i]]) == str(dealt[i]))
	_check("exactly one seat changed", changed == 1)
	_check("nobody is in twice", _unique(one.list))
	_check("count 0 changes nothing", P.promote(dealt, 0, rng, pool).list == dealt)

	## --- Minions go first, then Elites; never two steps, never a Boss. ---
	var six: Dictionary = P.promote(dealt, 6, rng, pool)
	_check("6 promotions: 4 Minions up, then 2 Elites up", _mix(six.list) == [0, 5, 5])
	for i in dealt.size():
		var was: String = str(dealt[i]).substr(0, 1)
		var now: String = str(six.list[i]).substr(0, 1)
		_check("seat %d moved one step at most" % i, not (was == "m" and now == "b"))
		_check("seat %d: a Boss is left alone" % i, was != "b" or str(six.list[i]) == str(dealt[i]))
	var lots: Dictionary = P.promote(dealt, 99, rng, pool)
	_check("it stops when nobody is left to promote", (lots.promoted as Array).size() == 7 and _mix(lots.list) == [0, 4, 6])

	## --- The Endless caps: at most 5 Bosses, 2 Minions kept. ---
	var caps := {"max_boss": P.ENDLESS_MAX_BOSS, "min_minion": P.ENDLESS_MIN_MINION}
	var want := {1: [3, 4, 3], 2: [2, 5, 3], 3: [2, 4, 4], 4: [2, 3, 5], 5: [2, 3, 5], 9: [2, 3, 5]}
	for n in want.keys():
		var got: Array = _mix(P.promote(dealt, int(n), rng, pool, caps).list)
		_check("%d promotions with the Endless caps give %s (got %s)" % [n, want[n], got], got == want[n])

	## --- The no-repeats bag: fresh ones first, met ones only when nothing else is left. ---
	var bag_fail := ""
	for n in 300:
		var used := {"2": ["e3", "e4", "e5", "e6", "e7", "e8"], "3": []}
		var r: Dictionary = P.promote(dealt, 1, rng, pool, {"used": used})
		if str(r.promoted[0]) != "e9":
			bag_fail = "took %s while e9 was fresh" % str(r.promoted[0])
	_check("a fresh monster is taken before a met one %s" % bag_fail, bag_fail == "")
	var all_used := {2: ["e3", "e4", "e5", "e6", "e7", "e8", "e9"]}
	var met: Dictionary = P.promote(dealt, 1, rng, pool, {"used": all_used})
	_check("with the bag used up a met one still comes", (met.promoted as Array).size() == 1 and _unique(met.list))
	## Nothing of the higher rank left at all: that step is skipped, the next rank is tried.
	var thin := {1: pool[1], 2: ["e0", "e1", "e2"], 3: pool[3]}
	var skip: Dictionary = P.promote(dealt, 1, rng, thin)
	_check("no Elite left to deal: an Elite goes up to Boss", _mix(skip.list) == [4, 2, 4])

	## --- Monsters that must not meet are kept apart while there is a choice. ---
	var apart_fail := false
	for n in 300:
		## Written on either side of the pair; the Minion leaving the seat does not count.
		var contra := {"e3": ["b0"], "b0": ["e4", "e5"], "m9": ["e6"]}
		var r2: Dictionary = P.promote(["m9", "b0"], 1, rng, pool, {"contra": contra})
		if str(r2.promoted[0]) in ["e3", "e4", "e5"]:
			apart_fail = true
	_check("contra pairs are not put together", not apart_fail)

	## --- Random soak: every result is legal. ---
	var bad := ""
	for n in 4000:
		var deal: Array = _deal(rng, pool)
		var count: int = rng.randi_range(0, 8)
		var with_caps: bool = rng.randf() < 0.5
		var before: Array = _mix(deal)
		var res: Dictionary = P.promote(deal, count, rng, pool, caps if with_caps else {})
		var after: Array = _mix(res.list)
		if (res.list as Array).size() != deal.size():
			bad = "size changed"
		if not _unique(res.list):
			bad = "a repeat"
		if (res.promoted as Array).size() > count:
			bad = "promoted too many"
		if int(after[0]) + int(after[1]) + int(after[2]) != deal.size():
			bad = "a rank went missing"
		if int(after[2]) < int(before[2]) or int(after[0]) > int(before[0]):
			bad = "something got weaker"
		if with_caps and int(after[2]) > maxi(int(before[2]), P.ENDLESS_MAX_BOSS):
			bad = "past 5 Bosses"
		if with_caps and int(after[0]) < mini(int(before[0]), P.ENDLESS_MIN_MINION):
			bad = "fewer than 2 Minions"
		for i in deal.size():
			var a: int = _rank(str(deal[i]))
			var b: int = _rank(str(res.list[i]))
			if b - a < 0 or b - a > 1:
				bad = "a seat moved %d ranks" % (b - a)
	_check("4000 random promotions are all legal %s" % bad, bad == "")

	## --- Endless in the campaign rules: only Endless, only from loop 2, bag kept true. ---
	var rules := {"biomes": [
		{"id": "b1", "mix": {"minion": 6, "elite": 3, "boss": 1}},
		{"id": "b2", "mix": {"minion": 5, "elite": 3, "boss": 2}},
		{"id": "b3", "mix": {"minion": 5, "elite": 3, "boss": 2}},
		{"id": "b4", "mix": {"minion": 4, "elite": 4, "boss": 2}},
		{"id": "b5", "mix": {"minion": 4, "elite": 3, "boss": 3}},
	]}
	var rows: Array = []
	for r3 in [1, 2, 3]:
		for id in pool[r3]:
			rows.append({"id": id, "tier": r3})
	var state: Dictionary = Shell.fresh_state()
	Shell.begin_run(state, 0, false, true)
	var base := {"ids": dealt.duplicate(), "telegraph": ["b0", "b1", "b2"]}
	(state["run"] as Dictionary)["biome_index"] = 4
	var l1: Dictionary = Shell.endless_promote(rules, state, rows, base, rng)
	_check("dungeon 5 (loop 1) is dealt as it was", l1.ids == dealt and not l1.has("promoted"))
	(state["run"] as Dictionary)["biome_index"] = 5
	var seen: Dictionary = Shell.mill_seen_monsters_of(state)
	for id in dealt:
		(seen[str(_rank(str(id)))] as Array).append(id)
	var l2: Dictionary = Shell.endless_promote(rules, state, rows, base, rng)
	_check("dungeon 6 (loop 2) promotes one", (l2.promoted as Array).size() == 1 and _mix(l2.ids) == [3, 4, 3])
	_check("the deal handed in is not rewritten", base.ids == dealt)
	var newcomer: String = str(l2.promoted[0])
	seen = Shell.mill_seen_monsters_of(state)
	_check("the newcomer counts as dealt this outing", (seen["2"] as Array).has(newcomer))
	var left_out: Array = []
	for id in dealt:
		if not (l2.ids as Array).has(id):
			left_out.append(id)
	_check("the one sent away goes back in the bag", left_out.size() == 1 and not (seen["1"] as Array).has(left_out[0]))
	(state["run"] as Dictionary)["biome_index"] = 22
	var l5: Dictionary = Shell.endless_promote(rules, state, rows, base, rng)
	_check("dungeon 23 (loop 5) is 2/3/5", _mix(l5.ids) == [2, 3, 5])
	_check("every Boss is named", (l5.telegraph as Array).size() == 5)
	(state["run"] as Dictionary)["biome_index"] = 60
	_check("loop 13 is still 2/3/5", _mix(Shell.endless_promote(rules, state, rows, base, rng).ids) == [2, 3, 5])
	## The campaign is never touched, however deep the index.
	(state["run"] as Dictionary)["endless"] = false
	var camp: Dictionary = Shell.endless_promote(rules, state, rows, base, rng)
	_check("the campaign deal is left alone", camp.ids == dealt and not camp.has("promoted"))

	## --- What the rest room names, and what the soup can take back. ---
	var ahead := {"ids": l5.ids, "telegraph": l5.telegraph, "promoted": l5.promoted, "swaps": {}}
	_check("all 4 promoted are still coming", Shell.ahead_promoted(ahead).size() == 4)
	_check("the room names 5 Bosses and 2 promoted Elites", Shell.ahead_named(ahead).size() == 7)
	var up_elite := ""
	for id in l5.promoted:
		if _rank(str(id)) == 2:
			up_elite = str(id)
	(ahead["swaps"] as Dictionary)[up_elite] = "m11"
	_check("one the soup watered down loses its mark", Shell.ahead_promoted(ahead).size() == 3 and not Shell.ahead_named(ahead).has(up_elite))
	_check("an old rest room (no promoted list) names its Bosses", Shell.ahead_named({"ids": dealt, "telegraph": ["b0", "b1", "b2"], "swaps": {}}) == ["b0", "b1", "b2"])
	_check("and marks nobody", Shell.ahead_promoted({"ids": dealt, "telegraph": ["b0"]}).is_empty())

	## --- Best loop sits beside best depth; an old save works it out. ---
	var fresh: Dictionary = Shell.fresh_state()
	_check("a fresh save has no best loop", int(fresh.get("endless_best_loop", -1)) == 0)
	var old := {"endless_best": 12, "endless_unlocked": true}
	Shell.normalize(old)
	_check("an old save with depth 12 reads as loop 3", int(old.get("endless_best_loop", 0)) == 3)
	var never := {"endless_best": 0}
	Shell.normalize(never)
	_check("never played Endless: loop 0", int(never.get("endless_best_loop", -1)) == 0)
	var live: Dictionary = Shell.fresh_state()
	live["endless_unlocked"] = true
	Shell.begin_run(live, 0, false, true)
	_check("starting Endless is loop 1", int(live.get("endless_best_loop", 0)) == 1)
	Shell.note_endless_depth(live, 6)
	_check("reaching dungeon 6 is loop 2", int(live.get("endless_best", 0)) == 6 and int(live.get("endless_best_loop", 0)) == 2)
	Shell.end_run(live)
	Shell.normalize(live)
	_check("the best loop is kept at home", int(live.get("endless_best_loop", 0)) == 2)

	print("MONSTER_PROMOTE_FAIL" if failed else "MONSTER_PROMOTE_OK")
	quit(1 if failed else 0)


func _pool(m: int, e: int, b: int) -> Dictionary:
	var out := {1: [], 2: [], 3: []}
	for i in m:
		(out[1] as Array).append("m%d" % i)
	for i in e:
		(out[2] as Array).append("e%d" % i)
	for i in b:
		(out[3] as Array).append("b%d" % i)
	return out


func _rank(id: String) -> int:
	return {"m": 1, "e": 2, "b": 3}.get(id.substr(0, 1), 0)


func _mix(list: Array) -> Array:
	var out := [0, 0, 0]
	for id in list:
		out[_rank(str(id)) - 1] += 1
	return out


func _unique(list: Array) -> bool:
	var seen := {}
	for id in list:
		if seen.has(id):
			return false
		seen[id] = true
	return true


## Ten different monsters in a random mix.
func _deal(rng: RandomNumberGenerator, pool: Dictionary) -> Array:
	var all: Array = []
	for r in [1, 2, 3]:
		all.append_array(pool[r])
	var out: Array = []
	while out.size() < 10:
		var id: String = str(all[rng.randi_range(0, all.size() - 1)])
		if not out.has(id):
			out.append(id)
	return out


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
	print("%s  %s" % ["ok  " if ok else "FAIL", label])
