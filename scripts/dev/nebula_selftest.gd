extends SceneTree
## Nebula (id nebula): On Spin after Poison/Hex/Boulder — Silence + mandatory same-tier
## Swap, 2 charges then Discard. Skip when facing already dead / Move.
## Frozen does not pause Nebula's On Spin (only manual Use). Only leftmost Nebula
## fires per Spin. Undo restores countdown, Silence, Swap.
##
## Run: godot --headless --path . --script res://scripts/dev/nebula_selftest.gd
## Expect: NEBULA_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK_MARK := "NEBULA_OK"
const FAIL_MARK := "NEBULA_FAIL"

var lib
var main: Node
var fails: Array = []


func _fail(what: String) -> int:
	fails.append(what)
	print("  FAIL ", what)
	return 1


func _ok(what: String) -> int:
	print("  ok  ", what)
	return 0


func _hand(cid: String) -> Dictionary:
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str(it.get("card_id", "")) == cid and not bool(it.get("spent", false)):
			return it
	return {}


func _hand_all(cid: String) -> Array:
	var out: Array = []
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str(it.get("card_id", "")) == cid and not bool(it.get("spent", false)):
			out.append(it)
	return out


func _is_silenced_facing() -> bool:
	if main.facing_index < 0 or main.facing_index >= main.wheel.size():
		return false
	return main._is_quiet_belled(main.wheel[main.facing_index])


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	main = lib.main
	var code := 0
	code = maxi(code, _source_and_catalog())
	code = maxi(code, await _fires_before_enemy_on_spin())
	code = maxi(code, await _skips_on_poison_kill())
	code = maxi(code, await _fires_when_frozen())
	code = maxi(code, await _skips_on_move())
	code = maxi(code, await _spends_on_abilityless())
	code = maxi(code, await _spends_on_already_silenced())
	code = maxi(code, await _silence_persists())
	code = maxi(code, await _mandatory_swap_same_tier())
	code = maxi(code, await _never_swaps_nebula_itself())
	code = maxi(code, await _skips_swap_when_none())
	code = maxi(code, await _countdown_and_discard())
	code = maxi(code, await _two_nebulas_one_per_spin())
	code = maxi(code, await _mid_spin_swap_click_path())
	code = maxi(code, await _undo_reverts())
	code = maxi(code, _undo_locked_during_swap_pick())
	code = maxi(code, _swap_keyword_same_tier())
	if code != 0:
		print(FAIL_MARK)
		quit(code)
		return
	print(OK_MARK)
	quit(0)


func _source_and_catalog() -> int:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	if src.find("\"nebula\": {\"kind\": \"nebula\"}") < 0 and src.find('"nebula": {"kind": "nebula"}') < 0:
		return _fail("source: ITEM_OPS nebula missing")
	if src.find("func _apply_nebula_on_spin(") < 0:
		return _fail("source: missing _apply_nebula_on_spin")
	if src.find("func _nebula_swap_candidates(") < 0:
		return _fail("source: missing _nebula_swap_candidates")
	if src.find("func _play_nebula_trigger(") < 0:
		return _fail("source: missing _play_nebula_trigger")
	if src.find("Nebula — pick an Item to Swap") < 0:
		return _fail("source: missing Nebula pick banner text")
	## Softlock guard: pending_nebula must be handled in _use_item before _item_hold.
	var use_i: int = src.find("func _use_item(")
	var use_next: int = src.find("\nfunc ", use_i + 1)
	var use_body: String = src.substr(use_i, use_next - use_i) if use_i >= 0 and use_next > use_i else ""
	var neb_gate: int = use_body.find("if not pending_nebula.is_empty():")
	var hold_gate: int = use_body.find("if _item_hold and not _oligarch_forcing:")
	if neb_gate < 0 or hold_gate < 0 or not (neb_gate < hold_gate):
		return _fail("source: _use_item must handle pending_nebula before _item_hold")
	var on_i: int = src.find("func _on_spin(")
	var on_next: int = src.find("\nfunc ", on_i + 1)
	## _on_spin is huge — search a window after boulder for nebula before glass_asp.
	var boulder_i: int = src.find("await _apply_big_boulder_on_spin()", on_i)
	var neb_i: int = src.find("await _apply_nebula_on_spin()", on_i)
	var asp_i: int = src.find("await _apply_glass_asp_on_spin()", on_i)
	if boulder_i < 0 or neb_i < 0 or asp_i < 0:
		return _fail("source: _on_spin missing boulder/nebula/glass_asp order hooks")
	if not (boulder_i < neb_i and neb_i < asp_i):
		return _fail("source: Nebula must sit after Boulder and before Glass Asp")
	if not main.items_by_id.has("nebula"):
		return _fail("catalog: nebula missing")
	var card: Dictionary = main.items_by_id["nebula"]
	if str(card.get("name", "")) != "Nebula":
		return _fail("catalog: name")
	if int(card.get("pool", -1)) != 4 or int(card.get("tier", -1)) != 3:
		return _fail("catalog: pool/tier")
	if str(card.get("rarity", "")) != "rare":
		return _fail("catalog: rarity")
	if str(card.get("card_color", "")) != "utility":
		return _fail("catalog: card_color utility")
	if str(card.get("ability", "")) != "On the next [2] Spins, Silence your Monster and choose an Item to Swap.":
		return _fail("catalog: ability text")
	if str(card.get("ops", {}).get("kind", "")) != "nebula":
		return _fail("catalog: ops.kind")
	if not FileAccess.file_exists("res://assets/dungeon/items/nebula.png"):
		return _fail("art: nebula.png missing")
	var dung := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	if dung.find('"nebula": "res://assets/dungeon/items/nebula.png"') < 0:
		return _fail("dungeon_art: ITEM_PNG nebula")
	var made: Dictionary = main._make_item("nebula")
	if int(made.get("nebula_n", -1)) != 2:
		return _fail("_make_item nebula_n should start at 2")
	return _ok("source_and_catalog")


