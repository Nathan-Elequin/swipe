extends SceneTree
## Pictures for Wave 3 Batch 2 (combat rules, monsters and bugs). Needs a window (not
## --headless); point the save folder somewhere else first.
## godot --path . --resolution 1680x1040 --script res://scripts/dev/wave3_batch2_shots.gd -- <folder> [which]
## `which` picks pictures by number ("1,4"); leave it out for all five.
const LIB := preload("res://scripts/dev/every_card_lib.gd")
var lib
var main
var dir := ""
var which := ""


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	dir = args[0]
	which = args[1] if args.size() > 1 else ""
	DisplayServer.window_set_size(Vector2i(1680, 1040))
	lib = LIB.new()
	if not await lib.boot(self):
		quit(1)
		return
	main = lib.main
	main.rng.seed = 20261226
	seed(20261226)
	Engine.time_scale = 1.0
	Engine.max_fps = 60
	await _run()
	## Skips the known slow crash on quit.
	OS.kill(OS.get_process_id())
	quit(0)


func _want(n: String) -> bool:
	return which == "" or which.split(",").has(n)


func _run() -> void:
	main._playtest_middle()
	await _wait(20)
	_clear_screens()
	if _want("1"):
		await _shot_vest()
	if _want("5"):
		await _shot_saucer()
	if _want("2"):
		await _shot_bookworm()
	if _want("3") or _want("4"):
		await _shot_phoenix_and_postcard()


func _clear_screens() -> void:
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier"]:
		if main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false
	if main.campaign_map != null:
		main.campaign_map.hide_map()
	if main.home_cabin != null:
		main.home_cabin.visible = false
	main._playtest_boot = false
	paused = false


## A staged fight at the game's own speed, with its real animations.
func _stage(monsters: Array, face: String, items: Array) -> void:
	lib.stage(monsters, face, items)
	main.wheel_view.set_meta("qa_instant", false)
	Engine.time_scale = 1.0
	main.in_delve = true
	main.delve_deck.clear()
	main.hp = 6
	main.moves_left = 4
	main._refresh()
	await _wait(40)


## Run `step`; call `on_frame` every frame until it returns true or `frames` pass.
func _watch(step: Callable, on_frame: Callable, frames: int = 1800) -> bool:
	var done := {"v": false}
	var go := func() -> void:
		await step.call()
		done["v"] = true
	go.call()
	var asked := 0
	for i in frames:
		paused = false
		Engine.time_scale = 1.0
		await process_frame
		if await on_frame.call(done["v"]):
			return true
		if lib.asking() != "":
			asked += 1
			if asked >= 30:
				asked = 0
				var ask: String = lib.asking()
				await lib.run(func() -> void: await lib._answer(ask), 15.0)
				Engine.time_scale = 1.0
		else:
			asked = 0
	return false


func _quiet() -> bool:
	return str(main.phase) == "fighting" and main.facing_index >= 0 and not lib.busy()


## 01: Rubber Vest waiting. The Spin after it lands on a Wizard that poison kills, so the
## wheel spins again with the vest's picture still pinned to the Block shield.
func _shot_vest() -> void:
	await _stage(["golem", "wizard", "golem", "golem", "sandbag", "dire_wolf"], "golem", ["rubber_vest", "shield", "dagger"])
	var w: int = lib.seat_of("wizard")
	main.wheel[w]["hp"] = 1
	main.wheel[w]["poison"] = 3
	main.wheel[w]["poisoned"] = true
	main._refresh()
	await _wait(20)
	main.set_meta("qa_spin_idx", w)
	var state := {"taken": false, "gen": int(main._spin_gen), "held": 0}
	await _watch(func() -> void: await main._use_item(lib.uid_of("rubber_vest")), func(finished: bool) -> bool:
		if bool(main._rubber_vest_due) and main.take_arc.has_pending_badge() and not state["taken"]:
			## The second Spin of the chain is turning: the Wizard is gone, the vest waits.
			if int(main._spin_gen) - int(state["gen"]) >= 2 and str(main.phase) == "spinning":
				state["held"] = int(state["held"]) + 1
				if int(state["held"]) >= 12:
					state["taken"] = true
					print("vest badge rect ", main.take_arc.pending_badge_global_rect(), " shield ", main.take_arc.get_global_rect(), " spins ", int(main._spin_gen) - int(state["gen"]))
					await shot("01_rubber_vest_pending")
		return finished and not bool(main._rubber_vest_due) and _quiet()
	)
	if main.has_meta("qa_spin_idx"):
		main.remove_meta("qa_spin_idx")
	if not state["taken"]:
		print("MISSED 01: the vest never waited through a second Spin")
	print("vest after: due ", main._rubber_vest_due, " badge ", main.take_arc.has_pending_badge(), " phase ", main.phase)
	await _wait(60)


