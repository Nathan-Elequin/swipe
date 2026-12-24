extends SceneTree
## Goblin Queen — Goblin Riot after counted Item Use.
## Covers: clockwise sweep order, Goblin immune, lethal → Goblin (Boss included, no Defeat
## side effects), Silence blocks, Move does not trigger.
## Run: godot --headless --path . --script res://scripts/dev/goblin_queen_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK_MARK := "GOBLIN_QUEEN_OK"
const FAIL_MARK := "GOBLIN_QUEEN_FAIL"

var lib
var failed := false


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		_fail("boot", "main did not boot")
		_finish()
		return
	failed = _catalog_contracts() or failed
	failed = _source_contracts() or failed
	await _case_item_use_sweeps_clockwise()
	await _case_goblin_immune()
	await _case_lethal_transforms_boss_no_defeat()
	await _case_silence_blocks()
	await _case_move_does_not_trigger()
	await _case_self_lethal_skips_player()
	await _case_full_block_queen_stays()
	await _case_player_lethal_opens_defeat()
	await _case_spin_does_not_trigger()
	_finish()


func _catalog_contracts() -> bool:
	var bad := false
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var row: Dictionary = {}
	for m in cat.get("monsters", []):
		if str(m.get("id", "")) == "goblin_queen":
			row = m
			break
	bad = _check(bad, "catalog_row", not row.is_empty()) or bad
	bad = _check(bad, "catalog_name", str(row.get("name", "")) == "Goblin Queen") or bad
	bad = _check(bad, "catalog_call", str(row.get("call_name", "")) == "Goblin Riot") or bad
	bad = _check(
		bad,
		"catalog_ability",
		str(row.get("ability", ""))
		== "When you Use an Item, I Attack EVERYONE. If I Defeat anyone, they become a Goblin."
	) or bad
	bad = _check(bad, "catalog_no_ATK_word", str(row.get("ability", "")).find("ATK") < 0) or bad
	bad = _check(bad, "catalog_hp", int(row.get("hp_base", 0)) == 14) or bad
	bad = _check(bad, "catalog_atk", int(row.get("atk_base", 0)) == 2) or bad
	bad = _check(bad, "catalog_tier", int(row.get("tier", 0)) == 3) or bad
	bad = _check(bad, "catalog_pool", int(row.get("pool", 0)) == 4) or bad
	bad = _check(bad, "catalog_live", str(row.get("status", "")) == "live") or bad
	var flags: Dictionary = row.get("flags", {}) as Dictionary
	bad = _check(bad, "catalog_art_flag", bool(flags.get("art", false))) or bad
	var run: Dictionary = _load_json("res://data/runtime.json")
	bad = _check(bad, "runtime_live", (run.get("monsters", []) as Array).has("goblin_queen")) or bad
	return bad


