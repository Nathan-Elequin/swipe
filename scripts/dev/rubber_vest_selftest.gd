extends SceneTree
## Rubber Vest: Flee → auto-Spin → landed monster attacks itself (Pocketwatch pipeline).
## Run: godot --headless --path . --script res://scripts/dev/rubber_vest_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const ABILITY := "Flee, then the next Monster you Spin Attacks itself."
const EXPLAINER := "Flee. The Monster you land on Attacks itself. On-Attack abilities still fire."
const OK_MARK := "RUBBER_VEST_OK"
const FAIL_MARK := "RUBBER_VEST_FAIL"

var lib


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	var code := 0
	code = maxi(code, _contracts())
	code = maxi(code, _source_wired())
	code = maxi(code, _no_player_atk())
	code = maxi(code, await _survive_self_hit_leaves_take_open())
	## Survive's bounce unlock can still hold `_defer_slay` for a few frames after
	## the due flag clears — drain it before the next staged wheel.
	if not await _await_combat_quiet(lib.main):
		code = maxi(code, _fail("quiet: survive unlock still draining"))
	code = maxi(code, await _multi_hit_bounces_all_swings())
	if not await _await_combat_quiet(lib.main):
		code = maxi(code, _fail("quiet: multi unlock still draining"))
	code = maxi(code, await _lethal_self_hit_defeats())
	if not await _await_combat_quiet(lib.main):
		code = maxi(code, _fail("quiet: lethal unlock still draining"))
	code = maxi(code, await _solo_last_monster_self_hits())
	if not await _await_combat_quiet(lib.main):
		code = maxi(code, _fail("quiet: solo unlock still draining"))
	code = maxi(code, await _bodyguard_redirects_self_attack())
	if code != 0:
		print(FAIL_MARK)
		quit(code)
		return
	print(OK_MARK)
	quit(0)


func _fail(msg: String) -> int:
	print("  FAIL ", msg)
	return 1


func _load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


func _uid(main: Node, id: String) -> int:
	for it in main.hotbar:
		if str(it.get("card_id", "")) == id:
			return int(it.get("uid", -1))
	return -1


func _has(main: Node, id: String) -> bool:
	return _uid(main, id) >= 0


func _seat_uid(main: Node, uid: int) -> int:
	for i in main.wheel.size():
		if int(main.wheel[i].get("uid", -1)) == uid:
			return i
	return -1


func _contracts() -> int:
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var row: Dictionary = {}
	for it in cat.get("items", []):
		if str(it.get("id", "")) == "rubber_vest":
			row = it
			break
	if row.is_empty():
		return _fail("contracts: catalog missing rubber_vest")
	if str(row.get("name", "")) != "Rubber Vest":
		return _fail("contracts: name")
	if str(row.get("ability", "")) != ABILITY:
		return _fail("contracts: ability")
	if str(row.get("explainer", "")) != EXPLAINER:
		return _fail("contracts: explainer")
	if int(row.get("pool", -1)) != 2 or int(row.get("tier", -1)) != 2:
		return _fail("contracts: pool/tier")
	if str(row.get("rarity", "")) != "uncommon":
		return _fail("contracts: rarity")
	if str(row.get("card_color", "")) != "defeat":
		return _fail("contracts: Cheese card_color defeat")
	if str(row.get("ops", {}).get("kind", "")) != "rubber_vest":
		return _fail("contracts: ops.kind")
	if str(row.get("status", "")) != "live":
		return _fail("contracts: status")
	if not bool(row.get("flags", {}).get("art", false)):
		return _fail("contracts: art flag")
	var run: Dictionary = _load_json("res://data/runtime.json")
	if not (run.get("items", []) as Array).has("rubber_vest"):
		return _fail("contracts: runtime")
	var board: Dictionary = _load_json("res://data/content-board.json")
	var brow: Dictionary = {}
	for it2 in board.get("items", []):
		if str(it2.get("id", "")) == "rubber_vest":
			brow = it2
			break
	if brow.is_empty() or str(brow.get("ability", "")) != ABILITY:
		return _fail("contracts: board ability")
	if not preload("res://scripts/will_rules.gd").line_has("rubber_vest"):
		return _fail("contracts: will-order")
	if not ResourceLoader.exists("res://assets/dungeon/items/rubber_vest.png"):
		return _fail("contracts: missing png")
	var main: Node = lib.main
	if not main.items_by_id.has("rubber_vest"):
		return _fail("contracts: items_by_id")
	print("  ok  contracts")
	return 0


