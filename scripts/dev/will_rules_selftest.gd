extends SceneTree
## Grandpa's Will on paper: what earns points, that the notches add up, that every card
## comes out exactly once and never alone, and that the save survives a round trip.
## Run: godot --headless --path . --script res://scripts/dev/will_rules_selftest.gd
## Expect WILL_RULES_OK. WILL_TABLE=1 also prints every notch and a pretend ten hours.

const W := preload("res://scripts/will_rules.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const BUCKETS := preload("res://scripts/bucket_rules.gd")

var failed := false


func _init() -> void:
	var rules: Dictionary = SHELL.read_json(SHELL.DATA_PATH)
	var order: Dictionary = W.read_order()
	var cards: Array = _live_cards(rules)
	var plan: Array = W.schedule(rules, order, cards)
	_check("the Will is switched off", not W.is_on(rules))

	## --- Every card once, never alone, same rank together. ---
	var due := {}
	for c in cards:
		if str(c.pool) != "b1":
			due[str(c.kind) + ":" + str(c.id)] = true
	var out := {}
	var bad := ""
	var last_at := 0
	var last_key := 0
	for n in plan:
		if (n.items as Array).is_empty() or (n.monsters as Array).is_empty():
			bad = "a kind comes out alone"
		if (n.items as Array).size() > W.MOST_PER_KIND or (n.monsters as Array).size() > W.MOST_PER_KIND:
			bad = "too many at once"
		for kind in ["item", "monster"]:
			for id in n[kind + "s"]:
				var key: String = kind + ":" + str(id)
				if out.has(key):
					bad = key + " comes out twice"
				if not due.has(key):
					bad = key + " cannot be dealt"
				out[key] = true
		if int(n.cost) < 1 or int(n.at) != last_at + int(n.cost):
			bad = "points do not add up"
		last_at = int(n.at)
		var key_now: int = int(str(n.pool).substr(1)) * 10 + int(n.rank)
		if key_now < last_key:
			bad = "out of order"
		last_key = key_now
	_check("notches: " + bad, bad == "")
	_check("the very first notch is one item and one monster", (plan[0].items as Array).size() == 1 and (plan[0].monsters as Array).size() == 1)
	_check("every card to unlock comes out (%d of %d)" % [out.size(), due.size()], out.size() == due.size() and due.size() > 100)
	var budget := 0
	for s in W.settings(rules).sets:
		budget += int(s.points)
	_check("the last notch is at the points total", last_at == budget)
	_check("the first notch costs what the settings say", int(plan[0].cost) == int(W.settings(rules).sets[0].first))
	_check("each later area opens once", plan.filter(func(n): return str(n.opens) != "").map(func(n): return str(n.opens)) == ["b2", "b3", "b4", "b5"])
	_check("the Crystal Cavern opens on the 3rd notch", str(plan[2].opens) == "b2")
	for i in range(1, plan.size()):
		if str(plan[i].pool) == str(plan[i - 1].pool) and int(plan[i].cost) + 1 < int(plan[i - 1].cost):
			_check("costs rise inside a set (notch %d)" % (i + 1), false)

	## --- Extras ride along, and a card the order file does not know still comes out. ---
	_check("6 and 7 make 6 notches", W.notches_for(6, 7, 1) == 6)
	_check("2 and 5 at two a time make 2", W.notches_for(2, 5, 2) == 2)
	_check("nothing makes none", W.notches_for(0, 0, 2) == 0)
	var more: Array = cards + [{"id": "brand_new", "kind": "item", "rank": 1, "pool": "b2"}]
	var longer: Array = W.schedule(rules, order, more)
	_check("a new card is not left out", longer.any(func(n): return (n.items as Array).has("brand_new")))
	_check("rising costs add up", _sum(W.rising(7, 100, 5)) == 100 and _sum(W.rising(1, 40, 5)) == 40 and W.rising(0, 9, 1).is_empty())

	## --- Points. ---
	var will: Dictionary = W.blank()
	_check("Minion 1, Elite 2, Boss 3", W.beaten(rules, will, 1) == 1 and W.beaten(rules, will, 2) == 2 and W.beaten(rules, will, 3) == 3)
	_check("a clever play is 1", W.clever(rules, will) == 1)
	_check("home pays 8, 12, 16", W.bring_home(rules, will, "a", 1) == 8 and W.bring_home(rules, will, "b", 2) == 12 and W.bring_home(rules, will, "c", 3) == 16)
	_check("used and cleared pays half", W.use_and_clear(rules, will, "d", 1) == 4 and W.use_and_clear(rules, will, "e", 3) == 8)
	_check("an item pays once, whichever way", W.bring_home(rules, will, "a", 1) == 0 and W.bring_home(rules, will, "d", 1) == 0 and W.use_and_clear(rules, will, "b", 2) == 0)
	_check("points add up", int(will.points) == 1 + 2 + 3 + 1 + 8 + 12 + 16 + 4 + 8)

	## --- Reaching a notch. ---
	will = W.blank()
	var first_item: String = str(plan[0].items[0])
	var first_monster: String = str(plan[0].monsters[0])
	_check("a new card starts shut", not W.card_open(rules, will, plan, first_item, "b2"))
	_check("the first set is open", W.card_open(rules, will, plan, "shield", "b1"))
	_check("nothing is due at 0", W.reveal_due(will, plan).is_empty())
	_check("the first promise tops up", W.keep_first_promise(will, plan) == int(plan[0].cost))
	_check("and reveals one notch", W.reveal_due(will, plan).size() == 1 and W.reveal_due(will, plan).is_empty())
	_check("the promise is kept once", W.keep_first_promise(will, plan) == 0)
	_check("its cards are open and New", W.card_open(rules, will, plan, first_item, "b2") and (will.fresh as Array).has(first_item) and (will.fresh as Array).has(first_monster))
	_check("first meeting pays 1, once", W.meet(rules, will, first_monster) == 1 and W.meet(rules, will, first_monster) == 0)
	_check("first use pays 1, once", W.use(rules, will, first_item) == 1 and W.use(rules, will, first_item) == 0)
	_check("the opening set is not news", W.meet(rules, will, "wizard") == 0 and W.use(rules, will, "shield") == 0)
	_check("neither is New any more", (will.fresh as Array).is_empty())
	_check("areas wait for their gold notch", W.area_open(rules, will, plan, "b1") and not W.area_open(rules, will, plan, "b2"))
	will.points = int(plan[2].at)
	_check("one big outing can pass several", W.reveal_due(will, plan).size() == 2 and W.area_open(rules, will, plan, "b2") and not W.area_open(rules, will, plan, "b3"))
	_check("the bar restarts at each notch", W.progress(will, plan) == 0.0 and not W.next_notch(will, plan).is_empty())
	will.points = budget + 50
	W.reveal_due(will, plan)
	_check("everything is out at the end", int(will.notches) == plan.size() and W.progress(will, plan) == 1.0 and W.next_notch(will, plan).is_empty() and W.area_open(rules, will, plan, "b5"))

	## --- The save. ---
	var back: Dictionary = W.clean(JSON.parse_string(JSON.stringify(will)))
	_check("the save survives a round trip", back == will)
	_check("a broken save is a blank one", W.clean("x") == W.blank() and W.clean({"points": "lots", "revealed": 3, "homed": []}) == W.blank())
	var state: Dictionary = SHELL.fresh_state()
	_check("a new campaign starts at zero", state.will == W.blank())
	state.will = JSON.parse_string(JSON.stringify(will))
	SHELL.normalize_with_rules(rules, state)
	_check("the campaign keeps the Will", state.will == will)
	var shell := SHELL.new()
	shell._copy_state(JSON.parse_string(JSON.stringify(state)))
	_check("and loads it", shell.state.will == will)
	var old: Dictionary = SHELL.fresh_state()
	old.erase("will")
	SHELL.normalize_with_rules(rules, old)
	_check("an old save gets a blank Will", old.will == W.blank())

	if OS.get_environment("WILL_TABLE") == "1":
		_table(rules, plan, cards)
	if failed:
		print("WILL_RULES_FAIL")
		quit(1)
	else:
		print("WILL_RULES_OK")
		quit(0)


## The cards the campaign can deal, as main.gd's _campaign_card_base_ok picks them.
func _live_cards(rules: Dictionary) -> Array:
	var out: Array = []
	var catalog: Dictionary = SHELL.read_json("res://data/catalog.json")
	var live: Dictionary = SHELL.read_json("res://data/runtime.json")
	for kind in ["item", "monster"]:
		for c in catalog[kind + "s"]:
			var id: String = str(c.get("id", ""))
			if not (live[kind + "s"] as Array).has(id) or str(c.get("status", "live")) in ["hold", "retired"]:
				continue
			if BUCKETS.is_token(c) or BUCKETS.is_grant_only(c) or BUCKETS.is_always_starter_id(id):
				continue
			var pool: String = SHELL.pool_for_bucket(rules, BUCKETS.of_card(c))
			if pool != "":
				out.append({"id": id, "kind": kind, "rank": int(c.get("tier", 1)), "pool": pool})
	return out


## Not a check: a pretend player, to see where the notches land. 9 minutes a dungeon is a
## guess, and so is two new items settled per dungeon (one home, one used).
func _table(rules: Dictionary, plan: Array, cards: Array) -> void:
	for i in plan.size():
		var n: Dictionary = plan[i]
		print("%2d  %s rank %d  cost %2d  at %4d  %s  +  %s%s" % [i + 1, n.pool, n.rank, n.cost, n.at, ", ".join(PackedStringArray(n.items)), ", ".join(PackedStringArray(n.monsters)), "   OPENS " + str(n.opens) if str(n.opens) != "" else ""])
	var rank_of := {}
	var shut := {}
	for c in cards:
		if str(c.kind) == "item":
			rank_of[c.id] = int(c.rank)
			shut[c.id] = str(c.pool)
	var will: Dictionary = W.blank()
	var dungeons := 0
	while int(will.notches) < plan.size() and dungeons < 400:
		dungeons += 1
		will.points = int(will.points) + 19
		var settled := 0
		for id in rank_of:
			if settled < 2 and not (will.homed as Dictionary).has(id) and W.card_open(rules, will, plan, id, shut[id]):
				if settled == 0:
					W.bring_home(rules, will, id, rank_of[id])
				else:
					W.use_and_clear(rules, will, id, rank_of[id])
				settled += 1
		for n in W.reveal_due(will, plan):
			if str(n.opens) != "":
				print("%s opens after %d dungeons, about %.1f hours" % [n.opens, dungeons, dungeons * 0.15])
	print("everything after %d dungeons, about %.1f hours" % [dungeons, dungeons * 0.15])


func _sum(a: Array) -> int:
	return a.reduce(func(t, n): return int(t) + int(n), 0)


func _check(what: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", what)
