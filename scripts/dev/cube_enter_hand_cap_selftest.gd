## Gelatinous Cube entering the hotbar counts as gaining an item: full hand asks which item to discard.
## Run: godot --headless --path . --script res://scripts/dev/cube_enter_hand_cap_selftest.gd
extends SceneTree
const LIB := preload("res://scripts/dev/every_card_lib.gd")
var lib

func _hand() -> String:
	var names: Array = []
	for it in lib.main.hotbar:
		names.append(str(it.get("name", it.get("card_id", "?"))))
	return "%d: %s" % [lib.main.hotbar.size(), ", ".join(names)]

func _run_case(tag: String, items: Array) -> void:
	var main: Node = lib.main
	lib.stage(["gelatinous_cube", "golem", "wizard", "golem", "wizard", "golem"], "golem", items)
	var seat: int = lib.seat_of("gelatinous_cube")
	main.wheel[seat]["cube_entered"] = false
	print(tag, " before ", _hand())
	var done := {"v": false}
	var run := func() -> void:
		await main._maybe_cube_enter_become_item(seat)
		done["v"] = true
	run.call()
	var asked := false
	var t0 := Time.get_ticks_msec()
	while not done["v"] and Time.get_ticks_msec() - t0 < 25000:
		await process_frame
		if not main.pending_feed.is_empty():
			asked = true
			print(tag, " ASKED kind=", main.pending_feed.get("kind"), " choices=", (main.pending_feed.get("uids", []) as Array).size(), " hand ", _hand())
			# player picks the FIRST offered item (not the newest)
			var uids: Array = main.pending_feed.get("uids", [])
			if not uids.is_empty() and main.has_method("_feed_bell_overlay"):
				main._feed_bell_overlay(int(uids[0]))
			else:
				print(tag, " no pick method")
				break
		elif lib.asking() != "":
			print(tag, " other ask ", lib.asking())
			break
	print(tag, " done=", done["v"], " asked=", asked, " after ", _hand())

func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("BOOT_FAIL")
		quit(1)
		return
	var main: Node = lib.main
	print("HAND_LIMIT=", main.HAND_LIMIT, " has _feed_bell_overlay=", main.has_method("_feed_bell_overlay"))
	await _run_case("FULL", ["cleaver", "grimoire", "spiked_shield", "bola", "sai", "scythe", "tesla_coil", "polymorph", "swift_sneaks", "rubber_vest", "longbow"])
	await _run_case("ROOM", ["cleaver", "grimoire", "spiked_shield"])
	print("CUBE_ENTER_HAND_CAP_DONE")
	quit(0)
