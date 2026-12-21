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
	## The five-of-a-cabinet rules, kept behind Grandpa's Will's switch.
	rules["will"]["on"] = false
	failed = _check(failed, "rules.load", not rules.is_empty()) or failed

	## grant_shortcut / note_shortcut_launched stay no-ops and never recreate fields.
	var st: Dictionary = SHELL.fresh_state()
	st["migrated_board_v1"] = true
	st["migrated_board_v2"] = true
	st["map_pieces"] = ["b2"]
	SHELL.normalize_with_rules(rules, st)
	var g: Dictionary = SHELL.grant_shortcut(rules, st, "b3")
	failed = _check(failed, "grant.retired.flag", bool(g.get("retired", false))) or failed
	failed = _check(failed, "grant.no.first", not bool(g.get("first", false))) or failed
	failed = _check(failed, "grant.no.recreate.shortcuts", not st.has("shortcuts")) or failed
	failed = _check(failed, "grant.no.recreate.fresh", not st.has("shortcut_fresh")) or failed
	failed = _check(failed, "grant.no.recreate.badge", not st.has("shortcut_badge_seen")) or failed
	SHELL.note_shortcut_launched(st, "b2")
	failed = _check(failed, "note.no.recreate", not st.has("shortcut_fresh") and not st.has("shortcut_badge_seen")) or failed
	## Slice 4: leftover shortcuts union into map_pieces (covered by migration selftest).
	failed = _check(failed, "portal.start.via.map_pieces", SHELL.is_biome_startable(rules, st, 1)) or failed

	## Lever portal still grants start (Slice 2 intact).
	var portal: Dictionary = SHELL.fresh_state()
	portal["migrated_board_v1"] = true
	portal["migrated_board_v2"] = true
	_fill(portal, "b1", 5)
	SHELL.open_portal(rules, portal, "b1")
	failed = _check(failed, "portal.still.starts", SHELL.can_start(rules, portal, 1)) or failed

	## v1 migration must not append shortcuts (R4 retired); Slice 4 strips keys.
	var mig: Dictionary = SHELL.fresh_state()
	_fill(mig, "b1", 5)
	_fill(mig, "b2", 5)
	_fill(mig, "b3", 5)
	mig["migrated_board_v1"] = false
	mig["migrated_board_v2"] = false
	mig["map_pieces"] = ["b2", "b3", "b4"]
	SHELL.normalize_with_rules(rules, mig)
	failed = _check(failed, "migrate.no.shortcut.key", not mig.has("shortcuts")) or failed
	failed = _check(failed, "migrate.no.badge.key", not mig.has("shortcut_badge_seen")) or failed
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
		return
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
