extends SceneTree
## Soft-lock fuzz. How to run: tests/README.md ("Soft-lock fuzz").
##
## For each seed: reload main, stage a random fight from data/runtime.json
## (4-6 monsters, 3-6 items, random face), then drive random LEGAL inputs:
## hotbar items, Take, Move, Spin, chooser options, mark targets, cancel, and
## a rare Undo. Inputs go through the same handlers the mouse uses
## (_use_item, _on_done, _try_move, _on_spin, _choose_option, _on_slice_clicked).
##
## A seed FAILS when, outside a finished state, no forward input is accepted
## for more than FUZZ_BLOCK_SEC seconds (soft-lock), or a single input never
## returns and input stays blocked (stuck state machine). Undo does not count
## as forward input.
## A seed ends OK when the fight finishes (rest / victory / defeat / title /
## draft for the next dungeon / home cabin / HP 0) or FUZZ_ACTIONS inputs ran.
##
## Env (all optional):
##   FUZZ_SEEDS=12  FUZZ_SEED_START=1  FUZZ_ACTIONS=40
##   FUZZ_BLOCK_SEC=20  FUZZ_SEED_SEC=240  FUZZ_UNDO=1 (0 = never press Undo)
##   FUZZ_UNDO_MID=1  prefer Undo while busy (snap / lunge / banner / chooser /
##                    auto-Spin / item resolve) — presses Undo ~1/4 of the time
##                    mid-animation instead of the rare 1/15 idle chance
##   FUZZ_BLK=12  starting Block after staging (staging gives HP 6 / BLK 2, so
##                fights would end in a few clicks; extra Block reaches deeper states)
##
## Output: one FUZZ_SEED line per seed, FUZZ_FAIL_DETAIL (JSON) per failure,
## FUZZ_SUMMARY, then FUZZ_OK or FUZZ_FAIL. Exit 0 only when every seed passed.
## Seeds pin the staged fight and the input picks. Animations run on real
## time, so a timing race may not repeat on every rerun of the same seed.

const MAIN_SCENE := "res://scenes/main.tscn"
const RUNTIME_PATH := "res://data/runtime.json"
const END_PHASES := ["rest", "victory", "defeat", "title", "endless_clear", "draft"]
const DEAD_KINDS := ["passive", "toll", "hex", "recycle_watch", "pacemaker_use"]

var seeds: int = 12
var seed_start: int = 1
var max_actions: int = 40
var block_sec: float = 20.0
var seed_sec: float = 240.0
var allow_undo: bool = true
var undo_mid: bool = true
var start_blk: int = 12

var main: Node
var rng := RandomNumberGenerator.new()
var _runtime_items: Array = []
var _runtime_monsters: Array = []
var _trail: Array = []
## In-flight action still running after input looked open (mid-anim Undo probe).
var _inflight_kind: String = ""


func _initialize() -> void:
	seeds = _env_int("FUZZ_SEEDS", seeds)
	seed_start = _env_int("FUZZ_SEED_START", seed_start)
	max_actions = _env_int("FUZZ_ACTIONS", max_actions)
	block_sec = float(_env_int("FUZZ_BLOCK_SEC", int(block_sec)))
	seed_sec = float(_env_int("FUZZ_SEED_SEC", int(seed_sec)))
	allow_undo = _env_int("FUZZ_UNDO", 1) != 0
	undo_mid = _env_int("FUZZ_UNDO_MID", 1) != 0
	start_blk = _env_int("FUZZ_BLK", start_blk)
	## Heartbeat for run_softlock_fuzz.sh: it stops if the main thread freezes.
	process_frame.connect(_heartbeat)
	var rt: Variant = JSON.parse_string(FileAccess.get_file_as_string(RUNTIME_PATH))
	if typeof(rt) != TYPE_DICTIONARY:
		print("FUZZ_ERROR cannot read ", RUNTIME_PATH)
		quit(2)
		return
	_runtime_items = (rt as Dictionary).get("items", [])
	_runtime_monsters = (rt as Dictionary).get("monsters", [])
	var failing: Array = []
	var ok := 0
	for s in range(seed_start, seed_start + seeds):
		var res: Dictionary = await _run_seed(s)
		var line := "FUZZ_SEED s=%d result=%s actions=%d end=%s longest_block_s=%.1f reason=%s" % [
			s, res.result, int(res.actions), str(res.end), float(res.longest_block), str(res.reason)]
		print(line)
		if res.result == "ok":
			ok += 1
		else:
			failing.append(s)
			print("FUZZ_FAIL_DETAIL ", JSON.stringify(res.detail))
	print("FUZZ_SUMMARY seeds=%d ok=%d fail=%d failing=%s" % [seeds, ok, failing.size(), str(failing)])
	if failing.is_empty():
		print("FUZZ_OK")
		quit(0)
	else:
		print("FUZZ_FAIL")
		quit(1)