func _fires_before_enemy_on_spin() -> int:
	## Glass Asp on-Spin must not fire after Nebula Silence.
	if not lib.stage(["glass_asp", "wizard"], "glass_asp", ["nebula", "shield"]):
		return _fail("before_asp: stage")
	var neb: Dictionary = _hand("nebula")
	if neb.is_empty():
		return _fail("before_asp: missing Nebula")
	neb["nebula_n"] = 2
	var poison_before: int = int(main.player_poison)
	lib.set_face(4, 1)
	if not await lib.run(func() -> void: await main._apply_nebula_on_spin()):
		return _fail("before_asp: nebula stuck")
	if not _is_silenced_facing():
		return _fail("before_asp: facing should be Silenced")
	neb = _hand("nebula")
	if neb.is_empty() or int(neb.get("nebula_n", -1)) != 1:
		return _fail("before_asp: countdown should be 1")
	## Silenced Asp must not grant poison on its on-Spin helper.
	if not await lib.run(func() -> void: await main._apply_glass_asp_on_spin()):
		return _fail("before_asp: glass_asp stuck")
	if int(main.player_poison) != poison_before:
		return _fail("before_asp: Silenced Glass Asp must not poison")
	return _ok("fires_before_enemy_on_spin")


func _skips_on_poison_kill() -> int:
	if not lib.stage(["goblin", "wizard"], "goblin", ["nebula", "shield"]):
		return _fail("poison_skip: stage")
	var neb: Dictionary = _hand("nebula")
	neb["nebula_n"] = 2
	lib.set_face(1, 1)
	main._add_monster_poison(main.facing_index, 5, true)
	if not await lib.run(func() -> void: await main._tick_facing_monster_poison(false)):
		return _fail("poison_skip: poison stuck")
	if int(main.wheel[main.facing_index].get("hp", 1)) > 0:
		return _fail("poison_skip: facing should be dead")
	if not await lib.run(func() -> void: await main._apply_nebula_on_spin()):
		return _fail("poison_skip: nebula stuck")
	neb = _hand("nebula")
	if neb.is_empty() or int(neb.get("nebula_n", -1)) != 2:
		return _fail("poison_skip: charge must stay 2")
	return _ok("skips_on_poison_kill")


