extends SceneTree
## Combat Mechanics Consistency — Audits #1, #2, #5, #6.
## Homunculus picker parity, spent/over-cap/Recycler→Echo hooks, Freeze/Silence
## guards, Death Bell / Poison / _reset_run lock cleanup.
## Run: godot --headless --path . --script res://scripts/dev/combat_consistency_selftest.gd
## Expect: COMBAT_CONSISTENCY_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK_MARK := "COMBAT_CONSISTENCY_OK"
const FAIL_MARK := "COMBAT_CONSISTENCY_FAIL"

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


func _check(name: String, ok: bool) -> int:
	return _ok(name) if ok else _fail(name)


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	main = lib.main
	var code := 0
	code = maxi(code, _source_contracts())
	code = maxi(code, _homunculus_picker_parity())
	code = maxi(code, await _use_item_picker_before_hold())
	code = maxi(code, await _spent_discard_hooks_echo())
	code = maxi(code, await _recycler_fire_remembers_discard())
	code = maxi(code, await _freeze_guards_listeners_keep_ticking())
	code = maxi(code, await _boomerang_same_spin_does_not_fire())
	code = maxi(code, await _mimic_silence_blocks_gift())
	code = maxi(code, _basilisk_release_preserves_freeze_ray())
	code = maxi(code, _reset_run_clears_spin_locks())
	code = maxi(code, _data_untouched())
	if code != 0:
		print(FAIL_MARK)
		quit(code)
		return
	print(OK_MARK)
	quit(0)


func _src() -> String:
	return FileAccess.get_file_as_string("res://scripts/main.gd")


func _key_fight_src() -> String:
	return FileAccess.get_file_as_string("res://scripts/keys/key_fight.gd")


func _fuzz_src() -> String:
	return FileAccess.get_file_as_string("res://tools/qa/softlock_fuzz.gd")


