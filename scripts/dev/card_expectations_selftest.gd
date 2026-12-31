extends SceneTree
## "The card says, the card does." Each case in data/card-expectations.json stages a small
## fight, does a few things, and checks the result against the real game.
## Run: godot --headless --path . --script res://scripts/dev/card_expectations_selftest.gd
## Expect CARD_EXPECTATIONS_OK. EVERY_CARD_ONLY=<id,id> runs just those cards.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const PATH := "res://data/card-expectations.json"

var lib


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("CARD_EXPECTATIONS_FAIL")
		quit(1)
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("cases")) != TYPE_ARRAY:
		print("FAIL the expectations file does not parse")
		print("CARD_EXPECTATIONS_FAIL")
		quit(1)
		return
	var only: PackedStringArray = OS.get_environment("EVERY_CARD_ONLY").split(",", false)
	var ran := 0
	for c in parsed["cases"]:
		if typeof(c) != TYPE_DICTIONARY:
			continue
		var card: String = str(c.get("card", ""))
		if not only.is_empty() and not only.has(card):
			continue
		if c.has("todo"):
			lib.note(card, "still needs its expected result written")
			continue
		ran += 1
		await _case(c)
	lib.summary("CARD_EXPECTATIONS", ran)
	quit(1 if not lib.fails.is_empty() else 0)


func _case(c: Dictionary) -> void:
	var main: Node = lib.main
	var card: String = str(c.get("card", ""))
	var label: String = card if str(c.get("name", "")) == "" else "%s (%s)" % [card, str(c.get("name", ""))]
	var row: Dictionary = main.items_by_id.get(card, main.monsters_by_id.get(card, {}))
	if row.is_empty():
		lib.fail(label, "no such card")
		return
	var printed: String = str(row.get("ability", "")).strip_edges()
	if printed == "---":
		printed = ""
	if printed != str(c.get("says", "")).strip_edges():
		lib.fail(label, "the card's text has changed since this case was written. It now says: \"%s\". Re-read the case, then update its 'says'." % printed)
		return

	var scene: Dictionary = c.get("scene", {})
	var face: String = str(scene.get("face", LIB.PLAIN_A))
	var hand: Array = scene.get("hand", [])
	if not lib.stage([face, LIB.PLAIN_B, LIB.PLAIN_A, LIB.PLAIN_B, LIB.PLAIN_A, LIB.PLAIN_B], face, hand):
		lib.fail(label, "the fight could not be staged")
		return
	main.hp = int(scene.get("hp", 6))
	main.blk = int(scene.get("blk", 0))
	main.moves_left = 3
	if bool(scene.get("spin", false)):
		## Scene hp/blk are the pre-Spin starting numbers.
		main.hp = int(scene.get("hp", 6))
		main.blk = int(scene.get("blk", 0))
		main._refresh()
		var spin_stuck: String = await lib.spin_onto(face)
		if spin_stuck != "":
			lib.fail(label, "the game got stuck on the Spin (%s)" % spin_stuck)
			return
		## Pin only when later steps need a fixed post-Spin baseline (Harpy cost, etc.).
		if bool(scene.get("pin_hp", false)) or not (c.get("do", []) as Array).is_empty():
			main.hp = int(scene.get("hp", 6))
			main.blk = int(scene.get("blk", 0))
			main._refresh()
	lib.set_face(int(scene.get("face_hp", -1)), int(scene.get("face_atk", -1)))
	var faced_uid: int = int(main.wheel[main.facing_index].get("seat_uid", -1)) if main.facing_index >= 0 else -1

	for step in c.get("do", []):
		if typeof(step) != TYPE_DICTIONARY:
			continue
		var stuck := ""
		if step.has("use"):
			var uid: int = lib.uid_of(str(step["use"]))
			if uid < 0:
				lib.fail(label, "%s is not in the hand" % str(step["use"]))
				return
			lib.pick_option = int(step.get("choose", 0))
			lib.pick_option_id = str(step.get("choose_id", ""))
			stuck = await lib.act(func() -> void: await main._use_item(uid))
		elif step.has("end_turn"):
			stuck = await lib.act(func() -> void: await main._on_done(), 40.0)
		else:
			lib.fail(label, "unknown step %s" % str(step))
			return
		if stuck != "":
			lib.fail(label, "the game got stuck (%s)" % stuck)
			return

	## --- Compare. ---
	var faced: Dictionary = {}
	for s in main.wheel:
		if int(s.get("seat_uid", -2)) == faced_uid and str(s.get("kind", "")) == "monster":
			faced = s
	var hand_ids: Array = []
	for it in main.hotbar:
		hand_ids.append(str(it.get("card_id", "")))
	var got := {
		"hp": int(main.hp),
		"blk": int(main.blk),
		"poison": int(main.player_poison),
		"face_hp": int(faced.get("hp", 0)) if not faced.is_empty() else 0,
		"face_atk": int(faced.get("atk", 0)) if not faced.is_empty() else 0,
		"face_gone": faced.is_empty() or int(faced.get("hp", 0)) <= 0,
		"hand_size": hand_ids.size(),
	}
	var wrong: Array = []
	var expect: Dictionary = c.get("expect", {})
	for key in expect.keys():
		var want = expect[key]
		if key == "has":
			if not hand_ids.has(str(want)):
				wrong.append("%s should still be in your hand" % str(want))
		elif key == "lacks":
			if hand_ids.has(str(want)):
				wrong.append("%s should have left your hand" % str(want))
		elif not got.has(key):
			wrong.append("unknown check '%s'" % key)
		elif typeof(want) == TYPE_BOOL:
			if bool(got[key]) != bool(want):
				wrong.append("%s should be %s, the game says %s" % [key, str(want), str(got[key])])
		elif int(got[key]) != int(want):
			wrong.append("%s should be %d, the game says %d" % [key, int(want), int(got[key])])
	if not wrong.is_empty():
		lib.fail(label, "; ".join(wrong))