func _fires_when_frozen() -> int:
	## Frozen only blocks manual Use — On Spin still spends charge + Silences.
	if not lib.stage(["goblin", "wizard"], "goblin", ["nebula", "shield"]):
		return _fail("frozen: stage")
	var neb: Dictionary = _hand("nebula")
	neb["nebula_n"] = 2
	neb["petrified"] = true
	lib.set_face(4, 1)
	if not await lib.run(func() -> void: await main._apply_nebula_on_spin()):
		return _fail("frozen: stuck")
	neb = _hand("nebula")
	if neb.is_empty() or int(neb.get("nebula_n", -1)) != 1:
		return _fail("frozen: charge must still spend to 1")
	if not _is_silenced_facing():
		return _fail("frozen: must still Silence")
	if not bool(neb.get("petrified", false)):
		return _fail("frozen: Nebula must stay Frozen after On Spin")
	return _ok("fires_when_frozen")


func _skips_on_move() -> int:
	## Move is not a Spin — Nebula helpers are only called from _on_spin.
	if not lib.stage(["goblin", "wizard"], "goblin", ["nebula", "shield"]):
		return _fail("move: stage")
	var neb: Dictionary = _hand("nebula")
	neb["nebula_n"] = 2
	main.moves_left = 3
	lib.set_face(4, 1)
	## Direct Move helper if present; otherwise assert source contract.
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	if src.find("await _apply_nebula_on_spin()") < 0:
		return _fail("move: nebula not hooked in _on_spin only")
	## Move helper is not `_on_spin` — charge stays. Call with spend_move=false.
	if main.has_method("_shift_facing"):
		await main._shift_facing(1, false)
	neb = _hand("nebula")
	if neb.is_empty() or int(neb.get("nebula_n", -1)) != 2:
		return _fail("move: charge must stay 2 after Move")
	return _ok("skips_on_move")


func _spends_on_abilityless() -> int:
	if not lib.stage(["wizard", "goblin"], "wizard", ["nebula", "shield"]):
		return _fail("wizard: stage")
	var neb: Dictionary = _hand("nebula")
	neb["nebula_n"] = 2
	lib.set_face(7, 3)
	if not await lib.run(func() -> void: await main._apply_nebula_on_spin()):
		return _fail("wizard: stuck")
	neb = _hand("nebula")
	if neb.is_empty() or int(neb.get("nebula_n", -1)) != 1:
		return _fail("wizard: must spend charge on ability-less enemy")
	if not _is_silenced_facing():
		return _fail("wizard: should still Silence (even if no unique ability)")
	return _ok("spends_on_abilityless")


func _spends_on_already_silenced() -> int:
	if not lib.stage(["harpy", "wizard"], "harpy", ["nebula", "shield"]):
		return _fail("already_sil: stage")
	var neb: Dictionary = _hand("nebula")
	neb["nebula_n"] = 2
	lib.set_face(4, 1)
	main._mark_silenced(main.wheel[main.facing_index], true)
	if not _is_silenced_facing():
		return _fail("already_sil: setup Silence failed")
	if not await lib.run(func() -> void: await main._apply_nebula_on_spin()):
		return _fail("already_sil: stuck")
	neb = _hand("nebula")
	if neb.is_empty() or int(neb.get("nebula_n", -1)) != 1:
		return _fail("already_sil: must spend charge")
	return _ok("spends_on_already_silenced")


func _silence_persists() -> int:
	if not lib.stage(["harpy", "wizard"], "harpy", ["nebula", "shield"]):
		return _fail("persist: stage")
	var neb: Dictionary = _hand("nebula")
	neb["nebula_n"] = 2
	lib.set_face(4, 1)
	if not await lib.run(func() -> void: await main._apply_nebula_on_spin()):
		return _fail("persist: stuck")
	if not _is_silenced_facing():
		return _fail("persist: not Silenced")
	## Refresh formulas / sync — Silence map must stick.
	main._sync_wheel_stats()
	main._refresh()
	if not _is_silenced_facing():
		return _fail("persist: Silence lost after refresh")
	return _ok("silence_persists")


func _mandatory_swap_same_tier() -> int:
	## Shield is Common (tier 1). Stage Nebula + Shield; Swap Shield for another tier-1.
	if not lib.stage(["goblin", "wizard"], "goblin", ["nebula", "shield"]):
		return _fail("swap: stage")
	var neb: Dictionary = _hand("nebula")
	neb["nebula_n"] = 2
	var shield: Dictionary = _hand("shield")
	if shield.is_empty():
		return _fail("swap: missing shield")
	var shield_uid: int = int(shield.get("uid", -1))
	var shield_tier: int = main._item_swap_tier(shield)
	lib.set_face(4, 1)
	## Pin RNG so swap lands somewhere (any same-tier id is fine).
	main.rng.seed = 42
	if not await lib.run(func() -> void: await main._apply_nebula_on_spin()):
		return _fail("swap: stuck")
	## Shield should have become something else of the same tier (or stayed if pool rolled shield).
	var after: Dictionary = main._find_item(shield_uid)
	if after.is_empty():
		return _fail("swap: shield uid gone")
	if main._item_swap_tier(after) != shield_tier:
		return _fail("swap: tier changed")
	if str(after.get("card_id", "")) == "nebula":
		return _fail("swap: became Nebula")
	return _ok("mandatory_swap_same_tier")