func _source_contracts() -> bool:
	var bad := false
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	bad = _check(bad, "monster_special", src.find('"goblin_queen": {"id": "goblin_riot"}') >= 0) or bad
	bad = _check(bad, "riot_flag", src.find("_goblin_riot_active") >= 0) or bad
	bad = _check(bad, "riot_after_use_fn", src.find("func _goblin_queen_riot_after_use") >= 0) or bad
	bad = _check(bad, "riot_sweep_fn", src.find("func _goblin_queen_sweep") >= 0) or bad
	bad = _check(bad, "riot_transform_fn", src.find("func _goblin_queen_riot_transform") >= 0) or bad
	bad = _check(bad, "clockwise_others_fn", src.find("func _goblin_queen_clockwise_others") >= 0) or bad
	var after_fn := _fn_body(src, "func _after_item_resolved")
	var dead_at := after_fn.find("await _run_dead_sweep()")
	var riot_at := after_fn.find("await _goblin_queen_riot_after_use()")
	bad = _check(bad, "hook_after_dead_sweep", dead_at >= 0 and riot_at > dead_at) or bad
	bad = _check(
		bad,
		"clockwise_from_next_seat",
		_fn_contains(src, "func _goblin_queen_clockwise_others", "(qi + off) % n")
	) or bad
	bad = _check(
		bad,
		"uses_watch_attack",
		_fn_contains(src, "func _goblin_queen_hit_seat", "await _watch_attack(")
	) or bad
	bad = _check(
		bad,
		"hits_self_then_player",
		_fn_contains(src, "func _goblin_queen_sweep", "await _goblin_queen_hit_seat(qi, qi)")
		and _fn_contains(src, "func _goblin_queen_sweep", "await _goblin_queen_attack_player(qi)")
	) or bad
	bad = _check(
		bad,
		"player_real_attack",
		_fn_contains(src, "func _goblin_queen_attack_player", "await _owner_attack(")
	) or bad
	bad = _check(
		bad,
		"player_lethal_calls_down",
		_fn_contains(src, "func _goblin_queen_attack_player", "_player_down()")
	) or bad
	bad = _check(
		bad,
		"riot_slash_once_at_start",
		_fn_contains(src, "func _goblin_queen_sweep", "await _announce_slice(qi, Vector2.INF, false, true)")
		and not _fn_contains(src, "func _goblin_queen_attack_player", "await _announce_slice")
	) or bad
	bad = _check(
		bad,
		"full_block_does_not_slay",
		not _fn_contains(src, "func _goblin_queen_attack_player", "await _maybe_slay_down(qi)")
	) or bad
	bad = _check(
		bad,
		"glaive_80_faster",
		_fn_contains(src, "func _goblin_queen_play_hit_at", "72.0")
	) or bad
	bad = _check(
		bad,
		"attack_dur_80_faster",
		_fn_contains(src, "func _goblin_queen_attack_dur", "base / 1.8")
	) or bad
	bad = _check(
		bad,
		"riot_uses_player_click_gate",
		_fn_contains(src, "func _after_item_resolved", "_harpy_counts_item_use(it)")
		and _fn_contains(src, "func _after_item_resolved", "await _goblin_queen_riot_after_use()")
	) or bad
	bad = _check(
		bad,
		"riot_defers_during_oligarch",
		_fn_contains(src, "func _after_item_resolved", "if _oligarch_forcing:")
		and _fn_contains(src, "func _after_item_resolved", "_pending_goblin_riot_after_oligarch = true")
		and _fn_contains(src, "func _apply_oligarch_on_spin", "await _goblin_queen_riot_after_use()")
	) or bad
	bad = _check(
		bad,
		"riot_evasive_accel_per_goblin",
		_fn_contains(src, "func _goblin_queen_hit_seat", "goblin_riot_evasive_dur_scale")
		and _fn_contains(src, "func _goblin_queen_riot_after_use", "_goblin_riot_evasive_n = 0")
	) or bad
	bad = _check(
		bad,
		"riot_slash_once_on_many_goblins",
		_fn_contains(src, "func _goblin_queen_riot_after_use", "_slash_long_repeat_begin(goblin_hits)")
	) or bad
	bad = _check(
		bad,
		"riot_2x_fps",
		_fn_contains(src, "func _goblin_queen_play_riot", "28.0")
	) or bad
	bad = _check(
		bad,
		"silence_gate",
		_fn_contains(src, "func _goblin_queen_riot_after_use", "_is_silenced(s)")
	) or bad
	bad = _check(
		bad,
		"transform_make_goblin",
		_fn_contains(src, "func _goblin_queen_apply_goblin_swap", '_make_monster("goblin")')
	) or bad
	bad = _check(
		bad,
		"transform_no_flee",
		not _fn_contains(src, "func _goblin_queen_apply_goblin_swap", "await _flee_spin()")
	) or bad
	bad = _check(
		bad,
		"transform_no_owner_defeated",
		not _fn_contains(src, "func _goblin_queen_apply_goblin_swap", "_on_owner_defeated")
	) or bad
	var art := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	bad = _check(
		bad,
		"monster_png_unique",
		art.find('"goblin_queen": "res://assets/dungeon/extra/goblin_queen.png"') >= 0
	) or bad
	bad = _check(bad, "riot_frames_fn", art.find("func monster_riot_frames") >= 0) or bad
	bad = _check(
		bad,
		"fx_dir_registered",
		art.find('"res://assets/dungeon/fx/monsters/goblin_queen"') >= 0
	) or bad
	bad = _check(
		bad,
		"extra_png",
		FileAccess.file_exists("res://assets/dungeon/extra/goblin_queen.png")
	) or bad
	bad = _check(
		bad,
		"facing_f0",
		FileAccess.file_exists("res://assets/dungeon/anim/facing/goblin_queen_facing_idle_f0.png")
	) or bad
	bad = _check(
		bad,
		"wheel_base_64",
		FileAccess.file_exists("res://assets/dungeon/anim/wheel/goblin_queen_wheel_base.png")
	) or bad
	bad = _check(
		bad,
		"riot_f0",
		FileAccess.file_exists("res://assets/dungeon/anim/goblin_queen_riot_f0.png")
	) or bad
	bad = _check(
		bad,
		"hit_f0",
		FileAccess.file_exists("res://assets/dungeon/fx/monsters/goblin_queen/goblin_queen_hit_f0.png")
	) or bad
	bad = _check(
		bad,
		"transform_f0",
		FileAccess.file_exists(
			"res://assets/dungeon/fx/monsters/goblin_queen/goblin_queen_transform_f0.png"
		)
	) or bad
	bad = _check(
		bad,
		"sfx_riot_cry",
		FileAccess.file_exists("res://assets/audio/goblin_queen_riot_cry.ogg")
	) or bad
	bad = _check(
		bad,
		"play_riot_fn",
		src.find("func _goblin_queen_play_riot") >= 0
	) or bad
	bad = _check(
		bad,
		"transform_swap_at_f2",
		_fn_contains(src, "func _goblin_queen_riot_transform", "create_timer(0.12)")
	) or bad
	return bad


