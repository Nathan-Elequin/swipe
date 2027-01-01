extends SceneTree
## Grandpa's Will on paper: what earns points, that the notches add up, that every card
## comes out exactly once and never alone, and that the save survives a round trip.
## Run: godot --headless --path . --script res://scripts/dev/will_rules_selftest.gd
## Expect WILL_RULES_OK. WILL_TABLE=1 also prints every notch and a pretend ten hours.

const W := preload("res://scripts/will_rules.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const SOUP := preload("res://scripts/soup_rules.gd")
const BUCKETS := preload("res://scripts/bucket_rules.gd")

var failed := false


func _init() -> void:
	var rules: Dictionary = SHELL.read_json(SHELL.DATA_PATH)
	var order: Dictionary = W.read_order()
	var cards: Array = _live_cards(rules)
	var plan: Array = W.schedule(rules, order, cards)
	_check("the Will is switched on", W.is_on(rules))

	## --- Every Will-line card once; one item and one monster per notch. ---
	var due := {}
	var doc: Dictionary = W.read_doc()
	var starter: int = int(doc.get("starter_count", 0))
	for raw in doc.get("packets", []):
		if typeof(raw) != TYPE_DICTIONARY or int(raw.get("n", 0)) <= starter:
			continue
		## Incomplete packets (item or monster blank) hold a numbered seat but are
		## not drip notches yet — will_rules._schedule_line skips them. Do not
		## count empty sides or unpaired seats as cards that must come out.
		var due_item := str(raw.get("item", ""))
		var due_monster := str(raw.get("monster", ""))
		if due_item == "" or due_monster == "":
			continue
		due["item:" + due_item] = true
		due["monster:" + due_monster] = true
	var out := {}
	var bad := ""
	var last_at := 0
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
	_check("notches: " + bad, bad == "")
	_check("the very first notch is one item and one monster", (plan[0].items as Array).size() == 1 and (plan[0].monsters as Array).size() == 1)
	var missing_due := false
	for k in due:
		if not out.has(k):
			missing_due = true
	_check("every card to unlock comes out (%d of %d)" % [out.size(), due.size()], not missing_due and due.size() > 80)
	var budget := 0
	for s in W.settings(rules).sets:
		budget += int(s.points)
	_check("the last notch is at the points total", last_at == budget)
	_check("the first notch costs what the settings say", int(plan[0].cost) == int(W.settings(rules).sets[0].first))
	_check("each later area opens once", plan.filter(func(n): return str(n.opens) != "").map(func(n): return str(n.opens)) == ["b2", "b3", "b4", "b5"])
	_check("the Crystal Cavern opens on the 3rd notch", str(plan[2].opens) == "b2")
	if typeof(doc.get("packets", null)) != TYPE_ARRAY:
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
	_check("used and cleared pays nothing", W.use_and_clear(rules, will, "d", 1) == 0 and W.use_and_clear(rules, will, "e", 3) == 0)
	_check("an item pays home once", W.bring_home(rules, will, "a", 1) == 0 and W.bring_home(rules, will, "d", 1) == 8)
	_check("use_and_clear does not block later home", W.bring_home(rules, will, "e", 3) == 16)
	_check("points add up", int(will.points) == 1 + 2 + 3 + 1 + 8 + 12 + 16 + 8 + 16)

	## --- Reaching a notch. ---
	will = W.blank()
	var first_item: String = str(plan[0].items[0])
	var first_monster: String = str(plan[0].monsters[0])
	_check("a new card starts shut", not W.card_open(rules, will, first_item, "b2"))
	_check("the first set is open", W.card_open(rules, will, "shield", "b1"))
	_check("nothing is due at 0", W.reveal_due(will, plan).is_empty())
	_check("first_promise_due peeks without earning", W.first_promise_due(will, plan) == int(plan[0].cost) and int(will.points) == 0)
	_check("the first promise tops up", W.keep_first_promise(will, plan) == int(plan[0].cost))
	_check("and earns one notch", W.reveal_due(will, plan).size() == 1 and W.reveal_due(will, plan).is_empty())
	_check("the promise is kept once", W.keep_first_promise(will, plan) == 0 and W.first_promise_due(will, plan) == 0)
	_check("earned but unshown cards stay shut", int(will.notches) == 1 and int(will.shown) == 0 and not W.card_open(rules, will, first_item, "b2") and (will.revealed as Array).is_empty())
	W.open_notch(will, plan[0])
	will.shown = 1
	_check("its cards are open and New once watched", W.card_open(rules, will, first_item, "b2") and (will.fresh as Array).has(first_item) and (will.fresh as Array).has(first_monster))
	_check("first meeting pays 1, once", W.meet(rules, will, first_monster) == 1 and W.meet(rules, will, first_monster) == 0)
	_check("using an item pays nothing", W.use(rules, will, first_item) == 0 and W.use(rules, will, first_item) == 0)
	_check("use still clears New", not (will.fresh as Array).has(first_item) and (will.used as Array).has(first_item))
	_check("the opening set is not news", W.meet(rules, will, "wizard") == 0 and W.use(rules, will, "shield") == 0)
	_check("neither is New any more", (will.fresh as Array).is_empty())
	## --- New cards on their way. ---
	var rows: Array = [{"id": "old1", "tier": 1}, {"id": "old2", "tier": 1}, {"id": "elite", "tier": 2}, {"id": "new1", "tier": 1, "contra": ["old2"]}, {"id": "new2", "tier": 1}, {"id": "newboss", "tier": 3}, {"id": "boss", "tier": 3}]
	var news: Dictionary = W.blank()
	news.fresh = ["new1", "newboss"]
	var got: Dictionary = W.rig_deal(news, ["old1", "old2", "elite", "boss"], rows)
	_check("a new Minion takes a Minion's place, but not beside one it may not meet", got.ids == ["old1", "new1", "elite", "boss"] and got.swaps == {"new1": "old2"})
	news.fresh = ["new1", "new2"]
	_check("two new ones take two places", W.rig_deal(news, ["old1", "old2", "elite", "boss"], rows).ids == ["new2", "new1", "elite", "boss"] or W.rig_deal(news, ["old1", "old2", "elite", "boss"], rows).ids == ["old1", "new1", "elite", "boss"])
	news.fresh = []
	_check("nothing new, nothing changes", W.rig_deal(news, ["old1", "old2"], rows).ids == ["old1", "old2"])
	news.fresh = ["a", "b", "c", "d"]
	var ranks := {"a": 1, "b": 2, "c": 1, "d": 1}
	_check("the soup offers two new items of one rank", W.soup_news(news, ranks) == ["a", "c"])
	W.mark_served(news, ["a", "c"])
	_check("then the next ones, once each", W.soup_news(news, ranks) == ["b"])
	var dice := RandomNumberGenerator.new()
	for pips in [0, 1, 6, 30]:
		var pot: Dictionary = SOUP.cook(pips, {"hp": 3, "hp_max": 6, "room": 3, "news": 3}, dice)
		var spent := 0
		for o in pot.orders:
			spent += int(o.cost)
		_check("a new Rare is the pot's first pick with %d pips" % pips, bool(pot.orders[0].get("news", false)) and int(pot.orders[0].rank) == 3 and int(pot.orders[0].cost) == mini(pips, 6) and spent + int(pot.left) == pips)
	_check("no new item, no gift", SOUP.cook(0, {"hp": 3, "hp_max": 6, "room": 3}, dice).orders.is_empty())
	var behind: Dictionary = W.blank()
	behind.notches = 3
	behind.shown = 3
	_check("a watched notch opens cards added to it since", W.catch_up(behind, plan) and W.card_open(rules, behind, first_item, "b2") and W.area_open(rules, behind, "b2") and (behind.fresh as Array).is_empty() and not W.catch_up(behind, plan))
	var leak: Dictionary = W.blank()
	leak.notches = 1
	leak.shown = 0
	leak.revealed = [first_item, first_monster]
	leak.fresh = [first_item, first_monster]
	_check("an older save's premature open is stripped", W.catch_up(leak, plan) and not W.card_open(rules, leak, first_item, "b2") and (leak.revealed as Array).is_empty() and (leak.fresh as Array).is_empty())
	var unshown: Dictionary = W.blank()
	unshown.notches = 3
	unshown.shown = 1
	W.open_notch(unshown, plan[0])
	W.catch_up(unshown, plan)
	_check("catch_up never opens an unshown notch", W.card_open(rules, unshown, first_item, "b2") and not W.area_open(rules, unshown, "b2") and not W.card_open(rules, unshown, str(plan[1].items[0]), "b2"))

	_check("areas wait for their gold notch", W.area_open(rules, will, "b1") and not W.area_open(rules, will, "b2"))
	will.points = int(plan[2].at)
	_check("one big outing can earn several", W.reveal_due(will, plan).size() == 2 and not W.area_open(rules, will, "b2") and not W.area_open(rules, will, "b3"))
	while int(will.shown) < int(will.notches):
		W.open_notch(will, plan[int(will.shown)])
		will.shown = int(will.shown) + 1
	_check("watching opens the gold seal", W.area_open(rules, will, "b2") and not W.area_open(rules, will, "b3"))
	_check("the bar restarts at each notch", W.progress(will, plan) == 0.0 and not W.next_notch(will, plan).is_empty())
	will.points = budget + 50
	W.reveal_due(will, plan)
	while int(will.shown) < int(will.notches):
		W.open_notch(will, plan[int(will.shown)])
		will.shown = int(will.shown) + 1
	_check("everything is out at the end", int(will.notches) == plan.size() and W.progress(will, plan) == 1.0 and W.next_notch(will, plan).is_empty() and W.area_open(rules, will, "b5"))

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
## guess; settles one unused home item per dungeon (used pays nothing now).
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
		for id in rank_of:
			if not (will.homed as Dictionary).has(id) and W.card_open(rules, will, id, shut[id]):
				W.bring_home(rules, will, id, rank_of[id])
				break
		for n in W.reveal_due(will, plan):
			W.open_notch(will, n)
			will.shown = int(will.shown) + 1
			if str(n.opens) != "":
				print("%s opens after %d dungeons, about %.1f hours" % [n.opens, dungeons, dungeons * 0.15])
	print("everything after %d dungeons, about %.1f hours" % [dungeons, dungeons * 0.15])


func _sum(a: Array) -> int:
	return a.reduce(func(t, n): return int(t) + int(n), 0)


func _check(what: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", what)