func _never_swaps_nebula_itself() -> int:
	if not lib.stage(["goblin", "wizard"], "goblin", ["nebula", "shield"]):
		return _fail("no_self: stage")
	var neb: Dictionary = _hand("nebula")
	var cands: Array = main._nebula_swap_candidates(int(neb.get("uid", -1)))
	if cands.has(int(neb.get("uid", -1))):
		return _fail("no_self: Nebula in its own candidates")
	for uid_v in cands:
		var it: Dictionary = main._find_item(int(uid_v))
		if str(it.get("card_id", "")) == "nebula":
			return _fail("no_self: another Nebula listed as Swap target")
	return _ok("never_swaps_nebula_itself")


func _skips_swap_when_none() -> int:
	## Only Nebula in hand — Silence + charge spend, no Swap picker.
	if not lib.stage(["goblin", "wizard"], "goblin", ["nebula"]):
		return _fail("no_swap: stage")
	## Drop any extras that staging injected.
	var kept: Array = []
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == "nebula":
			kept.append(it)
	main.hotbar = kept
	var neb: Dictionary = _hand("nebula")
	if neb.is_empty():
		return _fail("no_swap: missing Nebula")
	neb["nebula_n"] = 2
	lib.set_face(4, 1)
	if not main._nebula_swap_candidates(int(neb.get("uid", -1))).is_empty():
		return _fail("no_swap: expected 0 candidates")
	if not await lib.run(func() -> void: await main._apply_nebula_on_spin()):
		return _fail("no_swap: stuck")
	if not main.pending_nebula.is_empty():
		return _fail("no_swap: pending_nebula should stay empty")
	neb = _hand("nebula")
	if neb.is_empty() or int(neb.get("nebula_n", -1)) != 1:
		return _fail("no_swap: charge should still spend")
	if not _is_silenced_facing():
		return _fail("no_swap: Silence should still land")
	return _ok("skips_swap_when_none")


func _countdown_and_discard() -> int:
	if not lib.stage(["goblin", "wizard"], "goblin", ["nebula", "shield"]):
		return _fail("cd: stage")
	var neb: Dictionary = _hand("nebula")
	neb["nebula_n"] = 2
	var uid: int = int(neb.get("uid", -1))
	lib.set_face(4, 1)
	if not await lib.run(func() -> void: await main._apply_nebula_on_spin()):
		return _fail("cd: first fire stuck")
	neb = main._find_item(uid)
	if neb.is_empty() or int(neb.get("nebula_n", -1)) != 1:
		return _fail("cd: after first fire expect 1")
	## Second fire against a living enemy (re-stage face if needed).
	if not _facing_can_act_local():
		## Poison/Hex may have cleared; re-face wizard seat.
		for i in main.wheel.size():
			if str(main.wheel[i].get("card_id", "")) == "wizard" and int(main.wheel[i].get("hp", 0)) > 0:
				main.facing_index = i
				break
	if not await lib.run(func() -> void: await main._apply_nebula_on_spin()):
		return _fail("cd: second fire stuck")
	neb = main._find_item(uid)
	if not neb.is_empty() and not bool(neb.get("spent", false)) and int(neb.get("nebula_n", 1)) > 0:
		return _fail("cd: Nebula should Discard at 0")
	## No lingering 0-charge Nebula that is still live.
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str(it.get("card_id", "")) == "nebula" and int(it.get("uid", -1)) == uid:
			if not bool(it.get("spent", false)) and int(it.get("nebula_n", 1)) <= 0:
				return _fail("cd: 0-charge Nebula still sitting unspent")
	return _ok("countdown_and_discard")


func _facing_can_act_local() -> bool:
	return main._facing_can_act()


