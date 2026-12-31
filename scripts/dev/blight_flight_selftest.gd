extends SceneTree
## Blight Flight: Poison facing + Flee, Keep + shrink 6→4→2, real Discard at 0,
## dungeon reset, solo poison tick, multi mark, assets.
## Run: godot --headless --path . --script res://scripts/dev/blight_flight_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")

var lib


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("BLIGHT_FLIGHT_FAIL")
		quit(1)
		return
	var code := 0
	code = maxi(code, _contracts())
	code = maxi(code, await _use_decay_and_keep())
	code = maxi(code, await _auto_discard_at_zero())
	code = maxi(code, await _multi_poison_mark_then_flee())
	code = maxi(code, await _solo_poison_ticks_on_reface())
	code = maxi(code, await _dungeon_reset())
	code = maxi(code, _assets_load())
	if code != 0:
		print("BLIGHT_FLIGHT_FAIL")
		quit(code)
		return
	print("BLIGHT_FLIGHT_OK")
	quit(0)


func _contracts() -> int:
	var failed := 0
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	failed += _check(
		"item_ops_blight_flight",
		src.find('"blight_flight": {"kind": "blight_flight"') >= 0
	)
	failed += _check("helper_blight_flight_n", src.find("func _blight_flight_n(") >= 0)
	failed += _check("helper_blight_flight_set_n", src.find("func _blight_flight_set_n(") >= 0)
	failed += _check("helper_blight_flight_fx", src.find("func _play_blight_flight_fx(") >= 0)
	## Apply passes quiet_fx + from-point after the dose (venom layer / juice).
	failed += _check("use_applies_poison", src.find("_add_monster_poison(blight_face, blight_n, false, blight_from)") >= 0)
	failed += _check("use_calls_flee", src.find("await _flee_spin()") >= 0 and src.find('"blight_flight":') >= 0)
	failed += _check("prep_next_dungeon_resets", src.find("_blight_flight_set_n(it, 6)") >= 0)
	var art_src := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	failed += _check(
		"item_png_blight_flight",
		art_src.find('"blight_flight": "res://assets/dungeon/items/blight_flight.png"') >= 0
	)
	failed += _check(
		"fx_frame_dir_blight_flight",
		art_src.find("res://assets/dungeon/fx/items/blight_flight") >= 0
	)
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var ops: Dictionary = _catalog_ops(cat, "blight_flight")
	failed += _check("catalog_ops_kind", str(ops.get("kind", "")) == "blight_flight")
	failed += _check("catalog_ops_n5", int(ops.get("n", -1)) == 5)
	failed += _check("catalog_pool2", int(_catalog_field(cat, "blight_flight", "pool")) == 2)
	failed += _check("catalog_tier3", int(_catalog_field(cat, "blight_flight", "tier")) == 3)
	failed += _check("catalog_rarity_rare", str(_catalog_field(cat, "blight_flight", "rarity")) == "rare")
	failed += _check("catalog_color_defeat", str(_catalog_field(cat, "blight_flight", "card_color")) == "defeat")
	var flags: Dictionary = {}
	var flags_v: Variant = _catalog_field(cat, "blight_flight", "flags")
	if typeof(flags_v) == TYPE_DICTIONARY:
		flags = flags_v
	failed += _check("catalog_art_true", bool(flags.get("art", false)))
	var ability: String = str(_catalog_field(cat, "blight_flight", "ability"))
	failed += _check("catalog_ability_poison6", ability.find("6 Poison") >= 0)
	failed += _check("catalog_ability_flee", ability.find("Flee") >= 0)
	failed += _check("catalog_ability_keep", ability.find("Keep") >= 0)
	failed += _check("catalog_no_atk_token", ability.find("ATK") < 0 and ability.find("atk") < 0)
	var run: Dictionary = _load_json("res://data/runtime.json")
	var live: Array = run.get("items", [])
	failed += _check("runtime_live", live.has("blight_flight"))
	var sfx: Dictionary = _load_json("res://data/sfx-map.json")
	var cues: Dictionary = sfx.get("cues", {})
	var use_cue: Dictionary = cues.get("item.use.blight_flight", {})
	var use_files: Array = use_cue.get("files", [])
	failed += _check("sfx_use_file", use_files.has("item_use_blight_flight"))
	var lookup: Dictionary = sfx.get("lookup", {}).get("card_id", {}).get("blight_flight", {})
	failed += _check("sfx_lookup_use", str(lookup.get("use", "")) == "item.use.blight_flight")
	if failed == 0:
		print("  ok  contracts")
	return failed