func _run_seed(s: int) -> Dictionary:
	_trail.clear()
	rng.seed = s
	seed(s)
	paused = false
	Engine.time_scale = 1.0
	var old: Node = main
	main = null
	change_scene_to_file(MAIN_SCENE)
	for i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		## The previous seed's Main lingers until the scene swap frees it.
		if m != null and m != old and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	if main == null:
		return _res("error", 0, "boot", 0.0, "main did not boot", {})
	for i in 30:
		await process_frame
	var mons: Array = _pick(_runtime_monsters.filter(func(id): return main.monsters_by_id.has(str(id))), rng.randi_range(4, 6))
	var items: Array = _pick(_runtime_items.filter(func(id): return main.items_by_id.has(str(id))), rng.randi_range(3, 6))
	var face: String = str(mons[rng.randi_range(0, mons.size() - 1)])
	var staged: String = str(main.qa_staging_fight(mons, face, items, true))
	paused = false
	main.blk = maxi(int(main.blk), start_blk)
	main._refresh()
	var setup := {"seed": s, "monsters": mons, "face": face, "items": items, "staged": staged}
	## Printed up front so a hard freeze (main thread never yields) still leaves the setup in the log.
	print("FUZZ_START ", JSON.stringify(setup))
	var t_seed := Time.get_ticks_msec()
	var actions := 0
	var longest := 0.0
	while true:
		var w: Dictionary = await _wait_for_input()
		longest = maxf(longest, float(w.blocked_s))
		if w.state == "end":
			return _res("ok", actions, w.end, longest, "finished", setup)
		if w.state == "blocked":
			return _res("softlock", actions, str(main.phase), longest, "no forward input for %.1fs" % float(w.blocked_s), setup)
		if actions >= max_actions:
			return _res("ok", actions, str(main.phase), longest, "action cap", setup)
		if float(Time.get_ticks_msec() - t_seed) / 1000.0 > seed_sec:
			return _res("ok", actions, str(main.phase), longest, "seed time cap", setup)
		var acts: Array = _legal_actions()
		if acts.is_empty():
			return _res("softlock", actions, str(main.phase), longest, "input open but no legal action", setup)
		## Mid-animation Undo: if the previous click is still resolving and the
		## board looks busy, prefer Undo over a new forward input.
		var pick: Dictionary
		if allow_undo and undo_mid and _should_undo_mid() and main.btn_undo != null and main.btn_undo.visible:
			pick = {"kind": "undo", "why": "mid"}
		else:
			pick = acts[rng.randi_range(0, acts.size() - 1)]
		_trail.append(pick.duplicate())
		print("FUZZ_ACT s=%d n=%d phase=%s %s" % [s, actions + 1, str(main.phase), JSON.stringify(pick)])
		if _trail.size() > 12:
			_trail.pop_front()
		var done := {"v": false}
		_inflight_kind = str(pick.kind)
		var runner := func():
			await _do(pick)
			done["v"] = true
			_inflight_kind = ""
		runner.call()
		actions += 1
		## Give the click a few frames to lock the UI before we look again.
		for i in 3:
			await process_frame
		if not done["v"]:
			var t_act := Time.get_ticks_msec()
			while not done["v"]:
				if _finished() != "":
					break
				## Mid-anim Undo probe: once the board is busy, break out so the
				## next loop can press Undo while this coroutine is still awaiting.
				if allow_undo and undo_mid and _board_busy() and rng.randi_range(1, 3) == 1:
					break
				if _input_open():
					break
				longest = maxf(longest, float(Time.get_ticks_msec() - t_act) / 1000.0)
				if float(Time.get_ticks_msec() - t_act) / 1000.0 > block_sec:
					return _res("stuck", actions, str(main.phase), maxf(longest, block_sec), "input %s never returned and input stayed blocked" % str(pick.kind), setup)
				await process_frame
	return _res("error", actions, str(main.phase), longest, "unreachable", setup)


