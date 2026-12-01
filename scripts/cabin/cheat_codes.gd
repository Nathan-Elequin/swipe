extends RefCounted
class_name CheatCodes
## SPI-8: tester combination codes. One table; apply via existing CampaignShell APIs.
## Context keys: rules, state, entries, shell (CampaignShell instance or null),
## main (Node), cabin (Node), report (Dictionary out).


const SHELL := preload("res://scripts/campaign_shell.gd")
const BACKUP_PATH := "user://campaign_save_cheat_backup.json"

## Session: first cheat that writes takes one backup; later cheats keep it.
static var backup_taken: bool = false
## Session-only invincible (code 600); not written to save.
static var invincible: bool = false


static func table() -> Array:
	return [
		{"code": "000", "id": "fresh", "description": "Brand-new save (fresh player)."},
		{"code": "998", "id": "restore_backup", "description": "Restore pre-cheat backup."},
		{"code": "111", "id": "verdant_clear", "description": "Verdant cleared; Crystal lever ready."},
		{"code": "222", "id": "crystal_clear", "description": "Crystal cleared; Ashen lever ready."},
		{"code": "333", "id": "abyss_clear_normal", "description": "Abyss cleared without lantern (normal path)."},
		{"code": "411", "id": "lever_crystal", "description": "Play Crystal lever cutscene now."},
		{"code": "412", "id": "lever_ashen", "description": "Play Ashen lever cutscene now."},
		{"code": "413", "id": "lever_cinder", "description": "Play Cinder lever cutscene now."},
		{"code": "555", "id": "cinder_four", "description": "Cinder cabinet 4/5 (one short of Abyss)."},
		{"code": "556", "id": "cinder_five_ceremony", "description": "Cinder 5/5; Tithe ceremony pending."},
		{"code": "600", "id": "invincible_toggle", "description": "Toggle session invincible (HP floor 1)."},
		{"code": "601", "id": "legacy_migration", "description": "Synthetic legacy shortcuts[] → migration."},
		{"code": "700", "id": "win_fight", "description": "Instant win current fight (if in-run)."},
		{"code": "777", "id": "true_ending", "description": "Verdant-origin Abyss clear holding Tithe Lantern."},
		{"code": "999", "id": "everything", "description": "All cabinets, levers, biomes, lantern, Abyss cleared."},
	]


static func find_row(code: String) -> Dictionary:
	var c := code.strip_edges()
	for raw in table():
		if str(raw.get("code", "")) == c:
			return raw
	return {}