func _use_decay_and_keep() -> int:
	## 6→4 Keep, then a fresh fight at 4→2 Keep. Flee ends the fight, so restage.
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["blight_flight"]):
		return _fail("decay: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	main._refresh()
	var uid: int = _uid(main, "blight_flight")
	if uid < 0:
		return _fail("decay: missing Blight Flight")
	if not await lib.run(func() -> void: await main._use_item(uid), 40.0):
		return _fail("decay: first use stuck")
	await _settle_after_flee(main)
	var it: Dictionary = _find(main, "blight_flight")
	if it.is_empty():
		return _fail("decay: should Keep after first use")
	if int(it.get("blight_n", -1)) != 4:
		return _fail("decay: after Poison 6 use, blight_n should be 4, got %d" % int(it.get("blight_n", -1)))
	var kept_n: int = int(it.get("blight_n", 4))
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["blight_flight"]):
		return _fail("decay: restage failed")
	it = _find(main, "blight_flight")
	if it.is_empty():
		return _fail("decay: missing Blight Flight after restage")
	main._blight_flight_set_n(it, kept_n)
	it["spent"] = false
	it["keep_after"] = false
	main._refresh()
	uid = int(it.get("uid", -1))
	if not await lib.run(func() -> void: await main._use_item(uid), 40.0):
		return _fail("decay: second use stuck")
	await _settle_after_flee(main)
	it = _find(main, "blight_flight")
	if it.is_empty() or int(it.get("blight_n", -1)) != 2:
		return _fail("decay: after second use blight_n should be 2, got %d" % int(it.get("blight_n", -1) if not it.is_empty() else -1))
	print("  ok  use_decay_and_keep")
	return 0


func _auto_discard_at_zero() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["blight_flight"]):
		return _fail("zero: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	var it: Dictionary = _find(main, "blight_flight")
	if it.is_empty():
		return _fail("zero: missing Blight Flight")
	main._blight_flight_set_n(it, 1)
	it["spent"] = false
	main._refresh()
	var uid: int = int(it.get("uid", -1))
	if not await lib.run(func() -> void: await main._use_item(uid), 40.0):
		return _fail("zero: use stuck")
	await _settle_after_flee(main)
	if _has(main, "blight_flight"):
		return _fail("zero: Blight Flight should real-Discard at 0")
	if main.last_discarded_item.is_empty() or str(main.last_discarded_item.get("card_id", "")) != "blight_flight":
		return _fail("zero: last_discarded_item should be Blight Flight for Echo/Knucklers/Recycler")
	print("  ok  auto_discard_at_zero")
	return 0


func _multi_poison_mark_then_flee() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["blight_flight"]):
		return _fail("multi: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	var face_uid: int = int(main.wheel[main.facing_index].get("uid", -1))
	var face_hp: int = int(main.wheel[main.facing_index].get("hp", 0))
	var uid: int = _uid(main, "blight_flight")
	if not await lib.run(func() -> void: await main._use_item(uid), 40.0):
		return _fail("multi: use stuck")
	## Right after Flee returns (before / during auto-spin): mark must be on that seat.
	var marked := false
	var marked_poison := 0
	for i in main.wheel.size():
		var s: Dictionary = main.wheel[i]
		if int(s.get("uid", -1)) != face_uid:
			continue
		marked = true
		marked_poison = int(main._poison_of(s))
		## If auto-spin already landed on them, poison may have already ticked.
		if marked_poison == 0 and int(s.get("hp", face_hp)) < face_hp:
			marked_poison = face_hp - int(s.get("hp", face_hp))
		break
	if not marked:
		return _fail("multi: facing golem seat missing after Flee")
	if marked_poison < 5 and not _poison_already_ticked(main, face_uid, face_hp):
		return _fail("multi: facing enemy should have Poison 5 mark (or already ticked), got %d" % marked_poison)
	print("  ok  multi_poison_mark_then_flee")
	return 0


func _solo_poison_ticks_on_reface() -> int:
	if not lib.stage(["golem"], "golem", ["blight_flight"]):
		return _fail("solo: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	## High HP so Poison 5 does not Defeat.
	if main.facing_index >= 0:
		main.wheel[main.facing_index]["hp"] = 12
		main.wheel[main.facing_index]["hp_max"] = 12
		main.wheel[main.facing_index]["spin_locked"] = true
	main._refresh()
	var face_uid: int = int(main.wheel[main.facing_index].get("uid", -1))
	var uid: int = _uid(main, "blight_flight")
	if not await lib.run(func() -> void: await main._use_item(uid), 40.0):
		return _fail("solo: use stuck")
	## Wait for Flee → auto-spin back onto the only monster → poison tick.
	var t0: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - t0) / 1000.0 < 20.0:
		if Engine.time_scale < LIB.FAST:
			Engine.time_scale = LIB.FAST
		if lib.tree.paused:
			lib.tree.paused = false
		## Force the deferred auto-spin if it has not started.
		if str(main.phase) == "ready" and not bool(main._spin_inflight) and not bool(main._walker_busy):
			if main.has_method("_maybe_auto_spin"):
				main._maybe_auto_spin()
		await lib.tree.process_frame
		var seat: int = _seat_uid(main, face_uid)
		if seat < 0:
			break
		var s: Dictionary = main.wheel[seat]
		var pois: int = int(main._poison_of(s))
		var hp_now: int = int(s.get("hp", 12))
		if pois == 0 and hp_now <= 7:
			## Poison 5 applied then ticked on reface.
			print("  ok  solo_poison_ticks_on_reface")
			return 0
		if str(main.phase) == "fighting" and pois == 0 and hp_now < 12:
			print("  ok  solo_poison_ticks_on_reface")
			return 0
	var seat2: int = _seat_uid(main, face_uid)
	if seat2 < 0:
		return _fail("solo: monster gone unexpectedly")
	return _fail(
		"solo: expected Poison to tick on reface (hp<=7, poison 0); hp=%d poison=%d phase=%s"
		% [int(main.wheel[seat2].get("hp", -1)), int(main._poison_of(main.wheel[seat2])), str(main.phase)]
	)


func _dungeon_reset() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["blight_flight"]):
		return _fail("reset: could not stage")
	var main: Node = lib.main
	var it: Dictionary = _find(main, "blight_flight")
	if it.is_empty():
		return _fail("reset: missing Blight Flight")
	main._blight_flight_set_n(it, 1)
	it["spent"] = true
	it["keep_after"] = true
	if not await lib.run(func() -> void: main._prep_next_dungeon(false)):
		return _fail("reset: prep stuck")
	it = _find(main, "blight_flight")
	if it.is_empty():
		return _fail("reset: should still own Blight Flight after dungeon prep")
	if int(it.get("blight_n", -1)) != 6:
		return _fail("reset: blight_n should reset to 6, got %d" % int(it.get("blight_n", -1)))
	if bool(it.get("spent", false)):
		return _fail("reset: spent should clear on dungeon prep")
	print("  ok  dungeon_reset")
	return 0