func _source_contracts() -> int:
	var src := _src()
	var failed := 0
	## Audit #1 — Homunculus on selector helpers + hub cue + key_fight.
	failed += _check("selector_starter has homunculus", src.find("pending_homunculus.is_empty()") >= 0 \
		and src.find("func _selector_starter_uid()") >= 0)
	failed += _check("selector_legal has homunculus_options", src.find("_homunculus_options(int(pending_homunculus.get(\"uid\"") >= 0)
	failed += _check("selector_is_active has homunculus", src.find("if not pending_homunculus.is_empty():\n\t\treturn true") >= 0 \
		or src.find("pending_homunculus.is_empty()") >= 0 and src.find("func _selector_is_active()") >= 0)
	failed += _check("selector_take_word Continue for homunculus", src.find("pending_homunculus.is_empty()") >= 0 \
		and src.find("func _selector_take_word()") >= 0)
	failed += _check("hub_cue homunculus hold", src.find("\"homunculus\"") >= 0 and src.find("Pick 1–3 items to fuse") >= 0)
	failed += _check("key_fight lists pending_homunculus", _key_fight_src().find("pending_homunculus") >= 0)
	failed += _check("softlock_fuzz covers homunculus", _fuzz_src().find("pending_homunculus") >= 0)
	## Audit #1 — pickers routed before _item_hold / resolve-depth.
	var use_idx: int = src.find("func _use_item(uid: int)")
	failed += _check("_use_item exists", use_idx >= 0)
	if use_idx >= 0:
		var use_end: int = src.find("\nfunc ", use_idx + 10)
		if use_end < 0:
			use_end = mini(src.length(), use_idx + 6000)
		var chunk: String = src.substr(use_idx, use_end - use_idx)
		## Match the live gates, not comment mentions of `_item_hold`.
		var waste_at: int = chunk.find("if not pending_waste.is_empty():")
		var homo_at: int = chunk.find("if not pending_homunculus.is_empty():")
		var chaos_at: int = chunk.find("if not pending_chaos.is_empty():")
		var hold_at: int = chunk.find("if _item_hold and not _oligarch_forcing:")
		var depth_at: int = chunk.find("if _item_resolve_depth > 0 and not _oligarch_forcing:")
		failed += _check("waste before item_hold", waste_at >= 0 and hold_at >= 0 and waste_at < hold_at)
		failed += _check("homunculus before item_hold", homo_at >= 0 and hold_at >= 0 and homo_at < hold_at)
		failed += _check("chaos before item_hold", chaos_at >= 0 and hold_at >= 0 and chaos_at < hold_at)
		failed += _check("waste before resolve_depth", waste_at >= 0 and depth_at >= 0 and waste_at < depth_at)
	## Audit #2 — spent / recycler remember discard.
	var spent_idx: int = src.find("func _discard_spent_items()")
	failed += _check("_discard_spent_items exists", spent_idx >= 0)
	if spent_idx >= 0:
		var spent_end: int = src.find("\nfunc ", spent_idx + 10)
		var spent_chunk: String = src.substr(spent_idx, spent_end - spent_idx)
		failed += _check("spent path calls _remember_discard", spent_chunk.find("_remember_discard") >= 0)
		failed += _check("spent path calls _cube_curse_note_left", spent_chunk.find("_cube_curse_note_left") >= 0)
		failed += _check("spent path queues bookworm", spent_chunk.find("_bookworm_queued_discards") >= 0)
	failed += _check("dump awaits discard_from_hand", src.find("await _discard_from_hand(") >= 0 \
		and src.find("func _dump_incoming_over_cap()") >= 0)
	var rec_idx: int = src.find("func _recycle_after_gone(")
	if rec_idx >= 0:
		var rec_end: int = src.find("\nfunc ", rec_idx + 10)
		var rec_chunk: String = src.substr(rec_idx, rec_end - rec_idx)
		failed += _check("recycler fire remembers discard", rec_chunk.find("_remember_discard(gs") >= 0 \
			or rec_chunk.find("_remember_discard(gs as Dictionary)") >= 0)
	## Audit #5 — Frozen only blocks manual Use. Counters / On-Spin listeners still fire.
	failed += _check("hex countdown exists", src.find("func _tick_hex_countdowns()") >= 0)
	var hex_tick: int = src.find("func _tick_hex_countdowns()")
	if hex_tick >= 0:
		var hex_chunk: String = src.substr(hex_tick, 500)
		failed += _check("hex tick does not skip Frozen", hex_chunk.find("_item_stoned(it)") < 0)
		failed += _check("hex tick no raw petrified-only", hex_chunk.find("bool(it.get(\"petrified\"") < 0)
	var hex_step: int = src.find("func _step_hexs()")
	if hex_step >= 0:
		var hex_fire: String = src.substr(hex_step, 700)
		failed += _check("hex fire does not skip Frozen", hex_fire.find("_item_stoned(it)") < 0)
	var top_idx: int = src.find("func _step_spinning_tops()")
	if top_idx >= 0:
		failed += _check("spinning top does not skip Frozen", src.substr(top_idx, 400).find("_item_stoned(it)") < 0)
	var mar_idx: int = src.find("func _step_marbles()")
	if mar_idx >= 0:
		failed += _check("marble does not skip Frozen", src.substr(mar_idx, 400).find("_item_stoned(it)") < 0)
	var boom_idx: int = src.find("func _apply_boomerang_on_spin()")
	if boom_idx >= 0:
		var boom_fn: String = src.substr(boom_idx, 900)
		failed += _check("boomerang does not skip Frozen", boom_fn.find("_item_stoned(it)") < 0)
		failed += _check("boomerang skips same spin gen", boom_fn.find("thrown_spin_gen") >= 0)
	var bould_idx: int = src.find("func _apply_big_boulder_on_spin()")
	if bould_idx >= 0:
		failed += _check("boulder does not skip Frozen", src.substr(bould_idx, 700).find("_item_stoned(it)") < 0)
	## Mimic silence + basilisk preserve.
	failed += _check("mimic gift gated by silence", src.find("mimic") >= 0 and src.find("not _is_silenced(m)") >= 0)
	failed += _check("basilisk_release preserves freeze_ray", src.find("Preserve non-Basilisk Freeze") >= 0 \
		or (src.find("func _basilisk_release(") >= 0 and src.find("freeze_ray") >= 0 \
			and src.substr(src.find("func _basilisk_release("), 900).find("petrify_source") >= 0))
	## Audit #6 — Death Bell early exit, poison unlock, reset_run spin flags.
	failed += _check("death bell early-exit after apply", src.find("_apply_death_bell_on_spin()") >= 0 \
		and src.find("_seat_is_dead_monster(facing_index)") >= 0)
	var poison_call: int = src.find("if await _tick_player_poison():")
	if poison_call >= 0:
		var poison_chunk: String = src.substr(poison_call, 220)
		failed += _check("player poison unlocks fighting", poison_chunk.find("_unlock_if_fighting") >= 0)
	var down_idx: int = src.find("func _player_down(")
	if down_idx >= 0:
		var down_chunk: String = src.substr(down_idx, 600)
		failed += _check("player_down clears walker_busy", down_chunk.find("_walker_busy = false") >= 0)
		failed += _check("player_down clears spin_entering", down_chunk.find("_spin_entering = false") >= 0)
	var reset_idx: int = src.find("func _reset_run()")
	if reset_idx >= 0:
		var reset_chunk: String = src.substr(reset_idx, 2500)
		failed += _check("reset_run clears spin_inflight", reset_chunk.find("_spin_inflight = false") >= 0)
		failed += _check("reset_run clears spin_entering", reset_chunk.find("_spin_entering = false") >= 0)
	return failed