## Apply one code. Mutates ctx.state. Returns {ok, id, toast_key, toast_vars, action, detail}.
static func apply(code: String, ctx: Dictionary) -> Dictionary:
	var row: Dictionary = find_row(code)
	if row.is_empty():
		return {"ok": false, "id": "", "toast_key": "cabin.dev.code.wrong", "toast_vars": {}, "action": "", "detail": ""}
	var id := str(row.get("id", ""))
	var rules: Dictionary = ctx.get("rules", {})
	var state: Dictionary = ctx.get("state", {})
	var entries: Array = ctx.get("entries", [])
	if typeof(rules) != TYPE_DICTIONARY or typeof(state) != TYPE_DICTIONARY:
		return {"ok": false, "id": id, "toast_key": "cabin.dev.code.wrong", "toast_vars": {}, "action": "", "detail": "bad ctx"}

	## Backup before first mutating cheat (not 998, not 600 toggle-only).
	if id != "restore_backup" and id != "invincible_toggle":
		_maybe_backup(state)

	match id:
		"fresh":
			_replace_state(ctx, SHELL.fresh_state())
			state = ctx["state"]
			SHELL.normalize_with_rules(rules, state)
			return _ok(id, "cabin.dev.code.toast.fresh", {}, "fresh_all", "")
		"restore_backup":
			var bak: Dictionary = SHELL.read_json(BACKUP_PATH)
			if bak.is_empty():
				return {"ok": false, "id": id, "toast_key": "cabin.dev.code.toast.no_backup", "toast_vars": {}, "action": "", "detail": "empty backup"}
			_replace_state(ctx, bak)
			SHELL.normalize_with_rules(rules, ctx["state"])
			return _ok(id, "cabin.dev.code.toast.restore", {}, "reload_cabin", "")
		"verdant_clear":
			_reset_progress(rules, state)
			_fill_pool(rules, state, entries, "b1", SHELL.quota_of(rules))
			## Crystal lever ready: Verdant cabinet full, portal not yet pulled.
			return _ok(id, "cabin.dev.code.toast.verdant", {}, "reload_cabin", "")
		"crystal_clear":
			_reset_progress(rules, state)
			_fill_pool(rules, state, entries, "b1", SHELL.quota_of(rules))
			_fill_pool(rules, state, entries, "b2", SHELL.quota_of(rules))
			SHELL.open_portal(rules, state, "b1") ## Crystal startable; Ashen lever ready.
			return _ok(id, "cabin.dev.code.toast.crystal", {}, "reload_cabin", "")
		"abyss_clear_normal":
			_reset_progress(rules, state)
			_fill_all_prior(rules, state, entries)
			_fill_pool(rules, state, entries, "b4", SHELL.quota_of(rules))
			_fill_pool(rules, state, entries, "b5", SHELL.quota_of(rules))
			SHELL.open_portal(rules, state, "b1")
			SHELL.open_portal(rules, state, "b2")
			SHELL.open_portal(rules, state, "b3")
			## Abyss startable via Cinder 5; mark durable clear without lantern throw.
			state["final_dungeon_cleared"] = true
			state["won"] = true
			state["tithe_lantern_owned"] = false
			state["tithe_ceremony_seen"] = true
			state["tithe_ceremony_pending"] = false
			state["tithe_ending_pending"] = ""
			_set_run_flags(state, {"started_verdant": true, "abyss_cleared": true, "final_clear_eligible": true})
			return _ok(id, "cabin.dev.code.toast.abyss_normal", {}, "reload_cabin", "")
		"lever_crystal":
			_reset_progress(rules, state)
			_fill_pool(rules, state, entries, "b1", SHELL.quota_of(rules))
			return _ok(id, "cabin.dev.code.toast.lever_crystal", {}, "portal", "0")
		"lever_ashen":
			_reset_progress(rules, state)
			_fill_pool(rules, state, entries, "b1", SHELL.quota_of(rules))
			_fill_pool(rules, state, entries, "b2", SHELL.quota_of(rules))
			SHELL.open_portal(rules, state, "b1")
			return _ok(id, "cabin.dev.code.toast.lever_ashen", {}, "portal", "1")
		"lever_cinder":
			_reset_progress(rules, state)
			_fill_pool(rules, state, entries, "b1", SHELL.quota_of(rules))
			_fill_pool(rules, state, entries, "b2", SHELL.quota_of(rules))
			_fill_pool(rules, state, entries, "b3", SHELL.quota_of(rules))
			SHELL.open_portal(rules, state, "b1")
			SHELL.open_portal(rules, state, "b2")
			return _ok(id, "cabin.dev.code.toast.lever_cinder", {}, "portal", "2")
		"cinder_four":
			_prep_through_ashen(rules, state, entries)
			_fill_pool(rules, state, entries, "b4", 4)
			state["tithe_ceremony_pending"] = false
			return _ok(id, "cabin.dev.code.toast.cinder_four", {"n": 4}, "reload_cabin", "")
		"cinder_five_ceremony":
			_prep_through_ashen(rules, state, entries)
			_fill_pool(rules, state, entries, "b4", SHELL.quota_of(rules))
			state["tithe_lantern_owned"] = false
			state["tithe_ceremony_seen"] = false
			SHELL.queue_tithe_ceremony_if_needed(rules, state)
			return _ok(id, "cabin.dev.code.toast.cinder_five", {}, "ceremony", "")
		"invincible_toggle":
			invincible = not invincible
			var key := "cabin.dev.code.toast.invincible_on" if invincible else "cabin.dev.code.toast.invincible_off"
			return _ok(id, key, {}, "", "")
		"legacy_migration":
			_reset_progress(rules, state)
			state["migrated_board_v1"] = true
			state["migrated_board_v2"] = false
			state["shortcuts"] = ["b2", "b3"]
			state["shortcut_fresh"] = ["b3"]
			state["shortcut_badge_seen"] = ["b2"]
			_fill_pool(rules, state, entries, "b1", SHELL.quota_of(rules))
			SHELL.normalize_with_rules(rules, state)
			var pieces: Array = state.get("map_pieces", [])
			var detail := "map_pieces=%s v2=%s shortcuts=%s" % [
				str(pieces),
				str(bool(state.get("migrated_board_v2", false))),
				str(state.has("shortcuts")),
			]
			return _ok(id, "cabin.dev.code.toast.migration", {}, "reload_cabin", detail)
		"win_fight":
			## No safe one-shot fight clear entry without combat rewrite.
			return {
				"ok": false,
				"id": id,
				"toast_key": "cabin.dev.code.toast.win_skip",
				"toast_vars": {},
				"action": "",
				"detail": "skipped: no clean instant-win entry point",
				"skipped": true,
			}
		"true_ending":
			_reset_progress(rules, state)
			_fill_all_prior(rules, state, entries)
			_fill_pool(rules, state, entries, "b4", SHELL.quota_of(rules))
			_fill_pool(rules, state, entries, "b5", SHELL.quota_of(rules))
			SHELL.open_portal(rules, state, "b1")
			SHELL.open_portal(rules, state, "b2")
			SHELL.open_portal(rules, state, "b3")
			state["tithe_lantern_owned"] = true
			state["tithe_ceremony_seen"] = true
			state["tithe_ceremony_pending"] = false
			SHELL.set_tithe_loadout_lit(state, true)
			state["final_dungeon_cleared"] = true
			_set_run_flags(state, {
				"started_verdant": true,
				"abyss_cleared": true,
				"final_clear_eligible": true,
				"active": false,
			})
			SHELL.queue_tithe_ending_from_clear(state, true)
			return _ok(id, "cabin.dev.code.toast.true_ending", {}, "true_ending", "")
		"everything":
			SHELL.debug_unlock_all_pools(rules, state, entries)
			state["tithe_lantern_owned"] = true
			state["tithe_ceremony_seen"] = true
			state["tithe_ceremony_pending"] = false
			SHELL.set_tithe_loadout_lit(state, true)
			state["final_dungeon_cleared"] = true
			state["tithe_ending_pending"] = ""
			_set_run_flags(state, {
				"started_verdant": true,
				"abyss_cleared": true,
				"final_clear_eligible": true,
			})
			return _ok(id, "cabin.dev.code.toast.everything", {}, "reload_cabin", "")
		_:
			return {"ok": false, "id": id, "toast_key": "cabin.dev.code.wrong", "toast_vars": {}, "action": "", "detail": ""}