func _board_busy() -> bool:
	if main == null or not is_instance_valid(main):
		return false
	if bool(main._walker_busy) or bool(main._item_hold) or int(main._item_resolve_depth) > 0:
		return true
	if bool(main._spin_inflight) or bool(main._slay_busy) or bool(main._undo_busy):
		return true
	var wv: Node = main.wheel_view
	if wv != null and (bool(wv.busy) or bool(wv.get("spinning"))):
		return true
	if main.combat_stage != null and bool(main.combat_stage.busy):
		return true
	if main.ability_slash != null and main.ability_slash.has_method("is_draining") and bool(main.ability_slash.is_draining()):
		return true
	if not main.pending_choice.is_empty() or not main.pending_mark.is_empty():
		return true
	return false


func _should_undo_mid() -> bool:
	if not _board_busy() and _inflight_kind == "":
		return false
	## ~1/4 while busy; never spam Undo every single step.
	return rng.randi_range(1, 4) == 1


func _wait_for_input() -> Dictionary:
	var t0 := Time.get_ticks_msec()
	while true:
		var fin := _finished()
		if fin != "":
			return {"state": "end", "end": fin, "blocked_s": float(Time.get_ticks_msec() - t0) / 1000.0}
		if _input_open():
			return {"state": "open", "blocked_s": float(Time.get_ticks_msec() - t0) / 1000.0}
		var blocked := float(Time.get_ticks_msec() - t0) / 1000.0
		if blocked > block_sec:
			return {"state": "blocked", "blocked_s": blocked}
		await process_frame
	return {}


func _finished() -> String:
	if main == null or not is_instance_valid(main):
		return "no_main"
	var ph: String = str(main.phase)
	if END_PHASES.has(ph):
		return ph
	if int(main.hp) <= 0:
		return "hp0"
	if main.home_cabin != null and main.home_cabin.visible:
		return "cabin"
	return ""


## True when the player can make forward progress with some click right now.
func _input_open() -> bool:
	var ph: String = str(main.phase)
	if ph != "fighting" and ph != "ready":
		return false
	## Pickers (hand-cap discard, Magnet mode, marks) can sit on Ready too.
	if ph == "ready" and main.pending_feed.is_empty() and main.pending_choice.is_empty() and main.pending_mark.is_empty() \
			and main.pending_waste.is_empty() and main.pending_homunculus.is_empty() and main.pending_nebula.is_empty() \
			and main.pending_chaos.is_empty():
		return main.btn_spin != null and not main.btn_spin.disabled
	if not main.pending_feed.is_empty():
		return main._hotbar_click_ok() or _take_open()
	if not main.pending_choice.is_empty():
		return not _choice_options().is_empty() or main._hotbar_click_ok()
	if not main.pending_mark.is_empty():
		var can_mark: bool = not main._wheel_busy() and not main._mark_targets(str(main.pending_mark.get("kind", ""))).is_empty()
		return can_mark or main._hotbar_click_ok()
	if not main.pending_waste.is_empty() or not main.pending_homunculus.is_empty() \
			or not main.pending_chaos.is_empty() or not main.pending_nebula.is_empty():
		## Mid-Spin / mid-resolve pickers must stay clickable (Audit #1 softlock parity).
		return true
	if _take_open():
		return true
	if main._hotbar_click_ok() and not _useful_item_uids().is_empty():
		return true
	if _move_open(1) or _move_open(-1):
		return true
	return false


func _take_open() -> bool:
	if main.btn_done == null or main.btn_done.disabled:
		return false
	var fi: int = int(main.facing_index)
	if fi < 0 or fi >= main.wheel.size():
		return false
	return int(main.wheel[fi].get("hp", 0)) > 0 or main._wick_waiting(fi)


func _move_open(dir: int) -> bool:
	if main._wheel_busy():
		return false
	return bool(main._can_move(dir))


func _useful_item_uids() -> Array:
	var out: Array = []
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY or bool(it.get("spent", false)):
			continue
		if main._item_stoned(it):
			continue
		if DEAD_KINDS.has(str(main._ops_of(it).get("kind", ""))):
			continue
		out.append(int(it.get("uid", -1)))
	return out


func _choice_options() -> Array:
	var out: Array = []
	for o in main.pending_choice.get("options", []):
		if typeof(o) == TYPE_DICTIONARY:
			out.append(o)
	return out


