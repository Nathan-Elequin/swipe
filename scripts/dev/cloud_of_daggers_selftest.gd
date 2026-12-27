extends SceneTree
## Cloud of Daggers (Winded) — swing gain per Spin, same-landing Take, exact-equal death,
## Silence gates, Defeat → mobs_defeated.
##
## Run: godot --headless --path . --script res://scripts/dev/cloud_of_daggers_selftest.gd

const MAIN_SCENE := "res://scenes/main.tscn"
const OK_MARK := "CLOUD_OF_DAGGERS_OK"
const FAIL_MARK := "CLOUD_OF_DAGGERS_FAIL"

var main: Node
var failed := false


func _initialize() -> void:
	await _boot()
	if main == null:
		_fail("boot", "main did not boot")
		_finish()
		return
	failed = _source_contracts() or failed
	failed = _catalog_contracts() or failed
	await _case_gain_per_spin_off_face()
	await _case_gain_applies_same_landing()
	await _case_death_exact_after_gain()
	await _case_death_exact_after_hp_loss()
	await _case_no_death_when_swings_gt_hp()
	await _case_silence_blocks_gain_and_check()
	await _case_defeat_increments_mobs_defeated()
	_finish()


func _boot() -> void:
	change_scene_to_file(MAIN_SCENE)
	for i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	for i in 30:
		await process_frame
	paused = false


func _check(bad: bool, name: String, ok: bool) -> bool:
	if ok:
		print("  ok  ", name)
		return bad
	print("  FAIL ", name)
	return true


func _fail(label: String, why: String) -> void:
	failed = true
	print("  FAIL %s — %s" % [label, why])


func _pass(label: String) -> void:
	print("  ok  ", label)


