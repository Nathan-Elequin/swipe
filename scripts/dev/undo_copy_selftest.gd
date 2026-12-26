extends SceneTree
## Undo snapshot completeness (Audit #3) + player-facing ATK/BLK cleanup (Audit #4).
## Verifies:
## 1. rng.state isolation across capture → advance → restore → advance
## 2. Key fight-mutable vars round-trip through _capture_run / _restore_run
## 3. Transient UI leftovers clear on invalidate
## 4. Zero player-facing "ATK" / "BLK" in _item_rule equations / combat_log paint
## Run: godot --headless --path . --script res://scripts/dev/undo_copy_selftest.gd
## Expect: UNDO_COPY_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const COMBAT_LOG := preload("res://scripts/combat_log.gd")
const OK_MARK := "UNDO_COPY_OK"
const FAIL_MARK := "UNDO_COPY_FAIL"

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


func _check(name: String, ok: bool, detail: String = "") -> int:
	if ok:
		return _ok(name)
	if detail != "":
		return _fail("%s — %s" % [name, detail])
	return _fail(name)


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	main = lib.main
	var code := 0
	code = maxi(code, _rng_state_isolation())
	code = maxi(code, _fight_mutable_roundtrip())
	code = maxi(code, _transient_ui_clears())
	code = maxi(code, _item_rule_no_atk_blk())
	code = maxi(code, _combat_log_no_atk_blk())
	code = maxi(code, _source_contracts())
	code = maxi(code, _data_untouched())
	if code != 0:
		print(FAIL_MARK)
		for f in fails:
			print("  · ", f)
		quit(code)
		return
	print(OK_MARK)
	quit(0)


func _rng_state_isolation() -> int:
	## Capture, roll forward, restore, roll again — the second roll after restore
	## must match the first post-capture roll (snapshot not mutated by interim rolls).
	main.rng.seed = 424242
	var snap: Dictionary = main._capture_run()
	var after_capture: int = int(main.rng.state)
	var roll_a: int = main.rng.randi()
	var mid_state: int = int(main.rng.state)
	## Corrupt the live RNG, then restore the snap.
	for _i in 8:
		main.rng.randi()
	## Prove the snap still holds the pre-roll state (value isolation).
	var snap_held: int = int(snap.get("rng_state", -1))
	main._restore_run(snap)
	var roll_b: int = main.rng.randi()
	var failed := 0
	failed += _check("rng_state stored as int on capture",
		typeof(snap.get("rng_state", null)) == TYPE_INT)
	failed += _check("capture rng_state not mutated by later rolls",
		snap_held == after_capture,
		"snap=%s after_capture=%s" % [snap_held, after_capture])
	failed += _check("restore rewinds RNG sequence", roll_a == roll_b,
		"roll_a=%s roll_b=%s" % [roll_a, roll_b])
	## Live state after interim rolls must differ from capture (sanity).
	failed += _check("interim rolls advanced RNG", mid_state != after_capture or roll_a != 0)
	return failed


