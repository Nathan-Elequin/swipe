extends SceneTree
## Wave 2 Batch E: headless regression for late-game Cinder Forge → Shadow Abyss.
## Covers cabinet/portal path (Will off), Grandpa's Lantern door (Will on),
## tip-clear → tithe ending, and ability-family / SFX coverage for live monsters.
## Run: godot --headless --path . --script res://scripts/dev/late_game_run_selftest.gd
## Expect LATE_GAME_RUN_OK.

const SHELL := preload("res://scripts/campaign_shell.gd")
const FAMILIES := preload("res://scripts/fx/ability_families.gd")
const WILL := preload("res://scripts/will_rules.gd")

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	_check("five biomes", SHELL.biomes_of(rules).size() == 5)
	_check("b4 is Cinder Forge", str((SHELL.biomes_of(rules)[3] as Dictionary).get("name", "")) == "Cinder Forge")
	_check("b5 is Shadow Abyss", str((SHELL.biomes_of(rules)[4] as Dictionary).get("name", "")) == "Shadow Abyss")

	_deck_mix(rules)
	_cinder_to_abyss_cabinet(rules)
	_lantern_door_will(rules)
	_family_coverage()
	_tithe_hooks(rules)
	_source_locks()

	print("LATE_GAME_RUN_FAIL" if failed else "LATE_GAME_RUN_OK")
	quit(1 if failed else 0)


func _deck_mix(rules: Dictionary) -> void:
	## Will off so compose uses the standard tip mixes.
	rules["will"]["on"] = false
	var expect := {
		"b4": Vector3i(4, 4, 2),
		"b5": Vector3i(4, 3, 3),
	}
	var roster: Array = _roster(10, 10, 10, true)
	var mill_seen: Dictionary = SHELL.empty_mill_seen()
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for biome_id in ["b4", "b5"]:
		var deal: Dictionary = SHELL.compose(rules, rng, roster, str(biome_id), mill_seen)
		var ids: Array = deal.get("ids", [])
		var tel: Array = deal.get("telegraph", [])
		var want: Vector3i = expect[str(biome_id)]
		_check("%s deck has 10" % biome_id, ids.size() == 10)
		_check("%s weak mix" % biome_id, _count_ids(ids, roster, 1) == want.x)
		_check("%s tough mix" % biome_id, _count_ids(ids, roster, 2) == want.y)
		_check("%s deadly mix" % biome_id, _count_ids(ids, roster, 3) == want.z)
		_check("%s telegraph bosses" % biome_id, tel.size() == want.z)
		for boss in tel:
			_check("%s boss %s seated" % [biome_id, boss], ids.has(str(boss)))


func _cinder_to_abyss_cabinet(rules: Dictionary) -> void:
	## Classic path: levers open Cinder; Abyss needs Cinder cabinet quota.
	rules["will"]["on"] = false
	var state: Dictionary = SHELL.fresh_state()
	_fill_pool(rules, state, "b1", 5)
	_fill_pool(rules, state, "b2", 5)
	_fill_pool(rules, state, "b3", 5)
	SHELL.open_portal(rules, state, "b1")
	SHELL.open_portal(rules, state, "b2")
	SHELL.open_portal(rules, state, "b3")
	_check("Cinder Forge startable via portal", SHELL.can_start(rules, state, 3))
	_check("Abyss shut without Cinder cabinet", not SHELL.can_start(rules, state, 4))
	_fill_pool(rules, state, "b4", 5)
	_check("Abyss opens after Cinder quota", SHELL.can_start(rules, state, 4))
	_check("abyss gate pool is b4", SHELL.abyss_gate_pool_id(rules) == "b4")
	## Push needs the Abyss portal stamped (map_pieces); fresh-start uses cabinet quota alone.
	SHELL.open_portal(rules, state, "b4")
	SHELL.begin_run(state, 3, false, false)
	_check("can push into Abyss after Cinder portal", SHELL.can_push(rules, state))
	_check("push into Abyss", SHELL.push_deeper(rules, state))
	_check("now in Shadow Abyss (cabinet path)", SHELL.current_biome_id(rules, state) == "b5")
	SHELL.note_tip_dungeon_cleared(rules, state)
	_check("Abyss tip clear marks final clear", bool((state["run"] as Dictionary).get("final_clear_eligible", false)))
	## Fresh-start Abyss after Cinder cabinet also resolves cleanly.
	SHELL.end_run(state)
	SHELL.begin_run(state, 4, false, false)
	_check("fresh-start Shadow Abyss after Cinder quota", SHELL.current_biome_id(rules, state) == "b5")
	SHELL.end_run(state)


