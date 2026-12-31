extends SceneTree
## Grandpa's Will in the real game: reaching a notch opens exactly its cards, the new
## monster is in the very next dungeon, the new item is the soup's first pick, and nothing
## unrevealed is ever dealt, in Endless too. Switched off, whole areas open as before.
## Run: godot --headless --path . --script res://scripts/dev/will_reveals_selftest.gd
## Expect WILL_REVEALS_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const BUCKETS := preload("res://scripts/bucket_rules.gd")
const SOUP := preload("res://scripts/soup_rules.gd")
const WILL := preload("res://scripts/will_rules.gd")

var main: Node
var failed := false


func _initialize() -> void:
	var lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("WILL_REVEALS_FAIL")
		quit(1)
		return
	main = lib.main
	main.home_cabin._save_path_override = "user://will_reveals_selftest.json"
	main._playtest_middle()
	for i in 30:
		await process_frame

	## --- Off: an open area opens all its cards, whatever the Will says. ---
	main._campaign.rules["will"]["on"] = false
	_set_out(0, false)
	main._campaign.state["map_pieces"] = ["b2"]
	_check("off: an opened area opens its cards", _shut_monsters() == _pool_monsters(["b3", "b4", "b5"]))

	## --- On: only the first set. ---
	main._campaign.rules["will"]["on"] = true
	_set_out(0, false)
	var plan: Array = main._will_plan()
	_check("on: only the first set is open", _shut_monsters() == _pool_monsters(["b2", "b3", "b4", "b5"]))
	main._fill_delve_pools()
	_check("no shut item is in the bag", _only_open(main.item_pool, main.items_by_id))
	_check("no shut monster is in the bag", _only_open(main.monster_pool, main.monsters_by_id))

	## --- The first rest room: earn, then watch, then the next dungeon may use them. ---
	main._outing_note_clear()
	main.phase = "rest"
	main._reset_soup_for_rest()
	var item: String = str(plan[0].items[0])
	var monster: String = str(plan[0].monsters[0])
	var will: Dictionary = main._campaign.state.will
	_check("the first notch is earned and unshown", int(will.notches) == 1 and int(will.shown) == 0 and (will.revealed as Array).is_empty())
	_check("unshown cards stay shut", _open_beyond_first().is_empty())
	_check("the way down is still shut", main._campaign.state.run.get("ahead", {}).is_empty() and not main._way_down_open())
	_watch_through(1)
	## `_open_beyond_first` only lists non-b1 opens; a Will notch may still reveal a b1 item.
	var opened_beyond: Array = []
	for id in [item, monster]:
		var card: Dictionary = main.items_by_id.get(id, main.monsters_by_id.get(id, {}))
		if not card.is_empty() and _pool(card) != "b1":
			opened_beyond.append(str(id))
	_check("after watching, its cards are open and nothing else", _open_beyond_first() == opened_beyond)
	main._will_after_notches_shown()
	_check("watching still leaves the way down shut", not main._way_down_open())

	## --- Two notches more: watch the gold seal, then Crystal Cavern is dealt ahead. ---
	main._outing.will.points = int(plan[2].at)
	main._reset_soup_for_rest()
	_check("earning the gold seal does not open the way yet", not main._way_down_open() and main._campaign.state.run.get("ahead", {}).is_empty())
	_watch_through(3)
	main._will_after_notches_shown()
	_check("watching the gold seal opens the way down", main._way_down_open())
	var ahead: Array = SHELL.ahead_left(SHELL.ahead_ready(main._campaign.state))
	var missing: Array = []
	for n in 3:
		for id in plan[n].monsters:
			if not ahead.has(str(id)):
				missing.append(id)
	_check("every new Minion is in the next dungeon (missing %s)" % str(missing), missing.is_empty())
	_check("ten are dealt, all of them open", ahead.size() == 10 and _only_open(ahead, main.monsters_by_id))
	_check("nobody is dealt twice", _unique(ahead))

	## --- The soup: up to two fresh items of one rank, oldest first (see will_rules.soup_news). ---
	main.hotbar = []
	main._soup_news = main._will_soup_news()
	var ranks := {}
	for id in main._outing["will"]["fresh"]:
		var rank: int = main._will_item_rank(str(id))
		if rank > 0 and (main.runtime.get("items", []) as Array).has(id):
			ranks[str(id)] = rank
	var expect_news: Array = WILL.soup_news(main._outing["will"], ranks)
	_check("the pot offers the oldest new items", main._soup_news == expect_news)
	var dice := RandomNumberGenerator.new()
	var pot: Dictionary = SOUP.cook(0, main._soup_ctx(), dice)
	_check("first pick, free with an empty hand", pot.orders.size() == 1 and bool(pot.orders[0].get("news", false)))
	var offer: Array = main._will_soup_offer(1)
	_check("two to choose from, the new ones", offer.map(func(it): return str(it.card_id)) == main._soup_news)
	main._reset_soup_for_rest(5)
	main._soup_news = main._will_soup_news()
	_check("coming back to the room offers the same", main._soup_news == expect_news and main._soup_news[0] == item)
	main._will_soup_served()
	main._reset_soup_for_rest()
	main._soup_news = main._will_soup_news()
	ranks = {}
	for id in main._outing["will"]["fresh"]:
		var rank2: int = main._will_item_rank(str(id))
		if rank2 > 0 and (main.runtime.get("items", []) as Array).has(id):
			ranks[str(id)] = rank2
	var expect_next: Array = WILL.soup_news(main._outing["will"], ranks)
	_check("the next room offers the next one", main._soup_news == expect_next)
	offer = main._will_soup_offer(1)
	_check(
		"a lone new item comes with another Common",
		expect_next.size() == 1
		and offer.size() == 2
		and str(offer[0].card_id) == str(expect_next[0])
		and str(offer[1].card_id) != str(offer[0].card_id)
	)

	## --- Endless deals only what is revealed, even many floors down. ---
	_set_out(0, true)
	for floor_n in [0, 4, 7, 19]:
		main._campaign.state.run.biome_index = floor_n
		var deal: Array = main._campaign_roll_deal().ids
		_check("Endless floor %d deals only revealed cards" % (floor_n + 1), deal.size() == 10 and _only_open(deal, main.monsters_by_id))

	## --- Everything revealed, everything open. ---
	main._outing.will.points = int(plan[-1].at)
	main._will_reveal()
	_watch_through(plan.size())
	_check("at the end every card is open", _shut_monsters().is_empty() and (main._campaign.state.will.revealed as Array).size() > 100)

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://will_reveals_selftest.json"))
	print("WILL_REVEALS_FAIL" if failed else "WILL_REVEALS_OK")
	quit(1 if failed else 0)


