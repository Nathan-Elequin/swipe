extends SceneTree
## Slice 10: Tithe throw ending vs normal Abyss victory + hint.
## Run: godot --headless --path . --script res://scripts/dev/tithe_throw_ending_selftest.gd
## Expect: TITHE_THROW_ENDING_OK


const SHELL := preload("res://scripts/campaign_shell.gd")
const VC := preload("res://scripts/playtest_victory_code.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _true_ending_full_chain_held() or failed
	failed = _lantern_used_gets_hint() or failed
	failed = _mid_chain_start_gets_hint() or failed
	failed = _victory_code_unchanged() or failed
	failed = _source_wiring() or failed
	if failed:
		print("TITHE_THROW_ENDING_FAIL")
		quit(1)
		return
	print("TITHE_THROW_ENDING_OK")
	quit(0)


func _true_ending_full_chain_held() -> bool:
	var failed := false
	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	var st: Dictionary = SHELL.fresh_state()
	SHELL.begin_run(st, 0, false, false)
	failed = _check(failed, "verdant.start", bool(st["run"].get("started_verdant", false))) or failed
	## Walk chain indexes (Push) without ending the run.
	for i in range(1, 5):
		st["run"]["biome_index"] = i
	SHELL.note_tip_dungeon_cleared(rules, st)
	failed = _check(failed, "abyss.cleared.flag", bool(st["run"].get("abyss_cleared", false))) or failed
	failed = _check(failed, "abyss.eligible", bool(st["run"].get("final_clear_eligible", false))) or failed
	var kind: String = SHELL.queue_tithe_ending_from_clear(st, true)
	failed = _check(failed, "true.queued", kind == "true") or failed
	failed = _check(failed, "true.pending", SHELL.tithe_ending_pending_of(st) == "true") or failed
	var taken: String = SHELL.take_tithe_ending_pending(st)
	failed = _check(failed, "true.taken", taken == "true") or failed
	failed = _check(failed, "true.cleared", SHELL.tithe_ending_pending_of(st) == "") or failed
	## Ownership flag unrelated — stays permanent either way.
	st["tithe_lantern_owned"] = true
	SHELL.normalize(st)
	failed = _check(failed, "owned.persists", SHELL.tithe_lantern_owned(st)) or failed
	return failed


func _lantern_used_gets_hint() -> bool:
	var failed := false
	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	var st: Dictionary = SHELL.fresh_state()
	SHELL.begin_run(st, 0, false, false)
	st["run"]["biome_index"] = 4
	SHELL.note_tip_dungeon_cleared(rules, st)
	var kind: String = SHELL.queue_tithe_ending_from_clear(st, false)
	failed = _check(failed, "used.hint", kind == "hint") or failed
	failed = _check(failed, "used.pending", SHELL.tithe_ending_pending_of(st) == "hint") or failed
	failed = _check(failed, "used.take", SHELL.take_tithe_ending_pending(st) == "hint") or failed
	return failed


func _mid_chain_start_gets_hint() -> bool:
	var failed := false
	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	var st: Dictionary = SHELL.fresh_state()
	## Fresh-start at Cinder (index 3) then reach Abyss clear with lantern still held.
	SHELL.begin_run(st, 3, false, false)
	failed = _check(failed, "mid.not.verdant", not bool(st["run"].get("started_verdant", true))) or failed
	st["run"]["biome_index"] = 4
	SHELL.note_tip_dungeon_cleared(rules, st)
	var kind: String = SHELL.queue_tithe_ending_from_clear(st, true)
	failed = _check(failed, "mid.hint", kind == "hint") or failed
	failed = _check(failed, "mid.pending", SHELL.tithe_ending_pending_of(st) == "hint") or failed
	return failed


func _victory_code_unchanged() -> bool:
	var failed := false
	var code: String = VC.generate("qa-tithe-throw", "big")
	failed = _check(failed, "code.format", VC.is_valid_format(code) and code.begins_with("ABYSS-")) or failed
	failed = _check(failed, "code.verify", VC.verify("qa-tithe-throw", code, "big")) or failed
	## No alternate milestone / salt for Tithe — same big code.
	var src := FileAccess.get_file_as_string("res://scripts/playtest_victory_code.gd")
	failed = _check(failed, "code.no.tithe.variant", src.find("tithe") < 0) or failed
	failed = _check(
		failed,
		"code.salt.stable",
		src.find("spinheritance-playtest-victory-v1") >= 0
	) or failed
	return failed


func _source_wiring() -> bool:
	var failed := false
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	failed = _check(failed, "main.queue", main_src.find("queue_tithe_ending_from_clear") >= 0) or failed
	failed = _check(failed, "main.throw", main_src.find("_play_tithe_throw_ending") >= 0) or failed
	failed = _check(failed, "main.held", main_src.find("_hotbar_has_tithe_lantern") >= 0) or failed
	failed = _check(failed, "main.hint.ctx", main_src.find('tithe_hint') >= 0) or failed
	var cut := FileAccess.get_file_as_string("res://scripts/cabin/cutscene_player.gd")
	failed = _check(failed, "cutscene.kind", cut.find('tithe_throw') >= 0) or failed
	failed = _check(failed, "cutscene.tint", cut.find("abyss") >= 0 and cut.find("_panel_tint") >= 0) or failed
	var home := FileAccess.get_file_as_string("res://scripts/home_cabin.gd")
	failed = _check(failed, "cabin.play", home.find("play_tithe_throw_ending") >= 0) or failed
	var victory := FileAccess.get_file_as_string("res://scripts/playtest_victory.gd")
	failed = _check(failed, "victory.hint", victory.find("playtest.victory.tithe_hint") >= 0) or failed
	var copy: Dictionary = SHELL.read_json("res://data/player-copy.json")
	var found := {}
	_collect_keys(copy, found)
	for k in [
		"nib.ending.tithe.1",
		"nib.ending.tithe.2",
		"nib.ending.tithe.3",
		"nib.ending.tithe.4",
		"playtest.victory.tithe_hint",
	]:
		failed = _check(failed, "copy.%s" % k, found.has(k)) or failed
	var docs := FileAccess.get_file_as_string("res://docs/copy/lever-biome-cutscenes-2026-12-01.md")
	failed = _check(failed, "docs.slice10", docs.find("Slice 10") >= 0 and docs.find("nib.ending.tithe.1") >= 0) or failed
	var smoke := FileAccess.get_file_as_string("res://tools/qa/run_tip_smoke.sh")
	failed = _check(failed, "tip_smoke.wired", smoke.find("tithe_throw_ending_selftest.gd") >= 0) or failed
	## Eligibility / lantern effect / portal cutscenes not rewritten here.
	var shell := FileAccess.get_file_as_string("res://scripts/campaign_shell.gd")
	failed = _check(failed, "shell.begin.verdant", shell.find("started_verdant") >= 0) or failed
	failed = _check(failed, "shell.queue", shell.find("func queue_tithe_ending_from_clear") >= 0) or failed
	return failed


func _collect_keys(node: Variant, out: Dictionary) -> void:
	if typeof(node) == TYPE_DICTIONARY:
		var d: Dictionary = node
		if d.has("key"):
			out[str(d.get("key", ""))] = true
		for k in d.keys():
			_collect_keys(d[k], out)
	elif typeof(node) == TYPE_ARRAY:
		for item in node:
			_collect_keys(item, out)


func _check(failed: bool, label: String, ok: bool) -> bool:
	if ok:
		print("TITHE_THROW_ENDING_PASS %s" % label)
		return failed
	push_error("TITHE_THROW_ENDING_FAIL %s" % label)
	print("TITHE_THROW_ENDING_FAIL %s" % label)
	return true