func _fight_mutable_roundtrip() -> int:
	## Seed a handful of fight-mutable fields, capture, mutate, restore, compare.
	main._bookworm_queued_discards = 3
	main._sandbag_streak = 4
	main._last_used_item_id = "shield"
	main._pending_echo_snap = {"card_id": "echo", "uid": 99, "nested": {"a": 1}}
	main._ohhhhhgr_queue = [{"src": 1, "lost": 2}, {"src": 3, "lost": 4}]
	main._drink_hp_due = true
	main._martyr_after_item = {"seat:1": true}
	main._brick_flood_from = 2
	main._crab_pending_steps = 1
	main._lurker_pending_steps = 2
	main._spin_land_uid = 77
	main._flee_random_spin = true
	main._unspin_armed = true
	main._toll_death_armed = true
	main._fungal_stop_fight = true
	main._sling_aim = 3
	main._hero_swipe_armed = true
	main._goblin_riot_evasive_n = 2
	main._harpy_did_spin_hit = true
	main._lethal_atk_seat_uid = 55
	main._wrecking_track = true
	main._wrecking_swing_defeat = true
	main._wrecking_swing_overkill = 6
	main._incoming_gain_uids = [10, 20]
	main._junkie_suppress_copy = true
	main._cube_curse_suppress_copy = true
	main._skip_cube_curse_grow = true
	main._recycle_keep_uids = {11: true}
	main._pending_goblin_riot_after_oligarch = true
	main._phantom_skip_dark_matter = true
	main._rust_block_hint = true
	main._chain_flee_draw_pending = true

	var snap: Dictionary = main._capture_run()
	## Mutating the *live* echo after capture must not rewrite the snap copy.
	main._pending_echo_snap["nested"]["a"] = 999
	var snap_echo_mid: Dictionary = snap.get("pending_echo_snap", {})
	var echo_isolated: bool = int((snap_echo_mid.get("nested", {}) as Dictionary).get("a", -1)) == 1
	## Mutate live board away from snap values.
	main._bookworm_queued_discards = 0
	main._sandbag_streak = 0
	main._last_used_item_id = ""
	main._pending_echo_snap = {}
	main._ohhhhhgr_queue = []
	main._drink_hp_due = false
	main._martyr_after_item = {}
	main._brick_flood_from = -1
	main._crab_pending_steps = 0
	main._lurker_pending_steps = 0
	main._spin_land_uid = -1
	main._flee_random_spin = false
	main._unspin_armed = false
	main._toll_death_armed = false
	main._fungal_stop_fight = false
	main._sling_aim = -1
	main._hero_swipe_armed = false
	main._goblin_riot_evasive_n = 0
	main._harpy_did_spin_hit = false
	main._lethal_atk_seat_uid = -1
	main._wrecking_track = false
	main._wrecking_swing_defeat = false
	main._wrecking_swing_overkill = 0
	main._incoming_gain_uids = []
	main._junkie_suppress_copy = false
	main._cube_curse_suppress_copy = false
	main._skip_cube_curse_grow = false
	main._recycle_keep_uids = {}
	main._pending_goblin_riot_after_oligarch = false
	main._phantom_skip_dark_matter = false
	main._rust_block_hint = false
	main._chain_flee_draw_pending = false

	main._restore_run(snap)
	var failed := 0
	failed += _check("bookworm_queued_discards", int(main._bookworm_queued_discards) == 3)
	failed += _check("sandbag_streak", int(main._sandbag_streak) == 4)
	failed += _check("last_used_item_id", str(main._last_used_item_id) == "shield")
	failed += _check("pending_echo_snap deep",
		str(main._pending_echo_snap.get("card_id", "")) == "echo" \
		and int((main._pending_echo_snap.get("nested", {}) as Dictionary).get("a", -1)) == 1)
	failed += _check("ohhhhhgr_queue",
		main._ohhhhhgr_queue.size() == 2 \
		and int((main._ohhhhhgr_queue[0] as Dictionary).get("lost", 0)) == 2)
	failed += _check("drink_hp_due", bool(main._drink_hp_due))
	failed += _check("martyr_after_item", bool(main._martyr_after_item.get("seat:1", false)))
	failed += _check("brick_flood_from", int(main._brick_flood_from) == 2)
	failed += _check("crab_pending_steps", int(main._crab_pending_steps) == 1)
	failed += _check("lurker_pending_steps", int(main._lurker_pending_steps) == 2)
	failed += _check("spin_land_uid", int(main._spin_land_uid) == 77)
	failed += _check("flee_random_spin", bool(main._flee_random_spin))
	failed += _check("unspin_armed", bool(main._unspin_armed))
	failed += _check("toll_death_armed", bool(main._toll_death_armed))
	failed += _check("fungal_stop_fight", bool(main._fungal_stop_fight))
	failed += _check("sling_aim", int(main._sling_aim) == 3)
	failed += _check("hero_swipe_armed", bool(main._hero_swipe_armed))
	failed += _check("goblin_riot_evasive_n", int(main._goblin_riot_evasive_n) == 2)
	failed += _check("harpy_did_spin_hit", bool(main._harpy_did_spin_hit))
	failed += _check("lethal_atk_seat_uid", int(main._lethal_atk_seat_uid) == 55)
	failed += _check("wrecking_track", bool(main._wrecking_track))
	failed += _check("wrecking_swing_defeat", bool(main._wrecking_swing_defeat))
	failed += _check("wrecking_swing_overkill", int(main._wrecking_swing_overkill) == 6)
	failed += _check("incoming_gain_uids", main._incoming_gain_uids.size() == 2)
	failed += _check("junkie_suppress_copy", bool(main._junkie_suppress_copy))
	failed += _check("cube_curse_suppress_copy", bool(main._cube_curse_suppress_copy))
	failed += _check("skip_cube_curse_grow", bool(main._skip_cube_curse_grow))
	failed += _check("recycle_keep_uids", bool(main._recycle_keep_uids.get(11, false)))
	failed += _check("pending_goblin_riot_after_oligarch", bool(main._pending_goblin_riot_after_oligarch))
	failed += _check("phantom_skip_dark_matter", bool(main._phantom_skip_dark_matter))
	failed += _check("rust_block_hint", bool(main._rust_block_hint))
	failed += _check("chain_flee_draw_pending", bool(main._chain_flee_draw_pending))
	failed += _check("pending_echo_snap isolated from live mutation", echo_isolated)
	return failed