static func _ok(id: String, toast_key: String, vars: Dictionary, action: String, detail: String) -> Dictionary:
	return {
		"ok": true,
		"id": id,
		"toast_key": toast_key,
		"toast_vars": vars,
		"action": action,
		"detail": detail,
	}


static func _replace_state(ctx: Dictionary, fresh: Dictionary) -> void:
	var state: Dictionary = ctx.get("state", {})
	state.clear()
	for k in fresh.keys():
		state[k] = fresh[k]
	ctx["state"] = state


static func _maybe_backup(state: Dictionary) -> void:
	if backup_taken:
		return
	var f := FileAccess.open(BACKUP_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(state))
	f.close()
	backup_taken = true


static func clear_session() -> void:
	backup_taken = false
	invincible = false


static func _reset_progress(rules: Dictionary, state: Dictionary) -> void:
	var fresh: Dictionary = SHELL.fresh_state()
	for k in fresh.keys():
		state[k] = fresh[k]
	state["migrated_board_v1"] = true
	state["migrated_board_v2"] = true
	SHELL.normalize_with_rules(rules, state)


static func _fill_pool(rules: Dictionary, state: Dictionary, entries: Array, pool: String, n: int) -> void:
	var have: int = SHELL.cabinet_count(state, pool)
	var need: int = maxi(0, n - have)
	if need <= 0:
		return
	SHELL.debug_bank_matching(rules, state, entries, need, pool)


static func _fill_all_prior(rules: Dictionary, state: Dictionary, entries: Array) -> void:
	## Verdant / Crystal / Ashen cabinets full.
	_fill_pool(rules, state, entries, "b1", SHELL.quota_of(rules))
	_fill_pool(rules, state, entries, "b2", SHELL.quota_of(rules))
	_fill_pool(rules, state, entries, "b3", SHELL.quota_of(rules))


static func _prep_through_ashen(rules: Dictionary, state: Dictionary, entries: Array) -> void:
	_reset_progress(rules, state)
	_fill_all_prior(rules, state, entries)
	SHELL.open_portal(rules, state, "b1")
	SHELL.open_portal(rules, state, "b2")
	SHELL.open_portal(rules, state, "b3") ## Cinder startable


static func _set_run_flags(state: Dictionary, flags: Dictionary) -> void:
	var run: Dictionary = state.get("run", {})
	if typeof(run) != TYPE_DICTIONARY:
		run = {}
	for k in flags.keys():
		run[k] = flags[k]
	state["run"] = run