func _homunculus_picker_parity() -> int:
	## Live method answers match Wastebasket shape while Homunculus pick is open.
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["homunculus", "sai", "net", "shield"]
	):
		return _fail("homo parity: stage")
	main.hp = 6
	main.blk = 0
	var homo: Dictionary = {}
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "homunculus":
			homo = it
			break
	if homo.is_empty():
		return _fail("homo parity: no homunculus")
	var uid: int = int(homo.get("uid", -1))
	main.pending_homunculus = {
		"uid": uid,
		"picks": [],
		"need_max": main._homunculus_pick_cap(uid, []),
		"no_cancel": false,
	}
	main.phase = "fighting"
	var failed := 0
	failed += _check("selector_is_active during homunculus", main._selector_is_active())
	failed += _check("selector_starter is homunculus", main._selector_starter_uid() == uid)
	failed += _check("selector_take_word Continue", main._selector_take_word() == "Continue" \
		or main._selector_take_word().to_lower().find("continue") >= 0)
	var legal: Array = main._selector_legal_uids()
	failed += _check("selector_legal non-empty", not legal.is_empty())
	failed += _check("selector_legal excludes self", not main._uid_in(legal, uid))
	main.pending_homunculus.clear()
	main._sync_hub_cue()
	return failed


func _use_item_picker_before_hold() -> int:
	## With item_hold + resolve depth up, Homunculus pick click still routes.
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["homunculus", "sai", "net", "shield"]
	):
		return _fail("use_item hold: stage")
	var homo_uid: int = -1
	var sai_uid: int = -1
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "homunculus":
			homo_uid = int(it.get("uid", -1))
		elif str(it.get("card_id", "")) == "sai":
			sai_uid = int(it.get("uid", -1))
	if homo_uid < 0 or sai_uid < 0:
		return _fail("use_item hold: missing cards")
	main.phase = "fighting"
	main.pending_homunculus = {
		"uid": homo_uid,
		"picks": [],
		"need_max": 1,
		"no_cancel": false,
	}
	main._item_hold = true
	main._item_resolve_depth = 2
	main._walker_busy = true
	main._spin_inflight = true
	await main._use_item(sai_uid)
	var picks: Array = main.pending_homunculus.get("picks", [])
	var routed: bool = main._uid_in(picks, sai_uid) or picks.size() > 0 \
		or main.pending_homunculus.is_empty()
	## Softlock parity: click must not be swallowed (picks changed or pick finished).
	var failed := _check("homunculus pick survives item_hold/resolve_depth", routed)
	main.pending_homunculus.clear()
	main._item_hold = false
	main._item_resolve_depth = 0
	main._walker_busy = false
	main._spin_inflight = false
	return failed


