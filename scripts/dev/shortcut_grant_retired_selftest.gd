extends SceneTree
## Slice 3: no code path grants or reads shortcut start floors.
## Run: godot --headless --path . --script res://scripts/dev/shortcut_grant_retired_selftest.gd

const OK_MARK := "SHORTCUT_GRANT_RETIRED_OK"
const FAIL_MARK := "SHORTCUT_GRANT_RETIRED_FAIL"
const SHELL := preload("res://scripts/campaign_shell.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	failed = _check(failed, "rules.load", not rules.is_empty()) or failed

	## grant_shortcut / note_shortcut_launched never mutate shortcut_* arrays.
	var st: Dictionary = SHELL.fresh_state()
	st["migrated_board_v1"] = true
	st["shortcuts"] = ["b2"]
	st["shortcut_fresh"] = ["b2"]
	st["shortcut_badge_seen"] = []
	SHELL.normalize_with_rules(rules, st)
	var snap_s: Array = (st["shortcuts"] as Array).duplicate()
	var snap_f: Array = (st["shortcut_fresh"] as Array).duplicate()
	var snap_b: Array = (st["shortcut_badge_seen"] as Array).duplicate()
	var g: Dictionary = SHELL.grant_shortcut(rules, st, "b3")
	failed = _check(failed, "grant.retired.flag", bool(g.get("retired", false))) or failed
	failed = _check(failed, "grant.no.first", not bool(g.get("first", false))) or failed
	failed = _check(failed, "grant.no.mutate.shortcuts", snap_s == (st["shortcuts"] as Array)) or failed
	failed = _check(failed, "grant.no.mutate.fresh", snap_f == (st["shortcut_fresh"] as Array)) or failed
	failed = _check(failed, "grant.no.mutate.badge", snap_b == (st["shortcut_badge_seen"] as Array)) or failed
	SHELL.note_shortcut_launched(st, "b2")
	failed = _check(failed, "note.no.mutate.fresh", snap_f == (st["shortcut_fresh"] as Array)) or failed
	failed = _check(failed, "note.no.mutate.badge", snap_b == (st["shortcut_badge_seen"] as Array)) or failed

	## Leftover disk shortcuts[] do not make Crystal startable.
	failed = _check(failed, "read.ignored.for.start", not SHELL.is_biome_startable(rules, st, 1)) or failed
	failed = _check(failed, "field.still.present", (st["shortcuts"] as Array).has("b2")) or failed

	## Lever portal still grants start (Slice 2 intact).
	var portal: Dictionary = SHELL.fresh_state()
	portal["migrated_board_v1"] = true
	_fill(portal, "b1", 5)
	SHELL.open_portal(rules, portal, "b1")
	failed = _check(failed, "portal.still.starts", SHELL.can_start(rules, portal, 1)) or failed

	## Migration must not append shortcuts (R4 retired).
	var mig: Dictionary = SHELL.fresh_state()
	_fill(mig, "b1", 5)
	_fill(mig, "b2", 5)
	_fill(mig, "b3", 5)
	mig["migrated_board_v1"] = false
	mig["map_pieces"] = ["b2", "b3", "b4"]
	mig["shortcuts"] = []
	mig["shortcut_fresh"] = []
	mig["shortcut_badge_seen"] = []
	SHELL.normalize_with_rules(rules, mig)
	failed = _check(failed, "migrate.no.shortcut.grant", (mig["shortcuts"] as Array).is_empty()) or failed
	failed = _check(failed, "migrate.no.badge.grant", (mig["shortcut_badge_seen"] as Array).is_empty()) or failed
	failed = _check(failed, "migrate.portal.start.ok", SHELL.can_start(rules, mig, 2)) or failed

	## Source locks: no live grant / badge / splash paths.
	var shell_src := FileAccess.get_file_as_string("res://scripts/campaign_shell.gd")
	var seq_src := FileAccess.get_file_as_string("res://scripts/cabin/board_sequences.gd")
	var held_src := FileAccess.get_file_as_string("res://scripts/cabin/held_map.gd")
	failed = _check(failed, "shell.grant.retired.comment", shell_src.find("shortcut grants retired") >= 0) or failed
	## BoardSequences must not call grant_shortcut or play shortcut splash art.
	failed = _check(failed, "seq.no.grant_shortcut.call", seq_src.find("grant_shortcut") < 0) or failed
	failed = _check(failed, "seq.no.shortcut.splash", seq_src.find("splash/shortcut_") < 0) or failed
	failed = _check(failed, "seq.no.live.shortcut.keys", not _body_calls_shortcut_keys(seq_src)) or failed
	failed = _check(failed, "held.no.note_shortcut", held_src.find("note_shortcut_launched") < 0) or failed
	failed = _check(failed, "held.chrome.retired", held_src.find("shortcut badge / pointer chrome removed") >= 0) or failed
	## Freeze guard + eligibility helper from prior slices stay.
	var main := FileAccess.get_file_as_string("res://scripts/main.gd")
	failed = _check(failed, "freeze.guard.intact", main.find("EMPTY_BUSY_WATCHDOG_SEC") >= 0) or failed
	failed = _check(failed, "eligibility.helper.intact", shell_src.find("func is_biome_startable") >= 0) or failed

	if failed:
		print(FAIL_MARK)
		quit(1)
	print(OK_MARK)
	quit(0)


## True when any non-def call site still invokes `_shortcut_keys(`.
func _body_calls_shortcut_keys(src: String) -> bool:
	var needle := "_shortcut_keys("
	var from := 0
	while true:
		var i: int = src.find(needle, from)
		if i < 0:
			return false
		## Skip the function definition line.
		var line_start: int = src.rfind("\n", i) + 1
		var line: String = src.substr(line_start, i - line_start + needle.length())
		if line.find("func _shortcut_keys") < 0:
			return true
		from = i + needle.length()
	return false


func _fill(state: Dictionary, pool: String, n: int) -> void:
	var banked: Dictionary = state.get("banked", {})
	if typeof(banked) != TYPE_DICTIONARY:
		banked = {}
	var start: int = banked.size()
	for i in n:
		banked["%s_sgr_%d" % [pool, start + i]] = pool
	state["banked"] = banked


func _check(failed: bool, label: String, ok: bool) -> bool:
	print(("PASS " if ok else "FAIL ") + label)
	return failed or not ok