func _source_wired() -> int:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	if src.find('"rubber_vest": {"kind": "rubber_vest"}') < 0:
		return _fail("source: ITEM_OPS missing")
	if src.find("var _rubber_vest_due") < 0:
		return _fail("source: missing pending flag")
	if src.find("func _grant_rubber_vest_bounce(") < 0:
		return _fail("source: missing grant helper")
	if src.find("func _play_rubber_vest_bounce_fx(") < 0:
		return _fail("source: missing bounce FX helper")
	if src.find('await _watch_attack(src, src, snap, hits, {})') < 0:
		return _fail("source: grant must self-target via _watch_attack")
	var grant_i: int = src.find("func _grant_rubber_vest_bounce(")
	var grant_end: int = src.find("\nfunc ", grant_i + 10)
	var grant_body: String = src.substr(grant_i, (grant_end - grant_i) if grant_end > grant_i else 2500)
	if grant_body.find("await _play_rubber_vest_bounce_fx(") < 0:
		return _fail("source: grant must await bounce FX before self-hit")
	if src.find("item.bounce.rubber_vest") < 0:
		return _fail("source: bounce SFX cue missing")
	var unlock_i: int = src.find("func _unlock_if_fighting(")
	var unlock_end: int = src.find("\nfunc ", unlock_i + 10)
	var unlock_body: String = src.substr(unlock_i, (unlock_end - unlock_i) if unlock_end > unlock_i else 2000)
	if unlock_body.find("await _grant_rubber_vest_bounce()") < 0:
		return _fail("source: _unlock_if_fighting must await grant")
	if unlock_body.find("await _grant_saucer_block()") < 0:
		return _fail("source: must still grant Flying Saucer block")
	if src.find('"rubber_vest_due": _rubber_vest_due') < 0:
		return _fail("source: capture snap missing rubber_vest_due")
	if src.find('_rubber_vest_due = bool(snap.get("rubber_vest_due", false))') < 0:
		return _fail("source: restore snap missing rubber_vest_due")
	var art := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	if art.find('"rubber_vest": "res://assets/dungeon/items/rubber_vest.png"') < 0:
		return _fail("source: ITEM_PNG missing")
	if src.find('preload("res://scripts/dev/rubber_vest_selftest.gd")') >= 0:
		return _fail("source: runtime must never preload this selftest")
	var sfx_map := FileAccess.get_file_as_string("res://data/sfx-map.json")
	if sfx_map.find('"item.bounce.rubber_vest"') < 0:
		return _fail("source: sfx-map missing item.bounce.rubber_vest")
	if sfx_map.find('"synth": "rubber_bounce"') < 0:
		return _fail("source: sfx-map rubber_bounce synth missing")
	var audio := FileAccess.get_file_as_string("res://scripts/audio_fx.gd")
	if audio.find('== "rubber_bounce"') < 0 or audio.find("func _make_rubber_bounce(") < 0:
		return _fail("source: audio_fx missing rubber_bounce synth")
	var wheel := FileAccess.get_file_as_string("res://scripts/boss_wheel.gd")
	if wheel.find("func play_hub_bounce(") < 0:
		return _fail("source: boss_wheel missing play_hub_bounce")
	var stage := FileAccess.get_file_as_string("res://scripts/combat_stage.gd")
	if stage.find("func play_bounce_deflect(") < 0:
		return _fail("source: combat_stage missing play_bounce_deflect")
	print("  ok  source_wired")
	return 0