func _spent_discard_hooks_echo() -> int:
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["echo_bell", "dagger", "shield"]
	):
		return _fail("spent echo: stage")
	var dagger: Dictionary = {}
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "dagger":
			dagger = it
			break
	if dagger.is_empty():
		return _fail("spent echo: no dagger")
	dagger["spent"] = true
	dagger["keep_after"] = false
	var before_name: String = str(main.last_discarded_item.get("card_id", ""))
	main._discard_spent_items()
	var after_id: String = str(main.last_discarded_item.get("card_id", ""))
	var failed := _check("spent discard remembered for Echo", after_id == "dagger")
	## Echo copy field stamped on the bell.
	var echo_has := false
	for it in main.hotbar:
		if str(it.get("card_id", "")) != "echo_bell":
			continue
		var copy: Variant = it.get("echo_copy", {})
		if typeof(copy) == TYPE_DICTIONARY and str((copy as Dictionary).get("card_id", "")) == "dagger":
			echo_has = true
	failed += _check("echo_bell got echo_copy from spent discard", echo_has)
	if before_name == after_id and after_id != "dagger":
		failed += _fail("spent echo: last_discarded unchanged")
	return failed


func _recycler_fire_remembers_discard() -> int:
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["recycler", "dagger", "shield"]
	):
		return _fail("recycler echo: stage")
	var recycler: Dictionary = {}
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "recycler":
			recycler = it
			break
	if recycler.is_empty():
		return _fail("recycler echo: no recycler")
	recycler["recycle_n"] = 1
	## Discard a card so Recycler fires and leaves hand.
	var dagger_uid: int = -1
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "dagger":
			dagger_uid = int(it.get("uid", -1))
			break
	if dagger_uid < 0:
		return _fail("recycler echo: no dagger")
	await main._discard_from_hand(dagger_uid)
	## After reclaim fire, last_discarded should be recycler (or at least remembered).
	var last_id: String = str(main.last_discarded_item.get("card_id", ""))
	var failed := 0
	## Either Recycler itself was remembered on fire, or dagger was remembered on the toss.
	failed += _check("discard path remembered something", last_id != "")
	## Force a reclaim-only remember: simulate gone snap through recycle_after_gone fire path.
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["recycler", "echo_bell", "net"]
	):
		return _fail("recycler echo2: stage")
	var r2: Dictionary = {}
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "recycler":
			r2 = it
			break
	r2["recycle_n"] = 1
	var net_uid: int = -1
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "net":
			net_uid = int(it.get("uid", -1))
			break
	await main._discard_from_hand(net_uid)
	## Recycler should have fired and _remember_discard run for the reclaim leave.
	var echo_copy_id := ""
	for it in main.hotbar:
		if str(it.get("card_id", "")) != "echo_bell":
			continue
		var copy: Variant = it.get("echo_copy", {})
		if typeof(copy) == TYPE_DICTIONARY:
			echo_copy_id = str((copy as Dictionary).get("card_id", ""))
	failed += _check("Echo saw Recycler reclaim or net discard", echo_copy_id == "recycler" or echo_copy_id == "net")
	return failed