func _stage(monsters: Array, face_id: String, items: Array) -> bool:
	if not lib.stage(monsters, face_id, items):
		return false
	var main: Node = lib.main
	main.blk = 20
	main.hp = 10
	main.phase = "fighting"
	main._spin_inflight = false
	main._move_busy = false
	main._walker_busy = false
	main._item_resolve_depth = 0
	main._item_hold = false
	main._defer_slay = 0
	main._undo_frozen = false
	main._goblin_riot_active = false
	if main.logic_qa != null:
		main.logic_qa.busy = true
	main._refresh()
	return true


## Pin HP/Attack through `_sync_wheel_stats` / formula refresh.
func _lock_stats(index: int, hp_n: int, atk_n: int) -> void:
	var main: Node = lib.main
	if index < 0 or index >= main.wheel.size():
		return
	var s: Dictionary = main.wheel[index]
	s["hp"] = hp_n
	s["hp_max"] = maxi(hp_n, int(s.get("hp_max", hp_n)))
	s["hp_locked"] = true
	s["atk"] = atk_n
	s["atk_innate"] = atk_n
	s["atk_locked"] = true
	s["spin_locked"] = true
	main.wheel[index] = s


func _uid(id: String) -> int:
	for it in lib.main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == id:
			return int(it.get("uid", -1))
	return -1


func _index_of(id: String) -> int:
	for i in lib.main.wheel.size():
		if str(lib.main.wheel[i].get("card_id", "")) == id:
			return i
	return -1


func _await_done(done: Dictionary, secs: float) -> bool:
	var frames: int = int(secs * 60.0)
	for i in frames:
		if bool(done.get("v", false)):
			return true
		await process_frame
	return bool(done.get("v", false))