func _no_player_atk() -> int:
	var cat: Dictionary = _load_json("res://data/catalog.json")
	for it in cat.get("items", []):
		if str(it.get("id", "")) != "rubber_vest":
			continue
		for field in ["ability", "explainer", "name", "reminder", "log_hint"]:
			var text := str(it.get(field, ""))
			## Ban the player-facing token "ATK" / "atk", not the letters inside "Attack".
			if text.find("ATK") >= 0:
				return _fail("no_player_atk: %s has ATK" % field)
			var low := text.to_lower()
			var i := 0
			while true:
				var j: int = low.find("atk", i)
				if j < 0:
					break
				var before: String = low.substr(j - 1, 1) if j > 0 else " "
				var after: String = low.substr(j + 3, 1) if j + 3 < low.length() else " "
				var border := " \t\n\r.,;:!?()[]{}\"'/"
				if border.find(before) >= 0 and border.find(after) >= 0:
					return _fail("no_player_atk: %s has standalone atk" % field)
				i = j + 3
		print("  ok  no_player_atk")
		return 0
	return _fail("no_player_atk: missing card")


func _wait_bounce_done(main: Node, secs: float = 25.0) -> bool:
	## Wait until Flee auto-Spin + Rubber Vest self-hit finish (flag cleared).
	var t0: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - t0) / 1000.0 < secs:
		if Engine.time_scale < LIB.FAST:
			Engine.time_scale = LIB.FAST
		if lib.tree.paused:
			lib.tree.paused = false
		if str(main.phase) == "ready" and not bool(main._spin_inflight) and not bool(main._walker_busy):
			if main.has_method("_maybe_auto_spin"):
				main._maybe_auto_spin()
		await lib.tree.process_frame
		if bool(main._rubber_vest_due):
			continue
		## Flag cleared: bounce ran (or was skipped). Prefer a quiet fighting seat.
		if bool(main._spin_inflight) or bool(main._walker_busy) or bool(main._slay_busy):
			continue
		## Hit-tree / unlock can still be unwinding after due clears — wait it out
		## or the next staged case races a stale Flee/remove on the new wheel.
		if int(main._defer_slay) > 0:
			continue
		if str(main.phase) == "fighting":
			return true
		if str(main.phase) == "slaying":
			continue
		## Dungeon clear / ready after the last monster died from the bounce.
		if str(main.phase) == "ready" and int(main._monsters_left()) == 0:
			return true
	return not bool(main._rubber_vest_due) and int(main._defer_slay) <= 0


func _await_combat_quiet(main: Node, secs: float = 8.0) -> bool:
	## Between staged cases: no hit-tree, no Spin, no slay still draining.
	var t0: int = Time.get_ticks_msec()
	var quiet: int = 0
	while float(Time.get_ticks_msec() - t0) / 1000.0 < secs:
		if Engine.time_scale < LIB.FAST:
			Engine.time_scale = LIB.FAST
		if lib.tree.paused:
			lib.tree.paused = false
		await lib.tree.process_frame
		if (
			int(main._defer_slay) > 0
			or bool(main._spin_inflight)
			or bool(main._walker_busy)
			or bool(main._slay_busy)
			or bool(main._rubber_vest_due)
			or int(main._item_resolve_depth) > 0
		):
			quiet = 0
			continue
		quiet += 1
		if quiet >= 6:
			return true
	return int(main._defer_slay) <= 0 and not bool(main._spin_inflight)


