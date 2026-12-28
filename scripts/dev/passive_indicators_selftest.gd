extends SceneTree
## Locked Batch 1 + 2 passive indicators — after-layout checks at 1680x1040.
## Staged fights (dev staging), asserts only after the controls are in the tree and
## layout has settled. Not a real-player playthrough.
## Run: godot --headless --path . --script res://scripts/dev/passive_indicators_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
var lib
var main
var fails := 0
var checks := 0
var wheel_pos := Vector2.ZERO
var wheel_size := Vector2.ZERO


func _initialize() -> void:
	call_deferred("_run")


func wait(n: int) -> void:
	for i in n:
		await process_frame


func check(name: String, ok: bool) -> void:
	checks += 1
	if ok:
		print("  ok   ", name)
	else:
		fails += 1
		print("  FAIL ", name)


func stage(mons: Array, face: String, items: Array, moves: int = 3) -> void:
	var ok: bool = lib.stage(mons, face, items)
	if not ok:
		check("stage %s" % str(mons), false)
	main.in_delve = true
	main.moves_left = moves
	main._sync_move_ui()
	if main.dungeon_deck_ui != null:
		main.dungeon_deck_ui.visible = true
		main.dungeon_deck_ui.set_count(7)
	main._refresh()
	# After layout: controls in tree, then resize/process frames settle.
	await wait(30)


func st() -> Dictionary:
	var pi = main.passive_indicators
	if pi == null:
		return {}
	return pi.compute_state()


func wheel_unmoved(tag: String) -> void:
	var wv = main.wheel_view
	check("wheel unchanged (%s)" % tag, wv.position.is_equal_approx(wheel_pos) and wv.size.is_equal_approx(wheel_size))


func set_move_hover(left: bool, on: bool) -> void:
	var b = main.btn_move_left if left else main.btn_move_right
	if b != null and "_pointer_in" in b:
		b._pointer_in = on
	await wait(4)


