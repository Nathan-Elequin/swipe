extends SceneTree
## Slice 8 / SPI-14: Grandpa's Lantern (id tithe_lantern) — data, multi-mark, pool exclude.
## Run: godot --headless --path . --script res://scripts/dev/tithe_lantern_selftest.gd
## Expect: TITHE_LANTERN_OK


const BUCKET := preload("res://scripts/bucket_rules.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _catalog() or failed
	failed = _pool_guards() or failed
	failed = _unused_survives_clear() or failed
	failed = _source_locks() or failed
	failed = _oligarch_never_plays() or failed
	failed = _mark_and_resolve() or failed
	failed = _art() or failed
	if failed:
		print("TITHE_LANTERN_FAIL")
		quit(1)
	print("TITHE_LANTERN_OK")
	quit(0)


func _catalog() -> bool:
	var failed := false
	var cat: Dictionary = SHELL.read_json("res://data/catalog.json")
	var board: Dictionary = SHELL.read_json("res://data/content-board.json")
	var card: Dictionary = {}
	for it in cat.get("items", []):
		if str(it.get("id", "")) == "tithe_lantern":
			card = it
			break
	failed = _check(failed, "catalog.exists", not card.is_empty()) or failed
	failed = _check(
		failed,
		"catalog.name",
		str(card.get("name", "")) == "Grandpa's Lantern"
	) or failed
	failed = _check(
		failed,
		"catalog.ability",
		str(card.get("ability", "")) == "Defeat any three Enemies"
	) or failed
	failed = _check(
		failed,
		"catalog.explainer",
		str(card.get("explainer", "")) == "Defeat any three units on the board"
	) or failed
	failed = _check(
		failed,
		"catalog.ops",
		str((card.get("ops", {}) as Dictionary).get("kind", "")) == "tithe_lantern"
	) or failed
	failed = _check(
		failed,
		"catalog.n3",
		int((card.get("ops", {}) as Dictionary).get("n", 0)) == 3
	) or failed
	failed = _check(failed, "catalog.pool_token", float(card.get("pool", 0)) < 0.0) or failed
	var flags: Dictionary = card.get("flags", {})
	failed = _check(failed, "catalog.grant_only", bool(flags.get("grant_only", false))) or failed
	failed = _check(failed, "catalog.hide", bool(flags.get("hide", false))) or failed
	failed = _check(failed, "bucket.grant_only", BUCKET.is_grant_only(card)) or failed
	failed = _check(failed, "bucket.not_token", not BUCKET.is_token(card)) or failed
	failed = _check(failed, "bucket.skip_mill", not BUCKET.counts_for_mill(card)) or failed
	var board_ok := false
	for it2 in board.get("items", []):
		if str(it2.get("id", "")) == "tithe_lantern":
			board_ok = true
			failed = _check(
				failed,
				"board.grant_only",
				bool((it2.get("flags", {}) as Dictionary).get("grant_only", false))
			) or failed
			break
	failed = _check(failed, "board.exists", board_ok) or failed
	return failed


func _pool_guards() -> bool:
	var failed := false
	var main: Node = (load("res://scripts/main.gd") as GDScript).new()
	## Minimal runtime so _fill_pools / delve reshuffle can run.
	main.runtime = {"items": ["boot", "tithe_lantern", "net", "measuring_tape"], "monsters": []}
	main.items_by_id = {
		"boot": {"id": "boot", "pool": 1, "count": 1, "status": "live", "mode_pool": "all", "flags": {}},
		"net": {"id": "net", "pool": 1, "count": 1, "status": "live", "mode_pool": "all", "flags": {}},
		"measuring_tape": {
			"id": "measuring_tape", "pool": 2, "count": 1, "status": "live", "mode_pool": "all", "flags": {}
		},
		"tithe_lantern": {
			"id": "tithe_lantern",
			"pool": -1,
			"count": 1,
			"status": "live",
			"mode_pool": "all",
			"flags": {"grant_only": true, "hide": true},
		},
	}
	main.monsters_by_id = {}
	main._buckets_revealed = 5
	main._campaign_on = false
	main._fill_pools()
	failed = _check(failed, "fill.no_tithe", not main.item_pool.has("tithe_lantern")) or failed
	failed = _check(failed, "fill.has_boot", main.item_pool.has("boot")) or failed
	main._delve_reshuffle_items()
	failed = _check(
		failed,
		"delve.no_tithe",
		not main.item_pool.has("tithe_lantern")
	) or failed
	## Even if pool were wrongly set to 1, grant_only still blocks.
	main.items_by_id["tithe_lantern"]["pool"] = 1
	main._fill_pools()
	failed = _check(
		failed,
		"fill.grant_blocks_pool1",
		not main.item_pool.has("tithe_lantern")
	) or failed
	main.queue_free()
	return failed


func _unused_survives_clear() -> bool:
	var failed := false
	var egg: Dictionary = {
		"id": "spider_egg",
		"pool": -1,
		"count": 1,
		"status": "live",
		"mode_pool": "all",
		"flags": {"hide": true},
	}
	failed = _check(failed, "egg.still_token", BUCKET.is_token(egg)) or failed
	var main: Node = (load("res://scripts/main.gd") as GDScript).new()
	main.items_by_id = {
		"tithe_lantern": {
			"id": "tithe_lantern",
			"pool": -1,
			"count": 1,
			"status": "live",
			"mode_pool": "all",
			"flags": {"grant_only": true, "hide": true},
		},
		"spider_egg": egg,
		"boot": {"id": "boot", "pool": 1, "count": 1, "status": "live", "mode_pool": "all", "flags": {}},
	}
	main._recycle_keep_uids = {}
	main.hotbar = [
		{"uid": 1, "card_id": "tithe_lantern", "name": "Grandpa's Lantern", "spent": false, "keep_after": false},
		{"uid": 2, "card_id": "spider_egg", "name": "Spider Egg", "spent": false, "keep_after": false},
		{"uid": 3, "card_id": "boot", "name": "Boot", "spent": false, "keep_after": false},
	]
	main._drop_dungeon_tokens()
	var left: Array = []
	for raw in main.hotbar:
		if typeof(raw) == TYPE_DICTIONARY:
			left.append(str(raw.get("card_id", "")))
	failed = _check(failed, "clear.keeps_lantern", left.has("tithe_lantern")) or failed
	failed = _check(failed, "clear.keeps_boot", left.has("boot")) or failed
	failed = _check(failed, "clear.drops_egg", not left.has("spider_egg")) or failed
	## Pip purse: the Lantern costs 0, pays 0 when left, and never expires.
	var purse := preload("res://scripts/carry_purse.gd")
	var lantern := {"uid": 1, "card_id": "tithe_lantern", "pack_tier": 3}
	failed = _check(failed, "carry.lantern_free", purse.cost(lantern) == 0 and purse.leave_value(lantern) == 0) or failed
	var hand: Array = [lantern, {"uid": 2, "card_id": "boot", "pack_tier": 1}]
	for k in 3:
		var e: Dictionary = purse.enter_room(0, hand)
		failed = _check(failed, "carry.lantern_never_expires_%d" % k, not (e.expiring_uids as Array).has(1)) or failed
		failed = _check(failed, "carry.default_packs_lantern_%d" % k, purse.default_pack(int(e.purse), hand, e.expiring_uids).has(1)) or failed
		hand = purse.resolve_portal(int(e.purse), hand, purse.default_pack(int(e.purse), hand, e.expiring_uids), e.expiring_uids).kept
	main.queue_free()
	return failed


func _source_locks() -> bool:
	var failed := false
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	failed = _check(failed, "ops.tithe", src.find('"tithe_lantern": {"kind": "tithe_lantern"') >= 0) or failed
	failed = _check(failed, "fn.mark", src.find("func _apply_tithe_lantern_mark") >= 0) or failed
	failed = _check(failed, "fn.apply", src.find("func _apply_tithe_lantern(") >= 0) or failed
	failed = _check(failed, "reuse.scythe_mark", src.find('kind == "tithe_lantern"') >= 0) or failed
	failed = _check(failed, "grant_guard.fill", src.find("BucketRules.is_grant_only(card2)") >= 0) or failed
	failed = _check(failed, "drop.keeps_grant_only", src.find("if BucketRules.is_grant_only(card):") >= 0) or failed
	var play_i: int = src.find("func _oligarch_playable_uids")
	failed = _check(failed, "oligarch.playable.fn", play_i >= 0) or failed
	if play_i >= 0:
		var play_body: String = src.substr(play_i, 700)
		failed = _check(
			failed,
			"oligarch.skips.lantern",
			play_body.find('iid == "tithe_lantern"') >= 0
		) or failed
	var art := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	failed = _check(
		failed,
		"art.wired",
		art.find('"tithe_lantern": "res://assets/dungeon/items/tithe_lantern.png"') >= 0
	) or failed
	var smoke := FileAccess.get_file_as_string("res://tools/qa/run_tip_smoke.sh")
	failed = _check(
		failed,
		"tip_smoke.wired",
		smoke.find("tithe_lantern_selftest.gd") >= 0
	) or failed
	var br := FileAccess.get_file_as_string("res://scripts/bucket_rules.gd")
	failed = _check(failed, "bucket.fn", br.find("func is_grant_only") >= 0) or failed
	return failed


func _mon(id: String, hp: int, atk: int, uid: int) -> Dictionary:
	return {
		"kind": "monster",
		"card_id": id,
		"name": id,
		"hp": hp,
		"atk": atk,
		"seat_uid": uid,
	}


func _oligarch_never_plays() -> bool:
	var failed := false
	var main: Node = (load("res://scripts/main.gd") as GDScript).new()
	main.phase = "fighting"
	main.hp = 8
	main.blk = 0
	main.facing_index = 0
	main.wheel = [
		_mon("oligarch", 6, 5, 20),
		_mon("goblin", 2, 1, 21),
	]
	var lantern := {
		"uid": 77,
		"card_id": "tithe_lantern",
		"name": "Grandpa's Lantern",
		"ops": {"kind": "tithe_lantern", "n": 3},
		"spent": false,
	}
	main.hotbar = [lantern]
	var view: Dictionary = main._item_view(lantern)
	failed = _check(failed, "oligarch.lantern.player_can_use", bool(view.get("can_use", false))) or failed
	var uids: Array = main._oligarch_playable_uids()
	failed = _check(failed, "oligarch.lantern.not_playable", not uids.has(77) and uids.is_empty()) or failed
	var instant: Array = main._oligarch_instant_uids()
	failed = _check(failed, "oligarch.lantern.not_instant", not instant.has(77)) or failed
	main.queue_free()
	return failed


func _mark_and_resolve() -> bool:
	var failed := false
	var main: Node = (load("res://scripts/main.gd") as GDScript).new()
	main.phase = "fighting"
	main.hp = 8
	main.blk = 0
	main.facing_index = 0
	main.wheel = [
		_mon("a", 3, 1, 10),
		_mon("b", 4, 1, 11),
		_mon("c", 5, 1, 12),
		_mon("d", 6, 1, 13),
		{"kind": "empty", "slot": "4"},
		{"kind": "empty", "slot": "5"},
	]
	## Scythe-style markable seats (any living Defeat-able).
	failed = _check(failed, "can.a", main._can_mark(0, "tithe_lantern")) or failed
	failed = _check(failed, "can.d", main._can_mark(3, "tithe_lantern")) or failed
	failed = _check(failed, "no.empty", not main._can_mark(4, "tithe_lantern")) or failed
	var targets: Array = main._mark_targets("tithe_lantern")
	failed = _check(failed, "targets.4", targets.size() == 4) or failed
	## Multi-pick accumulates then resolves when need met.
	var it := {
		"uid": 77,
		"card_id": "tithe_lantern",
		"name": "Grandpa's Lantern",
		"ops": {"kind": "tithe_lantern", "n": 3},
		"spent": false,
	}
	main.pending_mark = {
		"uid": 77,
		"kind": "tithe_lantern",
		"need": 3,
		"picked_uids": [10],
	}
	failed = _check(failed, "exclude.picked", not main._can_mark(0, "tithe_lantern")) or failed
	failed = _check(failed, "still.b", main._can_mark(1, "tithe_lantern")) or failed
	## Fewer than 3: remaining empty after 2 picks → resolve path condition.
	main.wheel = [
		_mon("a", 3, 1, 10),
		_mon("b", 4, 1, 11),
		{"kind": "empty", "slot": "2"},
	]
	main.pending_mark = {
		"uid": 77,
		"kind": "tithe_lantern",
		"need": 3,
		"picked_uids": [10],
	}
	var left: Array = main._mark_targets("tithe_lantern")
	failed = _check(failed, "few.left1", left.size() == 1) or failed
	main.pending_mark["picked_uids"] = [10, 11]
	left = main._mark_targets("tithe_lantern")
	failed = _check(failed, "few.done", left.is_empty()) or failed
	## Item view playable when targets exist.
	main.pending_mark = {}
	main.wheel = [_mon("a", 3, 1, 10), _mon("b", 4, 1, 11)]
	main.facing_index = 0
	var view: Dictionary = main._item_view(it)
	failed = _check(failed, "view.can_use", bool(view.get("can_use", false))) or failed
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	failed = _check(failed, "apply.spent", src.find('it["spent"] = true') >= 0 and src.find("func _apply_tithe_lantern") >= 0) or failed
	failed = _check(failed, "apply.toss", src.find("func _apply_tithe_lantern") >= 0) or failed
	## Scythe selection code reused: same pending_mark / _can_mark / _mark_targets pipeline.
	failed = _check(
		failed,
		"scythe.pipeline",
		main.has_method("_can_mark") and main.has_method("_mark_targets")
		and main.has_method("_apply_mark_inner")
	) or failed
	main.queue_free()
	return failed


func _art() -> bool:
	var failed := false
	failed = _check(
		failed,
		"png.exists",
		ResourceLoader.exists("res://assets/dungeon/items/tithe_lantern.png")
	) or failed
	failed = _check(
		failed,
		"ref.exists",
		FileAccess.file_exists("res://design/handoff/CURSOR-AGENT/refs/tithe_lantern_ref.jpg")
	) or failed
	return failed


func _check(failed: bool, label: String, ok: bool) -> bool:
	if ok:
		print("OK ", label)
		return failed
	print("FAIL ", label)
	return true