func _use(id: String) -> bool:
	var uid: int = _uid(id)
	if uid < 0:
		return false
	var done := {"v": false}
	var wrap := func() -> void:
		await lib.main._use_item(uid)
		done["v"] = true
	wrap.call()
	return await _await_done(done, 45.0)


func _riot() -> bool:
	var done := {"v": false}
	var wrap := func() -> void:
		await lib.main._goblin_queen_riot_after_use()
		done["v"] = true
	wrap.call()
	return await _await_done(done, 45.0)


func _case_item_use_sweeps_clockwise() -> void:
	var label := "item_use_sweeps_clockwise"
	## Queen at seat 3. Clockwise others: 4, 5, 0, 1, 2. Attack 1 each.
	## Seat 4 starts at 1 HP → transforms first.
	if not _stage(
		["golem", "wizard", "bandit", "goblin_queen", "ogre", "skeleton"],
		"goblin_queen",
		["shield"]
	):
		_fail(label, "staging failed")
		return
	var main: Node = lib.main
	var qi: int = _index_of("goblin_queen")
	if qi != 3:
		_fail(label, "queen should be seat 3, got %d" % qi)
		return
	main.blk = 0
	main.hp = 10
	_lock_stats(qi, 14, 1)
	for i in main.wheel.size():
		if i == qi:
			continue
		_lock_stats(i, 8, 0)
	_lock_stats(4, 1, 0)
	main._sync_wheel_stats()
	if int(main.wheel[4].get("hp", -1)) != 1 or int(main.wheel[qi].get("atk", -1)) != 1:
		_fail(label, "lock failed (seat4 hp=%s queen atk=%s)" % [main.wheel[4].get("hp"), main.wheel[qi].get("atk")])
		return
	var before_defeated: int = int(main.mobs_defeated)
	Engine.time_scale = 12.0
	if not await _riot():
		_fail(label, "Riot timed out")
		return
	if str(main.wheel[4].get("card_id", "")) != "goblin":
		_fail(label, "seat 4 (first clockwise) should be Goblin, got %s" % main.wheel[4].get("card_id"))
		return
	for i in [5, 0, 1, 2]:
		if int(main.wheel[i].get("hp", -1)) != 7:
			_fail(label, "seat %d HP want 7 got %s (clockwise sweep)" % [i, main.wheel[i].get("hp")])
			return
	if int(main.wheel[qi].get("hp", -1)) != 13:
		_fail(label, "Queen should hit herself for 1 (want 13, got %s)" % main.wheel[qi].get("hp"))
		return
	if int(main.hp) != 9:
		_fail(label, "Queen should Attack you for 1 (want HP 9, got %s)" % main.hp)
		return
	if int(main.mobs_defeated) != before_defeated:
		_fail(label, "mobs_defeated changed on transform")
		return
	if main.wheel.size() != 6:
		_fail(label, "seat count changed (%d)" % main.wheel.size())
		return
	_pass(label)


func _case_goblin_immune() -> void:
	var label := "goblin_immune"
	if not _stage(
		["goblin_queen", "goblin", "golem", "wizard", "bandit", "ogre"],
		"golem",
		["shield"]
	):
		_fail(label, "staging failed")
		return
	var main: Node = lib.main
	var qi: int = _index_of("goblin_queen")
	var gi: int = _index_of("goblin")
	main.blk = 0
	main.hp = 10
	_lock_stats(qi, 14, 2)
	_lock_stats(gi, 1, 3)
	for i in main.wheel.size():
		if i == qi or i == gi:
			continue
		_lock_stats(i, 9, 0)
	main._sync_wheel_stats()
	Engine.time_scale = 12.0
	if not await _riot():
		_fail(label, "Riot timed out")
		return
	if str(main.wheel[gi].get("card_id", "")) != "goblin":
		_fail(label, "Goblin seat changed id")
		return
	if int(main.wheel[gi].get("hp", -1)) != 1:
		_fail(label, "Goblin took Attack damage (want immune at 1 HP)")
		return
	if int(main.wheel[qi].get("hp", -1)) != 12:
		_fail(label, "Queen should hit herself for 2 (want 12, got %s)" % main.wheel[qi].get("hp"))
		return
	if int(main.hp) != 8:
		_fail(label, "Queen should Attack you for 2 (want HP 8, got %s)" % main.hp)
		return
	var golem_i: int = _index_of("golem")
	if golem_i >= 0 and int(main.wheel[golem_i].get("hp", -1)) != 7:
		_fail(label, "Golem should be at 7 after 2 Attack, got %s" % main.wheel[golem_i].get("hp"))
		return
	_pass(label)


