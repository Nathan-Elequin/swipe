extends SceneTree
## Living Armor (Harmaments) — Block overwrite, 0-Block, Twins total, silence freeze, art/SFX.
## Run: godot --headless --path . --script res://scripts/dev/living_armor_selftest.gd
## Expect: LIVING_ARMOR_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const ABILITY := "My Attack equals the last Block you gained."

var lib
var failed := false


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("LIVING_ARMOR_FAIL")
		quit(1)
		return
	failed = _contracts() or failed
	failed = _assets_load() or failed
	failed = await _starts_printed_ignores_prior_last_blk() or failed
	failed = await _attack_persists_between_spins() or failed
	failed = await _later_living_armor_copies_last_block() or failed
	failed = await _block_overwrites_every_seat() or failed
	failed = await _oneshot_drop_then_reoverwrite() or failed
	failed = await _zero_block_sets_attack_zero() or failed
	failed = await _twins_doubled_total() or failed
	failed = await _silence_freezes_and_ignores_block() or failed
	Engine.time_scale = 1.0
	if failed:
		print("LIVING_ARMOR_FAIL")
		quit(1)
		return
	print("LIVING_ARMOR_OK")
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


func _contracts() -> bool:
	var bad := false
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	bad = _check("monster_special", src.find('"living_armor": {"id": "harmaments"}') >= 0) or bad
	bad = _check("not_atk_is_always", not _atk_is_always_lists_living(src)) or bad
	bad = _check("helper_on_blk", src.find("func _living_armor_on_blk(") >= 0) or bad
	bad = _check("helper_reset_fight", src.find("func _living_armor_reset_fight(") >= 0) or bad
	bad = _check("gain_blk_hooks", src.find("await _living_armor_on_blk(") >= 0) or bad
	bad = _check("silence_freeze", src.find('id != "vampire" and id != "living_armor"') >= 0) or bad
	var art := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	bad = _check(
		"monster_png",
		art.find('"living_armor": "res://assets/dungeon/extra/living_armor.png"') >= 0
	) or bad
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var row: Dictionary = {}
	for m in cat.get("monsters", []):
		if str(m.get("id", "")) == "living_armor":
			row = m
			break
	bad = _check("catalog_row", not row.is_empty()) or bad
	bad = _check("catalog_name", str(row.get("name", "")) == "Living Armor") or bad
	bad = _check("catalog_call", str(row.get("call_name", "")) == "Harmaments") or bad
	bad = _check("catalog_ability", str(row.get("ability", "")) == ABILITY) or bad
	bad = _check("catalog_no_ATK", str(row.get("ability", "")).find("ATK") < 0) or bad
	bad = _check("catalog_hp3", int(row.get("hp_base", 0)) == 3) or bad
	bad = _check("catalog_atk3", int(row.get("atk_base", 0)) == 3) or bad
	bad = _check("catalog_tier1", int(row.get("tier", 0)) == 1) or bad
	bad = _check("catalog_pool1", int(row.get("pool", 0)) == 1) or bad
	bad = _check("catalog_live", str(row.get("status", "")) == "live") or bad
	var run: Dictionary = _load_json("res://data/runtime.json")
	bad = _check("runtime_live", (run.get("monsters", []) as Array).has("living_armor")) or bad
	var sfx: Dictionary = _load_json("res://data/sfx-map.json")
	bad = _check("sfx_cue", sfx.get("cues", {}).has("mon.ability.living_armor")) or bad
	var look: Dictionary = sfx.get("lookup", {}).get("card_id", {})
	bad = _check("sfx_lookup", look.has("living_armor")) or bad
	var files: Array = (sfx.get("cues", {}).get("mon.ability.living_armor", {}) as Dictionary).get("files", [])
	bad = _check("sfx_file", files.has("mon_ability_living_armor")) or bad
	return bad


func _atk_is_always_lists_living(src: String) -> bool:
	## living_armor must NOT be in _atk_is_always return lists.
	var i: int = src.find("func _atk_is_always")
	if i < 0:
		return true
	var chunk: String = src.substr(i, 600)
	return chunk.find('"living_armor"') >= 0 or chunk.find("living_armor") >= 0