func _legal_actions() -> Array:
	var acts: Array = []
	var ph: String = str(main.phase)
	if ph == "ready" and main.pending_feed.is_empty() and main.pending_choice.is_empty() and main.pending_mark.is_empty() \
			and main.pending_waste.is_empty() and main.pending_homunculus.is_empty() and main.pending_nebula.is_empty() \
			and main.pending_chaos.is_empty():
		if not main.btn_spin.disabled:
			acts.append({"kind": "spin"})
		return acts
	if not main.pending_feed.is_empty():
		var allowed: Array = main.pending_feed.get("uids", [])
		if allowed.is_empty():
			allowed = main._hand_discard_uids()
		if main._hotbar_click_ok():
			for u in allowed:
				acts.append({"kind": "item", "uid": int(u), "card": _card_of(int(u)), "why": "feed"})
		if _take_open():
			acts.append({"kind": "take"})
		return acts
	if not main.pending_choice.is_empty():
		var chooser: int = int(main.pending_choice.get("uid", -1))
		if main._sling_pick_open():
			for o in _choice_options():
				if int(o.get("target_uid", -1)) >= 0 and main._hotbar_click_ok():
					acts.append({"kind": "item", "uid": int(o.get("target_uid", -1)), "card": _card_of(int(o.get("target_uid", -1))), "why": "sling"})
		else:
			for o in _choice_options():
				acts.append({"kind": "choose", "opt": o, "id": str(o.get("id", ""))})
		if main._hotbar_click_ok():
			acts.append({"kind": "item", "uid": chooser, "card": _card_of(chooser), "why": "cancel"})
		return acts
	if not main.pending_mark.is_empty():
		var kind: String = str(main.pending_mark.get("kind", ""))
		if not main._wheel_busy():
			for i in main._mark_targets(kind):
				acts.append({"kind": "slice", "i": int(i), "mark": kind})
		var mark_uid: int = int(main.pending_mark.get("uid", -1))
		if main._hotbar_click_ok() and mark_uid >= 0:
			acts.append({"kind": "item", "uid": mark_uid, "card": _card_of(mark_uid), "why": "cancel"})
		return acts
	if not main.pending_waste.is_empty():
		var waste_legal: Array = main._selector_legal_uids() if main.has_method("_selector_legal_uids") else []
		for u in waste_legal:
			acts.append({"kind": "item", "uid": int(u), "card": _card_of(int(u)), "why": "waste"})
		var waste_starter: int = int(main.pending_waste.get("uid", -1))
		if waste_starter >= 0:
			acts.append({"kind": "item", "uid": waste_starter, "card": _card_of(waste_starter), "why": "waste_starter"})
		return acts
	if not main.pending_homunculus.is_empty():
		var homo_legal: Array = main._selector_legal_uids() if main.has_method("_selector_legal_uids") else []
		for u in homo_legal:
			acts.append({"kind": "item", "uid": int(u), "card": _card_of(int(u)), "why": "homunculus"})
		var homo_starter: int = int(main.pending_homunculus.get("uid", -1))
		if homo_starter >= 0:
			acts.append({"kind": "item", "uid": homo_starter, "card": _card_of(homo_starter), "why": "homunculus_starter"})
		return acts
	if not main.pending_nebula.is_empty():
		var neb_legal: Array = main._selector_legal_uids() if main.has_method("_selector_legal_uids") else []
		for u in neb_legal:
			acts.append({"kind": "item", "uid": int(u), "card": _card_of(int(u)), "why": "nebula"})
		return acts
	if not main.pending_chaos.is_empty():
		if main._hotbar_click_ok():
			for u in _useful_item_uids():
				acts.append({"kind": "item", "uid": int(u), "card": _card_of(int(u)), "why": "chaos"})
		return acts
	if _take_open():
		acts.append({"kind": "take"})
	if main._hotbar_click_ok():
		for u in _useful_item_uids():
			acts.append({"kind": "item", "uid": int(u), "card": _card_of(int(u))})
	for d in [1, -1]:
		if _move_open(d):
			acts.append({"kind": "move", "dir": d})
	if allow_undo and not acts.is_empty() and main.btn_undo != null and main.btn_undo.visible:
		## Idle Undo stays rare (1/15). Mid-anim Undo is handled in _run_seed.
		if rng.randi_range(1, 15) == 1:
			return [{"kind": "undo"}]
	return acts


