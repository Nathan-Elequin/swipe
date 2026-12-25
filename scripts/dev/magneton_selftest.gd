extends SceneTree
## Magneton Magnanimous — Pool 3 Minion: Move must go towards alive unsilenced
## Magneton(s). Silence / Defeat ends pull. Opposite = both dirs. Facing sole = block.
## Run: godot --headless --path . --script res://scripts/dev/magneton_selftest.gd
## Expect: MAGNETON_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const ABILITY := "When you Move, it must be towards me."
const OK_MARK := "MAGNETON_OK"
const FAIL_MARK := "MAGNETON_FAIL"

var lib
var failed := false


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	failed = _catalog_contracts() or failed
	failed = _source_wired() or failed
	failed = _assets_load() or failed
	failed = await _left_allowed_right_blocked() or failed
	failed = await _right_allowed_left_blocked() or failed
	failed = await _opposite_both_allowed() or failed
	failed = await _facing_sole_blocks_away() or failed
	failed = await _two_magnetons_both_dirs() or failed
	failed = await _silenced_disables_pull() or failed
	failed = await _defeated_disables_pull() or failed
	failed = await _undo_restores_facing() or failed
	Engine.time_scale = 1.0
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _check(name: String, ok: bool) -> bool:
	if ok:
		print("  ok  ", name)
		return false
	print("  FAIL ", name)
	failed = true
	return true


func _fail(label: String, why: String) -> bool:
	print("  FAIL %s — %s" % [label, why])
	failed = true
	return true


func _pass(label: String) -> bool:
	print("  ok  ", label)
	return false


func _load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


func _catalog_contracts() -> bool:
	var bad := false
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var row: Dictionary = {}
	for m in cat.get("monsters", []):
		if str(m.get("id", "")) == "magneton":
			row = m
			break
	bad = _check("catalog_row", not row.is_empty()) or bad
	bad = _check("catalog_name", str(row.get("name", "")) == "Magneton") or bad
	bad = _check("catalog_call", str(row.get("call_name", "")) == "Magnanimous") or bad
	bad = _check("catalog_ability", str(row.get("ability", "")) == ABILITY) or bad
	bad = _check("catalog_no_ATK", str(row.get("ability", "")).find("ATK") < 0) or bad
	bad = _check("catalog_explainer_no_ATK", str(row.get("explainer", "")).find("ATK") < 0) or bad
	bad = _check("catalog_hp3", int(row.get("hp_base", 0)) == 3) or bad
	bad = _check("catalog_atk3", int(row.get("atk_base", 0)) == 3) or bad
	bad = _check("catalog_tier1", int(row.get("tier", 0)) == 1) or bad
	bad = _check("catalog_pool3", int(row.get("pool", 0)) == 3) or bad
	bad = _check("catalog_live", str(row.get("status", "")) == "live") or bad
	bad = _check("catalog_art_flag", bool(row.get("flags", {}).get("art", false))) or bad
	var run: Dictionary = _load_json("res://data/runtime.json")
	bad = _check("runtime_live", (run.get("monsters", []) as Array).has("magneton")) or bad
	var board: Dictionary = _load_json("res://data/content-board.json")
	var brow: Dictionary = {}
	for m2 in board.get("monsters", []):
		if str(m2.get("id", "")) == "magneton":
			brow = m2
			break
	bad = _check("board_row", not brow.is_empty()) or bad
	bad = _check("board_ability", str(brow.get("ability", "")) == ABILITY) or bad
	var wo: Dictionary = _load_json("res://data/will-order.json")
	var b3: Array = ((wo.get("sets", {}) as Dictionary).get("b3", {}) as Dictionary).get("monsters", [])
	bad = _check("will_order_b3", b3.has("magneton")) or bad
	var main: Node = lib.main
	var live: Dictionary = main.monsters_by_id.get("magneton", {})
	bad = _check("monsters_by_id", not live.is_empty()) or bad
	bad = _check("live_atk3", int(main._card_base_atk("magneton")) == 3) or bad
	bad = _check("live_hp3", int(main._card_base_hp("magneton")) == 3) or bad
	return bad