func _assets_load() -> bool:
	var bad := false
	var paths: Array[String] = [
		"res://assets/dungeon/extra/living_armor.png",
		"res://assets/dungeon/anim/facing/living_armor_facing_idle_f0.png",
		"res://assets/dungeon/anim/wheel/living_armor_wheel_base.png",
		"res://assets/dungeon/anim/wheel/living_armor_wheel_idle_f0.png",
		"res://assets/dungeon/anim/wheel/living_armor_wheel_idle_f1.png",
		"res://assets/dungeon/anim/wheel/living_armor_wheel_idle_f2.png",
		"res://assets/dungeon/anim/wheel/living_armor_wheel_idle_f3.png",
		"res://assets/dungeon/anim/slash/living_armor_slash_base.png",
		"res://assets/dungeon/anim/slash/living_armor_slash_f0.png",
		"res://assets/dungeon/anim/slash/living_armor_slash_f1.png",
		"res://assets/dungeon/anim/slash/living_armor_slash_f2.png",
		"res://assets/dungeon/anim/slash/living_armor_slash_f3.png",
		"res://assets/dungeon/anim/slash/living_armor_slash_f4.png",
		"res://assets/audio/mon_ability_living_armor.ogg",
	]
	for p in paths:
		bad = _check("asset " + p.get_file(), FileAccess.file_exists(p)) or bad
		if not FileAccess.file_exists(p):
			continue
		if str(p).ends_with(".ogg"):
			var stream: Resource = load(p)
			bad = _check("load " + p.get_file(), stream != null) or bad
		else:
			var tex: Resource = load(p)
			bad = _check("load " + p.get_file(), tex != null) or bad
	return bad


func _starts_printed_ignores_prior_last_blk() -> bool:
	if not lib.stage(
		["living_armor", "golem", "wizard", "golem", "wizard", "golem"],
		"living_armor",
		["shield"]
	):
		return _fail("start", "could not stage")
	var main: Node = lib.main
	main.last_blk_gain = 9
	main._living_armor_reset_fight()
	main._sync_wheel_stats()
	var face: Dictionary = main.wheel[main.facing_index]
	if int(face.get("atk", -1)) != 3 or int(face.get("hp", -1)) != 3:
		return _fail("start", "expected 3/3 got %s/%s" % [face.get("atk"), face.get("hp")])
	if face.has("harmaments_atk"):
		return _fail("start", "harmaments_atk should be cleared for a fresh fight")
	return _pass("starts_printed_ignores_prior_last_blk")


func _block_overwrites_every_seat() -> bool:
	lib.main.living_armor_blk_seen = false
	lib.main.living_armor_last_blk = 0
	if not lib.stage(
		["living_armor", "golem", "living_armor", "wizard", "golem", "wizard"],
		"golem",
		["shield"]
	):
		return _fail("wheel", "could not stage")
	var main: Node = lib.main
	main._living_armor_reset_fight()
	main._sync_wheel_stats()
	## Confirm both Living Armors start at 3.
	for i in range(main.wheel.size()):
		if str(main.wheel[i].get("card_id", "")) != "living_armor":
			continue
		if int(main.wheel[i].get("atk", -1)) != 3:
			return _fail("wheel", "seat %d start atk %s" % [i, main.wheel[i].get("atk")])
	if not await lib.run(func() -> void: await main._gain_blk(5)):
		return _fail("wheel", "gain_blk(5) stuck")
	for i in range(main.wheel.size()):
		if str(main.wheel[i].get("card_id", "")) != "living_armor":
			continue
		if int(main.wheel[i].get("atk", -1)) != 5:
			return _fail("wheel", "seat %d expected Attack 5 got %s" % [i, main.wheel[i].get("atk")])
		if int(main.wheel[i].get("harmaments_atk", -1)) != 5:
			return _fail("wheel", "seat %d missing harmaments_atk=5" % i)
	## Facing was golem — Living Armors are off-face; still updated.
	if str(main.wheel[main.facing_index].get("card_id", "")) != "golem":
		return _fail("wheel", "face should stay golem")
	return _pass("block_overwrites_every_seat")


