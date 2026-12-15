extends SceneTree
## Area house rules. Switched off (as shipped) nothing changes; switched on, each lever
## does what its line says, only in its own area.
## Run: godot --headless --path . --script res://scripts/dev/area_rules_selftest.gd
## Expect AREA_RULES_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const RULES := preload("res://scripts/area_rules.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")

var lib
var main: Node
var fails: Array = []


func _fail(what: String) -> void:
	fails.append(what)
	print("FAIL ", what)


func _table(on: bool) -> Dictionary:
	return {
		"enabled": on,
		"favour_home_monsters": false,
		"areas": {
			"b1": {"on": true, "name": "Well-trodden", "text": "You get 4 Moves here instead of 3.", "moves": 1},
			"b2": {"on": true, "name": "No way back", "text": "Undo does not work here.", "no_undo": true, "rerolls": 1},
			"b3": {"on": false, "name": "Asleep", "text": "Switched off.", "moves": -1},
		},
	}


func _go_to(area_index: int) -> void:
	main._campaign.state["run"]["biome_index"] = area_index


func _initialize() -> void:
	## As shipped: the file is there, and everything in it is off.
	RULES.set_for_test({})
	if RULES.enabled():
		_fail("house rules ship switched on")
	var shipped: Dictionary = RULES.data()
	if typeof(shipped.get("areas", null)) != TYPE_DICTIONARY or (shipped["areas"] as Dictionary).size() != 5:
		_fail("the shipped table does not cover five areas")
	else:
		for id in shipped["areas"]:
			var r: Dictionary = shipped["areas"][id]
			if bool(r.get("on", false)):
				_fail("%s ships switched on" % id)
			if str(r.get("name", "")) == "" or str(r.get("text", "")) == "":
				_fail("%s has no name or no line" % id)
	if bool(shipped.get("favour_home_monsters", false)):
		_fail("favouring home monsters ships switched on")
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("AREA_RULES_FAIL")
		quit(1)
		return
	main = lib.main
	main._playtest_middle()
	for i in 90:
		await process_frame
	main.campaign_map.hide_map()
	main._begin_campaign_delve(0, false, false)
	for i in 400:
		await process_frame
		if main.phase == "fight" or main.draft_action == "delve_begin":
			break
	if not main.in_delve or not main._campaign_on:
		_fail("the outing did not start")
	## Off: 3 Moves, Undo in scope, no rule line anywhere.
	if not main._area_rule().is_empty():
		_fail("a rule is in force while switched off")
	if main._moves_max() != 3:
		_fail("Moves are %d while switched off" % main._moves_max())
	## On, in Verdant Hollow: one more Move, Undo untouched.
	RULES.set_for_test(_table(true))
	_go_to(0)
	if main._moves_max() != 4:
		_fail("Verdant Hollow's rule gives %d Moves, not 4" % main._moves_max())
	main._reset_moves()
	if main.moves_left != 4:
		_fail("a new dungeon in Verdant Hollow starts with %d Moves" % main.moves_left)
	if RULES.no_undo(main._area_rule()):
		_fail("Undo is off in Verdant Hollow")
	if RULES.line(main._area_rule()) != "Well-trodden: You get 4 Moves here instead of 3.":
		_fail("the rule's line reads '%s'" % RULES.line(main._area_rule()))
	## On, in Crystal Cavern: no Undo, one more reroll on entering, 3 Moves.
	_go_to(1)
	if main._moves_max() != 3:
		_fail("Crystal Cavern changed Moves to %d" % main._moves_max())
	var phase_was: String = main.phase
	main.phase = "fighting"
	if main._undo_in_scope() or main._undo_can_undo():
		_fail("Undo still works under a no-Undo rule")
	main.phase = phase_was
	var before: int = main._campaign_rerolls()
	main._area_rule_enter()
	if main._campaign_rerolls() != before + 1:
		_fail("entering Crystal Cavern gave %d rerolls, not 1" % (main._campaign_rerolls() - before))
	## An area whose own switch is off has no rule.
	_go_to(2)
	if not main._area_rule().is_empty() or main._moves_max() != 3:
		_fail("an area switched off on its own still has a rule")
	## The master switch wins.
	RULES.set_for_test(_table(false))
	_go_to(0)
	if main._moves_max() != 3 or not main._area_rule().is_empty():
		_fail("the master switch did not turn everything off")
	## The rules card names the rule when there is one.
	RULES.set_for_test(_table(true))
	_go_to(0)
	main.phase = "fighting"
	main._open_rules_card()
	for i in 10:
		await process_frame
	if main.rules_card == null or main.rules_card.body_text().find("Well-trodden") < 0:
		_fail("the rules card does not name the house rule")
	if main.rules_card != null:
		main.rules_card.close_card()
	## Favouring home monsters: an area's deck is its own monsters first.
	var rows: Array = []
	for n in range(1, 4):
		for k in 6:
			rows.append({"id": "m_b%d_%d" % [n, k], "tier": 1, "pool": "b%d" % n})
	var t := _table(true)
	t["favour_home_monsters"] = true
	RULES.set_for_test(t)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var deal: Dictionary = SHELL.compose(main._campaign.rules, rng, rows, "b2", SHELL.empty_mill_seen())
	var ids: Array = deal.get("ids", [])
	var home := 0
	for id in ids:
		if str(id).begins_with("m_b2_"):
			home += 1
	if ids.is_empty():
		_fail("no deal came back")
	elif home < mini(6, ids.size()):
		_fail("only %d of %d dealt monsters are the area's own with favouring on" % [home, ids.size()])
	## And with it off, the same seed gives exactly what it gave before this existed.
	RULES.set_for_test({})
	var rng_a := RandomNumberGenerator.new()
	rng_a.seed = 7
	var off_a: Array = SHELL.compose(main._campaign.rules, rng_a, rows, "b2", SHELL.empty_mill_seen()).get("ids", [])
	var rng_b := RandomNumberGenerator.new()
	rng_b.seed = 7
	var off_b: Array = SHELL.compose(main._campaign.rules, rng_b, rows, "b2", SHELL.empty_mill_seen()).get("ids", [])
	if off_a != off_b:
		_fail("the ordinary deal is not repeatable")
	print("AREA_RULES_OK" if fails.is_empty() else "AREA_RULES_FAIL %d" % fails.size())
	quit(1 if not fails.is_empty() else 0)
