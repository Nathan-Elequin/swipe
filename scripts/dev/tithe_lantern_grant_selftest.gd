extends SceneTree
## SPI-14 PR1: Grandpa's Lantern grant gate — Verdant origin only.
## Run: godot --headless --path . --script res://scripts/dev/tithe_lantern_grant_selftest.gd
## Expect: TITHE_LANTERN_GRANT_OK

const OK_MARK := "TITHE_LANTERN_GRANT_OK"
const FAIL_MARK := "TITHE_LANTERN_GRANT_FAIL"
const SHELL := preload("res://scripts/campaign_shell.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _catalog_copy() or failed
	failed = _grant_matrix() or failed
	failed = _source_locks() or failed
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _catalog_copy() -> bool:
	var failed := false
	var cat: Dictionary = SHELL.read_json("res://data/catalog.json")
	var board: Dictionary = SHELL.read_json("res://data/content-board.json")
	var card: Dictionary = {}
	for it in cat.get("items", []):
		if str(it.get("id", "")) == "tithe_lantern":
			card = it
			break
	failed = _check(failed, "catalog.exists", not card.is_empty()) or failed
	failed = _check(failed, "catalog.id.unchanged", str(card.get("id", "")) == "tithe_lantern") or failed
	failed = _check(failed, "catalog.name", str(card.get("name", "")) == "Grandpa's Lantern") or failed
	failed = _check(
		failed,
		"catalog.ability",
		str(card.get("ability", "")) == "Defeat any three Monsters"
	) or failed
	failed = _check(
		failed,
		"catalog.explainer",
		str(card.get("explainer", "")) == "Defeat any three units on the board"
	) or failed
	failed = _check(
		failed,
		"catalog.no.old.name",
		str(card.get("name", "")).find("Grandfather's Tithe") < 0
	) or failed
	var board_card: Dictionary = {}
	for it2 in board.get("items", []):
		if str(it2.get("id", "")) == "tithe_lantern":
			board_card = it2
			break
	failed = _check(failed, "board.name", str(board_card.get("name", "")) == "Grandpa's Lantern") or failed
	failed = _check(
		failed,
		"board.ability",
		str(board_card.get("ability", "")) == "Defeat any three Monsters"
	) or failed
	## Peg hover copy is Jam/Nathan Script desk text (not Tithe / Grandfather).
	var copy: Dictionary = SHELL.read_json("res://data/player-copy.json")
	var lit := ""
	var dim := ""
	for row in copy.get("rows", []):
		if str(row.get("key", "")) == "cabin.tithe.peg.lit":
			lit = str(row.get("text", ""))
		elif str(row.get("key", "")) == "cabin.tithe.peg.dim":
			dim = str(row.get("text", ""))
	failed = _check(failed, "copy.peg.lit", lit.find("Grandpa") >= 0 and lit.find("Defeat") >= 0) or failed
	failed = _check(failed, "copy.peg.dim", dim.find("Grandpa") >= 0 and dim.find("Defeat") >= 0) or failed
	failed = _check(failed, "copy.peg.no.tithe.word", lit.find("Tithe") < 0 and dim.find("Tithe") < 0) or failed
	return failed


func _grant_matrix() -> bool:
	var failed := false
	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	var st: Dictionary = SHELL.fresh_state()
	## Not owned → never grant.
	SHELL.begin_run(st, 0, false, false)
	failed = _check(failed, "unowned.verdant.false", not SHELL.should_grant_tithe_lantern_on_start(st)) or failed
	SHELL.complete_tithe_ceremony(st)
	failed = _check(failed, "owned.after.ceremony", SHELL.tithe_lantern_owned(st)) or failed
	## Verdant origin (index 0) → grant even if pegboard dimmed.
	SHELL.begin_run(st, 0, false, false)
	SHELL.set_tithe_loadout_lit(st, false)
	failed = _check(failed, "verdant.dim.still.grant", SHELL.should_grant_tithe_lantern_on_start(st)) or failed
	SHELL.set_tithe_loadout_lit(st, true)
	failed = _check(failed, "verdant.lit.grant", SHELL.should_grant_tithe_lantern_on_start(st)) or failed
	## Crystal / mid-map start (index 1) → no grant even when lit.
	SHELL.begin_run(st, 1, false, false)
	SHELL.set_tithe_loadout_lit(st, true)
	failed = _check(failed, "crystal.lit.no.grant", not SHELL.should_grant_tithe_lantern_on_start(st)) or failed
	## Later biomes.
	for idx in [2, 3, 4]:
		SHELL.begin_run(st, idx, false, false)
		SHELL.set_tithe_loadout_lit(st, true)
		failed = _check(
			failed,
			"biome%d.no.grant" % idx,
			not SHELL.should_grant_tithe_lantern_on_start(st)
		) or failed
	## Endless never grants.
	SHELL.begin_run(st, 0, false, true)
	SHELL.set_tithe_loadout_lit(st, true)
	failed = _check(failed, "endless.no.grant", not SHELL.should_grant_tithe_lantern_on_start(st)) or failed
	## After Verdant clear, biome_index advances — no re-grant on next dungeon setup.
	SHELL.begin_run(st, 0, false, false)
	failed = _check(failed, "verdant.start.grant", SHELL.should_grant_tithe_lantern_on_start(st)) or failed
	_bump_biome(st)
	failed = _check(failed, "after.advance.no.grant", not SHELL.should_grant_tithe_lantern_on_start(st)) or failed
	## Shortcut into Verdant (index 0) still counts as Verdant start.
	SHELL.begin_run(st, 0, true, false)
	failed = _check(failed, "verdant.shortcut.grant", SHELL.should_grant_tithe_lantern_on_start(st)) or failed
	## Normalize keeps helper stable.
	SHELL.normalize_with_rules(rules, st)
	failed = _check(failed, "normalize.still.verdant", SHELL.should_grant_tithe_lantern_on_start(st)) or failed
	## Opening hand is always six: lantern takes one random slot (never a 7th).
	var mix_n: int = SHELL.starter_hook_count(rules)
	failed = _check(failed, "mix.is.six", mix_n == 6) or failed
	failed = _check(
		failed,
		"random.with.lantern.is.five",
		SHELL.opening_random_starter_count(rules, true) == 5
	) or failed
	failed = _check(
		failed,
		"random.without.lantern.is.six",
		SHELL.opening_random_starter_count(rules, false) == 6
	) or failed
	failed = _check(
		failed,
		"hand.with.lantern.is.six",
		SHELL.planned_opening_hand_size(rules, true) == 6
	) or failed
	failed = _check(
		failed,
		"hand.without.lantern.is.six",
		SHELL.planned_opening_hand_size(rules, false) == 6
	) or failed
	failed = _check(
		failed,
		"hand.never.seven",
		SHELL.planned_opening_hand_size(rules, true) == mix_n
		and SHELL.planned_opening_hand_size(rules, false) == mix_n
	) or failed
	return failed


func _bump_biome(state: Dictionary) -> void:
	var run: Dictionary = state.get("run", {})
	if typeof(run) != TYPE_DICTIONARY:
		return
	run["biome_index"] = int(run.get("biome_index", 0)) + 1
	state["run"] = run


func _source_locks() -> bool:
	var failed := false
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var shell_src := FileAccess.get_file_as_string("res://scripts/campaign_shell.gd")
	var smoke := FileAccess.get_file_as_string("res://tools/qa/run_tip_smoke.sh")
	failed = _check(
		failed,
		"shell.helper",
		shell_src.find("func should_grant_tithe_lantern_on_start") >= 0
	) or failed
	failed = _check(
		failed,
		"main.uses.helper",
		main_src.find("should_grant_tithe_lantern_on_start") >= 0
	) or failed
	## Old pegboard-lit grant path must not be the starter-six gate anymore.
	var grant_fn: int = main_src.find("func _campaign_grant_starter_six")
	failed = _check(failed, "grant.fn", grant_fn >= 0) or failed
	if grant_fn >= 0:
		var slice: String = main_src.substr(grant_fn, 1200)
		failed = _check(
			failed,
			"grant.not.loadout.lit",
			slice.find("tithe_loadout_lit") < 0
		) or failed
		failed = _check(
			failed,
			"grant.has.helper",
			slice.find("should_grant_tithe_lantern_on_start") >= 0
		) or failed
		failed = _check(
			failed,
			"grant.uses.slot.count",
			slice.find("opening_random_starter_count") >= 0
		) or failed
		failed = _check(
			failed,
			"grant.trims.tiers",
			slice.find("while tiers.size() > random_n") >= 0
		) or failed
	failed = _check(
		failed,
		"shell.slot.helpers",
		shell_src.find("func opening_random_starter_count") >= 0
		and shell_src.find("func planned_opening_hand_size") >= 0
	) or failed
	failed = _check(
		failed,
		"tip_smoke.wired",
		smoke.find("tithe_lantern_grant_selftest.gd") >= 0
		and smoke.find("TITHE_LANTERN_GRANT_SMOKE") >= 0
	) or failed
	return failed


func _check(failed: bool, label: String, ok: bool) -> bool:
	print(("PASS " if ok else "FAIL ") + label)
	return failed or not ok