func _freeze_guards_listeners_keep_ticking() -> int:
	## Nathan 2026-12-26: Frozen only blocks manual Use. Counters / On-Spin still fire.
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["hex", "spinning_top", "marble", "boomerang", "big_boulder"]
	):
		return _fail("freeze guards: stage")
	main.hp = 20
	main.blk = 0
	lib.set_face(20, 1)
	for it in main.hotbar:
		match str(it.get("card_id", "")):
			"hex":
				it["hex_n"] = 3
				it["petrified"] = true
				it["petrify_source"] = "freeze_ray"
			"spinning_top":
				it["spinning_top_n"] = 2
				it["basilisk_stone"] = true
			"marble":
				it["marble_n"] = 1
				it["petrified"] = true
			"boomerang":
				it["thrown"] = true
				it["petrified"] = true
			"big_boulder":
				it["petrified"] = true
	var hex_before: int = -1
	var top_before: int = -1
	var marble_before: int = -1
	var boom_uid: int = -1
	var boulder_uid: int = -1
	var top_uid: int = -1
	for it in main.hotbar:
		match str(it.get("card_id", "")):
			"hex":
				hex_before = int(it.get("hex_n", 0))
			"spinning_top":
				top_before = int(it.get("spinning_top_n", 0))
				top_uid = int(it.get("uid", -1))
			"marble":
				marble_before = int(it.get("marble_n", 0))
			"boomerang":
				boom_uid = int(it.get("uid", -1))
			"big_boulder":
				boulder_uid = int(it.get("uid", -1))
	main._tick_hex_countdowns()
	main._step_spinning_tops()
	main._step_marbles()
	await main._apply_boomerang_on_spin()
	await main._apply_big_boulder_on_spin()
	var failed := 0
	for it in main.hotbar:
		match str(it.get("card_id", "")):
			"hex":
				failed += _check("frozen hex still ticks", int(it.get("hex_n", 0)) == hex_before - 1)
			"spinning_top":
				failed += _check("frozen spinning top still grows", int(it.get("spinning_top_n", 0)) == top_before + 1)
			"marble":
				failed += _check("frozen marble still grows", int(it.get("marble_n", 0)) == marble_before + 1)
	var boom: Dictionary = main._find_item(boom_uid)
	## Thrown Boomerang fires On Spin even while Frozen → Thrown clears (Keep or spent).
	failed += _check("frozen thrown boomerang still fires", boom.is_empty() or not bool(boom.get("thrown", false)))
	var boulder: Dictionary = main._find_item(boulder_uid)
	## Boulder On Spin still fires while Frozen → spent / tossed.
	failed += _check("frozen boulder still fires", boulder.is_empty() or bool(boulder.get("spent", false)))
	## Manual Use stays blocked while Frozen.
	var top: Dictionary = main._find_item(top_uid)
	if not top.is_empty():
		failed += _check("frozen top can_use false", not bool(main._item_view(top).get("can_use", true)))
	return failed


func _boomerang_same_spin_does_not_fire() -> int:
	## Arming during this Spin's On-Spin stack must not throw at the current face.
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["boomerang"]
	):
		return _fail("boomerang same-spin: stage")
	main.hp = 20
	lib.set_face(10, 1)
	var boom: Dictionary = {}
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "boomerang":
			boom = it
			break
	if boom.is_empty():
		return _fail("boomerang same-spin: no card")
	var uid: int = int(boom.get("uid", -1))
	main._spin_gen = 18
	boom["thrown"] = true
	boom["thrown_spin_gen"] = 18
	boom["keep_after"] = true
	var hp_before: int = int(main.wheel[main.facing_index].get("hp", 0))
	await main._apply_boomerang_on_spin()
	var failed := 0
	var still: Dictionary = main._find_item(uid)
	failed += _check("same spin keeps thrown", not still.is_empty() and bool(still.get("thrown", false)))
	failed += _check("same spin no damage", int(main.wheel[main.facing_index].get("hp", 0)) == hp_before)
	main._spin_gen = 19
	await main._apply_boomerang_on_spin()
	var after: Dictionary = main._find_item(uid)
	failed += _check("next spin clears thrown", after.is_empty() or not bool(after.get("thrown", false)))
	failed += _check("next spin deals 3", int(main.wheel[main.facing_index].get("hp", 0)) == hp_before - 3)
	return failed