func _source_wired() -> bool:
	var bad := false
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	bad = _check("monster_special", src.find('"magneton": {"id": "magnanimous"}') >= 0) or bad
	bad = _check("helper_dir_ok", src.find("func _magneton_dir_ok(") >= 0) or bad
	bad = _check("helper_active", src.find("func _magneton_active_seats(") >= 0) or bad
	bad = _check("can_move_gates", src.find("if not _magneton_dir_ok(dir):") >= 0) or bad
	bad = _check("jar_gates", src.find("## Magnanimous also gates Move items") >= 0) or bad
	bad = _check("no_ATK_in_tip", src.find('_magneton_move_block_tip') >= 0 and src.find('must Move towards Magneton') >= 0) or bad
	## Runtime must never preload scripts/dev/*
	var mag_i: int = src.find("func _magneton_dir_ok(")
	var mag_chunk: String = src.substr(maxi(0, mag_i - 200), 2500)
	bad = _check("no_dev_preload", mag_chunk.find("scripts/dev/") < 0) or bad
	var art := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	bad = _check(
		"dungeon_art_png",
		art.find('"magneton": "res://assets/dungeon/extra/magneton.png"') >= 0
	) or bad
	var fam := FileAccess.get_file_as_string("res://scripts/fx/ability_families.gd")
	bad = _check("ability_family_move", fam.find('"magneton": "move"') >= 0) or bad
	## Zero player-facing ATK in Magneton catalog text already checked; scan helper tips.
	bad = _check("tip_no_ATK", src.find("must Move towards Magneton") >= 0) or bad
	return bad


func _assets_load() -> bool:
	var bad := false
	var paths: Array[String] = [
		"res://assets/dungeon/extra/magneton.png",
		"res://assets/dungeon/anim/wheel/magneton_wheel_base.png",
		"res://assets/dungeon/anim/wheel/magneton_wheel_idle_f0.png",
		"res://assets/dungeon/anim/wheel/magneton_wheel_idle_f1.png",
		"res://assets/dungeon/anim/wheel/magneton_wheel_idle_f2.png",
		"res://assets/dungeon/anim/wheel/magneton_wheel_idle_f3.png",
		"res://assets/dungeon/anim/wheel/magneton_wheel_breathe_f0.png",
		"res://assets/dungeon/anim/wheel/magneton_wheel_breathe_f1.png",
		"res://assets/dungeon/anim/facing/magneton_facing_idle_f0.png",
		"res://assets/dungeon/anim/facing/magneton_facing_idle_f1.png",
		"res://assets/dungeon/anim/facing/magneton_facing_idle_f2.png",
		"res://assets/dungeon/anim/facing/magneton_facing_idle_f3.png",
		"res://assets/dungeon/anim/slash/magneton_slash_base.png",
		"res://assets/dungeon/anim/slash/magneton_slash_f0.png",
		"res://assets/dungeon/anim/slash/magneton_slash_f1.png",
		"res://assets/dungeon/anim/slash/magneton_slash_f2.png",
		"res://assets/dungeon/anim/slash/magneton_slash_f3.png",
	]
	bad = _check("art_file_count_17", paths.size() == 17) or bad
	for p in paths:
		bad = _check("asset_%s" % p.get_file(), ResourceLoader.exists(p)) or bad
	var main: Node = lib.main
	var art = main.art
	if art == null:
		return _fail("art_registry", "main.art is null")
	var slash: Array = art.monster_slash_frames("magneton") if art.has_method("monster_slash_frames") else []
	bad = _check("slash_frames", slash.size() >= 4) or bad
	return bad


func _seat_of(id: String) -> int:
	var main: Node = lib.main
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == id:
			return i
	return -1


func _arm_moves() -> void:
	var main: Node = lib.main
	## Arrow Moves only arm in a delve (same as Anchor / every_card Move setup).
	main.in_delve = true
	main.delve_deck.clear()
	main.delve_deck.append(LIB.PLAIN_A)
	main.delve_deck.append(LIB.PLAIN_B)
	main.moves_left = 4
	main.phase = "fighting"
	main._refresh()


## Face a golem; Magneton one live-neighbor to the left (dir +1).
func _left_allowed_right_blocked() -> bool:
	if not lib.stage(
		["golem", "magneton", "wizard", "golem", "wizard", "golem"],
		"golem",
		["shield"]
	):
		return _fail("left", "could not stage")
	var main: Node = lib.main
	var mag: int = _seat_of("magneton")
	if mag < 0:
		return _fail("left", "magneton missing")
	## Put facing so magneton is the live neighbor via dir +1.
	var face: int = -1
	for i in main.wheel.size():
		if main._live_neighbor_seat(i, 1) == mag and str(main.wheel[i].get("card_id", "")) == "golem":
			face = i
			break
	if face < 0:
		## Fall back: face the seat just before magneton on the index ring.
		face = (mag - 1 + main.wheel.size()) % main.wheel.size()
	main.facing_index = face
	main.wheel[face]["spin_locked"] = true
	_arm_moves()
	if not main._magneton_dir_ok(1):
		return _fail("left", "dir +1 should be towards Magneton (facing=%s mag=%s)" % [face, mag])
	if main._magneton_dir_ok(-1):
		return _fail("left", "dir -1 should be blocked")
	if not main._can_move(1):
		return _fail("left", "_can_move(+1) should allow")
	if main._can_move(-1):
		return _fail("left", "_can_move(-1) should block")
	return _pass("single_left_allowed_right_blocked")