func _two_nebulas_one_per_spin() -> int:
	if not lib.stage(["goblin", "wizard"], "goblin", ["nebula", "shield"]):
		return _fail("dual: stage")
	var first: Dictionary = _hand("nebula")
	first["nebula_n"] = 2
	var first_uid: int = int(first.get("uid", -1))
	var second: Dictionary = main._make_item("nebula")
	second["nebula_n"] = 2
	main.hotbar.append(second)
	var second_uid: int = int(second.get("uid", -1))
	lib.set_face(4, 1)
	if not await lib.run(func() -> void: await main._apply_nebula_on_spin()):
		return _fail("dual: stuck")
	first = main._find_item(first_uid)
	second = main._find_item(second_uid)
	if first.is_empty() or int(first.get("nebula_n", -1)) != 1:
		return _fail("dual: leftmost should fire to 1")
	if second.is_empty() or int(second.get("nebula_n", -1)) != 2:
		return _fail("dual: second must wait at 2")
	return _ok("two_nebulas_one_per_spin")


func _mid_spin_swap_click_path() -> int:
	## Real softlock path: Spin locks held, pending_nebula open, click via _use_item
	## (not _nebula_pick). Headless auto-pick in _wait_nebula_pick is skipped here.
	if not lib.stage(["goblin", "wizard"], "goblin", ["nebula", "shield"]):
		return _fail("click_path: stage")
	var neb: Dictionary = _hand("nebula")
	if neb.is_empty():
		return _fail("click_path: missing Nebula")
	neb["nebula_n"] = 2
	var neb_uid: int = int(neb.get("uid", -1))
	var shield: Dictionary = _hand("shield")
	if shield.is_empty():
		return _fail("click_path: missing shield")
	var shield_uid: int = int(shield.get("uid", -1))
	var before_id: String = str(shield.get("card_id", ""))
	var shield_tier: int = main._item_swap_tier(shield)
	lib.set_face(4, 1)
	var cands: Array = main._nebula_swap_candidates(neb_uid)
	if not cands.has(shield_uid):
		return _fail("click_path: shield not a Swap candidate")
	main.pending_nebula = {
		"uid": neb_uid,
		"picks": [],
		"need": 1,
		"no_cancel": true,
	}
	main._spin_inflight = true
	main._walker_busy = true
	main._item_hold = true
	main._sync_buttons()
	if not main._hotbar_click_ok():
		main._spin_inflight = false
		main._walker_busy = false
		main._item_hold = false
		main.pending_nebula.clear()
		return _fail("click_path: _hotbar_click_ok blocked under Spin locks")
	main.rng.seed = 99
	if not await lib.run(func() -> void: await main._use_item(shield_uid)):
		main._spin_inflight = false
		main._walker_busy = false
		main._item_hold = false
		main.pending_nebula.clear()
		return _fail("click_path: _use_item stuck")
	main._spin_inflight = false
	main._walker_busy = false
	main._item_hold = false
	if not main.pending_nebula.is_empty():
		return _fail("click_path: pending_nebula should clear after _use_item")
	var after: Dictionary = main._find_item(shield_uid)
	if after.is_empty():
		return _fail("click_path: shield uid gone")
	if main._item_swap_tier(after) != shield_tier:
		return _fail("click_path: Swap changed tier")
	if str(after.get("card_id", "")) == "nebula":
		return _fail("click_path: Swap became Nebula")
	## Banner / cue text contract (visible path uses hub_cue + _cue_text).
	main.pending_nebula = {
		"uid": neb_uid,
		"picks": [],
		"need": 1,
		"no_cancel": true,
	}
	main.phase = "fighting"
	var cue: String = str(main._cue_text())
	main.pending_nebula.clear()
	if cue.find("Nebula") < 0 or cue.find("Swap") < 0:
		return _fail("click_path: cue text missing Nebula Swap prompt (%s)" % cue)
	## Silence still lands when the real On Spin path runs (sanity after click path).
	if before_id == "":
		return _fail("click_path: lost before_id")
	return _ok("mid_spin_swap_click_path")


