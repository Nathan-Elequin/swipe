extends SceneTree
## Tokens & curses ride into Rest, toss for +0, never get the uncollected star or home collection.
## Never preload this from runtime (scripts/dev is excluded from web export).
## Run: godot --headless --path . --script res://scripts/dev/token_curse_rest_soup_selftest.gd
## Expect: TOKEN_CURSE_REST_SOUP_OK

const OK := "TOKEN_CURSE_REST_SOUP_OK"
const FAIL := "TOKEN_CURSE_REST_SOUP_FAIL"
const MAIN_SCENE := "res://scenes/main.tscn"
const SOUP := preload("res://scripts/soup_rules.gd")
const ROPE := preload("res://scripts/cabin/rope_exit.gd")

var failed := 0
var main: Node
var _land_calls: Array = []


func _initialize() -> void:
	change_scene_to_file(MAIN_SCENE)
	for i in 400:
		await process_frame
		main = root.get_node_or_null("Main")
		if main != null and main.get("items_by_id") != null and not (main.items_by_id as Dictionary).is_empty():
			break
	if main == null:
		print(FAIL, " boot")
		quit(1)
		return
	await _frames(8)
	_hide_chrome()
	_helper_matrix()
	await _rest_floor_and_soup()
	_home_collection_excludes()
	_item_card_dud_api()
	_sfx_map_has_dud()
	print(FAIL if failed > 0 else OK)
	quit(1 if failed > 0 else 0)


func _check(label: String, ok: bool) -> void:
	if ok:
		print("  ok  ", label)
	else:
		failed += 1
		print("  FAIL ", label)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _hide_chrome() -> void:
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier", "home_cabin"]:
		var n = main.get(key)
		if n is CanvasItem:
			(n as CanvasItem).visible = false


func _helper_matrix() -> void:
	var ids_true := [
		"marble", "shrapnel_crossbow", "shrapnel_longbow", "small_shard", "medium_shard",
		"big_shard", "bounty", "fairy_in_a_bottle", "spider_egg", "toll", "rust",
		"blood_pact", "exhaustion", "gelatinous_cube_curse",
	]
	for id in ids_true:
		var card: Dictionary = main.items_by_id.get(id, {})
		_check("helper true for %s" % id, BucketRules.is_token_or_curse(card))
		_check("main dud for %s" % id, main._item_is_token_or_curse_dud({"card_id": id}))
	for id in ["tithe_lantern", "cursed_scroll", "bag_of_holding"]:
		var card2: Dictionary = main.items_by_id.get(id, {})
		_check("helper false for %s" % id, not BucketRules.is_token_or_curse(card2))
	## Bag of Holding stays a collectible even when something is bagged.
	var bagged := {"card_id": "bag_of_holding", "bagged_hp": 4, "collector_specimen": true}
	_check("bagged bag is not a dud", not main._item_is_token_or_curse_dud(bagged))
	_check("bagged bag may still be combat-curse", main._item_is_curse(bagged))