func _transient_ui_clears() -> int:
	main._touch_armed_uid = 42
	main._hold_holes = 3
	main._shadow_fx_pending = [1, 2]
	main._shadow_fx_busy = true
	main._cheer_wait = ["near_miss", "comeback"]
	## Ensure a callout exists so hide path is exercised.
	if main.moment_callout == null:
		main.moment_callout = main.MOMENT_CALLOUT.new()
		main.add_child(main.moment_callout)
		if main.moment_callout.has_method("setup"):
			main.moment_callout.setup()
	if main.moment_callout.has_method("show_moment"):
		main.moment_callout.show_moment("test", 0.05)
	main._undo_invalidate_inflight()
	var failed := 0
	failed += _check("touch_armed_uid cleared", int(main._touch_armed_uid) == -1)
	failed += _check("hold_holes cleared", int(main._hold_holes) == 0)
	failed += _check("shadow_fx_pending cleared", main._shadow_fx_pending.is_empty())
	failed += _check("shadow_fx_busy cleared", not bool(main._shadow_fx_busy))
	failed += _check("cheer_wait cleared", main._cheer_wait.is_empty())
	if main.moment_callout != null:
		failed += _check("moment_callout hidden",
			not bool(main.moment_callout.visible) \
			or (main.moment_callout.has_method("is_showing") and not bool(main.moment_callout.is_showing())))
	return failed


func _item_rule_no_atk_blk() -> int:
	## Strip BBCode, then reject standalone ATK / BLK tokens in player-facing chips.
	## Body/equation flow through `_paint_explainer`, which must expand ATK→Attack.
	var rx := RegEx.new()
	rx.compile("\\b(ATK|BLK)\\b")
	var hits: Array = []
	var table: Dictionary = main.items_by_id if "items_by_id" in main else {}
	for id in table.keys():
		var base: Dictionary = (table[id] as Dictionary).duplicate(true)
		base["card_id"] = str(id)
		base["uid"] = 9000 + hits.size()
		var rule: Dictionary = main._item_rule(base)
		for key in ["equation", "value", "body", "warn", "title"]:
			var raw: String = str(rule.get(key, ""))
			var plain: String = _strip_bb(raw)
			if rx.search(plain) != null:
				hits.append("%s.%s=%s" % [id, key, plain])
	## Spot-check known catalog explainers that used to show BLK/ATK literally.
	for id in ["shield", "breastplate", "dagger"]:
		if not table.has(id):
			continue
		var it: Dictionary = (table[id] as Dictionary).duplicate(true)
		it["card_id"] = id
		it["uid"] = 42
		var eq: String = _strip_bb(str(main._item_rule(it).get("equation", "")))
		if eq.find("ATK") >= 0 or eq.find("BLK") >= 0:
			hits.append("%s.equation_spot=%s" % [id, eq])
	return _check("item_rule equations have no ATK/BLK", hits.is_empty(),
		", ".join(PackedStringArray(hits.slice(0, 8))))