func _case_lethal_transforms_boss_no_defeat() -> void:
	var label := "lethal_transforms_boss"
	if not _stage(
		["goblin_queen", "slime_boss", "golem", "wizard", "bandit", "ogre"],
		"golem",
		["shield"]
	):
		_fail(label, "staging failed")
		return
	var main: Node = lib.main
	var qi: int = _index_of("goblin_queen")
	var bi: int = _index_of("slime_boss")
	main.blk = 0
	main.hp = 10
	_lock_stats(qi, 14, 3)
	_lock_stats(bi, 2, 2)
	for i in main.wheel.size():
		if i == qi or i == bi:
			continue
		_lock_stats(i, 10, 0)
	main._sync_wheel_stats()
	var before_defeated: int = int(main.mobs_defeated)
	var before_seats: int = main.wheel.size()
	Engine.time_scale = 12.0
	if not await _riot():
		_fail(label, "Riot timed out")
		return
	if str(main.wheel[bi].get("card_id", "")) != "goblin":
		_fail(label, "Boss should become Goblin, got %s hp=%s" % [main.wheel[bi].get("card_id"), main.wheel[bi].get("hp")])
		return
	if int(main.wheel[bi].get("hp", -1)) != 1:
		_fail(label, "fresh Goblin should have 1 HP, got %s" % main.wheel[bi].get("hp"))
		return
	if int(main.wheel[qi].get("hp", -1)) != 11:
		_fail(label, "Queen should hit herself for 3 (want 11, got %s)" % main.wheel[qi].get("hp"))
		return
	if int(main.hp) != 7:
		_fail(label, "Queen should Attack you for 3 (want HP 7, got %s)" % main.hp)
		return
	if int(main.mobs_defeated) != before_defeated:
		_fail(label, "mobs_defeated bumped (Defeat side effect)")
		return
	if main.wheel.size() != before_seats:
		_fail(label, "seat count changed")
		return
	if main.phase != "fighting":
		_fail(label, "phase left fighting (%s)" % main.phase)
		return
	_pass(label)


func _case_silence_blocks() -> void:
	var label := "silence_blocks"
	if not _stage(
		["goblin_queen", "golem", "wizard", "bandit", "ogre", "skeleton"],
		"goblin_queen",
		["quiet_bell", "shield"]
	):
		_fail(label, "staging failed")
		return
	var main: Node = lib.main
	var qi: int = _index_of("goblin_queen")
	_lock_stats(qi, 14, 2)
	var hps: Dictionary = {}
	for i in main.wheel.size():
		if i == qi:
			continue
		_lock_stats(i, 8, 0)
		hps[i] = 8
	main._sync_wheel_stats()
	Engine.time_scale = 12.0
	if not await _use("quiet_bell"):
		_fail(label, "Quiet Bell use timed out")
		return
	if not bool(main._is_silenced(main.wheel[qi])):
		_fail(label, "Queen not Silenced after Quiet Bell")
		return
	## Re-pin neighbor HP in case Bell refresh touched them.
	for i in hps.keys():
		_lock_stats(int(i), 8, 0)
	main._sync_wheel_stats()
	if not await _use("shield"):
		_fail(label, "Shield use timed out")
		return
	for i in hps.keys():
		if int(main.wheel[int(i)].get("hp", -1)) != int(hps[i]):
			_fail(label, "Silenced Queen still damaged seat %s (hp=%s)" % [i, main.wheel[int(i)].get("hp")])
			return
	_pass(label)