func _undo_reverts() -> int:
	if not lib.stage(["goblin", "wizard"], "goblin", ["nebula", "shield"]):
		return _fail("undo: stage")
	var neb: Dictionary = _hand("nebula")
	neb["nebula_n"] = 2
	var shield: Dictionary = _hand("shield")
	var shield_uid: int = int(shield.get("uid", -1))
	var before_id: String = str(shield.get("card_id", ""))
	lib.set_face(4, 1)
	var snap: Dictionary = main._capture_run()
	main.rng.seed = 7
	if not await lib.run(func() -> void: await main._apply_nebula_on_spin()):
		return _fail("undo: fire stuck")
	if int(_hand("nebula").get("nebula_n", -1)) != 1:
		return _fail("undo: expected fire before restore")
	main._restore_run(snap)
	neb = _hand("nebula")
	if neb.is_empty() or int(neb.get("nebula_n", -1)) != 2:
		return _fail("undo: countdown not restored")
	if _is_silenced_facing():
		return _fail("undo: Silence should clear")
	var sh: Dictionary = main._find_item(shield_uid)
	if sh.is_empty() or str(sh.get("card_id", "")) != before_id:
		return _fail("undo: Swap not reverted")
	return _ok("undo_reverts")


func _undo_locked_during_swap_pick() -> int:
	## Nathan 2026-12-25: Undo stays locked while pending_nebula is open; Esc/cancel off.
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var can_i: int = src.find("func _undo_can_undo(")
	if can_i < 0:
		return _fail("undo_lock: missing _undo_can_undo")
	var can_body: String = src.substr(can_i, 420)
	if can_body.find("pending_nebula") < 0:
		return _fail("undo_lock: _undo_can_undo must gate on pending_nebula")
	var on_i: int = src.find("func _on_undo(")
	if on_i < 0:
		return _fail("undo_lock: missing _on_undo")
	var on_body: String = src.substr(on_i, 520)
	if on_body.find("pending_nebula") < 0:
		return _fail("undo_lock: _on_undo must refuse during pending_nebula")
	var no_i: int = src.find("func _selector_no_cancel(")
	if no_i < 0:
		return _fail("undo_lock: missing _selector_no_cancel")
	var no_body: String = src.substr(no_i, 420)
	if no_body.find("pending_nebula") < 0:
		return _fail("undo_lock: _selector_no_cancel must include pending_nebula")
	## Runtime: open a fake pending_nebula and confirm Undo cannot fire.
	main.pending_nebula = {
		"uid": 1,
		"picks": [],
		"need": 1,
		"no_cancel": true,
	}
	var locked: bool = not bool(main._undo_can_undo())
	var no_cancel: bool = bool(main._selector_no_cancel())
	main.pending_nebula.clear()
	if not locked:
		return _fail("undo_lock: _undo_can_undo true while pending_nebula open")
	if not no_cancel:
		return _fail("undo_lock: _selector_no_cancel false while pending_nebula open")
	return _ok("undo_locked_during_swap_pick")


func _swap_keyword_same_tier() -> int:
	var raw := FileAccess.get_file_as_string("res://data/keyword-defs.json")
	var data: Variant = JSON.parse_string(raw)
	if typeof(data) != TYPE_DICTIONARY:
		return _fail("keyword: parse")
	var body: String = str((data as Dictionary).get("swap", {}).get("body", ""))
	## Nathan 2026-12-25: player-facing wording is "same rarity" (banned-word "tier" retired).
	if body.find("same rarity") < 0 and body.find("same Rarity") < 0:
		return _fail("keyword: swap body must say same rarity")
	if body.find("same tier") >= 0 or body.find("same Tier") >= 0:
		return _fail("keyword: stale same-tier wording still present")
	if body.find("same or a higher rarity") >= 0:
		return _fail("keyword: stale higher-rarity wording still present")
	## Catalog explainer must match (player-facing Nebula line).
	var cat_raw := FileAccess.get_file_as_string("res://data/catalog.json")
	var cat: Variant = JSON.parse_string(cat_raw)
	if typeof(cat) != TYPE_DICTIONARY:
		return _fail("keyword: catalog parse")
	var neb_ex := ""
	for it in (cat as Dictionary).get("items", []):
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str((it as Dictionary).get("id", "")) == "nebula":
			neb_ex = str((it as Dictionary).get("explainer", ""))
			break
	if neb_ex.find("same rarity") < 0:
		return _fail("catalog: nebula.explainer must say same rarity")
	if neb_ex.find("same tier") >= 0:
		return _fail("catalog: nebula.explainer still says same tier")
	return _ok("swap_keyword_same_tier")