## 05: Flying Saucer's Block arriving on the Block shield after the Spin.
func _shot_saucer() -> void:
	await _stage(["golem", "dire_wolf", "golem", "fairy"], "golem", ["flying_saucer", "shield", "dagger"])
	var state := {"taken": false, "fx": int(main._saucer_fx_count), "held": 0}
	await _watch(func() -> void: await main._use_item(lib.uid_of("flying_saucer")), func(finished: bool) -> bool:
		if int(main._saucer_fx_count) > int(state["fx"]) and not state["taken"]:
			state["held"] = int(state["held"]) + 1
			if int(state["held"]) >= 22:
				state["taken"] = true
				await shot("05_flying_saucer_block_arrives")
		return finished and int(main._saucer_blk_due) == 0 and _quiet() and bool(state["taken"])
	)
	if not state["taken"]:
		print("MISSED 05: the Block's arrival was never shown")
	print("saucer after: blk ", main.blk, " phase ", main.phase)
	await _wait(60)


## 02: Bookworm's Paper Cut: a light ray to its HP, no slash portrait.
func _shot_bookworm() -> void:
	await _stage(["golem", "bookworm", "dire_wolf", "fairy"], "golem", ["shield", "dagger", "net", "marble"])
	var state := {"taken": false, "fx": int(main._paper_cut_fx_count), "held": 0}
	var uid: int = lib.uid_of("shield")
	await _watch(func() -> void: await main._discard_from_hand(uid), func(finished: bool) -> bool:
		if int(main._paper_cut_fx_count) > int(state["fx"]) and not state["taken"]:
			state["held"] = int(state["held"]) + 1
			if int(state["held"]) >= 9:
				state["taken"] = true
				var slash_up: bool = main.ability_slash != null and main.ability_slash.has_method("is_busy") and bool(main.ability_slash.is_busy())
				print("paper cut: slash portrait showing ", slash_up, " portraits so far ", int(main._announce_counts.get("bookworm", 0)))
				await shot("02_bookworm_paper_cut")
		return finished and bool(state["taken"]) and not bool(main._bookworm_paper_cut_busy)
	, 600)
	if not state["taken"]:
		print("MISSED 02: Paper Cut never played")
	var b: int = lib.seat_of("bookworm")
	print("bookworm after: hp ", main.wheel[b].get("hp", "?") if b >= 0 else "gone", " portraits ", int(main._announce_counts.get("bookworm", 0)))
	await _wait(60)


## 03 and 04: Phoenix is the last monster. Its Egg is drawn and fought; then the outing's
## postcard lists each Boss once.
func _shot_phoenix_and_postcard() -> void:
	main.in_tutorial = false
	main._outing_begin()
	## An earlier dungeon of this outing: Dragon was dealt, Polymorph made it a Golem.
	await _stage(["dragon", "golem", "golem"], "dragon", ["polymorph", "glass_cannon"])
	main._outing_seed_dungeon()
	await _watch(func() -> void: await main._use_item(lib.uid_of("polymorph")), func(finished: bool) -> bool: return finished and _quiet(), 900)
	if main.facing_index >= 0:
		main.wheel[main.facing_index]["hp"] = 1
	await _watch(func() -> void: await main._use_item(lib.uid_of("glass_cannon")), func(finished: bool) -> bool: return finished and _quiet(), 1200)
	main._outing_note_clear()
	main.dungeons_cleared += 1
	print("after dungeon one: bosses ", main._outing.get("bosses", []))
	## This dungeon: Phoenix is the last monster on the wheel, nothing left in the deck.
	await _stage(["phoenix"], "phoenix", ["glass_cannon", "glass_cannon", "glass_cannon", "glass_cannon", "shield"])
	main._outing_seed_dungeon()
	main.wheel[main.facing_index]["hp"] = 1
	main._refresh()
	await _wait(30)
	var cleared0: int = int(main.dungeons_cleared)
	await _watch(func() -> void: await main._use_item(lib.uid_of("glass_cannon")), func(finished: bool) -> bool: return finished and _quiet(), 1800)
	await _wait(50)
	var face: String = str(main.wheel[main.facing_index].get("card_id", "")) if main.facing_index >= 0 else "none"
	print("after Phoenix: facing ", face, " phase ", main.phase, " in_delve ", main.in_delve, " cleared ", int(main.dungeons_cleared) - cleared0, " deck ", main.delve_deck, " transit ", main._deck_transit)
	if _want("3"):
		await shot("03_final_phoenix_egg")
	## Beat the Egg, then the Phoenix that hatches: Phoenix beaten twice in one dungeon.
	for step in 2:
		if main.facing_index < 0 or lib.uid_of("glass_cannon") < 0:
			break
		main.wheel[main.facing_index]["hp"] = 1
		await _watch(func() -> void: await main._use_item(lib.uid_of("glass_cannon")), func(finished: bool) -> bool: return finished and _quiet(), 1800)
		await _wait(20)
	print("egg portraits ", int(main._announce_counts.get("phoenix_egg", 0)), " bosses ", main._outing.get("bosses", []), " beaten ", main.mobs_defeated)
	if not _want("4"):
		return
	## Home: the outing closes the way it does in play, and its postcard opens.
	main._outing_note_clear()
	main.dungeons_cleared += 1
	main.wheel.clear()
	main.delve_deck.clear()
	main.in_delve = false
	main.phase = "rest"
	main._refresh()
	main._outing_close("home")
	var rec: Dictionary = main._postcard_pending
	print("postcard record bosses ", rec.get("bosses", []))
	main._open_postcard(rec)
	await _wait(80)
	await shot("04_postcard_bosses_deduped")


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func shot(id: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(dir + "/" + id + ".png")
	print("shot ", id, " ", img.get_width(), "x", img.get_height())