func _watch_through(shown_to: int) -> void:
	var plan: Array = main._will_plan()
	var will: Dictionary = main._outing.will if main._outing.has("will") else main._campaign.state.will
	var cap: int = mini(shown_to, mini(int(will.get("notches", 0)), plan.size()))
	while int(will.get("shown", 0)) < cap:
		var i: int = int(will["shown"])
		WILL.open_notch(will, plan[i])
		will["shown"] = i + 1
	main._campaign.state["will"] = will.duplicate(true)
	if main._outing.has("will"):
		main._outing["will"] = will


func _set_out(index: int, endless: bool) -> void:
	main._campaign_on = true
	SHELL.begin_run(main._campaign.state, index, false, endless)
	main._outing_begin()
	main.in_delve = true
	main.dungeons_cleared = 0


func _pool(card: Dictionary) -> String:
	return SHELL.pool_for_bucket(main._campaign.rules, BUCKETS.of_card(card))


func _pool_monsters(pools: Array) -> Array:
	var out: Array = []
	for id in main.monsters_by_id:
		var card: Dictionary = main.monsters_by_id[id]
		if main._campaign_card_seed_ok(card) and pools.has(_pool(card)):
			out.append(str(id))
	out.sort()
	return out


func _shut_monsters() -> Array:
	var out: Array = []
	for id in main.monsters_by_id:
		var card: Dictionary = main.monsters_by_id[id]
		if main._campaign_card_seed_ok(card) and not main._campaign_card_ok(card):
			out.append(str(id))
	out.sort()
	return out


func _open_beyond_first() -> Array:
	var out: Array = []
	for table in [main.items_by_id, main.monsters_by_id]:
		for id in table:
			if main._campaign_card_ok(table[id]) and _pool(table[id]) != "b1":
				out.append(str(id))
	return out


func _only_open(ids: Array, table: Dictionary) -> bool:
	for id in ids:
		if not main._campaign_card_ok(table.get(str(id), {})):
			print("  shut: ", id)
			return false
	return not ids.is_empty()


func _unique(ids: Array) -> bool:
	for id in ids:
		if ids.count(id) > 1:
			return false
	return true


func _check(what: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", what)
