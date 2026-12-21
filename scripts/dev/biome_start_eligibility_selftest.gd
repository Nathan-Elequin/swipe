extends SceneTree
## Slice 2: lever / Abyss-cabinet fresh-start eligibility (headless).
## Run: godot --headless --path . --script res://scripts/dev/biome_start_eligibility_selftest.gd

const OK_MARK := "BIOME_START_ELIGIBILITY_OK"
const FAIL_MARK := "BIOME_START_ELIGIBILITY_FAIL"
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
	failed = _check(failed, "helper.exists", shell_src.find("func is_biome_startable") >= 0) or failed

	## Fresh: only Verdant.
	var fresh: Dictionary = SHELL.fresh_state()
	fresh["migrated_board_v1"] = true
	SHELL.normalize_with_rules(rules, fresh)
	failed = _check(failed, "verdant.always", SHELL.is_biome_startable(rules, fresh, 0)) or failed
	failed = _check(failed, "crystal.fresh.locked", not SHELL.is_biome_startable(rules, fresh, 1)) or failed
	failed = _check(failed, "ashen.fresh.locked", not SHELL.is_biome_startable(rules, fresh, 2)) or failed
	failed = _check(failed, "cinder.fresh.locked", not SHELL.is_biome_startable(rules, fresh, 3)) or failed
	failed = _check(failed, "abyss.fresh.locked", not SHELL.is_biome_startable(rules, fresh, 4)) or failed
	failed = _check(failed, "can_start.alias", SHELL.can_start(rules, fresh, 0) == SHELL.is_biome_startable(rules, fresh, 0)) or failed
	failed = _check(failed, "neg.index", not SHELL.is_biome_startable(rules, fresh, -1)) or failed
	failed = _check(failed, "oob.index", not SHELL.is_biome_startable(rules, fresh, 99)) or failed

	## Cabinet alone does not start Crystal — lever / portal does.
	var lit: Dictionary = SHELL.fresh_state()
	lit["migrated_board_v1"] = true
	_fill(lit, "b1", 5)
	SHELL.normalize_with_rules(rules, lit)
	failed = _check(failed, "cabinet.no_start.crystal", not SHELL.is_biome_startable(rules, lit, 1)) or failed
	SHELL.open_portal(rules, lit, "b1")
	failed = _check(failed, "lever.starts.crystal", SHELL.is_biome_startable(rules, lit, 1)) or failed
	failed = _check(failed, "lever.still.no.ashen", not SHELL.is_biome_startable(rules, lit, 2)) or failed

	## Chain: each lever opens the next start floor.
	var chain: Dictionary = SHELL.fresh_state()
	chain["migrated_board_v1"] = true
	_fill(chain, "b1", 5)
	_fill(chain, "b2", 5)
	_fill(chain, "b3", 5)
	SHELL.open_portal(rules, chain, "b1")
	SHELL.open_portal(rules, chain, "b2")
	SHELL.open_portal(rules, chain, "b3")
	failed = _check(failed, "chain.crystal", SHELL.is_biome_startable(rules, chain, 1)) or failed
	failed = _check(failed, "chain.ashen", SHELL.is_biome_startable(rules, chain, 2)) or failed
	failed = _check(failed, "chain.cinder", SHELL.is_biome_startable(rules, chain, 3)) or failed
	failed = _check(failed, "chain.abyss.still.no", not SHELL.is_biome_startable(rules, chain, 4)) or failed

	## Abyss: Cinder Forge cabinet quota, no portal required.
	var abyss4: Dictionary = SHELL.fresh_state()
	abyss4["migrated_board_v1"] = true
	_fill(abyss4, "b4", 4)
	SHELL.normalize_with_rules(rules, abyss4)
	failed = _check(failed, "abyss.four.no", not SHELL.is_biome_startable(rules, abyss4, 4)) or failed
	var abyss5: Dictionary = SHELL.fresh_state()
	abyss5["migrated_board_v1"] = true
	_fill(abyss5, "b4", 5)
	SHELL.normalize_with_rules(rules, abyss5)
	failed = _check(failed, "abyss.five.yes", SHELL.is_biome_startable(rules, abyss5, 4)) or failed
	failed = _check(failed, "abyss.without.portal", not SHELL.biome_unlocked(rules, abyss5, 4)) or failed
	failed = _check(failed, "abyss.does.not.start.cinder", not SHELL.is_biome_startable(rules, abyss5, 3)) or failed

	## Slice 4: leftover shortcuts[] union into map_pieces, then fields drop.
	var legacy: Dictionary = SHELL.fresh_state()
	legacy["migrated_board_v1"] = true
	legacy["migrated_board_v2"] = false
	legacy["shortcuts"] = ["b2"]
	SHELL.normalize_with_rules(rules, legacy)
	failed = _check(failed, "legacy.shortcut.unions.start", SHELL.is_biome_startable(rules, legacy, 1)) or failed
	failed = _check(failed, "legacy.shortcut.field.stripped", not legacy.has("shortcuts")) or failed
	failed = _check(failed, "legacy.map_pieces.has.b2", (legacy["map_pieces"] as Array).has("b2")) or failed

	## Source lock: picker + launch gate use the helper.
	var held := FileAccess.get_file_as_string("res://scripts/cabin/held_map.gd")
	var main := FileAccess.get_file_as_string("res://scripts/main.gd")
	failed = _check(failed, "held_map.uses.helper", held.find("is_biome_startable") >= 0) or failed
	failed = _check(failed, "launch.uses.helper", main.find("is_biome_startable") >= 0) or failed
	## Freeze guard from #570 still present.
	failed = _check(failed, "freeze.guard.intact", main.find("EMPTY_BUSY_WATCHDOG_SEC") >= 0) or failed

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
		banked["%s_elig_%d" % [pool, start + i]] = pool
	state["banked"] = banked


func _check(failed: bool, label: String, ok: bool) -> bool:
	print(("PASS " if ok else "FAIL ") + label)
	return failed or not ok
