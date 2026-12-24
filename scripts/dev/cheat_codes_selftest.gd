extends SceneTree
## SPI-8: cabin cheat codes → save flags (headless).
## Run: godot --headless --path . --script res://scripts/dev/cheat_codes_selftest.gd

const OK_MARK := "CHEAT_CODES_OK"
const FAIL_MARK := "CHEAT_CODES_FAIL"
const SHELL := preload("res://scripts/campaign_shell.gd")
const CHEAT := preload("res://scripts/cabin/cheat_codes.gd")
const MODEL := preload("res://scripts/cabin/trophy_board_model.gd")
const COPY := preload("res://scripts/player_copy.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	COPY.reload()
	CHEAT.clear_session()
	var failed := false
	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	## The five-of-a-cabinet rules, kept behind Grandpa's Will's switch.
	rules["will"]["on"] = false
	failed = _check(failed, "rules.load", not rules.is_empty()) or failed
	failed = _source_locks() or failed
	failed = _copy_keys() or failed
	failed = _code_fresh(rules) or failed
	failed = _code_verdant(rules) or failed
	failed = _code_crystal(rules) or failed
	failed = _code_abyss_normal(rules) or failed
	failed = _code_everything(rules) or failed
	failed = _code_backup_restore(rules) or failed
	failed = _code_cinder_short(rules) or failed
	failed = _code_ceremony(rules) or failed
	failed = _code_migration(rules) or failed
	failed = _code_invincible() or failed
	failed = _code_700_skipped() or failed
	failed = _code_true_ending(rules) or failed
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _source_locks() -> bool:
	var failed := false
	var cabin := FileAccess.get_file_as_string("res://scripts/home_cabin.gd")
	var room := FileAccess.get_file_as_string("res://scripts/cabin/cabin_room.gd")
	var main := FileAccess.get_file_as_string("res://scripts/main.gd")
	var smoke := FileAccess.get_file_as_string("res://tools/qa/run_tip_smoke.sh")
	failed = _check(failed, "table.exists", FileAccess.file_exists("res://scripts/cabin/cheat_codes.gd")) or failed
	failed = _check(failed, "table.not.in.dev", not FileAccess.file_exists("res://scripts/dev/cheat_codes.gd")) or failed
	failed = _check(failed, "main.preload.cabin", main.find('preload("res://scripts/cabin/cheat_codes.gd")') >= 0) or failed
	failed = _check(failed, "cabin.preload.cabin", cabin.find('preload("res://scripts/cabin/cheat_codes.gd")') >= 0) or failed
	failed = _check(failed, "modal.exists", FileAccess.file_exists("res://scripts/cabin/cheat_code_modal.gd")) or failed
	failed = _check(failed, "docs.exists", FileAccess.file_exists("res://docs/dev/cheat-codes.md")) or failed
	failed = _check(failed, "cabin.opens.modal", cabin.find("_open_cheat_code_modal") >= 0) or failed
	failed = _check(failed, "cabin.mountain.wired", cabin.find("MountainModel") >= 0 and cabin.find("_open_cheat_code_modal") >= 0) or failed
	failed = _check(failed, "room.hover.key", room.find("cabin.dev.code_box") >= 0) or failed
	failed = _check(failed, "main.invincible.clamp", main.find("_apply_hp_damage") >= 0) or failed
	failed = _check(failed, "tip_smoke.wired", smoke.find("cheat_codes_selftest.gd") >= 0) or failed
	failed = _check(failed, "table.has.fresh", CHEAT.row_for_id("fresh").get("id", "") == "fresh") or failed
	failed = _check(failed, "table.has.everything", CHEAT.row_for_id("everything").get("id", "") == "everything") or failed
	failed = _five_digit_codes() or failed
	return failed


## Codes are five digits and kept out of the repo: the table holds only their SHA-256.
## Try every five-digit number; each row must open with exactly one of them. Old
## three-digit codes and anything not five digits open nothing.
func _five_digit_codes() -> bool:
	var failed := false
	var ids: Dictionary = {}
	for raw in CHEAT.table():
		var sha := str(raw.get("sha", ""))
		failed = _check(failed, "sha.%s.shape" % str(raw.get("id", "")), sha.length() == 64 and not raw.has("code")) or failed
		failed = _check(failed, "id.%s.unique" % str(raw.get("id", "")), not ids.has(str(raw.get("id", "")))) or failed
		ids[str(raw.get("id", ""))] = 0
	for old in ["000", "111", "600", "999", "0000", "123456", "abcde", ""]:
		failed = _check(failed, "opens.nothing.%s" % old, CHEAT.find_row(old).is_empty()) or failed
	for n in range(0, 100000):
		var row: Dictionary = CHEAT.find_row("%05d" % n)
		if not row.is_empty():
			var id := str(row.get("id", ""))
			ids[id] = int(ids.get(id, 0)) + 1
	for id in ids.keys():
		failed = _check(failed, "code.%s.opens.once" % str(id), int(ids[id]) == 1) or failed
	return failed


func _copy_keys() -> bool:
	var failed := false
	for key in [
		"cabin.dev.code_box",
		"cabin.dev.code.title",
		"cabin.dev.code.wrong",
		"cabin.dev.code.toast.fresh",
		"cabin.dev.code.toast.verdant",
		"cabin.dev.code.toast.everything",
	]:
		failed = _check(failed, "copy.%s" % key, COPY.text(key, "") != "") or failed
	return failed


func _entries() -> Array:
	var out: Array = []
	for pool in ["b1", "b2", "b3", "b4", "b5"]:
		for i in 14:
			out.append({"id": "sc_%s_%d" % [pool, i], "pool": pool})
	return out


func _ctx(rules: Dictionary, state: Dictionary) -> Dictionary:
	return {"rules": rules, "state": state, "entries": _entries()}


func _face(state: Dictionary, pool: String, index: int) -> Dictionary:
	var ids: Array = []
	var banked: Dictionary = state.get("banked", {})
	for id in banked.keys():
		if str(banked[id]) == pool:
			ids.append(str(id))
	return {"pool_id": pool, "index": index, "ids": ids, "rows": {1: ids}}


func _code_fresh(rules: Dictionary) -> bool:
	var failed := false
	CHEAT.clear_session()
	var state: Dictionary = SHELL.fresh_state()
	state["migrated_board_v1"] = true
	SHELL.debug_bank_matching(rules, state, _entries(), 3, "b1")
	state["tithe_lantern_owned"] = true
	var res: Dictionary = CHEAT.apply_id("fresh", _ctx(rules, state))
	failed = _check(failed, "000.ok", bool(res.get("ok", false))) or failed
	failed = _check(failed, "000.fresh.bank", (state.get("banked", {}) as Dictionary).is_empty()) or failed
	failed = _check(failed, "000.fresh.lantern", not bool(state.get("tithe_lantern_owned", false))) or failed
	failed = _check(failed, "000.action", str(res.get("action", "")) == "fresh_all") or failed
	return failed


func _code_verdant(rules: Dictionary) -> bool:
	var failed := false
	CHEAT.clear_session()
	var state: Dictionary = SHELL.fresh_state()
	var res: Dictionary = CHEAT.apply_id("verdant_clear", _ctx(rules, state))
	failed = _check(failed, "111.ok", bool(res.get("ok", false))) or failed
	failed = _check(failed, "111.cabinet", SHELL.cabinet_count(state, "b1") >= SHELL.quota_of(rules)) or failed
	failed = _check(failed, "111.crystal.locked", not SHELL.is_biome_startable(rules, state, 1)) or failed
	failed = _check(failed, "111.lever.ready", MODEL.lever_state(rules, state, _face(state, "b1", 0)) == &"ready") or failed
	return failed


func _code_crystal(rules: Dictionary) -> bool:
	var failed := false
	CHEAT.clear_session()
	var state: Dictionary = SHELL.fresh_state()
	var res: Dictionary = CHEAT.apply_id("crystal_clear", _ctx(rules, state))
	failed = _check(failed, "222.ok", bool(res.get("ok", false))) or failed
	failed = _check(failed, "222.crystal.start", SHELL.is_biome_startable(rules, state, 1)) or failed
	failed = _check(failed, "222.ashen.locked", not SHELL.is_biome_startable(rules, state, 2)) or failed
	failed = _check(failed, "222.ashen.lever", MODEL.lever_state(rules, state, _face(state, "b2", 1)) == &"ready") or failed
	return failed


func _code_abyss_normal(rules: Dictionary) -> bool:
	var failed := false
	CHEAT.clear_session()
	var state: Dictionary = SHELL.fresh_state()
	var res: Dictionary = CHEAT.apply_id("abyss_clear_normal", _ctx(rules, state))
	failed = _check(failed, "333.ok", bool(res.get("ok", false))) or failed
	failed = _check(failed, "333.final", bool(state.get("final_dungeon_cleared", false))) or failed
	failed = _check(failed, "333.no.lantern", not bool(state.get("tithe_lantern_owned", false))) or failed
	failed = _check(failed, "333.cinder.start", SHELL.is_biome_startable(rules, state, 3)) or failed
	return failed


func _code_everything(rules: Dictionary) -> bool:
	var failed := false
	CHEAT.clear_session()
	var state: Dictionary = SHELL.fresh_state()
	var res: Dictionary = CHEAT.apply_id("everything", _ctx(rules, state))
	failed = _check(failed, "999.ok", bool(res.get("ok", false))) or failed
	failed = _check(failed, "999.lantern", bool(state.get("tithe_lantern_owned", false))) or failed
	failed = _check(failed, "999.final", bool(state.get("final_dungeon_cleared", false))) or failed
	## Wave 2: 999 lights the lantern, so only Verdant is startable until it is dimmed.
	failed = _check(failed, "999.lantern.lit", SHELL.tithe_loadout_lit(state)) or failed
	failed = _check(failed, "999.verdant.start", SHELL.is_biome_startable(rules, state, 0)) or failed
	failed = _check(failed, "999.abyss.blocked.while.lit", not SHELL.is_biome_startable(rules, state, 4)) or failed
	failed = _check(failed, "999.crystal.blocked.while.lit", not SHELL.is_biome_startable(rules, state, 1)) or failed
	SHELL.set_tithe_loadout_lit(state, false)
	failed = _check(failed, "999.abyss.start", SHELL.is_biome_startable(rules, state, 4)) or failed
	failed = _check(failed, "999.crystal", SHELL.is_biome_startable(rules, state, 1)) or failed
	return failed


func _code_backup_restore(rules: Dictionary) -> bool:
	var failed := false
	CHEAT.clear_session()
	## Seed a unique banked id so restore can prove the snapshot.
	var state: Dictionary = SHELL.fresh_state()
	state["migrated_board_v1"] = true
	state["migrated_board_v2"] = true
	SHELL.normalize_with_rules(rules, state)
	state["banked"] = {"marker_pre": "b1"}
	state["tithe_lantern_owned"] = false
	var first: Dictionary = CHEAT.apply_id("verdant_clear", _ctx(rules, state))
	failed = _check(failed, "bak.first.ok", bool(first.get("ok", false))) or failed
	failed = _check(failed, "bak.after.111", SHELL.cabinet_count(state, "b1") >= SHELL.quota_of(rules)) or failed
	var rest: Dictionary = CHEAT.apply_id("restore_backup", _ctx(rules, state))
	failed = _check(failed, "998.ok", bool(rest.get("ok", false))) or failed
	var banked: Dictionary = state.get("banked", {})
	failed = _check(failed, "998.restored.marker", banked.has("marker_pre")) or failed
	failed = _check(failed, "998.not.quota", SHELL.cabinet_count(state, "b1") < SHELL.quota_of(rules)) or failed
	return failed


func _code_cinder_short(rules: Dictionary) -> bool:
	var failed := false
	CHEAT.clear_session()
	var state: Dictionary = SHELL.fresh_state()
	var res: Dictionary = CHEAT.apply_id("cinder_four", _ctx(rules, state))
	failed = _check(failed, "555.ok", bool(res.get("ok", false))) or failed
	failed = _check(failed, "555.count", SHELL.cabinet_count(state, "b4") == 4) or failed
	failed = _check(failed, "555.abyss.no", not SHELL.is_biome_startable(rules, state, 4)) or failed
	return failed


func _code_ceremony(rules: Dictionary) -> bool:
	var failed := false
	CHEAT.clear_session()
	var state: Dictionary = SHELL.fresh_state()
	var res: Dictionary = CHEAT.apply_id("cinder_five_ceremony", _ctx(rules, state))
	failed = _check(failed, "556.ok", bool(res.get("ok", false))) or failed
	failed = _check(failed, "556.count", SHELL.cabinet_count(state, "b4") >= SHELL.quota_of(rules)) or failed
	failed = _check(failed, "556.pending", bool(state.get("tithe_ceremony_pending", false))) or failed
	failed = _check(failed, "556.abyss", SHELL.is_biome_startable(rules, state, 4)) or failed
	failed = _check(failed, "556.action", str(res.get("action", "")) == "ceremony") or failed
	return failed


func _code_migration(rules: Dictionary) -> bool:
	var failed := false
	CHEAT.clear_session()
	var state: Dictionary = SHELL.fresh_state()
	var res: Dictionary = CHEAT.apply_id("legacy_migration", _ctx(rules, state))
	failed = _check(failed, "601.ok", bool(res.get("ok", false))) or failed
	failed = _check(failed, "601.v2", bool(state.get("migrated_board_v2", false))) or failed
	failed = _check(failed, "601.no.shortcuts", not state.has("shortcuts")) or failed
	failed = _check(failed, "601.pieces", (state.get("map_pieces", []) as Array).has("b2")) or failed
	failed = _check(failed, "601.detail", str(res.get("detail", "")).find("map_pieces=") >= 0) or failed
	return failed


func _code_invincible() -> bool:
	var failed := false
	CHEAT.clear_session()
	failed = _check(failed, "600.off.start", not CHEAT.invincible) or failed
	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	## The five-of-a-cabinet rules, kept behind Grandpa's Will's switch.
	rules["will"]["on"] = false
	var state: Dictionary = SHELL.fresh_state()
	var on: Dictionary = CHEAT.apply_id("invincible_toggle", _ctx(rules, state))
	failed = _check(failed, "600.on.ok", bool(on.get("ok", false))) or failed
	failed = _check(failed, "600.on.flag", CHEAT.invincible) or failed
	var off: Dictionary = CHEAT.apply_id("invincible_toggle", _ctx(rules, state))
	failed = _check(failed, "600.off.flag", not CHEAT.invincible) or failed
	failed = _check(failed, "600.off.ok", bool(off.get("ok", false))) or failed
	return failed


func _code_700_skipped() -> bool:
	var failed := false
	CHEAT.clear_session()
	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	## The five-of-a-cabinet rules, kept behind Grandpa's Will's switch.
	rules["will"]["on"] = false
	var state: Dictionary = SHELL.fresh_state()
	var res: Dictionary = CHEAT.apply_id("win_fight", _ctx(rules, state))
	failed = _check(failed, "700.not.ok", not bool(res.get("ok", false))) or failed
	failed = _check(failed, "700.skipped", bool(res.get("skipped", false))) or failed
	return failed


func _code_true_ending(rules: Dictionary) -> bool:
	var failed := false
	CHEAT.clear_session()
	var state: Dictionary = SHELL.fresh_state()
	var res: Dictionary = CHEAT.apply_id("true_ending", _ctx(rules, state))
	failed = _check(failed, "777.ok", bool(res.get("ok", false))) or failed
	failed = _check(failed, "777.lantern", bool(state.get("tithe_lantern_owned", false))) or failed
	failed = _check(failed, "777.held", SHELL.tithe_loadout_lit(state)) or failed
	failed = _check(failed, "777.pending", SHELL.tithe_ending_pending_of(state) == "true") or failed
	failed = _check(failed, "777.verdant.origin", bool(state.get("run", {}).get("started_verdant", false))) or failed
	failed = _check(failed, "777.action", str(res.get("action", "")) == "true_ending") or failed
	return failed


func _check(failed: bool, label: String, ok: bool) -> bool:
	print(("PASS " if ok else "FAIL ") + label)
	return failed or not ok