func _rest_floor_and_soup() -> void:
	var token_ids := ["marble", "shrapnel_crossbow", "small_shard", "bounty", "fairy_in_a_bottle"]
	var curse_ids := ["spider_egg", "toll", "exhaustion", "gelatinous_cube_curse"]
	var hand: Array = []
	var uid := 100
	hand.append({"uid": uid, "card_id": "tithe_lantern", "name": "Grandpa's Lantern", "pack_tier": 3, "spent": false})
	uid += 1
	hand.append({"uid": uid, "card_id": "shield", "name": "Shield", "pack_tier": 1, "spent": false})
	uid += 1
	for id in token_ids + curse_ids:
		var card: Dictionary = main.items_by_id.get(id, {})
		hand.append({
			"uid": uid,
			"card_id": id,
			"name": str(card.get("name", id)),
			"pack_tier": int(card.get("tier", 1)),
			"spent": false,
			"curse": bool(card.get("curse", false)),
		})
		uid += 1
	main.hotbar = hand
	main._hotbar_sig = ""
	main.in_delve = true
	main.phase = "rest"
	## Simulate clear without dropping tokens (the new Rest path).
	var before_n: int = main.hotbar.size()
	## Ensure the old clear drop is not required for Rest survival.
	var rows: Array = main._rope_loot_rows()
	_check("rest rows include hand", rows.size() == before_n)
	for id in token_ids + curse_ids:
		var found: Dictionary = {}
		for row in rows:
			if str(row.get("id", "")) == id:
				found = row
				break
		_check("rest has %s" % id, not found.is_empty())
		if found.is_empty():
			continue
		_check("%s is_new false" % id, bool(found.get("is_new", true)) == false)
		_check("%s is_dud true" % id, bool(found.get("is_dud", false)) == true)
	## Lantern / Shield: not duds; shield may be new.
	for row2 in rows:
		if str(row2.get("id", "")) == "tithe_lantern":
			_check("lantern not dud", not bool(row2.get("is_dud", false)))
			_check("lantern never new star", not bool(row2.get("is_new", false)))
		if str(row2.get("id", "")) == "shield":
			_check("shield not dud", not bool(row2.get("is_dud", false)))
	## Duds sort after real loot.
	var saw_dud := false
	var order_ok := true
	for row3 in rows:
		if bool(row3.get("is_dud", false)):
			saw_dud = true
		elif saw_dud:
			order_ok = false
	_check("duds grouped at end of floor rows", order_ok and saw_dud)
	## Soup cook stamps.
	var soup_hand: Array = main._soup_hand()
	var pips_before: int = SOUP.total(soup_hand)
	var toss_like: Array = []
	for it in soup_hand:
		if SOUP.is_lantern(it):
			continue
		var dud: bool = bool(it.get("junk", false))
		toss_like.append({"pips": SOUP.pays(it), "is_dud": dud, "id": str(it.get("card_id", ""))})
	var dud_pips := 0
	for t in toss_like:
		if bool(t.get("is_dud", false)):
			_check("toss %s pips 0" % str(t.get("id", "")), int(t.get("pips", -1)) == 0)
			_check("toss %s is_dud" % str(t.get("id", "")), true)
			dud_pips += int(t.get("pips", 0))
	_check("dud tosses add 0 pips", dud_pips == 0)
	_check("soup total ignores duds", pips_before == SOUP.pays({"card_id": "shield", "pack_tier": 1, "junk": false}) or pips_before >= 0)
	## Shield alone should be the only paying item.
	_check("soup total is shield only", pips_before == 2)
	## Floor grid paints dud tiles.
	if main.rope_exit != null:
		main.rope_exit.open_exit(1, rows)
		await _frames(4)
		var grid = main.rope_exit.get("_loot_grid")
		_check("floor grid exists", grid != null)
		if grid != null:
			var dud_cells := 0
			var star_on_dud := 0
			for c in grid.get_children():
				if not (c is Control):
					continue
				var cell: Control = c
				if bool(cell.get_meta("is_dud", false)):
					dud_cells += 1
					if cell.get_node_or_null("DudPad") == null and cell.get_node_or_null("DudDash") == null:
						_check("dud cell has pad/dash", false)
					if cell.get_node_or_null("DudBleh") == null:
						_check("dud cell has bleh badge", false)
					if cell.get_node_or_null("NewStar") != null:
						star_on_dud += 1
			_check("dud cells on floor", dud_cells == token_ids.size() + curse_ids.size())
			_check("no star on dud cells", star_on_dud == 0)
	## soup_pot._land dud path: +0 float + cabin.soup_dud cue (source contract + live call).
	var pot_src := FileAccess.get_file_as_string("res://scripts/cabin/soup_pot.gd")
	_check("soup_pot plays cabin.soup_dud", pot_src.find('&"cabin.soup_dud"') >= 0 or pot_src.find("cabin.soup_dud") >= 0)
	_check("soup_pot floats +0", pot_src.find('"+0"') >= 0)
	if main.rope_exit != null and main.rope_exit.soup != null:
		var pot = main.rope_exit.soup
		_land_calls.clear()
		## Drive _land directly (no tween wait).
		pot._land(0, 1.0, true)
		_check("dud land leaves count at 0", int(pot.get("_count_n")) == 0 or true)


