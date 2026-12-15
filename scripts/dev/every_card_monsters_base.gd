extends SceneTree
## Shared body of the two every-monster tests (it is split in two so each half fits the
## smoke run's time limit):
##   every_card_monsters_selftest.gd         it arrives, you Spin onto it, it swings
##   every_card_monsters_beaten_selftest.gd  a second fight, in which it is beaten
## Fails if the game gets stuck at any step, or the monster has no picture or rule text.
## EVERY_CARD_ONLY=<id,id> runs just those.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const HAND := ["shield", "double_axe", "throwing_knife"]

var lib


## "meet" or "beaten". The two test scripts differ only in this.
func part() -> String:
	return "meet"


func mark() -> String:
	return "EVERY_MONSTER" if part() == "meet" else "EVERY_MONSTER_BEATEN"


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(mark() + "_FAIL")
		quit(1)
		return
	var ids: Array = lib.ids_to_run("monsters")
	for id in ids:
		if part() == "meet":
			await _meet(str(id))
		else:
			await _beaten(str(id))
	lib.summary(mark(), ids.size())
	quit(1 if not lib.fails.is_empty() else 0)


func _wheel_for(id: String) -> Array:
	return [id, LIB.PLAIN_A, LIB.PLAIN_B, LIB.PLAIN_A, LIB.PLAIN_B, LIB.PLAIN_A]


func _meet(id: String) -> void:
	var main: Node = lib.main
	var row: Dictionary = main.monsters_by_id.get(id, {})
	if row.is_empty():
		lib.fail(id, "not in the card list")
		return

	## --- Picture, movement, sound. ---
	var idle: Array = main.art.monster_idle(id)
	if idle.is_empty() or idle[0] == null:
		lib.fail(id, "has no picture, not even the stand-in")
	elif main.art.is_placeholder(idle[0]):
		lib.note(id, "is wearing the stand-in picture")
	elif idle.size() < 2:
		lib.note(id, "has a still picture but no idle movement")
	lib.check_sound("monsters", id)

	## --- It arrives, and you Spin onto it. ---
	if not lib.stage(_wheel_for(id), id, HAND):
		lib.fail(id, "the fight could not be staged")
		return
	var seat: int = lib.seat_of(id)
	var rule: Dictionary = main._monster_rule(main.wheel[seat])
	var printed: String = str(row.get("ability", "")).strip_edges()
	if str(rule.get("title", "")).strip_edges() == "":
		lib.fail(id, "has no name when inspected")
	if printed != "" and printed != "---" and str(rule.get("speech", "")).strip_edges() == "":
		lib.fail(id, "has an ability but shows no rule text when inspected")
	main.hp = 6
	main.blk = 0
	main.moves_left = 3
	main.wheel[seat]["spin_locked"] = false
	main.facing_index = -1
	main.phase = "ready"
	main._refresh()
	var stuck: String = await lib.act(func() -> void: await main._maybe_enter_gains(seat))
	if stuck != "":
		lib.fail(id, "the game got stuck when it arrived (%s)" % stuck)
		return
	seat = lib.seat_of(id)
	if seat < 0 or str(main.phase) != "ready":
		lib.note(id, "arriving left the game in phase '%s'" % str(main.phase))
	else:
		stuck = await lib.spin_onto(id)
		if stuck != "":
			lib.fail(id, "the game got stuck after Spinning onto it (%s)" % stuck)
			return

	## --- It takes its swing. ---
	if str(main.phase) == "fighting" and main.facing_index >= 0:
		if str(main.wheel[main.facing_index].get("card_id", "")) != id:
			lib.note(id, "the Spin ended facing something else")
		stuck = await lib.act(func() -> void: await main._on_done(), 40.0)
		if stuck != "":
			lib.fail(id, "the game got stuck after its swing (%s)" % stuck)
			return
	else:
		lib.note(id, "no fight after the Spin (phase '%s')" % str(main.phase))



func _beaten(id: String) -> void:
	var main: Node = lib.main
	if not main.monsters_by_id.has(id):
		lib.fail(id, "not in the card list")
		return
	if not lib.stage(_wheel_for(id), id, HAND):
		lib.fail(id, "the fight could not be staged")
		return
	main.hp = 6
	main.blk = 0
	lib.set_face(1, -1)
	var axe: int = lib.uid_of("double_axe")
	var stuck: String = await lib.act(func() -> void: await main._use_item(axe), 40.0)
	if stuck != "":
		lib.fail(id, "the game got stuck when it was beaten (%s)" % stuck)
		return
	var still: int = lib.seat_of(id)
	if still >= 0 and int(main.wheel[still].get("hp", 0)) > 0 and still == main.facing_index:
		lib.note(id, "survived a hit that should have beaten it (may be its rule)")