func _oneshot_drop_then_reoverwrite() -> bool:
	if not lib.stage(
		["living_armor", "golem", "wizard", "golem", "wizard", "golem"],
		"living_armor",
		["shield", "net"]
	):
		return _fail("oneshot", "could not stage")
	var main: Node = lib.main
	main._living_armor_reset_fight()
	main._sync_wheel_stats()
	if not await lib.run(func() -> void: await main._gain_blk(5)):
		return _fail("oneshot", "gain 5 stuck")
	if int(main.wheel[main.facing_index].get("atk", -1)) != 5:
		return _fail("oneshot", "expected 5 after Block")
	## Net-style Attack drop (−2) via atk_mod path.
	var m: Dictionary = main.wheel[main.facing_index]
	m["atk_mod"] = int(m.get("atk_mod", 0)) - 2
	main.wheel[main.facing_index] = m
	main._sync_wheel_stats()
	if int(main.wheel[main.facing_index].get("atk", -1)) != 3:
		return _fail(
			"oneshot",
			"expected Attack 3 after −2 drop, got %s" % main.wheel[main.facing_index].get("atk")
		)
	if not await lib.run(func() -> void: await main._gain_blk(7)):
		return _fail("oneshot", "gain 7 stuck")
	if int(main.wheel[main.facing_index].get("atk", -1)) != 7:
		return _fail(
			"oneshot",
			"expected Attack 7 after next Block, got %s" % main.wheel[main.facing_index].get("atk")
		)
	return _pass("oneshot_drop_then_reoverwrite")


func _zero_block_sets_attack_zero() -> bool:
	if not lib.stage(
		["living_armor", "golem", "wizard", "golem", "wizard", "golem"],
		"living_armor",
		["shield"]
	):
		return _fail("zero", "could not stage")
	var main: Node = lib.main
	main._living_armor_reset_fight()
	main._sync_wheel_stats()
	if not await lib.run(func() -> void: await main._gain_blk(4)):
		return _fail("zero", "prime Block stuck")
	if int(main.wheel[main.facing_index].get("atk", -1)) != 4:
		return _fail("zero", "prime expected 4")
	if not await lib.run(func() -> void: await main._gain_blk(0)):
		return _fail("zero", "0-Block stuck")
	if int(main.wheel[main.facing_index].get("atk", -1)) != 0:
		return _fail(
			"zero",
			"expected Attack 0 after 0-Block, got %s" % main.wheel[main.facing_index].get("atk")
		)
	return _pass("zero_block_sets_attack_zero")


func _twins_doubled_total() -> bool:
	## Hollow facing Twins-doubles even Block plays into two _gain_blk(n, true).
	## Living Armor must see the doubled total once.
	if not lib.stage(
		["hollow", "living_armor", "golem", "wizard", "golem", "wizard"],
		"hollow",
		["shield"]
	):
		return _fail("twins", "could not stage")
	var main: Node = lib.main
	main._living_armor_reset_fight()
	main._sync_wheel_stats()
	var armor_i: int = -1
	for i in range(main.wheel.size()):
		if str(main.wheel[i].get("card_id", "")) == "living_armor":
			armor_i = i
			break
	if armor_i < 0:
		return _fail("twins", "no living_armor on wheel")
	if not await lib.run(func() -> void: await main._gain_blk(3)):
		return _fail("twins", "gain 3 stuck")
	## 3 is odd — Twins does not double.
	if int(main.wheel[armor_i].get("atk", -1)) != 3:
		return _fail("twins", "odd Block should set 3, got %s" % main.wheel[armor_i].get("atk"))
	if not await lib.run(func() -> void: await main._gain_blk(4)):
		return _fail("twins", "gain 4 stuck")
	## Twins doubles even 4 → two +4 = 8 total for Harmaments.
	if int(main.wheel[armor_i].get("atk", -1)) != 8:
		return _fail(
			"twins",
			"expected Attack 8 (doubled total), got %s" % main.wheel[armor_i].get("atk")
		)
	return _pass("twins_doubled_total")


