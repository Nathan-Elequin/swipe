extends SceneTree
## The small ability vocabulary: an item whose behaviour is a list of plain steps
## (attack, block, heal, draw, and Keep) works with no code of its own.
## The cards here exist only inside this test.
## Run: godot --headless --path . --script res://scripts/dev/item_recipe_selftest.gd
## Expect ITEM_RECIPE_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const RECIPE := preload("res://scripts/item_recipe.gd")

var lib
var main: Node
var fails: Array = []


func _fail(what: String) -> void:
	fails.append(what)
	print("FAIL ", what)


func _add_card(id: String, text: String, ops: Dictionary) -> void:
	var card: Dictionary = (main.items_by_id["shield"] as Dictionary).duplicate(true)
	card["id"] = id
	card["name"] = id.capitalize()
	card["ability"] = text
	card["ops"] = ops
	main.items_by_id[id] = card


func _in_hand(id: String) -> bool:
	return lib.uid_of(id) >= 0


func _use(id: String) -> String:
	var uid: int = lib.uid_of(id)
	if uid < 0:
		return "not in hand"
	return await lib.act(func() -> void: await main._use_item(uid))


func _initialize() -> void:
	## The rules on their own.
	var good := {"kind": "recipe", "steps": [{"do": "attack", "n": 3}, {"do": "block", "n": 2}], "keep": true}
	if not RECIPE.problems(good).is_empty():
		_fail("a good recipe was faulted: %s" % str(RECIPE.problems(good)))
	if RECIPE.words(good) != "3 Attack. Gain 2 Block. Keep.":
		_fail("in card words it reads '%s'" % RECIPE.words(good))
	for bad in [
		{"kind": "recipe"},
		{"kind": "recipe", "steps": []},
		{"kind": "recipe", "steps": [{"do": "explode", "n": 3}]},
		{"kind": "recipe", "steps": [{"do": "attack", "n": 99}]},
		{"kind": "recipe", "steps": [{"do": "draw", "n": 1}, {"do": "block", "n": 2}]},
		{"kind": "recipe", "steps": [{"do": "draw", "n": 1}], "keep": true},
		{"kind": "recipe", "steps": [{"do": "block"}, {"do": "block"}, {"do": "block"}, {"do": "block"}, {"do": "block"}]},
	]:
		if RECIPE.problems(bad).is_empty():
			_fail("a bad recipe passed: %s" % str(bad))
	if RECIPE.keeps({"kind": "recipe", "steps": [{"do": "draw", "n": 1}], "keep": true}):
		_fail("a draw item claims to Keep")
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("ITEM_RECIPE_FAIL")
		quit(1)
		return
	main = lib.main
	## Every recipe card that is really in the catalog must be well formed.
	for id in main.items_by_id:
		var ops: Variant = (main.items_by_id[id] as Dictionary).get("ops", {})
		if typeof(ops) == TYPE_DICTIONARY and RECIPE.is_recipe(ops):
			for p in RECIPE.problems(ops):
				_fail("%s: %s" % [id, p])
	_add_card("test_jab_guard", "2 Attack. Gain 3 Block.", {"kind": "recipe", "steps": [{"do": "attack", "n": 2}, {"do": "block", "n": 3}]})
	_add_card("test_kettle", "Gain 2 Block. Heal 1. Keep.", {"kind": "recipe", "steps": [{"do": "block", "n": 2}, {"do": "heal", "n": 1}], "keep": true})
	_add_card("test_big_swing", "5 Attack. Gain 4 Block.", {"kind": "recipe", "steps": [{"do": "attack", "n": 5}, {"do": "block", "n": 4}]})
	_add_card("test_tonic", "Heal 1. Draw an Item.", {"kind": "recipe", "steps": [{"do": "heal", "n": 1}, {"do": "draw", "n": 1}]})

	## 1. Attack then Block, used once.
	if not lib.stage(["golem", "goblin", "skeleton"], "golem", ["test_jab_guard", "shield"]):
		_fail("could not set up fight 1")
	else:
		lib.set_face(8, 2)
		main.blk = 0
		var view: Dictionary = main._item_view(main._find_item(lib.uid_of("test_jab_guard")))
		if str(view.get("kind", "")) != "ATK" or str(view.get("number", "")) != "2":
			_fail("the badge shows %s %s, not ATK 2" % [str(view.get("kind", "")), str(view.get("number", ""))])
		var jab: Dictionary = main._find_item(lib.uid_of("test_jab_guard"))
		if not main._item_deals_attack(jab) or main._item_atk_score(jab) < 2:
			_fail("a recipe with an Attack step is not counted as an Attack item")
		var stuck: String = await _use("test_jab_guard")
		if stuck != "":
			_fail("fight 1 got stuck: " + stuck)
		var f: int = main.facing_index
		if int(main.wheel[f].get("hp", -1)) != 6:
			_fail("2 Attack on 8 HP left %d" % int(main.wheel[f].get("hp", -1)))
		if main.blk != 3:
			_fail("Gain 3 Block gave %d" % main.blk)
		if _in_hand("test_jab_guard"):
			_fail("a use-once recipe item is still in the hand")

	## 2. Block, Heal, Keep.
	if not lib.stage(["golem", "goblin", "skeleton"], "golem", ["test_kettle", "shield"]):
		_fail("could not set up fight 2")
	else:
		lib.set_face(8, 2)
		main.blk = 0
		main.hp = 3
		var kettle: Dictionary = main._find_item(lib.uid_of("test_kettle"))
		if main._item_deals_attack(kettle) or main._item_atk_score(kettle) >= 0:
			_fail("a recipe with no Attack step is counted as an Attack item")
		if not main._item_has_keep(kettle):
			_fail("a Keep recipe is not counted as a Keep item")
		var stuck2: String = await _use("test_kettle")
		if stuck2 != "":
			_fail("fight 2 got stuck: " + stuck2)
		if main.blk != 2:
			_fail("Gain 2 Block gave %d" % main.blk)
		if main.hp != 4:
			_fail("Heal 1 from 3 HP gave %d" % main.hp)
		if not _in_hand("test_kettle"):
			_fail("a Keep recipe item left the hand")

	## 3. An Attack that beats the monster stops the steps after it.
	if not lib.stage(["golem", "goblin", "skeleton"], "golem", ["test_big_swing", "shield"]):
		_fail("could not set up fight 3")
	else:
		lib.set_face(3, 2)
		main.blk = 0
		var stuck3: String = await _use("test_big_swing")
		if stuck3 != "":
			_fail("fight 3 got stuck: " + stuck3)
		if main.blk != 0:
			_fail("Block was gained after the Attack had already ended the fight (%d)" % main.blk)
		if _in_hand("test_big_swing"):
			_fail("the item that ended the fight is still in the hand")

	## 4. Heal, then Draw: the item goes, a new one comes.
	if not lib.stage(["golem", "goblin", "skeleton"], "golem", ["test_tonic", "shield"]):
		_fail("could not set up fight 4")
	else:
		lib.set_face(8, 2)
		main.hp = 2
		## A staged fight has no loot to draw from; give it some.
		main.item_pool.clear()
		main.item_pool.append("sai")
		main.item_pool.append("breastplate")
		var before: int = main.hotbar.size()
		var stuck4: String = await _use("test_tonic")
		if stuck4 != "":
			_fail("fight 4 got stuck: " + stuck4)
		if main.hp != 3:
			_fail("Heal 1 from 2 HP gave %d" % main.hp)
		if _in_hand("test_tonic"):
			_fail("the draw item is still in the hand")
		if main.hotbar.size() != before:
			_fail("the hand went from %d to %d items; it should lose one and draw one" % [before, main.hotbar.size()])
	for id in ["test_jab_guard", "test_kettle", "test_big_swing", "test_tonic"]:
		main.items_by_id.erase(id)
	print("ITEM_RECIPE_OK" if fails.is_empty() else "ITEM_RECIPE_FAIL %d" % fails.size())
	quit(1 if not fails.is_empty() else 0)
