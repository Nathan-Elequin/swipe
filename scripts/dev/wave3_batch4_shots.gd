extends SceneTree
## Pictures for Wave 3 Batch 4 (the Rest Area). Needs a window (not --headless); point the
## save folder somewhere else first.
## godot --path . --resolution 1680x1040 --script res://scripts/dev/wave3_batch4_shots.gd -- <folder> [which]
## `which` picks pictures by number ("1,4"); leave it out for all five.
##
## The room is reached the way a player reaches it: a campaign run, a cleared dungeon, the
## Rest Area. The pot is clicked and the Dragon is hovered with real mouse events.
const B4 := preload("res://scripts/dev/wave3_batch4_lib.gd")
const SOUP_RULES := preload("res://scripts/soup_rules.gd")
var b4
var main
var dir := ""
var which := ""


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	dir = args[0]
	which = args[1] if args.size() > 1 else ""
	DisplayServer.window_set_size(Vector2i(1680, 1040))
	b4 = B4.new()
	if not await b4.boot(self):
		quit(1)
		return
	main = b4.main
	main.rng.seed = 20261226
	seed(20261226)
	Engine.time_scale = 1.0
	Engine.max_fps = 60
	await _run()
	b4.cleanup()
	## Skips the known slow crash on quit.
	OS.kill(OS.get_process_id())
	quit(0)


func _want(n: String) -> bool:
	return which == "" or which.split(",").has(n)


func _run() -> void:
	var err: String = await b4.stage_rest()
	if err != "":
		print("FAIL ", err)
		return
	Engine.time_scale = 1.0
	var rx = main.rope_exit
	await b4.mouse(Vector2(840, 1000))
	await b4.wait(30)
	var bosses = rx.soup._bosses
	var idle_then := {}
	for id in B4.WAITING:
		idle_then[id] = bosses.idle_frame_of(id)
	if _want("1"):
		await shot("01_overview_undefeated")
		print("idle frames at 01: ", idle_then)
	if _want("2"):
		await shot("02_spider_queen_mount", _around(rx.get("_defeated_trophies"), 150.0))
	## Hover the Dragon's threat panel with real mouse motion.
	var dragon: Control = bosses.find_child("BossRow_dragon", true, false) as Control
	if dragon != null and _want("4"):
		await b4.mouse(dragon.get_global_rect().get_center() - Vector2(40, 0))
		await b4.mouse(dragon.get_global_rect().get_center())
		await b4.wait(30)
		print("dragon pop-up visible: ", main.fly_tip.visible, " id ", main.fly_tip.last_shown.get("id", ""))
		await shot("04_dragon_hover", Rect2i(880, 0, 800, 400))
	await b4.mouse(Vector2(840, 1000))
	await b4.wait(10)
	if not (_want("3") or _want("5")):
		return
	## A fixed soup roll, picked so the pot weakens nobody: both Bosses are still on the
	## wall for the last picture.
	var pips: int = SOUP_RULES.total(main._soup_hand())
	for roll in range(1, 400):
		var dice := RandomNumberGenerator.new()
		dice.seed = roll
		var orders: Array = SOUP_RULES.cook(pips, main._soup_ctx(), dice).get("orders", [])
		var weakens := false
		for o in orders:
			if str(o.get("kind", "")) == SOUP_RULES.KIND_DOWNGRADE:
				weakens = true
		if not weakens and orders.size() >= 2:
			main._soup_seed = roll
			print("soup roll ", roll, " orders ", orders.size())
			break
	## Click the pot: the haul flies in, the pot bursts, sparks fly, the score rolls up.
	var pylon = rx.get("_delve_pylon")
	await b4.click(rx.soup._pot_hit.get_global_rect().get_center())
	await b4.mouse(Vector2(840, 1000))
	for i in 1800:
		await process_frame
		if pylon.is_rolling() and int(pylon.shown_number()) >= 2:
			break
	print("score mid-roll: shown ", pylon.shown_number(), " of ", pylon.score(), " sparks ", rx.soup.score_motes, " bursts ", rx.soup.explosions)
	if _want("3"):
		await shot("03_soup_jackpot", Rect2i(0, 330, 760, 420))
	if not _want("5"):
		return
	## Finish the cook with real clicks on whatever the pot offers, then look again.
	for i in 3600:
		await process_frame
		if main.soup_done():
			break
		if i % 45 != 0 or rx.soup.get("_picked") != null:
			continue
		var at := Vector2.INF
		if rx.soup._draft.visible:
			for n in _all(rx.soup._draft):
				if n is BaseButton and (n as BaseButton).is_visible_in_tree() and not (n as BaseButton).disabled:
					at = (n as Control).get_global_rect().get_center()
					break
		elif rx.soup._trees.visible:
			for n in _all(rx.soup._trees):
				if n is Control and n.has_meta("to"):
					at = (n as Control).get_global_rect().get_center()
					break
		if at != Vector2.INF:
			await b4.click(at)
			await b4.mouse(Vector2(840, 1000))
	await b4.wait(150)
	## Wait for a frame where both Bosses stand on a different idle frame than in 01.
	for i in 240:
		var moved := true
		for id in B4.WAITING:
			if bosses.idle_frame_of(id) == int(idle_then[id]):
				moved = false
		if moved:
			break
		await process_frame
	var idle_now := {}
	for id in B4.WAITING:
		idle_now[id] = bosses.idle_frame_of(id)
	print("idle frames at 05: ", idle_now, " (steps ", bosses.idle_steps, ") score ", pylon.shown_number(), " soup done ", main.soup_done())
	await shot("05_overview_later", Rect2i(1240, 0, 440, 250))


func _all(host: Node) -> Array:
	var out: Array = [host]
	for c in host.get_children():
		out.append_array(_all(c))
	return out


## A close-up box around one node, kept on screen.
func _around(node, pad: float) -> Rect2i:
	if node == null or not (node is Control):
		return Rect2i()
	var r: Rect2 = (node as Control).get_global_rect().grow(pad).intersection(Rect2(0, 0, 1680, 1040))
	return Rect2i(r)


func shot(id: String, crop: Rect2i = Rect2i()) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(dir + "/" + id + ".png")
	print("shot ", id, " ", img.get_width(), "x", img.get_height())
	if crop.size.x > 0 and crop.size.y > 0:
		img.get_region(crop).save_png(dir + "/" + id + "_closeup.png")