func _silence_freezes_and_ignores_block() -> bool:
	if not lib.stage(
		["living_armor", "golem", "wizard", "golem", "wizard", "golem"],
		"living_armor",
		["shield", "quiet_bell"]
	):
		return _fail("silence", "could not stage")
	var main: Node = lib.main
	main._living_armor_reset_fight()
	main._sync_wheel_stats()
	if not await lib.run(func() -> void: await main._gain_blk(6)):
		return _fail("silence", "gain 6 stuck")
	if int(main.wheel[main.facing_index].get("atk", -1)) != 6:
		return _fail("silence", "expected 6 before silence")
	main._mark_silenced(main.wheel[main.facing_index], true)
	main._sync_wheel_stats()
	if int(main.wheel[main.facing_index].get("atk", -1)) != 6:
		return _fail(
			"silence",
			"Silence must freeze Attack 6, got %s" % main.wheel[main.facing_index].get("atk")
		)
	if not await lib.run(func() -> void: await main._gain_blk(2)):
		return _fail("silence", "post-silence Block stuck")
	if int(main.wheel[main.facing_index].get("atk", -1)) != 6:
		return _fail(
			"silence",
			"Silenced Living Armor must ignore Block, got %s" % main.wheel[main.facing_index].get("atk")
		)
	if not main._has_unique_ability("living_armor"):
		return _fail("silence", "_has_unique_ability(living_armor) false")
	return _pass("silence_freezes_and_ignores_block")


func _load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed
func _attack_persists_between_spins() -> bool:
	## Regression: a Spin used to wipe Harmaments back to printed 3.
	## Living Armor must keep the most recent Block gained, like Skeleton keeps copied HP.
	if not lib.stage(
		["living_armor", "golem", "wizard", "golem", "wizard", "golem"],
		"living_armor",
		["shield"]
	):
		return _fail("persist", "could not stage")
	var main: Node = lib.main
	main.living_armor_blk_seen = false
	main.living_armor_last_blk = 0
	main._living_armor_reset_fight()
	main._sync_wheel_stats()
	if not await lib.run(func() -> void: await main._gain_blk(5)):
		return _fail("persist", "gain_blk(5) stuck")
	if int(main.wheel[main.facing_index].get("atk", -1)) != 5:
		return _fail("persist", "expected 5 after Block, got %s" % main.wheel[main.facing_index].get("atk"))
	## Same reset the next Spin runs at fight start.
	main._living_armor_reset_fight()
	main._sync_wheel_stats()
	var face: Dictionary = main.wheel[main.facing_index]
	if int(face.get("atk", -1)) != 5:
		return _fail("persist", "Attack reset between Spins, got %s" % face.get("atk"))
	if int(face.get("harmaments_atk", -1)) != 5:
		return _fail("persist", "harmaments_atk lost between Spins")
	if not await lib.run(func() -> void: await main._gain_blk(0)):
		return _fail("persist", "0-Block stuck")
	main._living_armor_reset_fight()
	main._sync_wheel_stats()
	if int(main.wheel[main.facing_index].get("atk", -1)) != 0:
		return _fail("persist", "0-Block Attack did not persist, got %s" % main.wheel[main.facing_index].get("atk"))
	return _pass("attack_persists_between_spins")


func _later_living_armor_copies_last_block() -> bool:
	## A Living Armor created after Block was gained should already show that Block,
	## the way Skeleton copies the last enemy HP.
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["shield"]
	):
		return _fail("later", "could not stage")
	var main: Node = lib.main
	main.living_armor_blk_seen = false
	main.living_armor_last_blk = 0
	if not await lib.run(func() -> void: await main._gain_blk(4)):
		return _fail("later", "gain_blk(4) stuck")
	if not bool(main.living_armor_blk_seen) or int(main.living_armor_last_blk) != 4:
		return _fail("later", "last Block was not recorded")
	var made: Dictionary = main._make_monster("living_armor")
	if int(made.get("atk", -1)) != 4 or int(made.get("harmaments_atk", -1)) != 4:
		return _fail("later", "new Living Armor expected Attack 4, got %s / %s" % [made.get("atk"), made.get("harmaments_atk")])
	return _pass("later_living_armor_copies_last_block")
