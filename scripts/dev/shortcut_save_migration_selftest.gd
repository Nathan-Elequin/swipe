extends SceneTree
## Slice 4: versioned shortcut → map_pieces migration; shortcut fields dropped.
## Run: godot --headless --path . --script res://scripts/dev/shortcut_save_migration_selftest.gd

const OK_MARK := "SHORTCUT_SAVE_MIGRATION_OK"
const FAIL_MARK := "SHORTCUT_SAVE_MIGRATION_FAIL"
const SHELL := preload("res://scripts/campaign_shell.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	## The five-of-a-cabinet rules, kept behind Grandpa's Will's switch.
	rules["will"]["on"] = false
	failed = _check(failed, "rules.load", not rules.is_empty()) or failed
	var shell_src := FileAccess.get_file_as_string("res://scripts/campaign_shell.gd")
	failed = _check(failed, "migrate.v2.exists", shell_src.find("func _migrate_board_v2") >= 0) or failed
	failed = _check(failed, "strip.exists", shell_src.find("func _strip_retired_shortcut_fields") >= 0) or failed
	## No invented numeric save_version field (comment mentions are fine).
	failed = _check(failed, "no.save_version.key", shell_src.find("\"save_version\"") < 0 and shell_src.find("save_version:") < 0) or failed

	## --- Fixture A: old save with shortcuts + map_pieces ---
	var old: Dictionary = SHELL.fresh_state()
	old["migrated_board_v1"] = true
	old["migrated_board_v2"] = false
	old["map_pieces"] = ["b2"]
	old["shortcuts"] = ["b2", "b3"]
	old["shortcut_fresh"] = ["b3"]
	old["shortcut_badge_seen"] = ["b2"]
	_fill(old, "b1", 5)
	_fill(old, "b2", 3)
	var banked_n: int = (old["banked"] as Dictionary).size()
	SHELL.normalize_with_rules(rules, old)
	failed = _check(failed, "old.v2.flag", bool(old.get("migrated_board_v2", false))) or failed
	failed = _check(failed, "old.union.b2", (old["map_pieces"] as Array).has("b2")) or failed
	failed = _check(failed, "old.union.b3", (old["map_pieces"] as Array).has("b3")) or failed
	failed = _check(failed, "old.no.shortcuts.key", not old.has("shortcuts")) or failed
	failed = _check(failed, "old.no.fresh.key", not old.has("shortcut_fresh")) or failed
	failed = _check(failed, "old.no.badge.key", not old.has("shortcut_badge_seen")) or failed
	failed = _check(failed, "old.verdant.start", SHELL.is_biome_startable(rules, old, 0)) or failed
	failed = _check(failed, "old.crystal.start", SHELL.is_biome_startable(rules, old, 1)) or failed
	failed = _check(failed, "old.ashen.start", SHELL.is_biome_startable(rules, old, 2)) or failed
	failed = _check(failed, "old.banked.kept", (old["banked"] as Dictionary).size() == banked_n) or failed

	## Idempotent: second normalize changes nothing.
	var snap_pieces: Array = (old["map_pieces"] as Array).duplicate()
	var snap_banked: Dictionary = (old["banked"] as Dictionary).duplicate(true)
	SHELL.normalize_with_rules(rules, old)
	failed = _check(failed, "old.idempotent.pieces", snap_pieces == (old["map_pieces"] as Array)) or failed
	failed = _check(failed, "old.idempotent.banked", snap_banked == (old["banked"] as Dictionary)) or failed
	failed = _check(failed, "old.idempotent.no.shortcuts", not old.has("shortcuts")) or failed

	## --- Fixture B: already-migrated save (no shortcut keys) ---
	var done: Dictionary = SHELL.fresh_state()
	done["migrated_board_v1"] = true
	done["migrated_board_v2"] = true
	done["map_pieces"] = ["b2", "b4"]
	_fill(done, "b1", 2)
	SHELL.normalize_with_rules(rules, done)
	failed = _check(failed, "done.v2.stays", bool(done.get("migrated_board_v2", false))) or failed
	failed = _check(failed, "done.pieces.kept", (done["map_pieces"] as Array) == ["b2", "b4"]) or failed
	failed = _check(failed, "done.stripped", not done.has("shortcuts") and not done.has("shortcut_fresh")) or failed
	failed = _check(failed, "done.banked.kept", (done["banked"] as Dictionary).size() == 2) or failed
	failed = _check(failed, "done.crystal.start", SHELL.is_biome_startable(rules, done, 1)) or failed
	failed = _check(failed, "done.cinder.start", SHELL.is_biome_startable(rules, done, 3)) or failed
	## Idempotent second pass.
	var done_snap: Array = (done["map_pieces"] as Array).duplicate()
	SHELL.normalize_with_rules(rules, done)
	failed = _check(failed, "done.idempotent", done_snap == (done["map_pieces"] as Array) and not done.has("shortcuts")) or failed

	## --- Fixture C: empty / fresh save ---
	var empty: Dictionary = SHELL.fresh_state()
	SHELL.normalize_with_rules(rules, empty)
	failed = _check(failed, "empty.v2.flag", bool(empty.get("migrated_board_v2", false))) or failed
	failed = _check(failed, "empty.pieces", (empty["map_pieces"] as Array).is_empty()) or failed
	failed = _check(failed, "empty.no.shortcuts", not empty.has("shortcuts")) or failed
	failed = _check(failed, "empty.verdant.only", SHELL.is_biome_startable(rules, empty, 0) and not SHELL.is_biome_startable(rules, empty, 1)) or failed
	var empty2: Dictionary = empty.duplicate(true)
	SHELL.normalize_with_rules(rules, empty2)
	failed = _check(failed, "empty.idempotent", JSON.stringify(empty) == JSON.stringify(empty2)) or failed

	## --- Write round-trip: stringify after migrate never includes shortcut keys ---
	var written: String = JSON.stringify(old)
	failed = _check(failed, "write.no.shortcuts", written.find("\"shortcuts\"") < 0) or failed
	failed = _check(failed, "write.no.fresh", written.find("shortcut_fresh") < 0) or failed
	failed = _check(failed, "write.no.badge", written.find("shortcut_badge_seen") < 0) or failed
	failed = _check(failed, "write.has.map_pieces", written.find("map_pieces") >= 0) or failed
	failed = _check(failed, "write.has.banked", written.find("banked") >= 0) or failed

	## --- Disk copy path: _copy_state then normalize ---
	var shell = SHELL.new()
	shell.rules = rules
	var disk := {
		"banked": {"net": "b1", "sai": "b1"},
		"map_pieces": ["b2"],
		"shortcuts": ["b3"],
		"shortcut_fresh": ["b3"],
		"shortcut_badge_seen": [],
		"migrated_board_v1": true,
		"won": false,
		"drawer_seen": true,
		"seen_deadly": ["dragon"],
		"run": {"active": false},
	}
	shell._copy_state(disk)
	SHELL.normalize_with_rules(rules, shell.state)
	failed = _check(failed, "disk.union.b3", (shell.state["map_pieces"] as Array).has("b3")) or failed
	failed = _check(failed, "disk.kept.b2", (shell.state["map_pieces"] as Array).has("b2")) or failed
	failed = _check(failed, "disk.stripped", not shell.state.has("shortcuts")) or failed
	failed = _check(failed, "disk.banked", (shell.state["banked"] as Dictionary).has("net")) or failed
	failed = _check(failed, "disk.seen", (shell.state["seen_deadly"] as Array).has("dragon")) or failed
	failed = _check(failed, "disk.drawer", bool(shell.state.get("drawer_seen", false))) or failed

	## Prior slices intact.
	var main := FileAccess.get_file_as_string("res://scripts/main.gd")
	failed = _check(failed, "freeze.guard.intact", main.find("EMPTY_BUSY_WATCHDOG_SEC") >= 0) or failed
	failed = _check(failed, "eligibility.intact", shell_src.find("func is_biome_startable") >= 0) or failed
	failed = _check(failed, "grant.retired.intact", shell_src.find("shortcut grants retired") >= 0) or failed

	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _fill(state: Dictionary, pool: String, n: int) -> void:
	var banked: Dictionary = state.get("banked", {})
	if typeof(banked) != TYPE_DICTIONARY:
		banked = {}
	var start: int = banked.size()
	for i in n:
		banked["%s_mig_%d" % [pool, start + i]] = pool
	state["banked"] = banked


func _check(failed: bool, label: String, ok: bool) -> bool:
	print(("PASS " if ok else "FAIL ") + label)
	return failed or not ok