func _assets_load() -> int:
	var failed := 0
	failed += _check("asset_icon_png", FileAccess.file_exists("res://assets/dungeon/items/blight_flight.png"))
	for i in 6:
		failed += _check(
			"asset_fx_f%d" % i,
			FileAccess.file_exists("res://assets/dungeon/fx/items/blight_flight/blight_flight_fx_f%d.png" % i)
		)
	failed += _check("asset_sfx_ogg", FileAccess.file_exists("res://assets/audio/item_use_blight_flight.ogg"))
	## Godot resource load — frames via dungeon_art, stream via ResourceLoader.
	var frames: Array = []
	var art = load("res://scripts/dungeon_art.gd").new()
	if art != null and art.has_method("fx_frames"):
		frames = art.fx_frames("blight_flight_fx")
	failed += _check("fx_frames_six", frames.size() == 6)
	var stream = ResourceLoader.load("res://assets/audio/item_use_blight_flight.ogg")
	failed += _check("sfx_stream_loads", stream != null)
	var icon = ResourceLoader.load("res://assets/dungeon/items/blight_flight.png")
	failed += _check("icon_tex_loads", icon != null)
	if failed == 0:
		print("  ok  assets_load")
	return failed


func _settle_after_flee(main: Node) -> void:
	## Let deferred auto-spin start; do not require a full fight settle.
	var t0: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - t0) / 1000.0 < 2.0:
		if Engine.time_scale < LIB.FAST:
			Engine.time_scale = LIB.FAST
		if lib.tree.paused:
			lib.tree.paused = false
		await lib.tree.process_frame


func _poison_already_ticked(main: Node, face_uid: int, face_hp: int) -> bool:
	var seat: int = _seat_uid(main, face_uid)
	if seat < 0:
		return false
	return int(main.wheel[seat].get("hp", face_hp)) < face_hp


func _seat_uid(main: Node, uid: int) -> int:
	for i in main.wheel.size():
		if int(main.wheel[i].get("uid", -1)) == uid:
			return i
	return -1


func _uid(main: Node, id: String) -> int:
	for it in main.hotbar:
		if str(it.get("card_id", "")) == id:
			return int(it.get("uid", -1))
	return -1


func _find(main: Node, id: String) -> Dictionary:
	for it in main.hotbar:
		if str(it.get("card_id", "")) == id:
			return it
	return {}


func _has(main: Node, id: String) -> bool:
	return not _find(main, id).is_empty()


func _check(name: String, ok: bool) -> int:
	if ok:
		return 0
	print("  FAIL ", name)
	return 1


func _fail(msg: String) -> int:
	print("  FAIL ", msg)
	return 1


func _load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed
	return {}


func _catalog_ops(cat: Dictionary, id: String) -> Dictionary:
	for raw in cat.get("items", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var card: Dictionary = raw
		if str(card.get("id", "")) != id:
			continue
		var ops: Variant = card.get("ops", {})
		if typeof(ops) == TYPE_DICTIONARY:
			return ops as Dictionary
	return {}


func _catalog_field(cat: Dictionary, id: String, field: String) -> Variant:
	for raw in cat.get("items", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var card: Dictionary = raw
		if str(card.get("id", "")) == id:
			return card.get(field)
	return null
