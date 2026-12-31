extends SceneTree
## Locked Batch 3 passive indicators + Bookworm/Ogre first-time slash portrait rule.
## After-layout checks at 1680x1040 on staged fights (dev staging). Not a real-player playthrough.
## Run: godot --headless --path . --script res://scripts/dev/passive_indicators_batch3_selftest.gd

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
	await wait(30)


func b3():
	var pi = main.passive_indicators
	if pi == null:
		return null
	return pi.batch3


func st() -> Dictionary:
	var b = b3()
	if b == null:
		return {}
	return b.compute_state()


func wheel_unmoved(tag: String) -> void:
	var wv = main.wheel_view
	check("wheel unchanged (%s)" % tag, wv.position.is_equal_approx(wheel_pos) and wv.size.is_equal_approx(wheel_size))


func set_move_hover(left: bool, on: bool) -> void:
	var b = main.btn_move_left if left else main.btn_move_right
	if b != null and "_pointer_in" in b:
		b._pointer_in = on
	await wait(4)


func cards() -> Array:
	var out: Array = []
	for node in main.hotbar_box.get_children():
		if node is Control and node.visible and "uid" in node and node.has_method("set_decay_warn"):
			out.append(node)
	return out


func point(pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	Input.warp_mouse(pos)
	root.push_input(ev)


func hover_item(card_id: String) -> bool:
	for c in cards():
		for it in main.hotbar:
			if typeof(it) == TYPE_DICTIONARY and int(it.get("uid", -1)) == int(c.uid) and str(it.get("card_id", "")) == card_id:
				point(c.get_global_rect().get_center())
				if c.has_signal("hovered"):
					c.hovered.emit()
				await wait(12)
				## Headless mouse does not stay on the card, so hover reconcile
				## drops _fly_card. Re-assert hover, then return before the next frame.
				if c.has_signal("hovered"):
					c.hovered.emit()
				return true
	return false


func unhover() -> void:
	for c in cards():
		if c.has_signal("unhovered"):
			c.unhovered.emit()
	point(Vector2(4, 4))
	await wait(8)


func retal_ids(s: Dictionary) -> Array:
	var out: Array = []
	for r in s.get("retaliation", []):
		out.append(str(r.id))
	return out


func retal_n(s: Dictionary, id: String) -> int:
	for r in s.get("retaliation", []):
		if str(r.id) == id:
			return int(r.get("n", -1))
	return -1


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1680, 1040))
	root.size = Vector2i(1680, 1040)
	lib = LIB.new()
	if not await lib.boot(self):
		print("passive_indicators_batch3_selftest: FAIL boot")
		quit(1)
		return
	main = lib.main
	await wait(10)
	check("batch3 overlay exists", b3() != null and b3().is_inside_tree())
	if b3() != null:
		check("batch3 overlay ignores mouse", b3().mouse_filter == Control.MOUSE_FILTER_IGNORE)
	var assets := ["retal_needleback", "retal_powder_keg", "retal_goblin", "retal_poison_frog",
		"living_armor_shield_badge", "lurker_exhaustion_pip", "wick_candle_badge", "wick_fuse_spark",
		"prism_badge", "cloud_daggers_badge", "fungal_mushroom_badge"]
	for i in range(1, 13):
		assets.append("retal_glass_asp_%d" % i)
	for f in assets:
		var p := "res://assets/ui/passive/%s.png" % f
		check("asset loads " + f, ResourceLoader.exists(p) and load(p) != null)

	# Retaliation badges share the exact atk_burst silhouette.
	var burst := (load("res://assets/ui/icons/atk_burst.png") as Texture2D).get_image()
	burst.convert(Image.FORMAT_RGBA8)
	for f in ["retal_needleback", "retal_powder_keg", "retal_goblin", "retal_poison_frog", "retal_glass_asp_3"]:
		var im := (load("res://assets/ui/passive/%s.png" % f) as Texture2D).get_image()
		im.convert(Image.FORMAT_RGBA8)
		var scaled := burst.duplicate()
		scaled.resize(im.get_width(), im.get_height(), Image.INTERPOLATE_NEAREST)
		var same: bool = im.get_size() == scaled.get_size()
		if same:
			for y in im.get_height():
				for x in im.get_width():
					if (im.get_pixel(x, y).a > 0.5) != (scaled.get_pixel(x, y).a > 0.5):
						same = false
		check("silhouette matches atk_burst: " + f, same)
		var binary := true
		for y in im.get_height():
			for x in im.get_width():
				var a := im.get_pixel(x, y).a
				if a > 0.01 and a < 0.99:
					binary = false
		check("binary alpha: " + f, binary)

	var items := ["shield", "dagger", "boomerang", "healing_potion", "helmet"]
	await stage(["golem", "wizard", "skeleton", "imp", "golem", "wizard"], "golem", items)
	wheel_pos = main.wheel_view.position
	wheel_size = main.wheel_view.size
	var s := st()
	check("plain fight: no retaliation badges", (s.get("retaliation", []) as Array).is_empty())
	check("plain fight: no living armor", (s.get("living_armor", []) as Array).is_empty())
	check("plain fight: no lurker", (s.get("lurker", []) as Array).is_empty())
	check("plain fight: no wick", (s.get("wick", []) as Array).is_empty())
	check("plain fight: no prism", (s.get("prism", []) as Array).is_empty())
	check("plain fight: no cloud", (s.get("cloud", []) as Array).is_empty())
	check("plain fight: no fungal", (s.get("fungal", []) as Array).is_empty())

	# 1 Attack-retaliation
	await stage(["needleback", "poison_frog", "powder_keg", "glass_asp", "goblin", "golem"], "needleback", items)
	main.player_poison = 3
	main._refresh()
	await wait(20)
	s = st()
	var ids := retal_ids(s)
	for id in ["needleback", "poison_frog", "powder_keg", "glass_asp", "goblin"]:
		check("retaliation: %s badge" % id, ids.has(id))
	check("retaliation: golem has no badge", ids.size() == 5)
	check("retaliation: Glass Asp shows -3 at 3 Poison", retal_n(s, "glass_asp") == 3)
	wheel_unmoved("retaliation")
	main.player_poison = 1
	await wait(6)
	check("retaliation: Glass Asp shows -1 at 1 Poison", retal_n(st(), "glass_asp") == 1)
	main.player_poison = 0
	await wait(6)
	s = st()
	check("retaliation: Glass Asp hidden at 0 Poison", not retal_ids(s).has("glass_asp"))
	check("retaliation: others stay at 0 Poison", retal_ids(s).size() == 4)
	var gs: int = lib.seat_of("goblin")
	if gs >= 0:
		main.wheel[gs]["silenced"] = true
		await wait(6)
		check("retaliation: silenced Goblin hides badge", not retal_ids(st()).has("goblin"))

	# 2 Living Armor
	await stage(["living_armor", "golem", "wizard", "skeleton", "imp", "living_armor"], "living_armor", items)
	s = st()
	check("living armor: shield badge on both Living Armors", (s.get("living_armor", []) as Array).size() == 2)
	check("living armor: rest is not emphasized", not bool(s.get("living_armor_hover", false)))
	check("living armor: hover Shield", await hover_item("shield"))
	check("living armor: Block item hover emphasizes", bool(st().get("living_armor_hover", false)))
	await unhover()
	check("living armor: hover Dagger", await hover_item("dagger"))
	check("living armor: non-Block hover does not emphasize", not bool(st().get("living_armor_hover", false)))
	await unhover()
	wheel_unmoved("living armor")

	# 3 Lurker
	await stage(["lurker", "golem", "wizard", "skeleton", "imp", "lurker"], "lurker", items)
	s = st()
	check("lurker: Exhaustion pip while Lurker is on the wheel", (s.get("lurker", []) as Array).size() == 2)
	check("lurker: rest has no links", not bool(s.get("lurker_hover", false)))
	await set_move_hover(true, true)
	check("lurker: Move hover draws dotted links", bool(st().get("lurker_hover", false)))
	await set_move_hover(true, false)
	wheel_unmoved("lurker")

	# 4 Wick
	var witems := ["shield", "throwing_knife", "da_boot", "healing_potion", "helmet"]
	await stage(["golem", "wick", "wizard", "skeleton", "imp", "golem"], "golem", witems)
	s = st()
	check("wick: candle badge on Wick", (s.get("wick", []) as Array).size() == 1)
	check("wick: rest has no fuse preview", (s.get("wick_preview", []) as Array).is_empty())
	check("wick: hover The Boot", await hover_item("da_boot"))
	check("wick: Defeat item hover on Wick's neighbor shows fuse -2", (st().get("wick_preview", []) as Array).size() == 1)
	await unhover()
	check("wick: hover Shield", await hover_item("shield"))
	check("wick: Block hover shows no fuse", (st().get("wick_preview", []) as Array).is_empty())
	await unhover()
	wheel_unmoved("wick")
	await stage(["skeleton", "wick", "wizard", "golem", "imp", "golem"], "skeleton", witems)
	main.wheel[0]["hp"] = 2
	main._refresh()
	await wait(20)
	check("wick: hover Throwing Knife", await hover_item("throwing_knife"))
	check("wick: lethal Attack hover on Wick's neighbor shows fuse -2", (st().get("wick_preview", []) as Array).size() == 1)
	await unhover()
	await stage(["golem", "wick", "wizard", "skeleton", "imp", "golem"], "skeleton", witems)
	check("wick: hover The Boot (not a neighbor)", await hover_item("da_boot"))
	check("wick: Defeat hover on a non-neighbor shows no fuse", (st().get("wick_preview", []) as Array).is_empty())
	await unhover()

	# 5 Prism
	await stage(["prism", "golem", "wizard", "skeleton", "imp", "golem"], "prism", witems)
	s = st()
	check("prism: prism badge on Prism", (s.get("prism", []) as Array).size() == 1)
	check("prism: rest has no beams", not bool(s.get("prism_hover", false)))
	check("prism: hover Throwing Knife", await hover_item("throwing_knife"))
	s = st()
	check("prism: Attack hover while facing Prism splits to neighbors", bool(s.get("prism_hover", false)))
	check("prism: both neighbors receive the split", (s.get("prism_neighbors", []) as Array).size() == 2)
	await unhover()
	check("prism: hover Shield", await hover_item("shield"))
	check("prism: Block hover shows no beams", not bool(st().get("prism_hover", false)))
	await unhover()
	wheel_unmoved("prism")
	await stage(["prism", "golem", "wizard", "skeleton", "imp", "golem"], "golem", witems)
	check("prism: hover Throwing Knife (facing Golem)", await hover_item("throwing_knife"))
	check("prism: Attack hover while not facing Prism shows no beams", not bool(st().get("prism_hover", false)))
	await unhover()

	# 6 Cloud of Daggers + Fungal Colony
	var fitems := ["shield", "throwing_knife", "poison_flask", "healing_potion", "helmet"]
	await stage(["cloud_of_daggers", "wizard", "fungal_colony", "skeleton", "imp", "golem"], "wizard", fitems)
	main.wheel[1]["poison"] = 2
	main.wheel[3]["poison"] = 1
	main._refresh()
	await wait(20)
	s = st()
	check("cloud: swing badge on Cloud of Daggers", (s.get("cloud", []) as Array).size() == 1)
	if (s.get("cloud", []) as Array).size() == 1:
		check("cloud: swing count starts at 1", int(s.cloud[0].swings) == 1)
	var cseat: int = lib.seat_of("cloud_of_daggers")
	if cseat >= 0:
		main.wheel[cseat]["winded_swings"] = 3
		main._refresh()
		await wait(20)
		s = st()
		check("cloud: swing count follows Winded swings", (s.get("cloud", []) as Array).size() == 1 and int(s.cloud[0].swings) == 3)
		main.wheel[cseat]["hp"] = 4
		main.wheel[cseat]["hp_locked"] = true
		main.wheel[cseat]["spin_locked"] = true
		main._refresh()
		await wait(20)
		s = st()
		check("cloud: warns when next Spin makes swings == HP", (s.get("cloud", []) as Array).size() == 1 and bool(s.cloud[0].close))
	s = st()
	check("fungal: mushroom badge on Fungal Colony", (s.get("fungal", []) as Array).size() == 1)
	check("fungal: bonds to both Neighbors", (s.get("fungal_bonds", []) as Array).size() == 2)
	var fseat: int = lib.seat_of("fungal_colony")
	if fseat >= 0:
		var nb: Array = []
		for j in [fseat - 1, fseat + 1]:
			if j >= 0 and j < main.wheel.size() and int(main.wheel[j].get("hp", 0)) > 0:
				nb.append(j)
		var bonds: Array = s.get("fungal_bonds", [])
		var bonds_ok := bonds.size() == nb.size()
		for j in nb:
			if not bonds.has(j):
				bonds_ok = false
		check("fungal: bond seats are Neighbors only", bonds_ok)
		main.wheel[lib.seat_of("imp")]["poison"] = 3
		main._refresh()
		await wait(20)
		s = st()
		check("fungal: poisoned non-Neighbor is not bonded", not (s.get("fungal_bonds", []) as Array).has(lib.seat_of("imp")))
		check("fungal: still two Neighbor bonds after extra Poison", (s.get("fungal_bonds", []) as Array).size() == 2)
	check("fungal: rest has no inherited-Poison preview", (s.get("fungal_inherit", []) as Array).is_empty())
	check("fungal: hover Poison Flask", await hover_item("poison_flask"))
	check("fungal: Poison item hover previews inherited Poison", (st().get("fungal_inherit", []) as Array).size() >= 1)
	await unhover()
	check("fungal: hover Shield", await hover_item("shield"))
	check("fungal: non-Poison hover has no inherited preview", (st().get("fungal_inherit", []) as Array).is_empty())
	await unhover()
	wheel_unmoved("cloud/fungal")

	# 7 First-time-only slash portrait for Bookworm / Ogre
	check("portrait rule: helper exists", main.has_method("_frequent_passive_portrait_first"))
	main._reset_frequent_passive_portraits()
	check("portrait rule: Bookworm first trigger plays slash", main._frequent_passive_portrait_first("bookworm"))
	check("portrait rule: Bookworm second trigger is a pulse", not main._frequent_passive_portrait_first("bookworm"))
	check("portrait rule: Bookworm third trigger stays a pulse", not main._frequent_passive_portrait_first("bookworm"))
	check("portrait rule: Ogre first trigger plays slash", main._frequent_passive_portrait_first("ogre"))
	check("portrait rule: Ogre second trigger is a pulse", not main._frequent_passive_portrait_first("ogre"))
	main._reset_frequent_passive_portraits()
	check("portrait rule: new dungeon resets Bookworm", main._frequent_passive_portrait_first("bookworm"))
	check("portrait rule: new dungeon resets Ogre", main._frequent_passive_portrait_first("ogre"))
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	check("portrait rule: Ogre empathy uses the rule", main_src.find("_announce_frequent_passive(i, \"ogre\"") >= 0)
	check("portrait rule: Bookworm Paper Cut uses the rule", main_src.find("_frequent_passive_portrait_first(\"bookworm\")") >= 0)
	check("portrait rule: resets with each dungeon", main_src.count("_reset_frequent_passive_portraits()") >= 3)

	# Live trigger check: Ogre empathy through _hurt_ogres.
	await stage(["ogre", "golem", "wizard", "skeleton", "imp", "bookworm"], "golem", items)
	main._reset_frequent_passive_portraits()
	var before_cnt: int = int(main._announce_counts.get("ogre", 0))
	await main._hurt_ogres(1)
	await wait(10)
	var after_first: int = int(main._announce_counts.get("ogre", 0))
	check("portrait rule: first Ogre empathy announces the slash", after_first == before_cnt + 1)
	await main._hurt_ogres(1)
	await wait(10)
	check("portrait rule: second Ogre empathy skips the slash", int(main._announce_counts.get("ogre", 0)) == after_first)
	check("portrait rule: second Ogre empathy recorded as pulse", str(main.frequent_passive_portrait_last.get("ogre", "")) == "pulse")

	var b3_src := FileAccess.get_file_as_string("res://scripts/fx/passive_indicators_batch3.gd")
	check("no runtime preload of dev scripts from batch3 overlay", b3_src.find("scripts/dev/") < 0)
	check("batch1+2 overlay attaches batch3", FileAccess.get_file_as_string("res://scripts/fx/passive_indicators.gd").find("batch3 = b3") >= 0)

	if fails > 0:
		print("passive_indicators_batch3_selftest: FAIL (%d of %d)" % [fails, checks])
		quit(1)
		return
	print("PASSIVE_INDICATORS_BATCH3_OK (%d checks)" % checks)
	quit(0)