func _case_move_does_not_trigger() -> void:
	var label := "move_does_not_trigger"
	## No hotbar item — Move alone must not Riot.
	if not _stage(
		["goblin_queen", "golem", "wizard", "bandit", "ogre", "skeleton"],
		"golem",
		[]
	):
		_fail(label, "staging failed")
		return
	var main: Node = lib.main
	var qi: int = _index_of("goblin_queen")
	_lock_stats(qi, 14, 2)
	var hps: Dictionary = {}
	for i in main.wheel.size():
		if i == qi:
			continue
		_lock_stats(i, 8, 0)
		hps[i] = 8
	main.in_delve = true
	main.moves_left = 3
	main._undo_arm()
	main._sync_wheel_stats()
	main._refresh()
	Engine.time_scale = 12.0
	var done := {"v": false}
	var wrap := func() -> void:
		await main._try_move(1)
		done["v"] = true
	wrap.call()
	if not await _await_done(done, 20.0):
		_fail(label, "Move timed out")
		main.in_delve = false
		return
	for i in hps.keys():
		if int(main.wheel[int(i)].get("hp", -1)) != int(hps[i]):
			_fail(label, "Move triggered Riot on seat %s (hp=%s)" % [i, main.wheel[int(i)].get("hp")])
			main.in_delve = false
			return
	main.in_delve = false
	_pass(label)


func _case_self_lethal_skips_player() -> void:
	var label := "self_lethal_skips_player"
	if not _stage(
		["goblin_queen", "golem", "wizard", "bandit", "ogre", "skeleton"],
		"golem",
		["shield"]
	):
		_fail(label, "staging failed")
		return
	var main: Node = lib.main
	var qi: int = _index_of("goblin_queen")
	main.blk = 0
	main.hp = 10
	_lock_stats(qi, 1, 2)
	for i in main.wheel.size():
		if i == qi:
			continue
		_lock_stats(i, 8, 0)
	main._sync_wheel_stats()
	Engine.time_scale = 12.0
	if not await _use("shield"):
		_fail(label, "Shield use timed out")
		return
	if str(main.wheel[qi].get("card_id", "")) != "goblin":
		_fail(label, "Queen should become Goblin on self-hit, got %s" % main.wheel[qi].get("card_id"))
		return
	if int(main.hp) != 10:
		_fail(label, "player Attack should be skipped (want HP 10, got %s)" % main.hp)
		return
	_pass(label)


func _case_full_block_queen_stays() -> void:
	var label := "full_block_queen_stays"
	if not _stage(
		["goblin_queen", "golem", "wizard", "bandit", "ogre", "skeleton"],
		"goblin_queen",
		["shield"]
	):
		_fail(label, "staging failed")
		return
	var main: Node = lib.main
	var qi: int = _index_of("goblin_queen")
	main.blk = 20
	main.hp = 10
	_lock_stats(qi, 14, 2)
	for i in main.wheel.size():
		if i == qi:
			continue
		_lock_stats(i, 8, 0)
	main._sync_wheel_stats()
	Engine.time_scale = 12.0
	if not await _use("shield"):
		_fail(label, "Shield use timed out")
		return
	if int(main.hp) != 10:
		_fail(label, "full Block should soak (want HP 10, got %s)" % main.hp)
		return
	if str(main.phase) != "fighting":
		_fail(label, "should stay in the fight (phase=%s)" % main.phase)
		return
	if qi < 0 or qi >= main.wheel.size():
		_fail(label, "Queen seat gone")
		return
	if str(main.wheel[qi].get("card_id", "")) != "goblin_queen":
		_fail(label, "Queen should stay a Queen, got %s" % main.wheel[qi].get("card_id"))
		return
	if int(main.wheel[qi].get("hp", 0)) <= 0:
		_fail(label, "full Block should not beat her (hp=%s)" % main.wheel[qi].get("hp"))
		return
	if int(main.facing_index) != qi:
		_fail(label, "should still face the Queen (facing=%s qi=%s)" % [main.facing_index, qi])
		return
	_pass(label)