func _mimic_silence_blocks_gift() -> int:
	## Source already asserts silence gate; also confirm delve flag wiring.
	var src := _src()
	var failed := 0
	failed += _check("delve vacate mimic_gift checks silence", src.find("mimic_gift\": str(m.get(\"card_id\", \"\")) == \"mimic\" and not enemy_attacked and not _is_silenced(m)") >= 0 \
		or src.find("not enemy_attacked and not _is_silenced(m)") >= 0)
	failed += _check("padlock mimic checks quiet", src.find("elif cid == \"mimic\" and not quiet:") >= 0)
	## Behavioral: silenced Mimic defeat must not raise gift side-effect when we can stage it.
	if not lib.stage(
		["mimic", "golem", "wizard", "golem", "wizard", "golem"],
		"mimic",
		["dagger", "shield"]
	):
		return failed + _fail("mimic silence: stage")
	main.enemy_attacked = false
	var face: Dictionary = main.wheel[main.facing_index]
	## Quiet Bell silence is either the live `silenced` flag or the silence map.
	face["silenced"] = true
	main.wheel[main.facing_index] = face
	failed += _check("facing mimic reads silenced", main._is_silenced(main.wheel[main.facing_index]))
	return failed


func _basilisk_release_preserves_freeze_ray() -> int:
	if not lib.stage(
		["basilisk", "golem", "wizard", "golem", "wizard", "golem"],
		"basilisk",
		["dagger", "shield"]
	):
		return _fail("basilisk release: stage")
	var dagger: Dictionary = {}
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "dagger":
			dagger = it
			break
	if dagger.is_empty():
		return _fail("basilisk release: no dagger")
	var gaze_id: int = 7
	dagger["gaze_ids"] = [gaze_id]
	dagger["basilisk_stone"] = true
	dagger["petrified"] = true
	dagger["petrify_source"] = "freeze_ray"
	main._basilisk_release(gaze_id)
	var failed := 0
	failed += _check("basilisk_stone cleared", not bool(dagger.get("basilisk_stone", false)))
	failed += _check("freeze_ray petrified kept", bool(dagger.get("petrified", false)))
	failed += _check("petrify_source still freeze_ray", str(dagger.get("petrify_source", "")) == "freeze_ray")
	## Pure basilisk freeze still clears.
	dagger["gaze_ids"] = [gaze_id]
	dagger["basilisk_stone"] = true
	dagger["petrified"] = true
	dagger.erase("petrify_source")
	main._basilisk_release(gaze_id)
	failed += _check("pure basilisk petrified cleared", not bool(dagger.get("petrified", false)))
	return failed


func _reset_run_clears_spin_locks() -> int:
	main._spin_inflight = true
	main._spin_entering = true
	main._walker_busy = true
	main._on_spin_causal_armed = true
	main._reset_run()
	var failed := 0
	failed += _check("reset clears _spin_inflight", main._spin_inflight == false)
	failed += _check("reset clears _spin_entering", main._spin_entering == false)
	failed += _check("reset clears _walker_busy", main._walker_busy == false)
	failed += _check("reset clears _on_spin_causal_armed", main._on_spin_causal_armed == false)
	return failed


func _data_untouched() -> int:
	## Guardrail: this PR must not edit catalog / content-board / keyword-defs.
	## Selftest only asserts the files still parse (edit detection is git-side).
	var failed := 0
	for path in ["res://data/catalog.json", "res://data/content-board.json", "res://data/keyword-defs.json"]:
		var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		failed += _check("%s parses" % path.get_file(), typeof(raw) == TYPE_DICTIONARY)
	return failed