func _survive_self_hit_leaves_take_open() -> int:
	## All golems, high HP: Flee lands on a golem, self-hit leaves it alive, Take still open.
	if not lib.stage(["golem", "golem", "golem", "golem", "golem", "golem"], "golem", ["rubber_vest"]):
		return _fail("survive: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	for i in main.wheel.size():
		main.wheel[i]["hp"] = 9
		main.wheel[i]["hp_max"] = 9
		main.wheel[i]["atk"] = 3
		main.wheel[i]["atk_innate"] = 3
		main.wheel[i]["spin_locked"] = true
	main._refresh()
	var uid: int = _uid(main, "rubber_vest")
	if uid < 0:
		return _fail("survive: missing Rubber Vest")
	var before_left: int = int(main._monsters_left())
	if not await lib.run(func() -> void: await main._use_item(uid), 40.0):
		return _fail("survive: use stuck")
	if not await _wait_bounce_done(main):
		return _fail("survive: bounce did not finish (due=%s phase=%s)" % [str(main._rubber_vest_due), str(main.phase)])
	if _has(main, "rubber_vest"):
		return _fail("survive: Rubber Vest should be used up")
	if str(main.phase) != "fighting":
		return _fail("survive: fight should stay open, phase=%s" % str(main.phase))
	if int(main._monsters_left()) != before_left:
		return _fail("survive: no Defeat expected on high-HP golem self-hit")
	var face: int = main.facing_index
	if face < 0 or face >= main.wheel.size():
		return _fail("survive: no facing after bounce")
	var m: Dictionary = main.wheel[face]
	var hp_now: int = int(m.get("hp", 0))
	if hp_now <= 0:
		return _fail("survive: facing should still be alive")
	if hp_now >= 9:
		return _fail("survive: expected self-hit damage, hp=%d atk=%d" % [hp_now, int(m.get("atk", 0))])
	## Take must still be available (the self-hit is a free bounce, not a skipped Take).
	if bool(main._walker_busy) or bool(main._spin_inflight):
		return _fail("survive: input still locked after bounce")
	print("  ok  survive_self_hit_leaves_take_open")
	return 0


func _multi_hit_bounces_all_swings() -> int:
	## Hornet Swarm: prove 2 swings via direct grant (Flee path covered by survive/solo).
	if not lib.stage(["hornet_swarm", "golem", "hornet_swarm", "golem", "hornet_swarm", "golem"], "hornet_swarm", ["rubber_vest"]):
		return _fail("multi: could not stage")
	var main: Node = lib.main
	## Staging bumps undo_gen; give one quiet beat so a cancelled unlock cannot
	## Flee/remove the new facing seat mid-grant.
	if not await _await_combat_quiet(main, 4.0):
		return _fail("multi: staging not quiet (defer=%s)" % str(main._defer_slay))
	main.hp = 6
	main.blk = 0
	var hi: int = main.facing_index
	if hi < 0 or str(main.wheel[hi].get("card_id", "")) != "hornet_swarm":
		return _fail("multi: not facing Hornet")
	var atk_n: int = 2
	## Pad HP well above 2×ATK so a deferred _refresh that briefly snaps catalog HP
	## (3) cannot let the bounce Defeat the seat and compact the wheel before we read.
	var start_hp: int = atk_n * 2 + 12
	main.wheel[hi]["atk"] = atk_n
	main.wheel[hi]["atk_innate"] = atk_n
	main.wheel[hi]["hp"] = start_hp
	main.wheel[hi]["hp_max"] = start_hp
	main.wheel[hi]["spin_locked"] = true
	main.phase = "fighting"
	main._refresh()
	## Re-apply after refresh settles (Tip smoke flake: refresh could undo staged HP).
	for _i in 5:
		await lib.tree.process_frame
	hi = main.facing_index
	if hi < 0 or str(main.wheel[hi].get("card_id", "")) != "hornet_swarm":
		return _fail("multi: lost facing Hornet after refresh")
	main.wheel[hi]["atk"] = atk_n
	main.wheel[hi]["atk_innate"] = atk_n
	main.wheel[hi]["hp"] = start_hp
	main.wheel[hi]["hp_max"] = start_hp
	var hornet_uid: int = int(main.wheel[hi].get("uid", -1))
	var before: int = int(main.wheel[hi].get("hp", 0))
	if before != start_hp:
		return _fail("multi: staged HP did not stick (want %d got %d)" % [start_hp, before])
	var n_before: int = main.wheel.size()
	main._rubber_vest_due = true
	if not await lib.run(func() -> void: await main._grant_rubber_vest_bounce(), 20.0):
		return _fail("multi: grant stuck")
	## Prefer uid (survives refresh compaction); also require facing still Hornet.
	var after_i: int = _seat_uid(main, hornet_uid)
	if after_i < 0:
		return _fail("multi: Hornet seat removed (uid %d) — bounce should be non-lethal" % hornet_uid)
	if main.facing_index < 0 or main.facing_index >= main.wheel.size():
		return _fail("multi: lost facing after grant (n %d→%d)" % [n_before, main.wheel.size()])
	if str(main.wheel[main.facing_index].get("card_id", "")) != "hornet_swarm":
		return _fail(
			"multi: facing should stay Hornet after grant, got %s (n %d→%d)"
			% [str(main.wheel[main.facing_index].get("card_id", "?")), n_before, main.wheel.size()]
		)
	var after: int = int(main.wheel[after_i].get("hp", 0))
	var lost: int = before - after
	if lost < atk_n * 2:
		return _fail("multi: expected 2 swings (%d), lost %d (before=%d after=%d)" % [atk_n * 2, lost, before, after])
	if after <= 0:
		return _fail("multi: Hornet should survive non-lethal 2-swing self-hit")
	if str(main.phase) != "fighting":
		return _fail("multi: fight should stay open after non-lethal multi self-hit")
	print("  ok  multi_hit_bounces_all_swings")
	return 0


func _lethal_self_hit_defeats() -> int:
	## Wizard 2/5: self-hit for 5 Defeats cleanly.
	if not lib.stage(["wizard", "golem", "wizard", "golem", "wizard", "golem"], "golem", ["rubber_vest"]):
		return _fail("lethal: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == "wizard":
			main.wheel[i]["hp"] = 2
			main.wheel[i]["hp_max"] = 2
			main.wheel[i]["atk"] = 5
			main.wheel[i]["atk_innate"] = 5
			main.wheel[i]["spin_locked"] = true
	main._refresh()
	var before_left: int = int(main._monsters_left())
	var uid: int = _uid(main, "rubber_vest")
	if not await lib.run(func() -> void: await main._use_item(uid), 40.0):
		return _fail("lethal: use stuck")
	## Wait for bounce + Defeat cleanup.
	var t0: int = Time.get_ticks_msec()
	var saw_drop := false
	while float(Time.get_ticks_msec() - t0) / 1000.0 < 30.0:
		if Engine.time_scale < LIB.FAST:
			Engine.time_scale = LIB.FAST
		if lib.tree.paused:
			lib.tree.paused = false
		if str(main.phase) == "ready" and not bool(main._spin_inflight) and bool(main._rubber_vest_due):
			if main.has_method("_maybe_auto_spin"):
				main._maybe_auto_spin()
		await lib.tree.process_frame
		if int(main._monsters_left()) < before_left:
			saw_drop = true
			break
		## Direct path: if Flee landed on a wizard already dead from bounce.
		if not bool(main._rubber_vest_due) and str(main.phase) != "ready":
			if int(main._monsters_left()) < before_left:
				saw_drop = true
				break
	if not saw_drop:
		## Force: face a living wizard and grant bounce.
		var wi := -1
		for i in main.wheel.size():
			if str(main.wheel[i].get("card_id", "")) == "wizard" and int(main.wheel[i].get("hp", 0)) > 0:
				wi = i
				break
		if wi < 0:
			## Already all wizards gone — success via Flee path.
			print("  ok  lethal_self_hit_defeats")
			return 0
		main.facing_index = wi
		main.phase = "fighting"
		main._rubber_vest_due = true
		var left_before: int = int(main._monsters_left())
		if not await lib.run(func() -> void: await main._grant_rubber_vest_bounce(), 20.0):
			return _fail("lethal: grant stuck")
		## Allow slay cleanup frames.
		for _i in 90:
			await lib.tree.process_frame
		if int(main._monsters_left()) >= left_before and int(main.wheel[wi].get("hp", 1)) > 0:
			return _fail("lethal: wizard should be Defeated by self-hit")
	print("  ok  lethal_self_hit_defeats")
	return 0


func _solo_last_monster_self_hits() -> int:
	if not lib.stage(["golem"], "golem", ["rubber_vest"]):
		return _fail("solo: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	main.wheel[main.facing_index]["hp"] = 8
	main.wheel[main.facing_index]["hp_max"] = 8
	main.wheel[main.facing_index]["atk"] = 3
	main.wheel[main.facing_index]["atk_innate"] = 3
	main.wheel[main.facing_index]["spin_locked"] = true
	var face_uid: int = int(main.wheel[main.facing_index].get("uid", -1))
	main._refresh()
	var uid: int = _uid(main, "rubber_vest")
	if not await lib.run(func() -> void: await main._use_item(uid), 40.0):
		return _fail("solo: use stuck")
	if not await _wait_bounce_done(main):
		return _fail("solo: bounce stuck")
	var seat: int = _seat_uid(main, face_uid)
	if seat < 0:
		return _fail("solo: monster missing after Flee")
	var hp_now: int = int(main.wheel[seat].get("hp", 0))
	if hp_now >= 8:
		return _fail("solo: expected self-hit damage on only monster, hp=%d" % hp_now)
	if str(main.phase) == "fighting" and main.facing_index == seat:
		pass
	print("  ok  solo_last_monster_self_hits")
	return 0


func _bodyguard_redirects_self_attack() -> int:
	## Face a weak monster with Bodyguard neighbor: self-aimed Attack redirects to Bodyguard.
	if not lib.stage(["golem", "bodyguard", "wizard", "bodyguard", "golem", "wizard"], "golem", ["rubber_vest"]):
		return _fail("bg: could not stage")
	var main: Node = lib.main
	main.hp = 6
	main.blk = 0
	## Make Bodyguards tanky; golems fragile Attack so redirect is obvious.
	for i in main.wheel.size():
		var id: String = str(main.wheel[i].get("card_id", ""))
		if id == "bodyguard":
			main.wheel[i]["hp"] = 10
			main.wheel[i]["hp_max"] = 10
			main.wheel[i]["spin_locked"] = true
		elif id == "golem":
			main.wheel[i]["hp"] = 6
			main.wheel[i]["hp_max"] = 6
			main.wheel[i]["atk"] = 3
			main.wheel[i]["atk_innate"] = 3
			main.wheel[i]["spin_locked"] = true
	## Put golem next to a Bodyguard as facing.
	var face := -1
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) != "golem":
			continue
		var nbs: Array = main._neighbors_of(i) if main.has_method("_neighbors_of") else []
		var has_bg := false
		for j in nbs:
			if str(main.wheel[int(j)].get("card_id", "")) == "bodyguard" and int(main.wheel[int(j)].get("hp", 0)) > 0:
				has_bg = true
				break
		if has_bg:
			face = i
			break
	if face < 0:
		return _fail("bg: no golem with Bodyguard neighbor")
	main.facing_index = face
	main.phase = "fighting"
	var golem_before: int = int(main.wheel[face].get("hp", 0))
	var bg_seat := -1
	for j in main._neighbors_of(face):
		if str(main.wheel[int(j)].get("card_id", "")) == "bodyguard":
			bg_seat = int(j)
			break
	var bg_before: int = int(main.wheel[bg_seat].get("hp", 0))
	main._rubber_vest_due = true
	if not await lib.run(func() -> void: await main._grant_rubber_vest_bounce(), 20.0):
		return _fail("bg: grant stuck")
	var golem_after: int = int(main.wheel[face].get("hp", 0))
	var bg_after: int = int(main.wheel[bg_seat].get("hp", 0))
	if golem_after < golem_before:
		return _fail("bg: golem should not take redirected self-hit (golem %d→%d)" % [golem_before, golem_after])
	if bg_after >= bg_before:
		return _fail("bg: Bodyguard should take the redirected Attack (bg %d→%d)" % [bg_before, bg_after])
	print("  ok  bodyguard_redirects_self_attack")
	return 0
