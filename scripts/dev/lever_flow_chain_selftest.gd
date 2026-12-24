extends SceneTree
## Slice 11: full lever-unlock chain + existing-save migration (headless).
## Walks fresh save → Verdant cabinet → levers 1–3 → Cinder 5 → Abyss startable
## + Tithe ceremony flag, plus a legacy shortcuts[] migration case.
## Run: godot --headless --path . --script res://scripts/dev/lever_flow_chain_selftest.gd
## Expect: LEVER_FLOW_CHAIN_OK


const OK_MARK := "LEVER_FLOW_CHAIN_OK"
const FAIL_MARK := "LEVER_FLOW_CHAIN_FAIL"
const SHELL := preload("res://scripts/campaign_shell.gd")
const COPY := preload("res://scripts/player_copy.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	COPY.reload()
	var failed := false
	failed = _full_chain() or failed
	failed = _existing_save_migration() or failed
	failed = _copy_and_source_locks() or failed
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


## Fresh → Verdant clear → lever 1 → startable Crystal → … → Cinder 5 → Abyss + ceremony.
func _full_chain() -> bool:
	var failed := false
	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	## The five-of-a-cabinet rules, kept behind Grandpa's Will's switch.
	rules["will"]["on"] = false
	failed = _check(failed, "rules.load", not rules.is_empty()) or failed
	var st: Dictionary = SHELL.fresh_state()
	st["migrated_board_v1"] = true
	st["migrated_board_v2"] = true
	SHELL.normalize_with_rules(rules, st)

	failed = _check(failed, "fresh.verdant", SHELL.is_biome_startable(rules, st, 0)) or failed
	failed = _check(failed, "fresh.crystal.locked", not SHELL.is_biome_startable(rules, st, 1)) or failed
	failed = _check(failed, "fresh.ashen.locked", not SHELL.is_biome_startable(rules, st, 2)) or failed
	failed = _check(failed, "fresh.cinder.locked", not SHELL.is_biome_startable(rules, st, 3)) or failed
	failed = _check(failed, "fresh.abyss.locked", not SHELL.is_biome_startable(rules, st, 4)) or failed
	failed = _check(failed, "fresh.no.ceremony", not SHELL.tithe_ceremony_pending(st)) or failed
	failed = _check(failed, "fresh.no.lantern", not SHELL.tithe_lantern_owned(st)) or failed

	## Verdant cabinet to 5 (lever ready on face 0); pull opens Crystal immediately.
	_fill(st, "b1", 5)
	SHELL.normalize_with_rules(rules, st)
	failed = _check(failed, "verdant.cabinet.no.crystal.yet", not SHELL.is_biome_startable(rules, st, 1)) or failed
	SHELL.open_portal(rules, st, "b1")
	failed = _check(failed, "lever1.crystal.startable", SHELL.is_biome_startable(rules, st, 1)) or failed
	failed = _check(failed, "lever1.ashen.still.locked", not SHELL.is_biome_startable(rules, st, 2)) or failed
	failed = _check(failed, "lever1.map_pieces.b2", (st.get("map_pieces", []) as Array).has("b2")) or failed

	## Crystal → Ashen.
	_fill(st, "b2", 5)
	SHELL.open_portal(rules, st, "b2")
	failed = _check(failed, "lever2.ashen.startable", SHELL.is_biome_startable(rules, st, 2)) or failed
	failed = _check(failed, "lever2.cinder.locked", not SHELL.is_biome_startable(rules, st, 3)) or failed

	## Ashen → Cinder.
	_fill(st, "b3", 5)
	SHELL.open_portal(rules, st, "b3")
	failed = _check(failed, "lever3.cinder.startable", SHELL.is_biome_startable(rules, st, 3)) or failed
	failed = _check(failed, "lever3.abyss.still.locked", not SHELL.is_biome_startable(rules, st, 4)) or failed
	failed = _check(failed, "pre.cinder5.no.ceremony", not SHELL.tithe_ceremony_pending(st)) or failed

	## Cinder 5 uniques: Abyss startable with no lever; Tithe ceremony pending.
	_fill(st, "b4", 5)
	SHELL.normalize_with_rules(rules, st)
	failed = _check(failed, "cinder5.abyss.startable", SHELL.is_biome_startable(rules, st, 4)) or failed
	failed = _check(failed, "cinder5.no.abyss.portal.required", not SHELL.biome_unlocked(rules, st, 4)) or failed
	failed = _check(failed, "cinder5.ceremony.pending", SHELL.tithe_ceremony_pending(st)) or failed
	failed = _check(failed, "cinder5.not.owned.yet", not SHELL.tithe_lantern_owned(st)) or failed

	## Ceremony completes ownership (Slice 9).
	SHELL.complete_tithe_ceremony(st)
	failed = _check(failed, "ceremony.owned", SHELL.tithe_lantern_owned(st)) or failed
	failed = _check(failed, "ceremony.seen", bool(st.get("tithe_ceremony_seen", false))) or failed
	failed = _check(failed, "ceremony.pending.clear", not SHELL.tithe_ceremony_pending(st)) or failed
	## Wave 2: a lit Tithe Lantern forces the next outing to start in Verdant Hollow.
	failed = _check(failed, "ceremony.lantern.lit", SHELL.tithe_loadout_lit(st)) or failed
	failed = _check(failed, "ceremony.verdant.startable", SHELL.is_biome_startable(rules, st, 0)) or failed
	failed = _check(failed, "ceremony.crystal.blocked.while.lit", not SHELL.is_biome_startable(rules, st, 1)) or failed
	failed = _check(failed, "ceremony.ashen.blocked.while.lit", not SHELL.is_biome_startable(rules, st, 2)) or failed
	failed = _check(failed, "ceremony.cinder.blocked.while.lit", not SHELL.is_biome_startable(rules, st, 3)) or failed
	failed = _check(failed, "ceremony.abyss.blocked.while.lit", not SHELL.is_biome_startable(rules, st, 4)) or failed

	## Dim the lantern: later biomes stay startable (no one-behind / shortcut required).
	SHELL.set_tithe_loadout_lit(st, false)
	failed = _check(failed, "ceremony.abyss.still.startable", SHELL.is_biome_startable(rules, st, 4)) or failed
	failed = _check(failed, "chain.crystal.stays", SHELL.is_biome_startable(rules, st, 1)) or failed
	failed = _check(failed, "chain.ashen.stays", SHELL.is_biome_startable(rules, st, 2)) or failed
	failed = _check(failed, "chain.cinder.stays", SHELL.is_biome_startable(rules, st, 3)) or failed

	## grant_shortcut remains a no-op (does not recreate fields or change startability).
	var before_pieces: Array = (st.get("map_pieces", []) as Array).duplicate()
	var g: Dictionary = SHELL.grant_shortcut(rules, st, "b5")
	failed = _check(failed, "grant.retired", bool(g.get("retired", false))) or failed
	failed = _check(failed, "grant.no.shortcuts.field", not st.has("shortcuts")) or failed
	failed = _check(failed, "grant.map_pieces.unchanged", (st.get("map_pieces", []) as Array) == before_pieces) or failed
	return failed


## Old save with shortcuts[] / shortcut_fresh migrates into map_pieces and drops fields.
func _existing_save_migration() -> bool:
	var failed := false
	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	## The five-of-a-cabinet rules, kept behind Grandpa's Will's switch.
	rules["will"]["on"] = false
	var old: Dictionary = SHELL.fresh_state()
	old["migrated_board_v1"] = true
	old["migrated_board_v2"] = false
	old["shortcuts"] = ["b2", "b3"]
	old["shortcut_fresh"] = ["b3"]
	old["shortcut_badge_seen"] = ["b2"]
	_fill(old, "b1", 5)
	SHELL.normalize_with_rules(rules, old)
	failed = _check(failed, "mig.crystal.startable", SHELL.is_biome_startable(rules, old, 1)) or failed
	failed = _check(failed, "mig.ashen.startable", SHELL.is_biome_startable(rules, old, 2)) or failed
	failed = _check(failed, "mig.map.has.b2", (old.get("map_pieces", []) as Array).has("b2")) or failed
	failed = _check(failed, "mig.map.has.b3", (old.get("map_pieces", []) as Array).has("b3")) or failed
	failed = _check(failed, "mig.no.shortcuts", not old.has("shortcuts")) or failed
	failed = _check(failed, "mig.no.fresh", not old.has("shortcut_fresh")) or failed
	failed = _check(failed, "mig.no.badge", not old.has("shortcut_badge_seen")) or failed
	failed = _check(failed, "mig.v2.flag", bool(old.get("migrated_board_v2", false))) or failed
	## Abyss still needs Cinder 5 even after shortcut migration.
	failed = _check(failed, "mig.abyss.still.locked", not SHELL.is_biome_startable(rules, old, 4)) or failed
	_fill(old, "b4", 5)
	SHELL.normalize_with_rules(rules, old)
	failed = _check(failed, "mig.then.abyss", SHELL.is_biome_startable(rules, old, 4)) or failed
	failed = _check(failed, "mig.then.ceremony", SHELL.tithe_ceremony_pending(old)) or failed
	return failed


func _copy_and_source_locks() -> bool:
	var failed := false
	var cab: String = COPY.text("nib.portal.shadow.reveal.cabinet", "")
	var low := cab.to_lower()
	## 2026-12-20: the Abyss does have a lever (it opens Endless); never say otherwise.
	failed = _check(failed, "copy.no_false_no_lever", low.find("no lever") < 0) or failed
	failed = _check(failed, "copy.not_only_road", low.find("only the long road") < 0) or failed
	failed = _check(failed, "copy.true_end", low.find("true end") >= 0) or failed

	var seq := FileAccess.get_file_as_string("res://scripts/cabin/board_sequences.gd")
	failed = _check(failed, "seq.no._shortcut_keys.def", seq.find("func _shortcut_keys") < 0) or failed
	failed = _check(failed, "seq.no.grant_shortcut.call", seq.find("grant_shortcut") < 0) or failed
	failed = _check(failed, "seq.no.shortcut.splash", seq.find("splash/shortcut_") < 0) or failed

	var shell := FileAccess.get_file_as_string("res://scripts/campaign_shell.gd")
	failed = _check(failed, "shell.eligibility", shell.find("func is_biome_startable") >= 0) or failed
	failed = _check(failed, "shell.ceremony", shell.find("func queue_tithe_ceremony_if_needed") >= 0) or failed

	var smoke := FileAccess.get_file_as_string("res://tools/qa/run_tip_smoke.sh")
	failed = _check(failed, "tip_smoke.wired", smoke.find("lever_flow_chain_selftest.gd") >= 0) or failed

	var audit := FileAccess.get_file_as_string("res://docs/flow/lever-unlock-flow-audit-2026-12-01.md")
	failed = _check(
		failed,
		"audit.post_impl",
		audit.find("## Post-implementation status") >= 0
	) or failed
	return failed


func _fill(state: Dictionary, pool: String, n: int) -> void:
	var banked: Dictionary = state.get("banked", {})
	if typeof(banked) != TYPE_DICTIONARY:
		banked = {}
	## Keep existing uniques for this pool; top up to n.
	var have := 0
	for k in banked.keys():
		if str(banked[k]) == pool:
			have += 1
	for i in range(have, n):
		banked["%s_lfc_%d" % [pool, i]] = pool
	state["banked"] = banked


func _check(failed: bool, label: String, ok: bool) -> bool:
	print(("PASS " if ok else "FAIL ") + label)
	return failed or not ok