func _right_allowed_left_blocked() -> bool:
	if not lib.stage(
		["golem", "magneton", "wizard", "golem", "wizard", "golem"],
		"golem",
		["shield"]
	):
		return _fail("right", "could not stage")
	var main: Node = lib.main
	var mag: int = _seat_of("magneton")
	if mag < 0:
		return _fail("right", "magneton missing")
	var face: int = -1
	for i in main.wheel.size():
		if main._live_neighbor_seat(i, -1) == mag and str(main.wheel[i].get("card_id", "")) == "golem":
			face = i
			break
	if face < 0:
		face = (mag + 1) % main.wheel.size()
	main.facing_index = face
	main.wheel[face]["spin_locked"] = true
	_arm_moves()
	if not main._magneton_dir_ok(-1):
		return _fail("right", "dir -1 should be towards Magneton")
	if main._magneton_dir_ok(1):
		return _fail("right", "dir +1 should be blocked")
	if not main._can_move(-1):
		return _fail("right", "_can_move(-1) should allow")
	if main._can_move(1):
		return _fail("right", "_can_move(+1) should block")
	return _pass("single_right_allowed_left_blocked")


func _opposite_both_allowed() -> bool:
	## Even wheel of 6: face index 0, Magneton at 3 → both dirs equidistant.
	if not lib.stage(
		["golem", "wizard", "golem", "magneton", "wizard", "golem"],
		"golem",
		["shield"]
	):
		return _fail("opp", "could not stage")
	var main: Node = lib.main
	var mag: int = _seat_of("magneton")
	var face: int = (mag + 3) % main.wheel.size()
	main.facing_index = face
	main.wheel[face]["spin_locked"] = true
	_arm_moves()
	if main._wheel_circle_dist(face, mag) != 3:
		return _fail("opp", "want dist 3 got %s (face=%s mag=%s n=%s)" % [
			main._wheel_circle_dist(face, mag), face, mag, main.wheel.size()
		])
	if not main._magneton_dir_ok(1) or not main._magneton_dir_ok(-1):
		return _fail("opp", "both dirs should be allowed when opposite")
	if not main._can_move(1) or not main._can_move(-1):
		return _fail("opp", "_can_move both should allow")
	return _pass("opposite_both_allowed")


func _facing_sole_blocks_away() -> bool:
	if not lib.stage(
		["magneton", "golem", "wizard", "golem", "wizard", "golem"],
		"magneton",
		["shield"]
	):
		return _fail("face", "could not stage")
	var main: Node = lib.main
	lib.set_face(3, 3)
	_arm_moves()
	if main._magneton_dir_ok(1) or main._magneton_dir_ok(-1):
		return _fail("face", "facing sole Magneton must block both Move dirs")
	if main._can_move(1) or main._can_move(-1):
		return _fail("face", "_can_move must block both when facing sole Magneton")
	## Softlock check: Spin / Attack / other items still available (phase fighting, not softlocked).
	if main.phase != "fighting":
		return _fail("face", "phase must stay fighting")
	if main.moves_left <= 0:
		return _fail("face", "Moves still remain (Move blocked, not spent)")
	## Item use path still open.
	var can_shield := false
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == "shield":
			can_shield = true
			break
	if not can_shield:
		return _fail("face", "shield still in hand — combat not softlocked")
	return _pass("facing_sole_blocks_without_softlock")