func _finish() -> void:
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _src(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _source_contracts() -> bool:
	var bad := false
	var src := _src("res://scripts/main.gd")
	bad = _check(bad, "MONSTER_SPECIAL winded", src.find('"cloud_of_daggers": {"id": "winded"}') >= 0) or bad
	bad = _check(bad, "winded_swings key", src.find('"winded_swings": 1') >= 0) or bad
	bad = _check(bad, "apply on spin", src.find("func _apply_cloud_of_daggers_on_spin") >= 0) or bad
	bad = _check(bad, "check helper", src.find("func _check_winded(") >= 0) or bad
	bad = _check(bad, "hit_count branch", src.find('if id == "cloud_of_daggers"') >= 0) or bad
	bad = _check(bad, "on_spin calls apply", src.find("await _apply_cloud_of_daggers_on_spin()") >= 0) or bad
	bad = _check(bad, "deal_atk hooks check", _fn_contains(src, "func _deal_atk_at", "_check_winded(")) or bad
	bad = _check(bad, "chip_hp hooks check", _fn_contains(src, "func _chip_hp", "_check_winded(")) or bad
	bad = _check(bad, "heal hooks check", _fn_contains(src, "func _heal_monster", "_check_winded(")) or bad
	bad = _check(bad, "windup before pop", _fn_contains(src, "func _apply_cloud_of_daggers_on_spin", "await _play_cloud_windup_fx(")) or bad
	bad = _check(bad, "collapse on death", _fn_contains(src, "func _check_winded", "await _play_cloud_collapse_fx(")) or bad
	bad = _check(bad, "slash vfx per swing", _fn_contains(src, "func _announce_multi_swing", "await _play_cloud_slash_vfx(")) or bad
	var art := _src("res://scripts/dungeon_art.gd")
	bad = _check(
		bad,
		"MONSTER_PNG",
		art.find('"cloud_of_daggers": "res://assets/dungeon/extra/cloud_of_daggers.png"') >= 0
	) or bad
	bad = _check(
		bad,
		"FX dir",
		art.find('"res://assets/dungeon/fx/monsters/cloud_of_daggers"') >= 0
	) or bad
	bad = _check(bad, "extra png", FileAccess.file_exists("res://assets/dungeon/extra/cloud_of_daggers.png")) or bad
	bad = _check(
		bad,
		"facing f0",
		FileAccess.file_exists("res://assets/dungeon/anim/facing/cloud_of_daggers_facing_idle_f0.png")
	) or bad
	bad = _check(
		bad,
		"wheel base",
		FileAccess.file_exists("res://assets/dungeon/anim/wheel/cloud_of_daggers_wheel_base.png")
	) or bad
	bad = _check(
		bad,
		"slash base",
		FileAccess.file_exists("res://assets/dungeon/anim/slash/cloud_of_daggers_slash_base.png")
	) or bad
	bad = _check(
		bad,
		"windup f0",
		FileAccess.file_exists("res://assets/dungeon/fx/monsters/cloud_of_daggers/cloud_of_daggers_windup_f0.png")
	) or bad
	bad = _check(
		bad,
		"vfx slash f0",
		FileAccess.file_exists("res://assets/dungeon/fx/monsters/cloud_of_daggers/cloud_of_daggers_slash_f0.png")
	) or bad
	bad = _check(
		bad,
		"vfx collapse f0",
		FileAccess.file_exists("res://assets/dungeon/fx/monsters/cloud_of_daggers/cloud_of_daggers_collapse_f0.png")
	) or bad
	bad = _check(
		bad,
		"sfx wind",
		FileAccess.file_exists("res://assets/audio/mon_ability_cloud_of_daggers_wind.ogg")
	) or bad
	bad = _check(
		bad,
		"sfx shing",
		FileAccess.file_exists("res://assets/audio/mon_ability_cloud_of_daggers_shing.ogg")
	) or bad
	bad = _check(
		bad,
		"sfx slash",
		FileAccess.file_exists("res://assets/audio/mon_cloud_of_daggers_slash.ogg")
	) or bad
	bad = _check(
		bad,
		"sfx collapse",
		FileAccess.file_exists("res://assets/audio/mon_cloud_of_daggers_collapse.ogg")
	) or bad
	var sfx: Dictionary = {}
	var sfx_v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/sfx-map.json"))
	if typeof(sfx_v) == TYPE_DICTIONARY:
		sfx = sfx_v
	var look: Dictionary = sfx.get("lookup", {}).get("card_id", {})
	bad = _check(bad, "sfx card_id", look.has("cloud_of_daggers")) or bad
	var cues: Dictionary = sfx.get("cues", {})
	bad = _check(bad, "sfx cue ability", cues.has("mon.ability.cloud_of_daggers")) or bad
	bad = _check(bad, "sfx cue shing", cues.has("mon.ability.cloud_of_daggers_shing")) or bad
	bad = _check(bad, "sfx cue slash", cues.has("mon.cloud_of_daggers_slash")) or bad
	bad = _check(bad, "sfx cue collapse", cues.has("mon.cloud_of_daggers_collapse")) or bad
	return bad


func _fn_contains(src: String, header: String, needle: String) -> bool:
	var i: int = src.find(header)
	if i < 0:
		return false
	var nxt: int = src.find("\nfunc ", i + 10)
	var body: String = src.substr(i, nxt - i if nxt > i else 6000)
	return body.find(needle) >= 0


func _catalog_contracts() -> bool:
	var bad := false
	var cat_v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	if typeof(cat_v) != TYPE_DICTIONARY:
		return _check(bad, "catalog loads", false)
	var found: Dictionary = {}
	for m in (cat_v as Dictionary).get("monsters", []):
		if typeof(m) != TYPE_DICTIONARY:
			continue
		if str((m as Dictionary).get("id", "")) == "cloud_of_daggers":
			found = m as Dictionary
			break
	bad = _check(bad, "catalog exists", not found.is_empty()) or bad
	if found.is_empty():
		return bad
	bad = _check(bad, "name", str(found.get("name", "")) == "Cloud of Daggers") or bad
	bad = _check(bad, "call_name Winded", str(found.get("call_name", "")) == "Winded") or bad
	bad = _check(
		bad,
		"ability exact",
		str(found.get("ability", ""))
		== "On Spin, I gain 1 Additional Attack. When my number of Attacks equals my health, I Die."
	) or bad
	bad = _check(bad, "no ATK word", str(found.get("ability", "")).find("ATK") < 0) or bad
	bad = _check(bad, "hp 9", int(found.get("hp_base", 0)) == 9) or bad
	bad = _check(bad, "atk 2", int(found.get("atk_base", 0)) == 2) or bad
	bad = _check(bad, "tier 2 Elite", int(found.get("tier", 0)) == 2) or bad
	bad = _check(bad, "pool 3", int(found.get("pool", 0)) == 3) or bad
	bad = _check(bad, "live", str(found.get("status", "")) == "live") or bad
	var run_v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/runtime.json"))
	var mons: Array = (run_v as Dictionary).get("monsters", []) if typeof(run_v) == TYPE_DICTIONARY else []
	bad = _check(bad, "runtime live", mons.has("cloud_of_daggers")) or bad
	var lore_v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/lore.json"))
	var lore_mons: Dictionary = (lore_v as Dictionary).get("monsters", {}) if typeof(lore_v) == TYPE_DICTIONARY else {}
	bad = _check(bad, "lore entry", lore_mons.has("cloud_of_daggers")) or bad
	return bad


func _stage(monsters: Array, face_id: String, items: Array = ["shield"]) -> String:
	var staged: String = str(main.qa_staging_fight(monsters, face_id, items, false))
	if not str(staged).begins_with("ok"):
		return staged
	main.blk = 40
	main.hp = 12
	main.phase = "fighting"
	main._spin_inflight = false
	main._move_busy = false
	main._walker_busy = false
	main._item_resolve_depth = 0
	main._item_hold = false
	if main.logic_qa != null:
		main.logic_qa.busy = true
	main.rng.seed = 42
	main._refresh()
	return staged


func _index_of(card_id: String) -> int:
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == card_id:
			return i
	return -1


func _await_done(done: Dictionary, secs: float) -> bool:
	var frames: int = int(secs * 60.0)
	for i in frames:
		if bool(done.get("v", false)):
			return true
		await process_frame
	return bool(done.get("v", false))


func _winded_spin_once() -> bool:
	## Mid-fight On Spin stack (same path Hydra/Junkie selftests use). Full `_on_spin`
	## only starts from phase ready with no facing.
	Engine.time_scale = 12.0
	main._spin_inflight = true
	var done := {"v": false, "ended": false}
	var wrap := func() -> void:
		done["ended"] = await main._apply_cloud_of_daggers_on_spin()
		done["v"] = true
	wrap.call()
	await _await_done(done, 45.0)
	main._spin_inflight = false
	Engine.time_scale = 1.0
	return bool(done.get("ended", false))


func _case_gain_per_spin_off_face() -> void:
	var label := "gain_per_spin_off_face"
	## Face Goblin; Cloud sits off-face and still gains on Spin.
	var staged: String = _stage(["goblin", "cloud_of_daggers", "wizard", "golem"], "goblin")
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var ci: int = _index_of("cloud_of_daggers")
	if ci < 0:
		_fail(label, "cloud missing")
		return
	if int(main.wheel[ci].get("winded_swings", 0)) != 1:
		_fail(label, "start swings should be 1, got %d" % int(main.wheel[ci].get("winded_swings", 0)))
		return
	if main._hit_count(ci) != 1:
		_fail(label, "start hit_count should be 1")
		return
	await _winded_spin_once()
	ci = _index_of("cloud_of_daggers")
	if ci < 0:
		_fail(label, "cloud left after spin")
		return
	if int(main.wheel[ci].get("winded_swings", 0)) != 2:
		_fail(label, "after 1 spin swings should be 2, got %d" % int(main.wheel[ci].get("winded_swings", 0)))
		return
	if main._hit_count(ci) != 2:
		_fail(label, "hit_count should be 2 after spin")
		return
	await _winded_spin_once()
	ci = _index_of("cloud_of_daggers")
	if ci < 0 or int(main.wheel[ci].get("winded_swings", 0)) != 3:
		_fail(label, "after 2 spins swings should be 3")
		return
	_pass(label)


func _case_gain_applies_same_landing() -> void:
	var label := "gain_applies_same_landing"
	var staged: String = _stage(["cloud_of_daggers", "goblin", "wizard", "golem"], "cloud_of_daggers")
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var ci: int = _index_of("cloud_of_daggers")
	main.wheel[ci]["winded_swings"] = 1
	main._stamp_atk_variants()
	## Gain during On Spin applies before Take on this landing.
	await _winded_spin_once()
	ci = _index_of("cloud_of_daggers")
	if ci < 0:
		_fail(label, "cloud gone")
		return
	if int(main.wheel[ci].get("winded_swings", 0)) != 2:
		_fail(label, "swings should be 2 after landing spin")
		return
	if main._hit_count(ci) != 2:
		_fail(label, "Take this landing should see 2 swings, got %d" % main._hit_count(ci))
		return
	_pass(label)


func _case_death_exact_after_gain() -> void:
	var label := "death_exact_after_gain"
	var staged: String = _stage(["cloud_of_daggers", "goblin", "wizard", "golem"], "goblin")
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var ci: int = _index_of("cloud_of_daggers")
	## 6 swings, 7 HP → gain to 7 == 7 → Die.
	main.wheel[ci]["winded_swings"] = 6
	main.wheel[ci]["hp"] = 7
	main.wheel[ci]["hp_max"] = 7
	main.wheel[ci]["hp_locked"] = true
	var before_mobs: int = main.mobs_defeated
	await _winded_spin_once()
	ci = _index_of("cloud_of_daggers")
	## Seat may be empty after sweep, or still present at 0 HP briefly.
	if ci >= 0 and int(main.wheel[ci].get("hp", 0)) > 0:
		_fail(label, "cloud should be dead after gain to equal HP")
		return
	if main.mobs_defeated < before_mobs + 1:
		## Sweep may bump; if seat emptied via delve/vacate path.
		if ci >= 0 and int(main.wheel[ci].get("died_seq", 0)) <= 0 and str(main.wheel[ci].get("kind", "")) == "monster":
			_fail(label, "expected death note or mobs_defeated bump")
			return
	_pass(label)


func _case_death_exact_after_hp_loss() -> void:
	var label := "death_exact_after_hp_loss"
	var staged: String = _stage(["cloud_of_daggers", "goblin", "wizard", "golem"], "cloud_of_daggers")
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var ci: int = _index_of("cloud_of_daggers")
	## 4 swings, HP 5 → chip 1 → HP 4 → equal → Die.
	main.wheel[ci]["winded_swings"] = 4
	main.wheel[ci]["hp"] = 5
	main.wheel[ci]["hp_max"] = 7
	main.wheel[ci]["hp_locked"] = true
	main._stamp_atk_variants()
	Engine.time_scale = 12.0
	var done := {"v": false}
	var wrap := func() -> void:
		await main._chip_hp(ci, 1)
		done["v"] = true
	wrap.call()
	await _await_done(done, 20.0)
	Engine.time_scale = 1.0
	ci = _index_of("cloud_of_daggers")
	if ci >= 0 and int(main.wheel[ci].get("hp", 0)) > 0:
		_fail(label, "expected Winded death after HP 5→4 with 4 swings")
		return
	if ci >= 0 and int(main.wheel[ci].get("died_seq", 0)) <= 0 and str(main.wheel[ci].get("kind", "")) == "monster":
		_fail(label, "death should be noted")
		return
	_pass(label)


func _case_no_death_when_swings_gt_hp() -> void:
	var label := "no_death_when_swings_gt_hp"
	var staged: String = _stage(["cloud_of_daggers", "goblin", "wizard", "golem"], "cloud_of_daggers")
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var ci: int = _index_of("cloud_of_daggers")
	## 5 swings, HP 3 — greater, must NOT die.
	main.wheel[ci]["winded_swings"] = 5
	main.wheel[ci]["hp"] = 3
	main.wheel[ci]["hp_max"] = 7
	main.wheel[ci]["hp_locked"] = true
	if await main._check_winded(ci):
		_fail(label, "swings > HP must not kill")
		return
	if int(main.wheel[ci].get("hp", 0)) != 3:
		_fail(label, "HP should stay 3")
		return
	_pass(label)


func _case_silence_blocks_gain_and_check() -> void:
	var label := "silence_blocks_gain_and_check"
	var staged: String = _stage(["cloud_of_daggers", "goblin", "wizard", "golem"], "cloud_of_daggers")
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var ci: int = _index_of("cloud_of_daggers")
	main.wheel[ci]["winded_swings"] = 7
	main.wheel[ci]["hp"] = 7
	main.wheel[ci]["hp_max"] = 7
	main.wheel[ci]["hp_locked"] = true
	main.wheel[ci]["silenced"] = true
	## Gained Winded swings are permanent seat state — Silence keeps them.
	if main._hit_count(ci) != 7:
		_fail(label, "silenced hit_count should keep gained swings (want 7 got %d)" % main._hit_count(ci))
		return
	if await main._check_winded(ci):
		_fail(label, "silenced must skip death check even when equal")
		return
	await _winded_spin_once()
	ci = _index_of("cloud_of_daggers")
	if ci < 0:
		_fail(label, "cloud should still be present (silence blocked death)")
		return
	if int(main.wheel[ci].get("winded_swings", 0)) != 7:
		_fail(label, "silenced must not gain a swing (got %d)" % int(main.wheel[ci].get("winded_swings", 0)))
		return
	if int(main.wheel[ci].get("hp", 0)) != 7:
		_fail(label, "silenced must not Winded-die on spin")
		return
	_pass(label)


func _case_defeat_increments_mobs_defeated() -> void:
	var label := "defeat_increments_mobs_defeated"
	var staged: String = _stage(["cloud_of_daggers", "goblin", "wizard", "golem"], "goblin")
	if not str(staged).begins_with("ok"):
		_fail(label, "staging failed: %s" % staged)
		return
	var ci: int = _index_of("cloud_of_daggers")
	main.wheel[ci]["winded_swings"] = 6
	main.wheel[ci]["hp"] = 7
	main.wheel[ci]["hp_max"] = 7
	main.wheel[ci]["hp_locked"] = true
	var before: int = main.mobs_defeated
	await _winded_spin_once()
	## Force sweep if death was noted but seat not vacated yet.
	if main.phase == "fighting" and main.mobs_defeated < before + 1:
		Engine.time_scale = 12.0
		var done := {"v": false}
		var wrap := func() -> void:
			await main._run_dead_sweep()
			done["v"] = true
		wrap.call()
		await _await_done(done, 20.0)
		Engine.time_scale = 1.0
	if main.mobs_defeated < before + 1:
		_fail(label, "mobs_defeated should increase (was %d now %d)" % [before, main.mobs_defeated])
		return
	_pass(label)