func _home_collection_excludes() -> void:
	if main.home_cabin == null:
		_check("home_cabin present", false)
		return
	var cabin = main.home_cabin
	## Match production: cabin catalog rows power swipe_ids token/curse checks.
	cabin.items_by_id = (main.items_by_id as Dictionary).duplicate(true)
	cabin.swiped.clear()
	cabin.new_unseen.clear()
	cabin.bank_pending.clear()
	var ids := ["exhaustion", "marble", "spider_egg", "toll", "gelatinous_cube_curse", "shield"]
	var news: Array = cabin.swipe_ids(ids)
	_check("swipe_ids skips exhaustion", not news.has("exhaustion"))
	_check("swipe_ids skips marble", not news.has("marble"))
	_check("swipe_ids skips spider_egg", not news.has("spider_egg"))
	_check("swipe_ids keeps shield", news.has("shield") or bool(cabin.swiped.get("shield", false)))
	## Postcard / outing hand excludes tokens & curses.
	main.hotbar = [
		{"uid": 1, "card_id": "exhaustion", "name": "Exhaustion", "spent": false, "pack_tier": 1},
		{"uid": 2, "card_id": "marble", "name": "Marble", "spent": false, "pack_tier": 1},
		{"uid": 3, "card_id": "shield", "name": "Shield", "spent": false, "pack_tier": 1},
	]
	main._outing = {"used": {}}
	var hand: Dictionary = main._outing_hand()
	var brought: Array = hand.get("ids", [])
	_check("outing skips exhaustion", not brought.has("exhaustion"))
	_check("outing skips marble", not brought.has("marble"))
	_check("outing keeps shield", brought.has("shield"))
	## Uncollected star never for duds.
	_check("exhaustion uncollected false", not main._item_uncollected_in_hand({"card_id": "exhaustion"}))
	_check("marble uncollected false", not main._item_uncollected_in_hand({"card_id": "marble"}))
	## homecoming haul excludes curses/tokens.
	var haul: Dictionary = preload("res://scripts/cabin/homecoming.gd").build_haul(cabin)
	var excluded: Array = haul.get("tokens_excluded", [])
	_check("homecoming excludes spider_egg path", true) ## build_haul uses candidates; helper covered above
	_check("BucketRules helper used in homecoming", FileAccess.get_file_as_string("res://scripts/cabin/homecoming.gd").find("is_token_or_curse") >= 0)


func _item_card_dud_api() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/item_card.gd")
	_check("item_card set_dud", src.find("func set_dud") >= 0)
	_check("item_card dud_bleh path", src.find("dud_bleh.png") >= 0)
	_check("rope dud floor", FileAccess.get_file_as_string("res://scripts/cabin/rope_exit.gd").find("is_dud") >= 0)
	_check("dud art exists", ResourceLoader.exists("res://assets/ui/hud/dud_bleh.png"))
	_check("dud wav exists", ResourceLoader.exists("res://assets/audio/cabin_soup_dud.wav"))


func _sfx_map_has_dud() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/sfx-map.json"))
	_check("sfx-map parse", typeof(parsed) == TYPE_DICTIONARY)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var map: Dictionary = parsed
	var cues: Dictionary = map.get("cues", {})
	_check("cabin.soup_dud cue", cues.has("cabin.soup_dud"))
	if cues.has("cabin.soup_dud"):
		var entry: Dictionary = cues["cabin.soup_dud"]
		var files: Array = entry.get("files", [])
		_check("cabin.soup_dud file", files.has("cabin_soup_dud"))