func _case_player_lethal_opens_defeat() -> void:
	var label := "player_lethal_opens_defeat"
	if not _stage(
		["goblin_queen", "golem", "wizard", "bandit", "ogre", "skeleton"],
		"goblin_queen",
		["shield"]
	):
		_fail(label, "staging failed")
		return
	var main: Node = lib.main
	var qi: int = _index_of("goblin_queen")
	## Shield grants 4 Block before Riot. Queen Attack must still leak through.
	main.blk = 0
	main.hp = 1
	_lock_stats(qi, 14, 8)
	for i in main.wheel.size():
		if i == qi:
			continue
		_lock_stats(i, 9, 0)
	main._sync_wheel_stats()
	Engine.time_scale = 12.0
	if not await _use("shield"):
		_fail(label, "Shield use timed out (Riot lethal freeze)")
		return
	if int(main.hp) > 0:
		_fail(label, "Riot should drop you to 0 HP (got %s)" % main.hp)
		return
	if str(main.phase) != "defeat":
		_fail(label, "lethal Riot should open defeat (phase=%s)" % main.phase)
		return
	_pass(label)


func _case_spin_does_not_trigger() -> void:
	var label := "spin_does_not_trigger"
	if not _stage(
		["golem", "goblin_queen", "wizard", "bandit", "ogre", "skeleton"],
		"golem",
		[]
	):
		_fail(label, "staging failed")
		return
	var main: Node = lib.main
	var qi: int = _index_of("goblin_queen")
	_lock_stats(qi, 14, 2)
	for i in main.wheel.size():
		if i == qi:
			continue
		_lock_stats(i, 8, 0)
	main._harpy_player_click = false
	main._after_item_use_armed = false
	main._sync_wheel_stats()
	Engine.time_scale = 12.0
	var stuck: String = await lib.spin_onto("goblin_queen", 25.0)
	if stuck != "":
		_fail(label, "Spin stuck: %s" % stuck)
		return
	if str(main.wheel[main.facing_index].get("card_id", "")) != "goblin_queen":
		_fail(label, "should face Queen after Spin, got %s" % main.wheel[main.facing_index].get("card_id"))
		return
	if int(main.wheel[qi].get("hp", -1)) < 14:
		_fail(label, "Queen hit herself on Spin (hp=%s)" % main.wheel[qi].get("hp"))
		return
	if int(main.hp) < 10:
		_fail(label, "Spin Riot hit you (hp=%s)" % main.hp)
		return
	if int(main.items_used_this_combat) != 0:
		_fail(label, "Spin counted a Use (%s)" % main.items_used_this_combat)
		return
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == "goblin":
			_fail(label, "Spin Riot transformed seat %d" % i)
			return
	_pass(label)


func _load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


func _fn_body(src: String, header: String) -> String:
	var start := src.find(header)
	if start < 0:
		return ""
	var next_fn := src.find("\nfunc ", start + header.length())
	if next_fn < 0:
		return src.substr(start)
	return src.substr(start, next_fn - start)


func _fn_contains(src: String, header: String, needle: String) -> bool:
	return _fn_body(src, header).find(needle) >= 0


func _check(failed_so_far: bool, name: String, ok: bool) -> bool:
	if ok:
		return failed_so_far
	push_error("FAIL %s" % name)
	print("FAIL %s" % name)
	return true


func _pass(label: String) -> void:
	print("  ok  %s" % label)


func _fail(label: String, why: String) -> void:
	failed = true
	push_error("FAIL %s: %s" % [label, why])
	print("FAIL %s: %s" % [label, why])


func _finish() -> void:
	if failed:
		print(FAIL_MARK)
		quit(1)
	else:
		print(OK_MARK)
		quit(0)