func _do(a: Dictionary) -> void:
	match str(a.kind):
		"spin":
			await main._on_spin()
		"take":
			await main._on_done()
		"item":
			await main._use_item(int(a.uid))
		"choose":
			await main._choose_option(a.opt)
		"slice":
			await main._on_slice_clicked(int(a.i))
		"move":
			await main._try_move(int(a.dir))
		"undo":
			await main._on_undo()


func _card_of(uid: int) -> String:
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and int(it.get("uid", -1)) == uid:
			return str(it.get("card_id", ""))
	return "?"


func _snapshot() -> Dictionary:
	if main == null or not is_instance_valid(main):
		return {}
	var wv: Node = main.wheel_view
	var face := ""
	var fi: int = int(main.facing_index)
	if fi >= 0 and fi < main.wheel.size():
		face = "%s hp=%s" % [str(main.wheel[fi].get("card_id", "")), str(main.wheel[fi].get("hp", 0))]
	return {
		"phase": str(main.phase),
		"face": face,
		"hp": int(main.hp),
		"walker_busy": bool(main._walker_busy),
		"wheel_view_busy": bool(wv.busy) if wv != null else null,
		"item_hold": bool(main._item_hold),
		"undo_busy": bool(main._undo_busy),
		"spin_inflight": bool(main._spin_inflight),
		"item_resolve_depth": int(main._item_resolve_depth),
		"beggar_hold": bool(main._beggar_hold),
		"beggar_intro_running": bool(main._beggar_intro_running),
		"flushing_holes": bool(main._flushing_holes),
		"clear_resolving": bool(main._clear_resolving),
		"pending_feed": str(main.pending_feed.get("kind", "")) if not main.pending_feed.is_empty() else "",
		"pending_choice": not main.pending_choice.is_empty(),
		"pending_mark": str(main.pending_mark.get("kind", "")) if not main.pending_mark.is_empty() else "",
		"pending_chaos": not main.pending_chaos.is_empty(),
		"pending_item": not main.pending_item.is_empty(),
		"btn_done_disabled": main.btn_done.disabled if main.btn_done != null else null,
		"btn_spin_disabled": main.btn_spin.disabled if main.btn_spin != null else null,
		"hotbar_click_ok": bool(main._hotbar_click_ok()),
		"tree_paused": paused,
		"time_scale": Engine.time_scale,
		"slash_draining": bool(main.ability_slash.is_draining()) if main.ability_slash != null and main.ability_slash.has_method("is_draining") else null,
		"seats": main.wheel.map(func(m): return "%s:%s" % [str(m.get("card_id", "")), str(m.get("hp", 0))] if typeof(m) == TYPE_DICTIONARY else "?"),
		"hand": main.hotbar.map(func(it): return "%s%s" % [str(it.get("card_id", "")), "(spent)" if bool(it.get("spent", false)) else ""] if typeof(it) == TYPE_DICTIONARY else "?"),
	}


func _res(result: String, actions: int, end: String, longest: float, reason: String, setup: Dictionary) -> Dictionary:
	var detail := setup.duplicate()
	if result != "ok":
		detail["state"] = _snapshot()
		detail["last_inputs"] = _trail.map(func(a): return _brief(a))
		detail["reason"] = reason
	return {"result": result, "actions": actions, "end": end, "longest_block": longest, "reason": reason, "detail": detail}


func _brief(a: Dictionary) -> String:
	match str(a.kind):
		"item":
			return "item:%s%s" % [str(a.get("card", "?")), (" (" + str(a.why) + ")") if a.has("why") else ""]
		"choose":
			return "choose:%s" % str(a.get("id", ""))
		"slice":
			return "slice:%d (%s)" % [int(a.i), str(a.get("mark", ""))]
		"move":
			return "move:%d" % int(a.dir)
	return str(a.kind)


func _pick(pool: Array, n: int) -> Array:
	var bag := pool.duplicate()
	var out: Array = []
	while out.size() < n and not bag.is_empty():
		out.append(bag.pop_at(rng.randi_range(0, bag.size() - 1)))
	return out


func _env_int(key: String, fallback: int) -> int:
	var v := OS.get_environment(key)
	return int(v) if v.is_valid_int() else fallback


var _hb_ms: int = 0


func _heartbeat() -> void:
	var now := Time.get_ticks_msec()
	if now - _hb_ms >= 5000:
		_hb_ms = now
		print("FUZZ_HB t=%d" % (now / 1000))
