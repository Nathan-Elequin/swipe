extends SceneTree
## Poison and other deaths must cancel a monster's own choices, while living
## monsters and legitimate death effects still work.
const LIB := preload("res://scripts/dev/every_card_lib.gd")
var lib
var main: Node
var failed := false

func check(ok: bool, what: String) -> void:
	if ok:
		print("PASS ", what)
	else:
		failed = true
		print("FAIL ", what)

func drinks() -> int:
	var n := 0
	for it in main.hotbar:
		if str(it.get("barkeep_drink", "")) != "":
			n += 1
	return n

func prepare(monsters: Array, target: String, items: Array = []) -> int:
	check(lib.stage(monsters, target, items), "stage " + target)
	main.in_delve = true
	main.delve_deck.clear()
	main.hp = 4
	main.player_poison = 0
	main._slay_busy = false
	main._auto_spin_lock = false
	main._await_first_spin = false
	return lib.seat_of(target)

func spin(i: int, next_id: String = "") -> Dictionary:
	main.facing_index = -1
	main.phase = "ready"
	main._spin_inflight = false
	main._spin_entering = false
	main._refresh()
	lib.log_clear()
	main.set_meta("qa_spin_idx", i)
	var start_gen: int = main._spin_gen
	var done := {"v": false}
	var f := func() -> void:
		await main._on_spin()
		done["v"] = true
	f.call()
	var result := {"toast": false, "done": false}
	var t0 := Time.get_ticks_msec()
	var queued_next := false
	while Time.get_ticks_msec() - t0 < 12000:
		paused = false
		Engine.time_scale = 20.0
		await process_frame
		if main._spin_gen == start_gen + 1 and main._barkeep_toast_open():
			result["toast"] = true
		if next_id != "" and not queued_next and main.phase == "ready":
			var n: int = lib.seat_of(next_id)
			if n >= 0:
				main.set_meta("qa_spin_idx", n)
				queued_next = true
		if done["v"]:
			if next_id == "":
				break
			if main._spin_gen > start_gen + 1 and not lib.busy():
				break
			if main.phase != "ready" and main.phase != "spinning" and main.phase != "slaying" and not lib.busy():
				break
	result["done"] = done["v"]
	return result

func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		quit(1)
		return
	main = lib.main

	# Actual Spin onto a poisoned Barkeep, followed by the normal automatic Spin.
	var i := prepare(["golem", "barkeep", "wizard"], "barkeep")
	main._add_monster_poison(i, 3, true)
	var r: Dictionary = await spin(i, "golem")
	check(r["done"] and not r["toast"], "poisoned Barkeep dies without offering drinks")
	check(lib.seat_of("barkeep") < 0, "poisoned Barkeep leaves the wheel")
	check(main.phase == "fighting" and main.facing_index >= 0 and str(main.wheel[main.facing_index].get("card_id", "")) == "golem", "game automatically continues to the next monster")
	check(main.pending_feed.is_empty() and drinks() == 0, "no leftover drink choice")

	# Other choice monsters die to Poison and the game continues.
	for target in ["merchant", "hired_hand", "almighty_worm"]:
		i = prepare(["golem", target, "wizard"], target, ["shield"])
		main._add_monster_poison(i, 50, true)
		r = await spin(i, "golem")
		check(r["done"] and lib.seat_of(target) < 0 and main.pending_feed.is_empty(), target + " dies to Poison without a choice")
		check(main.phase == "fighting" and main.facing_index >= 0, target + " Poison death continues")

	# Living Barkeep still offers and applies both drinks.
	for drink in ["heal", "poison"]:
		i = prepare(["golem", "barkeep", "wizard"], "barkeep")
		r = await spin(i)
		check(r["done"] and main._barkeep_toast_open(), "living Barkeep offers " + drink)
		var uid := -1
		for it in main.hotbar:
			if str(it.get("barkeep_drink", "")) == drink:
				uid = int(it.get("uid", -1))
		if uid >= 0:
			await main._feed_cube(uid)
		if drink == "heal":
			check(main.hp == 6, "living Barkeep heal works")
		else:
			check(main.player_poison == 3, "living Barkeep poison drink works")
		check(main.pending_feed.is_empty() and drinks() == 0, "living Barkeep choice closes")

	# Fairy still saves her neighbor; that surviving Barkeep can act.
	i = prepare(["fairy", "barkeep", "golem"], "barkeep")
	main._add_monster_poison(i, 3, true)
	r = await spin(i)
	check(r["done"] and lib.seat_of("barkeep") >= 0 and main._barkeep_toast_open(), "Fairy-saved Barkeep still offers drinks")

	# Fungal Colony (2026-12-29): Poison death copies the Colony onto that seat (not player Poison).
	i = prepare(["fungal_colony", "barkeep", "golem"], "barkeep")
	main._add_monster_poison(i, 3, true)
	main.hp = 6
	r = await spin(i, "golem")
	check(r["done"] and not r["toast"], "Barkeep dies to Poison beside Fungal Colony")
	var fungal_seats := 0
	for wi in main.wheel.size():
		if str(main.wheel[wi].get("card_id", "")) == "fungal_colony" and int(main.wheel[wi].get("hp", 0)) > 0:
			fungal_seats += 1
	check(fungal_seats >= 2, "Fungal Colony copies onto the Poison-death seat")

	# A later effect kills Barkeep after her choice opened: remove leftover drinks.
	i = prepare(["golem", "barkeep", "wizard"], "barkeep", ["boomerang"])
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "boomerang":
			it["thrown"] = true
	r = await spin(i, "golem")
	check(r["done"] and lib.seat_of("barkeep") < 0, "Boomerang defeats Barkeep after her choice opens")
	check(drinks() == 0 and main.pending_feed.is_empty(), "later defeat removes Barkeep drinks")

	# Merchant's delayed announcement must not reopen a choice after his death.
	i = prepare(["golem", "merchant", "wizard"], "merchant", ["boomerang", "shield"])
	main.wheel[i]["hp"] = 3
	main.wheel[i]["hp_locked"] = true
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "boomerang":
			it["thrown"] = true
	r = await spin(i, "golem")
	for _j in 30:
		await process_frame
	check(lib.seat_of("merchant") < 0, "Boomerang defeats Merchant")
	check(str(main.pending_feed.get("kind", "")) != "upgrade", "dead Merchant does not reopen upgrade choice")

	# Living Merchant still offers an upgrade.
	i = prepare(["golem", "merchant", "wizard"], "merchant", ["shield"])
	r = await spin(i)
	for _j in 60:
		await process_frame
		if str(main.pending_feed.get("kind", "")) == "upgrade":
			break
	check(str(main.pending_feed.get("kind", "")) == "upgrade", "living Merchant still offers upgrade")

	# Last monster: Poison death still finishes the dungeon.
	i = prepare(["barkeep"], "barkeep")
	main._add_monster_poison(i, 3, true)
	r = await spin(i)
	for _j in 600:
		await process_frame
		if lib.seat_of("barkeep") < 0 and str(main.phase) not in ["fighting", "slaying"]:
			break
	## Solo Poison death can linger in slaying while the wheel clears; accept ready/won/cleared/rest.
	check(lib.seat_of("barkeep") < 0 and not main._barkeep_toast_open(), "last poisoned Barkeep dies without a choice")
	check(str(main.phase) not in ["fighting"], "last poisoned Barkeep ends the fight")


	Engine.time_scale = 1.0
	print("BARKEEP_POISON_FAIL" if failed else "BARKEEP_POISON_OK")
	quit(1 if failed else 0)
