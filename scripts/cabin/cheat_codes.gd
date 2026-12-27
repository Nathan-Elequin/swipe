extends RefCounted
class_name CheatCodes
## SPI-8: tester combination codes. One table; apply via existing CampaignShell APIs.
## Context keys: rules, state, entries, shell (CampaignShell instance or null),
## main (Node), cabin (Node), report (Dictionary out).
##
## Codes are five digits (Nathan, 2026-12-20). The repo is public, so the table keeps
## only each code's SHA-256; Nathan holds the list of codes outside the repo. To add or
## change one, hash the five digits (`"12345".sha256_text()`) and put that in "sha".


const SHELL := preload("res://scripts/campaign_shell.gd")
const CODE_DIGITS := 5
const BACKUP_PATH := "user://campaign_save_cheat_backup.json"

## Session: first cheat that writes takes one backup; later cheats keep it.
static var backup_taken: bool = false
## Session-only invincible (invincible_toggle); not written to save.
static var invincible: bool = false


## Where each code puts Grandpa's Will: [the gold seal's area, one point short of it].
const WILL_AT := {
	"verdant_clear": ["b2", true],
	"lever_crystal": ["b2", true],
	"crystal_clear": ["b3", true],
	"lever_ashen": ["b3", true],
	"lever_cinder": ["b4", true],
	"cinder_four": ["b5", true],
	"cinder_five_ceremony": ["b5", false],
	"abyss_clear_normal": ["", false],
	"true_ending": ["", false],
	"everything": ["", false],
}


static func table() -> Array:
	return [
		{"sha": "a4be643eedbb2f9f329efe2f5d95d437e890ac87d1ace205a3abc9bc61656864", "id": "fresh", "description": "Brand-new save (fresh player)."},
		{"sha": "aa9423430ea87e6398ca364caf8f14ac8da370981ea7a5d5b654e750b44374b6", "id": "restore_backup", "description": "Restore pre-cheat backup."},
		{"sha": "ef13603f8dc038ac5bae37fb66d178b7253681ef73676666b7e4c3b73e4db0fc", "id": "verdant_clear", "description": "Verdant cleared; Crystal lever ready."},
		{"sha": "ea2ab1216b37844d27710e6ba52b861a100e2761c7e0edd4e2462314126fbe3e", "id": "crystal_clear", "description": "Crystal cleared; Ashen lever ready."},
		{"sha": "3cb83f22f47fa8c00f28a9f6efe5a9a9efbf376112131edb4dd435dc631d6b4f", "id": "abyss_clear_normal", "description": "Abyss cleared without lantern (normal path)."},
		{"sha": "3cf54ec50de85afe038e8b70a7a352cec99e216f327ead678052fb07bde1d731", "id": "lever_crystal", "description": "Play Crystal lever cutscene now."},
		{"sha": "d60967806d802e03bbc53ea7fc6c89ef8989e4c914f7cd0c34227d170c67670c", "id": "lever_ashen", "description": "Play Ashen lever cutscene now."},
		{"sha": "381e3b7597f6f35b37b944492397ae92690e90c8a53e9a4d304d529c0588c8b3", "id": "lever_cinder", "description": "Play Cinder lever cutscene now."},
		{"sha": "59f8b08435e672256689101928203cbacd0fd4f25bbf8063a96cdf8a7044c359", "id": "cinder_four", "description": "Cinder cabinet 4/5 (one short of Abyss)."},
		{"sha": "82bd9732a9e3b3b1b04b67ed8580cae6557905fc4fe884d2b011d03ddb8d849b", "id": "cinder_five_ceremony", "description": "Cinder 5/5; Tithe ceremony pending."},
		{"sha": "f9b5ad3865885e88071ff4b0e8092427d5ecf1989f3a868ea38a539c632c9382", "id": "invincible_toggle", "description": "Toggle session invincible (HP floor 1)."},
		{"sha": "0eec48ee7175e08841a69b166412703d4d1c9bf688501b7daf45eea3b1ae86a7", "id": "legacy_migration", "description": "Synthetic legacy shortcuts[] → migration."},
		{"sha": "f69297e0882a75beab2edbbdb679bd85468e13a0c1dc07e75597e75869d29d9e", "id": "win_fight", "description": "Instant win current fight (if in-run)."},
		{"sha": "84c1c0cabeb503f69b03679a4f1658d41175ed11112c6daf20cfb41439a5b42a", "id": "true_ending", "description": "Verdant-origin Abyss clear holding Tithe Lantern."},
		{"sha": "01bcd26a9462b99238553e2d5f61a815eceaebac963d26dc58c71c06d9fdda33", "id": "everything", "description": "All cabinets, levers, biomes, lantern, Abyss cleared."},
	]


## The row a typed code opens, or {} when it opens nothing. Only CODE_DIGITS digits count.
static func find_row(code: String) -> Dictionary:
	if not ReleaseConfig.developer_commands():
		return {}
	var c := code.strip_edges()
	if c.length() != CODE_DIGITS or not c.is_valid_int():
		return {}
	var sha := c.sha256_text()
	for raw in table():
		if str(raw.get("sha", "")) == sha:
			return raw
	return {}


## The row for an effect id ({} when there is none). Self-tests use this, so the codes
## themselves never need to be written down in the repo.
static func row_for_id(id: String) -> Dictionary:
	for raw in table():
		if str(raw.get("id", "")) == id:
			return raw
	return {}


## Apply one code. Mutates ctx.state. Returns {ok, id, toast_key, toast_vars, action, detail}.
static func apply(code: String, ctx: Dictionary) -> Dictionary:
	var row: Dictionary = find_row(code)
	if row.is_empty():
		return {"ok": false, "id": "", "toast_key": "cabin.dev.code.wrong", "toast_vars": {}, "action": "", "detail": ""}
	return apply_id(str(row.get("id", "")), ctx)


## Apply one effect by its id, as if its code had been typed.
static func apply_id(id: String, ctx: Dictionary) -> Dictionary:
	if not ReleaseConfig.developer_commands():
		return {"ok": false, "id": "", "toast_key": "cabin.dev.code.wrong", "toast_vars": {}, "action": "", "detail": ""}
	if row_for_id(id).is_empty():
		return {"ok": false, "id": "", "toast_key": "cabin.dev.code.wrong", "toast_vars": {}, "action": "", "detail": ""}
	var rules: Dictionary = ctx.get("rules", {})
	var state: Dictionary = ctx.get("state", {})
	var entries: Array = ctx.get("entries", [])
	if typeof(rules) != TYPE_DICTIONARY or typeof(state) != TYPE_DICTIONARY:
		return {"ok": false, "id": id, "toast_key": "cabin.dev.code.wrong", "toast_vars": {}, "action": "", "detail": "bad ctx"}

	## Backup before first mutating cheat (not restore_backup, not the invincible toggle).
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