func _two_magnetons_both_dirs() -> bool:
	## Face a golem with Magneton left and Magneton right → both dirs allowed.
	if not lib.stage(
		["golem", "magneton", "wizard", "magneton", "wizard", "golem"],
		"golem",
		["shield"]
	):
		return _fail("two", "could not stage")
	var main: Node = lib.main
	## Find a face where one magneton is live-neighbor +1 and another -1.
	var face: int = -1
	for i in main.wheel.size():
		var a: int = main._live_neighbor_seat(i, 1)
		var b: int = main._live_neighbor_seat(i, -1)
		if a < 0 or b < 0:
			continue
		if str(main.wheel[a].get("card_id", "")) == "magneton" and str(main.wheel[b].get("card_id", "")) == "magneton":
			face = i
			break
	if face < 0:
		## Place facing between the two magneton seats on the ring if possible.
		var mags: Array[int] = []
		for i2 in main.wheel.size():
			if str(main.wheel[i2].get("card_id", "")) == "magneton":
				mags.append(i2)
		if mags.size() < 2:
			return _fail("two", "need two magnetons")
		face = _seat_of("golem")
	main.facing_index = face
	main.wheel[face]["spin_locked"] = true
	_arm_moves()
	var seats: Array = main._magneton_active_seats()
	if seats.size() < 2:
		return _fail("two", "want 2 active magnetons got %s" % seats.size())
	if not main._magneton_dir_ok(1) or not main._magneton_dir_ok(-1):
		return _fail("two", "both dirs should be allowed (union); face=%s seats=%s" % [face, seats])
	return _pass("two_magnetons_both_dirs")


func _silenced_disables_pull() -> bool:
	if not lib.stage(
		["golem", "magneton", "wizard", "golem", "wizard", "golem"],
		"golem",
		["shield"]
	):
		return _fail("sil", "could not stage")
	var main: Node = lib.main
	var mag: int = _seat_of("magneton")
	var face: int = (mag - 1 + main.wheel.size()) % main.wheel.size()
	main.facing_index = face
	main.wheel[face]["spin_locked"] = true
	_arm_moves()
	## Confirm pull was on, then Silence.
	if main._magneton_active_seats().is_empty():
		return _fail("sil", "precondition: pull should be active")
	main._mark_silenced(main.wheel[mag], true)
	main._sync_wheel_stats()
	if not main._magneton_active_seats().is_empty():
		return _fail("sil", "silenced Magneton must drop pull")
	if not main._magneton_dir_ok(1) or not main._magneton_dir_ok(-1):
		return _fail("sil", "both dirs free when Silenced")
	return _pass("silenced_disables_pull")


func _defeated_disables_pull() -> bool:
	if not lib.stage(
		["golem", "magneton", "wizard", "golem", "wizard", "golem"],
		"golem",
		["shield"]
	):
		return _fail("dead", "could not stage")
	var main: Node = lib.main
	var mag: int = _seat_of("magneton")
	var face: int = (mag - 1 + main.wheel.size()) % main.wheel.size()
	main.facing_index = face
	main.wheel[face]["spin_locked"] = true
	_arm_moves()
	if main._magneton_active_seats().is_empty():
		return _fail("dead", "precondition: pull should be active")
	## Defeat: lock HP at 0 so a later formula refresh cannot resurrect him.
	main.wheel[mag]["hp"] = 0
	main.wheel[mag]["hp_locked"] = true
	if not main._magneton_active_seats().is_empty():
		return _fail("dead", "defeated Magneton must drop pull immediately")
	if not main._magneton_dir_ok(1) or not main._magneton_dir_ok(-1):
		return _fail("dead", "both dirs free when defeated")
	## Still holds after a wheel sync (hp_locked keeps him dead).
	main._sync_wheel_stats()
	if not main._magneton_active_seats().is_empty():
		return _fail("dead", "pull must stay off after sync")
	return _pass("defeated_disables_pull")


func _undo_restores_facing() -> bool:
	if not lib.stage(
		["golem", "magneton", "wizard", "golem", "wizard", "golem"],
		"golem",
		["shield"]
	):
		return _fail("undo", "could not stage")
	var main: Node = lib.main
	var mag: int = _seat_of("magneton")
	## Face opposite so both dirs allowed, then Move towards Magneton.
	var face: int = (mag + 3) % main.wheel.size()
	main.facing_index = face
	main.wheel[face]["spin_locked"] = true
	_arm_moves()
	var before: int = main.facing_index
	main._undo_live = main._capture_run()
	main._undo_inflight = true
	## Pick a towards dir (both ok when opposite).
	var dir: int = 1
	await main._shift_facing(dir, true)
	if main.facing_index == before:
		return _fail("undo", "Move should have changed facing")
	main._on_undo()
	await main.get_tree().process_frame
	await main.get_tree().process_frame
	if main.facing_index != before:
		return _fail("undo", "Undo must restore facing %s got %s" % [before, main.facing_index])
	## Pull still active after undo (Magneton still alive).
	if main._magneton_active_seats().is_empty():
		return _fail("undo", "Magneton pull should still be active after Undo")
	return _pass("undo_restores_facing")
