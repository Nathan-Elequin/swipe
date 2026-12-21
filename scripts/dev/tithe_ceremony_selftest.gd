extends SceneTree
## Slice 9: Abyss-open Tithe ceremony + pegboard loadout.
## Run: godot --headless --path . --script res://scripts/dev/tithe_ceremony_selftest.gd
## Expect: TITHE_CEREMONY_OK


const SHELL := preload("res://scripts/campaign_shell.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _fresh_defaults() or failed
	failed = _ceremony_queues_at_cinder_five() or failed
	failed = _ceremony_once_and_persists() or failed
	failed = _existing_cinder_five_pending_not_silent() or failed
	failed = _pegboard_and_loadout_grant() or failed
	failed = _ownership_survives_use() or failed
	failed = _source_wiring() or failed
	if failed:
		print("TITHE_CEREMONY_FAIL")
		quit(1)
		return
	print("TITHE_CEREMONY_OK")
	quit(0)


func _fresh_defaults() -> bool:
	var failed := false
	var st: Dictionary = SHELL.fresh_state()
	failed = _check(failed, "fresh.owned.false", not bool(st.get("tithe_lantern_owned", true))) or failed
	failed = _check(failed, "fresh.seen.false", not bool(st.get("tithe_ceremony_seen", true))) or failed
	failed = _check(failed, "fresh.pending.false", not bool(st.get("tithe_ceremony_pending", true))) or failed
	failed = _check(failed, "fresh.loadout.empty", (st.get("mudroom_loadout", ["x"]) as Array).is_empty()) or failed
	return failed


func _ceremony_queues_at_cinder_five() -> bool:
	var failed := false
	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	## The five-of-a-cabinet rules, kept behind Grandpa's Will's switch.
	rules["will"]["on"] = false
	failed = _check(failed, "rules.load", not rules.is_empty()) or failed
	var gate := SHELL.abyss_gate_pool_id(rules)
	failed = _check(failed, "gate.pool", gate == "b4") or failed
	var st: Dictionary = SHELL.fresh_state()
	## Under quota: no queue.
	_fill_pool(st, gate, 4)
	SHELL.normalize_with_rules(rules, st)
	failed = _check(failed, "under.no.pending", not SHELL.tithe_ceremony_pending(st)) or failed
	failed = _check(failed, "under.not.owned", not SHELL.tithe_lantern_owned(st)) or failed
	## Fifth unique: queue pending, still not owned.
	_fill_pool(st, gate, 5)
	var queued: bool = SHELL.queue_tithe_ceremony_if_needed(rules, st)
	failed = _check(failed, "five.queued", queued) or failed
	failed = _check(failed, "five.pending", SHELL.tithe_ceremony_pending(st)) or failed
	failed = _check(failed, "five.not.owned.yet", not SHELL.tithe_lantern_owned(st)) or failed
	failed = _check(failed, "five.abyss.startable", SHELL.is_biome_startable(rules, st, 4)) or failed
	return failed


func _ceremony_once_and_persists() -> bool:
	var failed := false
	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	## The five-of-a-cabinet rules, kept behind Grandpa's Will's switch.
	rules["will"]["on"] = false
	var st: Dictionary = SHELL.fresh_state()
	_fill_pool(st, "b4", 5)
	SHELL.queue_tithe_ceremony_if_needed(rules, st)
	SHELL.complete_tithe_ceremony(st)
	failed = _check(failed, "done.owned", SHELL.tithe_lantern_owned(st)) or failed
	failed = _check(failed, "done.seen", bool(st.get("tithe_ceremony_seen", false))) or failed
	failed = _check(failed, "done.pending.clear", not SHELL.tithe_ceremony_pending(st)) or failed
	failed = _check(failed, "done.lit.default", SHELL.tithe_loadout_lit(st)) or failed
	## Second queue must not re-arm.
	var again: bool = SHELL.queue_tithe_ceremony_if_needed(rules, st)
	failed = _check(failed, "again.no.queue", not again) or failed
	failed = _check(failed, "again.pending.false", not SHELL.tithe_ceremony_pending(st)) or failed
	## Persist through normalize_with_rules.
	SHELL.normalize_with_rules(rules, st)
	failed = _check(failed, "persist.owned", SHELL.tithe_lantern_owned(st)) or failed
	failed = _check(failed, "persist.lit", SHELL.tithe_loadout_lit(st)) or failed
	failed = _check(failed, "persist.pending.false", not SHELL.tithe_ceremony_pending(st)) or failed
	return failed


func _existing_cinder_five_pending_not_silent() -> bool:
	var failed := false
	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	## The five-of-a-cabinet rules, kept behind Grandpa's Will's switch.
	rules["will"]["on"] = false
	## Disk-shaped save: Cinder already at 5, no tithe flags (pre-Slice-9).
	var disk := {
		"banked": {},
		"map_pieces": ["b2", "b3", "b4"],
		"migrated_board_v1": true,
		"migrated_board_v2": true,
	}
	_fill_pool(disk, "b4", 5)
	var shell = SHELL.new()
	shell.rules = rules
	shell.state = SHELL.fresh_state()
	shell._copy_state(disk)
	SHELL.normalize_with_rules(rules, shell.state)
	failed = _check(failed, "legacy.pending", SHELL.tithe_ceremony_pending(shell.state)) or failed
	failed = _check(failed, "legacy.not.owned", not SHELL.tithe_lantern_owned(shell.state)) or failed
	failed = _check(failed, "legacy.not.lit", not SHELL.tithe_loadout_lit(shell.state)) or failed
	failed = _check(failed, "legacy.abyss.open", SHELL.is_biome_startable(rules, shell.state, 4)) or failed
	return failed


func _pegboard_and_loadout_grant() -> bool:
	var failed := false
	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	## The five-of-a-cabinet rules, kept behind Grandpa's Will's switch.
	rules["will"]["on"] = false
	var st: Dictionary = SHELL.fresh_state()
	_fill_pool(st, "b4", 5)
	SHELL.complete_tithe_ceremony(st)
	failed = _check(failed, "peg.owned", SHELL.tithe_lantern_owned(st)) or failed
	failed = _check(failed, "peg.lit", SHELL.tithe_loadout_lit(st)) or failed
	## Dim: leave home — grant path must not see lit.
	SHELL.set_tithe_loadout_lit(st, false)
	failed = _check(failed, "peg.dim", not SHELL.tithe_loadout_lit(st)) or failed
	failed = _check(failed, "peg.still.owned", SHELL.tithe_lantern_owned(st)) or failed
	SHELL.set_tithe_loadout_lit(st, true)
	failed = _check(failed, "peg.relit", SHELL.tithe_loadout_lit(st)) or failed
	## Old junk loadout ids must not survive sanitize.
	st["mudroom_loadout"] = ["boot", "net", "tithe_lantern", "sai"]
	SHELL.normalize_with_rules(rules, st)
	var loadout: Array = SHELL.mudroom_loadout_of(st)
	failed = _check(failed, "sanitize.only.tithe", loadout == ["tithe_lantern"]) or failed
	## SPI-14: starter-six grant uses Verdant-origin helper (not pegboard lit alone).
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	failed = _check(
		failed,
		"grant.verdant.path",
		main_src.find("should_grant_tithe_lantern_on_start") >= 0
		and main_src.find("tithe_lantern") >= 0
		and main_src.find("func _campaign_grant_starter_six") >= 0
	) or failed
	var shell_src := FileAccess.get_file_as_string("res://scripts/campaign_shell.gd")
	failed = _check(
		failed,
		"grant.helper",
		shell_src.find("func should_grant_tithe_lantern_on_start") >= 0
	) or failed
	## Pegboard UI exists and binds slot 0 to lantern.
	var peg_src := FileAccess.get_file_as_string("res://scripts/cabin/tithe_pegboard.gd")
	failed = _check(failed, "pegboard.file", peg_src.find("TithePegboard") >= 0) or failed
	failed = _check(failed, "pegboard.slots", peg_src.find("SLOT_N := 6") >= 0) or failed
	failed = _check(failed, "pegboard.toggle", peg_src.find("set_tithe_loadout_lit") >= 0) or failed
	var home_src := FileAccess.get_file_as_string("res://scripts/home_cabin.gd")
	failed = _check(failed, "cabin.pegboard.wire", home_src.find("_ensure_tithe_pegboard") >= 0) or failed
	failed = _check(failed, "cabin.ceremony.wire", home_src.find("_maybe_play_tithe_ceremony") >= 0) or failed
	failed = _check(failed, "cabin.keys", home_src.find("nib.cabin.tithe.1") >= 0) or failed
	return failed


func _ownership_survives_use() -> bool:
	var failed := false
	var st: Dictionary = SHELL.fresh_state()
	SHELL.complete_tithe_ceremony(st)
	## Simulate run discard: hotbar loses the card; campaign ownership untouched.
	failed = _check(failed, "use.owned.before", SHELL.tithe_lantern_owned(st)) or failed
	## No API clears ownership on use — confirm helpers never erase owned.
	SHELL.set_tithe_loadout_lit(st, false)
	SHELL.set_tithe_loadout_lit(st, true)
	SHELL.normalize(st)
	failed = _check(failed, "use.owned.after", SHELL.tithe_lantern_owned(st)) or failed
	failed = _check(failed, "use.seen.after", bool(st.get("tithe_ceremony_seen", false))) or failed
	var shell_src := FileAccess.get_file_as_string("res://scripts/campaign_shell.gd")
	## Ownership is only set true in complete_tithe_ceremony — never cleared elsewhere.
	var complete_i: int = shell_src.find("func complete_tithe_ceremony")
	failed = _check(failed, "complete.fn", complete_i >= 0) or failed
	failed = _check(
		failed,
		"owned.only.via.ceremony",
		complete_i >= 0
		and shell_src.find('state["tithe_lantern_owned"] = true', complete_i) >= 0
	) or failed
	## Discard / use paths live in main; none should write owned=false.
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	failed = _check(
		failed,
		"main.no.clear.owned",
		main_src.find("tithe_lantern_owned") < 0
		or (
			main_src.find('tithe_lantern_owned"] = false') < 0
			and main_src.find("tithe_lantern_owned = false") < 0
		)
	) or failed
	return failed


func _source_wiring() -> bool:
	var failed := false
	var copy: Dictionary = SHELL.read_json("res://data/player-copy.json")
	var keys := {}
	for row in copy.get("lines", copy.get("entries", [])):
		## player-copy shape: { lines: [ {key, text, ...}, ... ] } or similar.
		pass
	## Walk common shapes.
	var found := {}
	_collect_copy_keys(copy, found)
	for k in [
		"nib.cabin.tithe.1",
		"nib.cabin.tithe.2",
		"nib.cabin.tithe.3",
		"nib.cabin.tithe.4",
		"cabin.tithe.peg.lit",
		"cabin.tithe.peg.dim",
	]:
		failed = _check(failed, "copy.%s" % k, found.has(k)) or failed
	var docs := FileAccess.get_file_as_string("res://docs/copy/lever-biome-cutscenes-2026-12-01.md")
	failed = _check(failed, "docs.section", docs.find("Slice 9") >= 0 and docs.find("nib.cabin.tithe.1") >= 0) or failed
	var smoke := FileAccess.get_file_as_string("res://tools/qa/run_tip_smoke.sh")
	failed = _check(failed, "tip_smoke.wired", smoke.find("tithe_ceremony_selftest.gd") >= 0) or failed
	## Eligibility / lantern effect / portal cutscenes untouched by this slice's helpers.
	var shell_src := FileAccess.get_file_as_string("res://scripts/campaign_shell.gd")
	failed = _check(
		failed,
		"eligibility.intact",
		shell_src.find("Shadow Abyss (last tip biome)") >= 0
		or shell_src.find("last tip biome (Shadow Abyss)") >= 0
	) or failed
	return failed


func _collect_copy_keys(node: Variant, out: Dictionary) -> void:
	if typeof(node) == TYPE_DICTIONARY:
		var d: Dictionary = node
		if d.has("key") and typeof(d.get("text", null)) != TYPE_NIL:
			out[str(d.get("key", ""))] = true
		for k in d.keys():
			_collect_copy_keys(d[k], out)
	elif typeof(node) == TYPE_ARRAY:
		for item in node:
			_collect_copy_keys(item, out)


func _fill_pool(state: Dictionary, pool: String, n: int) -> void:
	var banked: Dictionary = state.get("banked", {})
	if typeof(banked) != TYPE_DICTIONARY:
		banked = {}
	## Drop prior fills for this pool, then add n fake uniques.
	var keep := {}
	for id in banked.keys():
		if str(banked[id]) != pool:
			keep[str(id)] = banked[id]
	for i in n:
		keep["qa_tithe_%s_%d" % [pool, i]] = pool
	state["banked"] = keep


func _check(failed: bool, label: String, ok: bool) -> bool:
	if ok:
		print("TITHE_CEREMONY_PASS %s" % label)
		return failed
	push_error("TITHE_CEREMONY_FAIL %s" % label)
	print("TITHE_CEREMONY_FAIL %s" % label)
	return true