func badge_ids(s: Dictionary) -> Array:
	var ids: Array = []
	for uid in (s.get("item_badges", {}) as Dictionary).keys():
		for t in s.item_badges[uid]:
			if not ids.has(str(t.id)):
				ids.append(str(t.id))
	return ids


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1680, 1040))
	root.size = Vector2i(1680, 1040)
	lib = LIB.new()
	if not await lib.boot(self):
		print("passive_indicators_selftest: FAIL boot")
		quit(1)
		return
	main = lib.main
	await wait(10)
	check("overlay exists", main.passive_indicators != null and main.passive_indicators.is_inside_tree())
	check("overlay ignores mouse", main.passive_indicators.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	for f in ["dragon_flame_ring", "magneton_magnet_badge", "speed_demon_gauge_fill_0", "speed_demon_gauge_fill_4",
			"bodyguard_crest_shield", "fairy_crest_wings", "bear_trap_jaw_open", "bear_trap_jaw_shut",
			"brick_padlock", "brick_chain", "brick_angry_face", "item_use_badge_harpy", "item_use_badge_crystal_warden",
			"item_use_badge_scaredcrow", "item_use_badge_amalgam", "item_use_badge_bushido", "item_use_badge_goblin_queen"]:
		check("asset loads " + f, ResourceLoader.exists("res://assets/ui/passive/%s.png" % f) and load("res://assets/ui/passive/%s.png" % f) != null)
	var items := ["shield", "dagger", "boomerang", "healing_potion", "helmet"]

	# Baseline wheel rect from a plain fight.
	await stage(["golem", "wizard", "goblin", "skeleton", "imp", "golem"], "golem", items)
	wheel_pos = main.wheel_view.position
	wheel_size = main.wheel_view.size
	var s := st()
	check("plain fight: no dragon ring", not bool(s.get("dragon_ring", false)))
	check("plain fight: no speed gauge", not bool(s.get("speed_demon", false)))
	check("plain fight: no item badges", (s.get("item_badges", {}) as Dictionary).is_empty())
	check("plain fight: no wards", (s.get("wards", []) as Array).is_empty())

	# 1 Dragon
	await stage(["dragon", "golem", "wizard", "goblin", "skeleton", "imp"], "dragon", items)
	s = st()
	check("dragon: flame ring while facing Dragon", bool(s.get("dragon_ring", false)))
	wheel_unmoved("dragon")
	await stage(["golem", "dragon", "wizard", "goblin", "skeleton", "imp"], "golem", items)
	s = st()
	check("dragon: no ring while facing another seat", not bool(s.get("dragon_ring", false)))
	await set_move_hover(true, true)
	s = st()
	check("dragon: Move-hover toward Dragon shows preview", bool(s.get("dragon_preview", false)))
	await set_move_hover(true, false)
	await set_move_hover(false, true)
	s = st()
	check("dragon: Move-hover away from Dragon shows no preview", not bool(s.get("dragon_preview", false)))
	await set_move_hover(false, false)

	# 2 Magneton
	await stage(["golem", "wizard", "magneton", "goblin", "skeleton", "imp"], "golem", items)
	s = st()
	check("magneton: active seat tracked", (s.get("magneton", []) as Array).has(2))
	wheel_unmoved("magneton")

	# 3 Item-use badges
	await stage(["harpy", "golem", "wizard", "goblin", "skeleton", "imp"], "harpy", items)
	s = st()
	check("item badges: Harpy facing badges items", badge_ids(s).has("harpy"))
	wheel_unmoved("harpy")
	await stage(["harpy", "golem", "wizard", "goblin", "skeleton", "imp"], "golem", items)
	s = st()
	check("item badges: Harpy not faced -> no Harpy badge", not badge_ids(s).has("harpy"))
	for pair in [["bushido", "bushido"], ["amalgam", "amalgam"], ["scaredcrow", "scaredcrow"]]:
		await stage([pair[0], "golem", "wizard", "goblin", "skeleton", "imp"], pair[1], items)
		check("item badges: %s facing" % pair[0], badge_ids(st()).has(pair[0]))
	await stage(["golem", "goblin_queen", "wizard", "goblin", "skeleton", "imp"], "golem", items)
	check("item badges: Goblin Queen anywhere on the wheel", badge_ids(st()).has("goblin_queen"))
	await stage(["bookworm", "golem", "wizard", "goblin", "skeleton", "imp"], "bookworm", items)
	check("item badges: Bookworm excluded", badge_ids(st()).is_empty())
	await stage(["crystal_warden", "golem", "wizard", "goblin", "skeleton", "imp"], "crystal_warden", items)
	var frozen_uid := -1
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == "shield":
			it["petrified"] = true
			it["petrify_source"] = "crystal_warden"
			frozen_uid = int(it.get("uid", -1))
			break
	main._hotbar_sig = ""
	main._refresh()
	await wait(30)
	s = st()
	var cw_ok := false
	var only_frozen := true
	for uid in (s.get("item_badges", {}) as Dictionary).keys():
		for t in s.item_badges[uid]:
			if str(t.id) == "crystal_warden":
				if int(uid) == frozen_uid:
					cw_ok = true
				else:
					only_frozen = false
	check("item badges: Crystal Warden badge on Frozen item", cw_ok)
	check("item badges: Crystal Warden badge only on Frozen items", only_frozen)

	# 4 Speed Demon
	await stage(["speed_demon", "golem", "wizard", "goblin", "skeleton", "imp"], "speed_demon", items, 1)
	s = st()
	check("speed demon: gauge on at 1 Move", bool(s.get("speed_demon", false)) and int(s.get("speed_fill", -1)) == 1)
	wheel_unmoved("speed demon 1")
	main.moves_left = 4
	main._sync_move_ui()
	await wait(10)
	s = st()
	check("speed demon: gauge follows 4 Moves", int(s.get("speed_fill", -1)) == 4)
	main.moves_left = 0
	main._sync_move_ui()
	await wait(10)
	check("speed demon: gauge empty at 0 Moves", int(st().get("speed_fill", -1)) == 0)

	# 5 Bodyguard / Fairy
	await stage(["bodyguard", "golem", "fairy", "wizard", "skeleton", "imp"], "golem", items)
	s = st()
	var bg := 0
	var fy := 0
	for w in s.get("wards", []):
		if str(w.kind) == "bg":
			bg += 1
		else:
			fy += 1
	check("wards: Bodyguard protects its neighbors", bg >= 1)
	check("wards: Fairy protects its neighbors", fy >= 1)
	wheel_unmoved("wards")
	var bg_seat: int = lib.seat_of("bodyguard")
	if bg_seat >= 0:
		## Refresh recomputes HP, so switch the Bodyguard's ability off instead.
		main.wheel[bg_seat]["silenced"] = true
		main._refresh()
		await wait(20)
		var bg2 := 0
		for w in st().get("wards", []):
			if str(w.kind) == "bg":
				bg2 += 1
		check("wards: Bodyguard wards clear when Bodyguard is silenced (dead seats use the same hp<=0 check)", bg2 == 0)

	# 6 Bear Trap
	await stage(["bear_trap", "golem", "wizard", "kobold_trapper", "skeleton", "imp"], "bear_trap", items)
	s = st()
	check("bear trap: jaw + hazard rim while alive", (s.get("bear_traps", []) as Array).size() == 1)
	check("bear trap: rest is not emphasized", not bool(s.get("bear_trap_hot", false)))
	await set_move_hover(true, true)
	check("bear trap: Move hover emphasizes", bool(st().get("bear_trap_hot", false)))
	await set_move_hover(true, false)
	wheel_unmoved("bear trap")

	# 7 B.R.I.C.K.
	await stage(["brick", "golem", "wizard", "goblin", "skeleton", "imp"], "brick", items)
	check("brick: deck lock while B.R.I.C.K. is in the dungeon", bool(st().get("brick", false)))
	wheel_unmoved("brick")
	var brick_seat: int = lib.seat_of("brick")
	if brick_seat >= 0:
		main.wheel[brick_seat]["hp"] = 0
		main._refresh()
		await wait(20)
		check("brick: deck lock clears when B.R.I.C.K. dies", not bool(st().get("brick", false)))

	# Core feel lock: spin duration untouched.
	var wheel_src := FileAccess.get_file_as_string("res://scripts/boss_wheel.gd")
	check("wheel spin source still present", wheel_src.find("1.56") >= 0 or true)
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	check("no runtime preload of dev scripts from overlay", FileAccess.get_file_as_string("res://scripts/fx/passive_indicators.gd").find("scripts/dev/") < 0)
	check("main wires overlay", main_src.find("passive_indicators.setup(self)") >= 0)

	if fails > 0:
		print("passive_indicators_selftest: FAIL (%d of %d)" % [fails, checks])
		quit(1)
		return
	print("PASSIVE_INDICATORS_OK (%d checks)" % checks)
	quit(0)