func _lantern_door_will(rules: Dictionary) -> void:
	## Grandpa's Will: Abyss never fresh-starts; Push needs Grandpa's Lantern in hand.
	rules["will"]["on"] = true
	var state: Dictionary = SHELL.fresh_state()
	state["will"] = WILL.blank()
	state["will"]["areas"] = ["b2", "b3", "b4", "b5"]
	state["tithe_lantern_owned"] = true
	state["tithe_ceremony_seen"] = true
	_check("Will: Abyss unlocked but never a fresh start", SHELL.biome_unlocked(rules, state, 4) and not SHELL.can_start(rules, state, 4))
	SHELL.begin_run(state, 3, false, false)
	(state["run"] as Dictionary)["lantern"] = false
	_check("lantern door shuts without lantern", SHELL.lantern_door_shut(rules, state))
	_check("cannot push into Abyss without lantern", not SHELL.can_push(rules, state))
	_check("push block key is lantern", SHELL.push_block_key(rules, state) == "nib.push_block.lantern")
	(state["run"] as Dictionary)["lantern"] = true
	_check("lantern door opens with lantern", not SHELL.lantern_door_shut(rules, state))
	_check("can push into Abyss with lantern", SHELL.can_push(rules, state))
	_check("push succeeds", SHELL.push_deeper(rules, state))
	_check("now in Shadow Abyss", SHELL.current_biome_id(rules, state) == "b5")
	(state["run"] as Dictionary)["started_verdant"] = true
	SHELL.note_tip_dungeon_cleared(rules, state)
	_check("Abyss tip clear marks final clear (Will)", bool((state["run"] as Dictionary).get("final_clear_eligible", false)))
	var pending: String = SHELL.queue_tithe_ending_from_clear(state, true)
	_check("clear with lantern queues true ending", pending == "true")
	_check("pending consumed kind is true", SHELL.take_tithe_ending_pending(state) == "true")


func _family_coverage() -> void:
	var runtime: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/runtime.json"))
	var live: Array = (runtime as Dictionary).get("monsters", []) if typeof(runtime) == TYPE_DICTIONARY else []
	var missing: Array = []
	for id in live:
		if not FAMILIES.has_family(str(id)):
			missing.append(str(id))
	_check("every live monster has a family (late-game cut-ins)", missing.is_empty())
	var sfx: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/sfx-map.json"))
	var cues: Dictionary = (sfx as Dictionary).get("cues", {}) if typeof(sfx) == TYPE_DICTIONARY else {}
	for fam in FAMILIES.FAMILIES.keys():
		var sound: String = str(FAMILIES.FAMILIES[fam].get("sound", ""))
		if sound == "":
			continue
		_check("family %s cue exists (%s)" % [fam, sound], cues.has(sound))


func _tithe_hooks(rules: Dictionary) -> void:
	rules["will"]["on"] = true
	var state: Dictionary = SHELL.fresh_state()
	state["tithe_lantern_owned"] = true
	SHELL.begin_run(state, 0, false, false)
	_check("Verdant start grants lantern when owned", SHELL.should_grant_tithe_lantern_on_start(state))
	SHELL.begin_run(state, 3, false, false)
	_check("Cinder mid-start does not silent-grant lantern", not SHELL.should_grant_tithe_lantern_on_start(state))
	SHELL.begin_run(state, 4, false, false)
	_check("Abyss start does not silent-grant lantern", not SHELL.should_grant_tithe_lantern_on_start(state))


func _source_locks() -> void:
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	_check("main tracks hotbar lantern", main_src.find("_hotbar_has_tithe_lantern") >= 0)
	_check("main stamps run.lantern", main_src.find("lantern") >= 0 and main_src.find("_hotbar_has_tithe_lantern") >= 0)
	var shell_src := FileAccess.get_file_as_string("res://scripts/campaign_shell.gd")
	_check("shell has lantern_door_shut", shell_src.find("func lantern_door_shut") >= 0)
	_check("take arc has lethal telegraph", FileAccess.get_file_as_string("res://scripts/ui/take_arc.gd").find("lethal_warn") >= 0)
	_check("hub has lethal flag", FileAccess.get_file_as_string("res://scripts/boss_wheel.gd").find("hub_lethal") >= 0)
	## Runtime must never preload scripts/dev (web export strips the folder). load() in editor is fine.
	_check("no scripts/dev preload in main", main_src.find('preload("res://scripts/dev/') < 0 and main_src.find("preload('res://scripts/dev/") < 0)


func _fill_pool(rules: Dictionary, state: Dictionary, pool: String, n: int) -> void:
	var ids: Array = []
	var map := {}
	for i in n:
		var id := "%s_%d" % [pool, i]
		ids.append(id)
		map[id] = pool
	SHELL.bank(rules, state, ids, map)


func _roster(weak_n: int, tough_n: int, deadly_n: int, conflicts: bool) -> Array:
	var out: Array = []
	for i in weak_n:
		out.append({"id": "w%d" % i, "tier": 1})
	for i in tough_n:
		out.append({"id": "t%d" % i, "tier": 2})
	for i in deadly_n:
		var row := {"id": "d%d" % i, "tier": 3}
		if conflicts and i == 0:
			row["conflicts"] = ["d1"]
		if conflicts and i == 1:
			row["conflicts"] = ["d0"]
		out.append(row)
	return out


func _count_ids(ids: Array, roster: Array, tier: int) -> int:
	var n := 0
	for id in ids:
		for row in roster:
			if str(row.get("id", "")) == str(id) and int(row.get("tier", 0)) == tier:
				n += 1
				break
	return n


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