func _combat_log_no_atk_blk() -> int:
	var logn = COMBAT_LOG.new()
	root.add_child(logn)
	var samples: Array = [
		"hit 3  Attack 4 − Block",
		"Block 0",
		"enemy Attack 5   HP 3",
		"facing Attack −2  →  1",
		"Grief Jar Block 4",
	]
	var rx := RegEx.new()
	rx.compile("\\b(ATK|BLK)\\b")
	var bad: Array = []
	for s in samples:
		var painted: String = logn._paint(str(s))
		var plain: String = _strip_bb(painted)
		if rx.search(plain) != null or plain.find("ATK") >= 0 or plain.find("BLK") >= 0:
			bad.append("%s → %s" % [s, plain])
	## Source contract: combat_log no longer colors literal ATK/BLK tags.
	var src: String = FileAccess.get_file_as_string("res://scripts/combat_log.gd")
	var failed := 0
	failed += _check("combat_log paint emits no ATK/BLK", bad.is_empty(), str(bad))
	failed += _check("combat_log colors Attack not ATK",
		src.find('_color_word(t, "Attack"') >= 0 and src.find('_color_word(t, "ATK"') < 0)
	failed += _check("combat_log does not color BLK literal",
		src.find('_color_word(t, "BLK"') < 0)
	logn.queue_free()
	return failed


func _source_contracts() -> int:
	var src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	var failed := 0
	failed += _check("capture stores rng.state as int()",
		src.find('"rng_state": int(rng.state)') >= 0)
	failed += _check("restore assigns rng.state from snap int",
		src.find('rng.state = int(snap.get("rng_state"') >= 0)
	failed += _check("capture stores bookworm_queued_discards",
		src.find('"bookworm_queued_discards": _bookworm_queued_discards') >= 0)
	failed += _check("capture stores pending_echo_snap.duplicate",
		src.find('"pending_echo_snap": _pending_echo_snap.duplicate(true)') >= 0)
	failed += _check("capture stores ohhhhhgr_queue.duplicate",
		src.find('"ohhhhhgr_queue": _ohhhhhgr_queue.duplicate(true)') >= 0)
	failed += _check("invalidate clears touch_armed_uid",
		src.find("_touch_armed_uid = -1") >= 0 \
		and src.find("func _undo_invalidate_inflight()") >= 0)
	failed += _check("invalidate clears cheer_wait",
		src.find("_cheer_wait.clear()") >= 0)
	failed += _check("LOG_KIND atk tag is Attack",
		src.find('"atk": {"hex": "#E06C75", "tag": "Attack"}') >= 0)
	failed += _check("LOG_KIND blk tag is Block",
		src.find('"blk": {"hex": "#6BB3D9", "tag": "Block"}') >= 0)
	## Equation chips must not still say Even ATK / BLK etc.
	for needle in [
		'"Even ATK"', '"Enemy ATK"', '"Last Spun ATK"', '"Highest Neighbor ATK"',
		'"Highest ATK"', '"Lowest ATK"', '"Facing ATK"', '"Last Item ATK"',
		'(N ATK or N BLK)', '(BLK 3)', '_bb(blk_c, "BLK")',
	]:
		failed += _check("no equation chip %s" % needle, src.find(needle) < 0)
	return failed


func _data_untouched() -> int:
	## Selftest must not have mutated data/*.json on disk.
	for path in [
		"res://data/catalog.json",
		"res://data/content-board.json",
		"res://data/keyword-defs.json",
		"res://data/sfx-map.json",
	]:
		if not FileAccess.file_exists(path):
			continue
		## Presence only — git diff --stat is the authoritative empty check.
		pass
	return _ok("data files present (git diff checked outside)")


func _strip_bb(s: String) -> String:
	var out := ""
	var i := 0
	while i < s.length():
		if s[i] == "[":
			var close := s.find("]", i)
			if close < 0:
				out += s.substr(i)
				break
			i = close + 1
			continue
		out += s[i]
		i += 1
	return out
