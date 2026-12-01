class_name CampaignShell
extends RefCounted
## Campaign rules for the 5-biome shell. main.gd calls these. The selftest does too.


const SAVE_PATH := "user://campaign_save.json"
const DATA_PATH := "res://data/campaign.json"

var rules: Dictionary = {}
var state: Dictionary = {}


func load_all() -> void:
	rules = read_json(DATA_PATH)
	var disk: Dictionary = read_json(SAVE_PATH)
	state = fresh_state()
	var from_disk := not disk.is_empty()
	if from_disk:
		_copy_state(disk)
	var had_v2 := bool(state.get("migrated_board_v2", false))
	normalize_with_rules(rules, state)
	var need_write := false
	if bool(state.get("run", {}).get("active", false)):
		end_run(state)
		need_write = true
	## Persist Slice 4 migration so disk drops retired shortcut fields on next write.
	if from_disk and not had_v2 and bool(state.get("migrated_board_v2", false)):
		need_write = true
	if need_write:
		write()


func write() -> void:
	normalize_with_rules(rules, state)
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(state))


static func read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed


static func fresh_state() -> Dictionary:
	return {
		"banked": {},
		"seen_deadly": [],
		"map_pieces": [],
		"endless_unlocked": false,
		"endless_best": 0,
		"won": false,
		"drawer_seen": false,
		## Durable after Leave that follows a real tip-dungeon clear (not mere return).
		## Distinct from cabinets_complete won/endless and from full-collection inheritance.
		"final_dungeon_cleared": false,
		"pencil_fresh": [],
		"mudroom_loadout": [],
		## Slice 9: Tithe Lantern ownership + one-time Abyss-open cabin ceremony.
		## Owned is permanent; mudroom_loadout lit entries are per-delve bring flags.
		"tithe_lantern_owned": false,
		"tithe_ceremony_seen": false,
		"tithe_ceremony_pending": false,
		## Slice 10: one-shot pending after Abyss clear leave — "true" | "hint" | "".
		"tithe_ending_pending": "",
		## Trophy-board Package D. Shortcut arrays retired in Slice 4 (migrated_board_v2).
		"board_complete_seen": [],
		"migrated_board_v1": false,
		"migrated_board_v2": false,
		"next_run": {},
		"run": _idle_run(),
	}


static func normalize(state: Dictionary) -> void:
	if typeof(state.get("banked", {})) != TYPE_DICTIONARY:
		state["banked"] = {}
	var seen: Variant = state.get("seen_deadly", [])
	var clean: Array = []
	if typeof(seen) == TYPE_ARRAY or typeof(seen) == TYPE_PACKED_STRING_ARRAY:
		for raw_seen in seen:
			var seen_id := str(raw_seen)
			if seen_id != "" and not clean.has(seen_id):
				clean.append(seen_id)
	state["seen_deadly"] = clean
	state["endless_unlocked"] = bool(state.get("endless_unlocked", false))
	state["endless_best"] = maxi(0, int(state.get("endless_best", 0)))
	state["won"] = bool(state.get("won", false))
	state["drawer_seen"] = bool(state.get("drawer_seen", false))
	state["final_dungeon_cleared"] = bool(state.get("final_dungeon_cleared", false))
	state["map_pieces"] = _clean_id_list(state.get("map_pieces", []))
	state["pencil_fresh"] = _clean_id_list(state.get("pencil_fresh", []))
	## Retired shortcut fields: clean only if still present (Slice 4 strips them).
	if state.has("shortcuts"):
		state["shortcuts"] = _clean_id_list(state.get("shortcuts", []))
	if state.has("shortcut_fresh"):
		state["shortcut_fresh"] = _clean_id_list(state.get("shortcut_fresh", []))
	if state.has("shortcut_badge_seen"):
		state["shortcut_badge_seen"] = _clean_id_list(state.get("shortcut_badge_seen", []))
	state["board_complete_seen"] = _clean_id_list(state.get("board_complete_seen", []))
	state["migrated_board_v1"] = bool(state.get("migrated_board_v1", false))
	state["migrated_board_v2"] = bool(state.get("migrated_board_v2", false))
	state["tithe_lantern_owned"] = bool(state.get("tithe_lantern_owned", false))
	state["tithe_ceremony_seen"] = bool(state.get("tithe_ceremony_seen", false))
	state["tithe_ceremony_pending"] = bool(state.get("tithe_ceremony_pending", false))
	var pending_end := str(state.get("tithe_ending_pending", "")).strip_edges().to_lower()
	if pending_end != "true" and pending_end != "hint":
		pending_end = ""
	state["tithe_ending_pending"] = pending_end
	var loadout: Variant = state.get("mudroom_loadout", [])
	var load_clean: Array = []
	if typeof(loadout) == TYPE_ARRAY or typeof(loadout) == TYPE_PACKED_STRING_ARRAY:
		for raw_load in loadout:
			var lid := str(raw_load)
			if lid != "":
				load_clean.append(lid)
	state["mudroom_loadout"] = load_clean
	_sanitize_optional_loadout(state)
	var next_run: Variant = state.get("next_run", {})
	if typeof(next_run) != TYPE_DICTIONARY:
		state["next_run"] = {}
	else:
		state["next_run"] = next_run
	var run: Dictionary = state.get("run", {})
	if typeof(run) != TYPE_DICTIONARY:
		run = {}
	var idle := _idle_run()
	for k in idle.keys():
		if not run.has(k):
			run[k] = idle[k]
	run["active"] = bool(run.get("active", false))
	run["biome_index"] = int(run.get("biome_index", 0))
	run["endless"] = bool(run.get("endless", false))
	run["shortcut"] = bool(run.get("shortcut", false))
	run["rerolls"] = maxi(0, int(run.get("rerolls", 0)))
	run["delve_granted"] = bool(run.get("delve_granted", false))
	run["final_clear_eligible"] = bool(run.get("final_clear_eligible", false))
	## Slice 10: Verdant-start chain + Abyss clear tracking for Tithe throw ending.
	run["started_verdant"] = bool(run.get("started_verdant", false))
	run["abyss_cleared"] = bool(run.get("abyss_cleared", false))
	state["run"] = run
	if bool(run.get("endless", false)) and bool(run.get("active", false)):
		var depth: int = maxi(1, int(run.get("biome_index", 0)) + 1)
		state["endless_best"] = maxi(int(state.get("endless_best", 0)), depth)


## Call after load with live rules so old saves keep portals and start floors.
static func normalize_with_rules(rules: Dictionary, state: Dictionary) -> void:
	normalize(state)
	_migrate_board_v1(rules, state)
	_migrate_board_v2(rules, state)
	_strip_retired_shortcut_fields(state)
	## Slice 9: existing Cinder-5 saves queue the lantern ceremony (never silent grant).
	queue_tithe_ceremony_if_needed(rules, state)


static func pool_for_bucket(rules: Dictionary, bucket: int) -> String:
	if bucket < 1:
		return ""
	var map: Variant = rules.get("card_pools", rules.get("bucket_pools", {}))
	if typeof(map) != TYPE_DICTIONARY:
		return ""
	return str((map as Dictionary).get(str(bucket), ""))


static func biomes_of(rules: Dictionary) -> Array:
	var raw: Variant = rules.get("biomes", [])
	return raw if typeof(raw) == TYPE_ARRAY else []


static func quota_of(rules: Dictionary) -> int:
	return maxi(1, int(rules.get("cabinet_quota", 5)))


static func deck_counts(rules: Dictionary) -> Vector2i:
	var deck: Dictionary = rules.get("deck", {})
	return Vector2i(maxi(1, int(deck.get("wheel", 6))), maxi(0, int(deck.get("reserve", 4))))


static func total_uniques(state: Dictionary) -> int:
	var banked: Dictionary = state.get("banked", {})
	return banked.size()


## Unique board finds for a pool. Prefer live membership when items_by_id is given;
## otherwise fall back to the pool string stored at bank time (tests / migration).
static func cabinet_count(
	state: Dictionary,
	pool: String,
	items_by_id: Dictionary = {},
	rules: Dictionary = {}
) -> int:
	var banked: Dictionary = state.get("banked", {})
	if typeof(banked) != TYPE_DICTIONARY:
		return 0
	if not items_by_id.is_empty() and not rules.is_empty() and pool != "":
		var Model = load("res://scripts/cabin/trophy_board_model.gd")
		if Model != null:
			var n := 0
			for id in Model.board_ids(rules, items_by_id, pool):
				if banked.has(str(id)):
					n += 1
			return n
	var n2 := 0
	for id in banked.keys():
		if str(banked[id]) == pool:
			n2 += 1
	return n2


static func map_unlocked(rules: Dictionary, _state: Dictionary = {}) -> bool:
	## start_gate_uniques 0: the held map works on the first Outpost visit.
	return total_uniques(_state) >= int(rules.get("start_gate_uniques", 0))


## Portal opened for this biome id (map_pieces). Endless uses endless_unlocked.
static func portal_opened(state: Dictionary, biome_id: String) -> bool:
	var id := str(biome_id)
	if id == "" or id == "endless":
		return bool(state.get("endless_unlocked", false))
	var pieces: Variant = state.get("map_pieces", [])
	if typeof(pieces) != TYPE_ARRAY and typeof(pieces) != TYPE_PACKED_STRING_ARRAY:
		return false
	return (pieces as Array).has(id)


static func biome_unlocked(rules: Dictionary, state: Dictionary, index: int) -> bool:
	if index <= 0:
		return true
	var biomes := biomes_of(rules)
	if index >= biomes.size():
		return false
	var biome: Dictionary = biomes[index]
	return portal_opened(state, str(biome.get("id", "")))


static func pool_unlocked(rules: Dictionary, state: Dictionary, pool: String) -> bool:
	var i := 0
	for raw in biomes_of(rules):
		var b: Dictionary = raw
		if str(b.get("id", "")) == pool:
			return biome_unlocked(rules, state, i)
		i += 1
	return false


static func pool_open_for_bucket(rules: Dictionary, state: Dictionary, bucket: int) -> bool:
	var pool := pool_for_bucket(rules, bucket)
	return pool != "" and pool_unlocked(rules, state, pool)


## Monsters from every opened pool mix into every opened biome (Nathan 2026-11-13).
## Same openness rule as items via pool_unlocked / biome_unlocked.
static func rows_for_biome(rules: Dictionary, state: Dictionary, rows: Array, biome_id: String) -> Array:
	if biome_id == "" or biome_id == str(rules.get("endless", {}).get("id", "endless")):
		return rows
	var tagged := false
	var out: Array = []
	for raw in rows:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = raw
		var p := str(row.get("pool", ""))
		if p != "":
			tagged = true
		if p == "" or mill_pool_open(rules, state, p):
			out.append(row)
	if not tagged:
		return rows
	return out


## Alias kept for callers; same as is_biome_startable / can_start.
## Slice 3: shortcut grants/reads are retired; this no longer consults shortcuts[].
static func shortcut_open(rules: Dictionary, state: Dictionary, index: int) -> bool:
	return is_biome_startable(rules, state, index)


## Fresh-start floor eligibility.
## - Verdant (index 0): always.
## - Crystal / Ashen / Cinder: lever opened that biome's portal (map_pieces).
## - Shadow Abyss (last tip biome): startable when the previous cabinet
##   (Cinder Forge / b4) has quota unique banked — no lever / no shortcuts[].
## Push / in-run chain order stays separate from fresh-start.
static func is_biome_startable(rules: Dictionary, state: Dictionary, index: int) -> bool:
	if index < 0:
		return false
	if index == 0:
		return true
	var biomes := biomes_of(rules)
	if index >= biomes.size():
		return false
	var id := str((biomes[index] as Dictionary).get("id", ""))
	if id == "":
		return false
	## Last tip biome (Shadow Abyss): cabinet quota on the previous pool.
	if index == biomes.size() - 1:
		var prev_id := str((biomes[index - 1] as Dictionary).get("id", ""))
		return prev_id != "" and cabinet_count(state, prev_id) >= quota_of(rules)
	## Intermediate biomes: lever portal only.
	return biome_unlocked(rules, state, index)


static func can_start(rules: Dictionary, state: Dictionary, index: int) -> bool:
	return is_biome_startable(rules, state, index)


static func can_push(rules: Dictionary, state: Dictionary) -> bool:
	var run: Dictionary = state.get("run", {})
	if not bool(run.get("active", false)):
		return false
	## Endless chains forever: Push is never Nib-gated there.
	if bool(run.get("endless", false)):
		return true
	var nxt: int = int(run.get("biome_index", 0)) + 1
	return biome_unlocked(rules, state, nxt)


## Nib blocks Push while the next portal is still shut — including 5 lights lit
## but the lever not yet pulled.
static func push_needs_nib(rules: Dictionary, state: Dictionary) -> bool:
	var run: Dictionary = state.get("run", {})
	if not bool(run.get("active", false)) or bool(run.get("endless", false)):
		return false
	var nxt: int = int(run.get("biome_index", 0)) + 1
	return not biome_unlocked(rules, state, nxt)


## Player-facing push-block key. Lever line when this board is at quota but the
## next portal is still shut; otherwise the lights-count line.
static func push_block_key(rules: Dictionary, state: Dictionary) -> String:
	if not push_needs_nib(rules, state):
		return ""
	var pool := current_biome_id(rules, state)
	if cabinet_count(state, pool) >= quota_of(rules):
		return "nib.push_block.lever"
	return "nib.push_block.1"


static func current_biome_id(rules: Dictionary, state: Dictionary) -> String:
	var biomes := biomes_of(rules)
	if biomes.is_empty():
		return "b1"
	var run: Dictionary = state.get("run", {})
	var i: int = int(run.get("biome_index", 0))
	if bool(run.get("endless", false)):
		i = posmod(i, biomes.size())
	elif i < 0 or i >= biomes.size():
		return "b1"
	return str((biomes[i] as Dictionary).get("id", "b1"))


## Monster mix biome. First Endless loop uses each floor's own mix; after the
## first Abyss every later floor uses Shadow Abyss counts (4/3/3).
static func mix_biome_id(rules: Dictionary, state: Dictionary) -> String:
	var biomes := biomes_of(rules)
	var run: Dictionary = state.get("run", {})
	if bool(run.get("endless", false)) and biomes.size() > 0 and int(run.get("biome_index", 0)) >= biomes.size():
		return last_tip_biome_id(rules)
	return current_biome_id(rules, state)


## Item/monster mill openness. Endless is post-game: every mapped pool is open
## from floor 1, regardless of how far this run has walked. Campaign still uses
## pulled portals (pool_unlocked).
static func mill_pool_open(rules: Dictionary, state: Dictionary, pool: String) -> bool:
	var id := str(pool)
	if id == "":
		return false
	var run: Dictionary = state.get("run", {})
	if bool(run.get("endless", false)) and bool(run.get("active", false)):
		for raw in biomes_of(rules):
			if str((raw as Dictionary).get("id", "")) == id:
				return true
		return false
	return pool_unlocked(rules, state, id)


static func biome_name(rules: Dictionary, biome_id: String) -> String:
	if biome_id == str(rules.get("endless", {}).get("id", "endless")):
		return str(rules.get("endless", {}).get("name", "Endless"))
	for raw in biomes_of(rules):
		var b: Dictionary = raw
		if str(b.get("id", "")) == biome_id:
			return str(b.get("name", biome_id))
	return biome_id


## How many uniques this pool would hold if the haul were banked now.
static func project_cabinet_count(state: Dictionary, pool: String, ids: Array, pools_by_id: Dictionary) -> int:
	var n := cabinet_count(state, pool)
	var banked: Dictionary = state.get("banked", {})
	var seen := {}
	for raw in ids:
		var id := str(raw)
		if id == "" or banked.has(id) or seen.has(id):
			continue
		if str(pools_by_id.get(id, "")) != pool:
			continue
		seen[id] = true
		n += 1
	return n


## Display name of the biome after the active run's current index, or "".
static func next_biome_name(rules: Dictionary, state: Dictionary) -> String:
	var id := next_biome_id(rules, state)
	if id == "":
		return ""
	return biome_name(rules, id)


## Next campaign biome id (b1–b5) after the active run's current index, or "".
## Empty for endless / past the last biome. Never returns "endless".
static func next_biome_id(rules: Dictionary, state: Dictionary) -> String:
	var run: Dictionary = state.get("run", {})
	if bool(run.get("endless", false)):
		return ""
	var biomes := biomes_of(rules)
	var i: int = int(run.get("biome_index", 0)) + 1
	if i < 0 or i >= biomes.size():
		return ""
	return str((biomes[i] as Dictionary).get("id", ""))


static func mix_for_state(rules: Dictionary, state: Dictionary) -> Dictionary:
	return mix_for(rules, mix_biome_id(rules, state))


static func mix_for(rules: Dictionary, biome_id: String) -> Dictionary:
	if biome_id == str(rules.get("endless", {}).get("id", "endless")):
		return mix_for(rules, last_tip_biome_id(rules) if last_tip_biome_id(rules) != "" else "b5")
	for raw in biomes_of(rules):
		var b: Dictionary = raw
		if str(b.get("id", "")) == biome_id:
			var mix: Dictionary = b.get("mix", {})
			return mix
	return {"weak": 6, "tough": 3, "deadly": 1}


static func begin_run(state: Dictionary, biome_index: int, shortcut: bool, endless: bool) -> void:
	normalize(state)
	var idx: int = 0 if endless else biome_index
	state["run"] = {
		"active": true,
		"biome_index": idx,
		"endless": endless,
		"shortcut": shortcut,
		"rerolls": 0,
		"delve_granted": false,
		## Set only by note_tip_dungeon_cleared after a real clear commit on last tip.
		"final_clear_eligible": false,
		## Slice 10: true ending needs Verdant start + full chain (one continuous run).
		"started_verdant": (not endless) and idx == 0,
		"abyss_cleared": false,
	}
	## Deadlies unique inside this run only, not across the save.
	state["seen_deadly"] = []
	if endless:
		state["endless_best"] = maxi(int(state.get("endless_best", 0)), 1)


static func map_piece_count(state: Dictionary) -> int:
	normalize(state)
	return (state.get("map_pieces", []) as Array).size()


## Next biome unlocked when filled_pool's cabinet crosses quota. Endless after b5.
static func next_after_pool(rules: Dictionary, filled_pool: String) -> Dictionary:
	var biomes := biomes_of(rules)
	for i in biomes.size():
		var b: Dictionary = biomes[i]
		if str(b.get("id", "")) != filled_pool:
			continue
		if i + 1 < biomes.size():
			var nxt: Dictionary = biomes[i + 1]
			return {
				"id": str(nxt.get("id", "")),
				"name": str(nxt.get("name", "")),
				"index": i + 1,
				"endless": false,
			}
		var endless: Dictionary = rules.get("endless", {})
		return {
			"id": str(endless.get("id", "endless")),
			"name": str(endless.get("name", "Endless")),
			"index": biomes.size(),
			"endless": true,
		}
	return {}


## Persist a map piece + fresh pencil toward the next biome. Idempotent per next id.
## Only call from the extract bank 5/5 ceremony — never cheats, death, or Push interrupt.
## pencil_fresh only when the piece is newly owned (first) — already-owned pieces stay
## unowned-fresh after clear_pencil_fresh so ordinary Leave does not re-mark the map.
static func stamp_map_piece(rules: Dictionary, state: Dictionary, filled_pool: String) -> Dictionary:
	normalize(state)
	var nxt := next_after_pool(rules, filled_pool)
	var next_id := str(nxt.get("id", ""))
	if next_id == "":
		return {}
	var pieces: Array = state["map_pieces"]
	var fresh: Array = state["pencil_fresh"]
	var first := not pieces.has(next_id)
	if first:
		pieces.append(next_id)
		## Fresh pencil only for a newly awarded piece — not on re-stamp of owned id.
		if not fresh.has(next_id):
			fresh.append(next_id)
	nxt["first"] = first
	nxt["filled"] = filled_pool
	return nxt


static func clear_pencil_fresh(state: Dictionary) -> void:
	normalize(state)
	state["pencil_fresh"] = []


static func grant_delve_reroll(rules: Dictionary, state: Dictionary) -> void:
	normalize(state)
	var run: Dictionary = state["run"]
	if bool(run.get("delve_granted", false)):
		return
	var add: int = maxi(1, int(rules.get("rerolls_per_delve", 1)))
	# +1 reroll perk per stamped map piece (Doop H). Rules key defaults to 1.
	var per_piece: int = maxi(0, int(rules.get("rerolls_per_map_piece", 1)))
	add += map_piece_count(state) * per_piece
	run["rerolls"] = int(run.get("rerolls", 0)) + add
	run["delve_granted"] = true


static func spend_reroll(state: Dictionary) -> bool:
	normalize(state)
	var run: Dictionary = state["run"]
	if int(run.get("rerolls", 0)) <= 0:
		return false
	run["rerolls"] = int(run["rerolls"]) - 1
	return true


static func push_deeper(rules: Dictionary, state: Dictionary) -> bool:
	if not can_push(rules, state):
		return false
	var run: Dictionary = state["run"]
	run["biome_index"] = int(run.get("biome_index", 0)) + 1
	run["shortcut"] = false
	run["delve_granted"] = false
	if bool(run.get("endless", false)):
		var depth: int = maxi(1, int(run.get("biome_index", 0)) + 1)
		state["endless_best"] = maxi(int(state.get("endless_best", 0)), depth)
		var loop_len: int = biomes_of(rules).size()
		if loop_len > 0 and int(run.get("biome_index", 0)) % loop_len == 0:
			state["seen_deadly"] = []
	return true


static func end_run(state: Dictionary) -> void:
	normalize(state)
	state["run"] = _idle_run()


static func bank(rules: Dictionary, state: Dictionary, ids: Array, pools_by_id: Dictionary) -> Dictionary:
	normalize(state)
	var added: Array = []
	var banked: Dictionary = state["banked"]
	for raw in ids:
		var id := str(raw)
		if id == "" or banked.has(id):
			continue
		banked[id] = str(pools_by_id.get(id, ""))
		added.append(id)
	## Package D: bank only. Endless / won / drawer come from the lever and
	## 100% board sequences — never from banking alone.
	return {
		"added": added,
		"win": false,
		"show_drawer": false,
		"map": map_unlocked(rules, state),
	}


## Lever pull: stamp the next map piece (or open Endless after Shadow Abyss).
static func open_portal(rules: Dictionary, state: Dictionary, face_pool_id: String) -> Dictionary:
	normalize(state)
	var nxt := stamp_map_piece(rules, state, face_pool_id)
	if bool(nxt.get("endless", false)):
		state["endless_unlocked"] = true
		## Cabinets along the way are at quota by the time the last lever pulls.
		if cabinets_complete(rules, state):
			state["won"] = true
	return nxt


## Slice 3+: shortcut grants retired. Kept as a no-op so old callers/tests compile.
## Slice 4 strips shortcut_* from saves; this never writes them.
static func grant_shortcut(rules: Dictionary, state: Dictionary, biome_id: String) -> Dictionary:
	normalize(state)
	_strip_retired_shortcut_fields(state)
	var id := str(biome_id)
	return {"id": id, "first": false, "name": biome_name(rules, id), "retired": true}


## Mark a board's 100% ceremony as seen (idempotent).
static func mark_board_complete_seen(state: Dictionary, pool_id: String) -> void:
	normalize(state)
	var pid := str(pool_id)
	if pid == "":
		return
	var seen: Array = state["board_complete_seen"]
	if not seen.has(pid):
		seen.append(pid)


## Slice 3+: badge/chrome retired. No-op; does not recreate shortcut_* fields.
static func note_shortcut_launched(state: Dictionary, biome_id: String) -> void:
	normalize(state)
	_strip_retired_shortcut_fields(state)


## Ending drawer after Shadow Abyss hits 100% (Nathan 2026-11-13).
static func maybe_show_ending_drawer(rules: Dictionary, state: Dictionary) -> bool:
	normalize(state)
	if bool(state.get("drawer_seen", false)):
		return false
	var last := last_tip_biome_id(rules)
	if last == "":
		return false
	var Model = load("res://scripts/cabin/trophy_board_model.gd")
	## Without catalog membership, treat "won + endless" as already eligible.
	if Model == null:
		if bool(state.get("won", false)) and bool(state.get("endless_unlocked", false)):
			state["won"] = true
			return true
		return false
	return false


## Mark won + request drawer when the Abyss board is fully claimed.
static func complete_abyss_board(rules: Dictionary, state: Dictionary, items_by_id: Dictionary = {}) -> Dictionary:
	normalize(state)
	var already := bool(state.get("drawer_seen", false))
	state["won"] = true
	state["endless_unlocked"] = true
	var last := last_tip_biome_id(rules)
	mark_board_complete_seen(state, last)
	return {
		"show_drawer": not already,
		"pool": last,
	}


static func mark_drawer_seen(state: Dictionary) -> void:
	normalize(state)
	state["drawer_seen"] = true


static func cabinets_complete(rules: Dictionary, state: Dictionary) -> bool:
	var q := quota_of(rules)
	for raw in biomes_of(rules):
		var b: Dictionary = raw
		if cabinet_count(state, str(b.get("id", ""))) < q:
			return false
	return not biomes_of(rules).is_empty()


## Last tip biome id (Shadow Abyss / b5). Empty when rules have no biomes.
static func last_tip_biome_id(rules: Dictionary) -> String:
	var biomes: Array = biomes_of(rules)
	if biomes.is_empty():
		return ""
	return str((biomes[biomes.size() - 1] as Dictionary).get("id", ""))


## Mark this active run eligible for final-clear recognition after a real tip clear.
## Called from dungeon-clear commit only — never from Leave/bank alone.
static func note_tip_dungeon_cleared(rules: Dictionary, state: Dictionary) -> void:
	normalize(state)
	var run: Dictionary = state.get("run", {})
	if typeof(run) != TYPE_DICTIONARY or not bool(run.get("active", false)):
		return
	if bool(run.get("endless", false)):
		return
	var pool := current_biome_id(rules, state)
	var last_id := last_tip_biome_id(rules)
	if pool == "" or last_id == "" or pool != last_id:
		return
	var endless_id := str(rules.get("endless", {}).get("id", "endless"))
	if pool == endless_id:
		return
	run["final_clear_eligible"] = true
	run["abyss_cleared"] = true
	state["run"] = run


## Slice 10: after Abyss clear Leave, queue throw ending or missing-lantern hint.
## Call before end_run while run flags are still live. lantern_held = Tithe still in hand.
static func queue_tithe_ending_from_clear(state: Dictionary, lantern_held: bool) -> String:
	normalize(state)
	var run: Dictionary = state.get("run", {})
	if typeof(run) != TYPE_DICTIONARY:
		return ""
	if not bool(run.get("final_clear_eligible", false)) and not bool(run.get("abyss_cleared", false)):
		return ""
	var kind := "hint"
	if bool(run.get("started_verdant", false)) and lantern_held:
		kind = "true"
	state["tithe_ending_pending"] = kind
	return kind


## Consume one-shot pending ("true" | "hint" | ""). Empty after read.
static func take_tithe_ending_pending(state: Dictionary) -> String:
	normalize(state)
	var kind := str(state.get("tithe_ending_pending", "")).strip_edges().to_lower()
	state["tithe_ending_pending"] = ""
	if kind != "true" and kind != "hint":
		return ""
	return kind


static func tithe_ending_pending_of(state: Dictionary) -> String:
	normalize(state)
	var kind := str(state.get("tithe_ending_pending", "")).strip_edges().to_lower()
	if kind != "true" and kind != "hint":
		return ""
	return kind


## Leave after a real tip-dungeon clear → durable final-clear recognition.
## Requires run.final_clear_eligible (set by note_tip_dungeon_cleared). Mere Leave /
## early return from the last tip biome without a clear commit does NOT recognize.
## Does NOT set won / endless_unlocked (cabinets_complete owns those) and does NOT
## imply full-collection inheritance. Returns milestone dict once, else {}.
static func recognize_final_dungeon_clear(
	rules: Dictionary,
	state: Dictionary,
	played_pool: String
) -> Dictionary:
	normalize(state)
	if bool(state.get("final_dungeon_cleared", false)):
		return {}
	var run: Dictionary = state.get("run", {})
	if typeof(run) != TYPE_DICTIONARY or not bool(run.get("final_clear_eligible", false)):
		return {}
	var last_id := last_tip_biome_id(rules)
	if last_id == "" or played_pool == "" or played_pool != last_id:
		return {}
	var endless_id := str(rules.get("endless", {}).get("id", "endless"))
	if played_pool == endless_id:
		return {}
	state["final_dungeon_cleared"] = true
	return {
		"kind": "final_clear",
		"pool": played_pool,
		"name": biome_name(rules, played_pool),
	}


static func debug_bank_matching(rules: Dictionary, state: Dictionary, entries: Array, n: int, pool: String) -> int:
	normalize(state)
	var got := 0
	var banked: Dictionary = state["banked"]
	for raw in entries:
		if got >= n:
			break
		var e: Dictionary = raw
		var id := str(e.get("id", ""))
		var p := str(e.get("pool", ""))
		if id == "" or banked.has(id):
			continue
		if pool != "" and p != pool:
			continue
		banked[id] = p
		got += 1
	return got


## DEV: bank matching live entries (all of them, not quota), ink portals.
## Ceremonies already seen: no pencil flash, no ending drawer.
## Slice 3: does not grant start via shortcuts[] (lever / map_pieces only).
static func debug_unlock_all_pools(rules: Dictionary, state: Dictionary, entries: Array) -> void:
	normalize(state)
	debug_bank_all_live(state, entries)
	debug_mark_map_fully_open(rules, state)


## DEV: put every entry onto its biome cabinet ledger.
static func debug_bank_all_live(state: Dictionary, entries: Array) -> void:
	normalize(state)
	var banked: Dictionary = state["banked"]
	for raw in entries:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var id := str(raw.get("id", ""))
		var pool := str(raw.get("pool", ""))
		if id == "" or pool == "":
			continue
		banked[id] = pool


## DEV: all biomes known + launchable, Endless open, 100% ceremonies already seen.
static func debug_mark_map_fully_open(rules: Dictionary, state: Dictionary) -> void:
	normalize(state)
	var pieces: Array = []
	var complete: Array = []
	for raw2 in biomes_of(rules):
		var pid := str((raw2 as Dictionary).get("id", ""))
		if pid == "":
			continue
		complete.append(pid)
		if pid != "b1":
			pieces.append(pid)
	state["map_pieces"] = pieces
	_strip_retired_shortcut_fields(state)
	state["board_complete_seen"] = complete
	state["pencil_fresh"] = []
	state["won"] = true
	state["endless_unlocked"] = true
	state["drawer_seen"] = true
	state["final_dungeon_cleared"] = true
	state["migrated_board_v1"] = true
	state["migrated_board_v2"] = true


## DEV: Crystal launchable after Verdant board 100% (Deeper playtest path).
static func debug_unlock_deeper_path(rules: Dictionary, state: Dictionary, entries: Array) -> void:
	normalize(state)
	var need: int = quota_of(rules) - cabinet_count(state, "b1")
	debug_bank_matching(rules, state, entries, maxi(0, need), "b1")
	state["map_pieces"] = ["b2"]
	_strip_retired_shortcut_fields(state)
	state["board_complete_seen"] = ["b1"]
	state["pencil_fresh"] = []
	state["won"] = false
	state["endless_unlocked"] = false
	state["drawer_seen"] = true
	state["final_dungeon_cleared"] = false
	state["migrated_board_v1"] = true
	state["migrated_board_v2"] = true


static func starter_tiers(rules: Dictionary, rng: RandomNumberGenerator) -> Array:
	var mix: Variant = rules.get("starter_item_mix", [3, 2, 1])
	var counts: Array = mix if typeof(mix) == TYPE_ARRAY else [3, 2, 1]
	var out: Array = []
	var tier := 1
	for raw in counts:
		for _i in int(raw):
			out.append(tier)
		tier += 1
	_shuffle(rng, out)
	return out


static func starter_hook_count(rules: Dictionary) -> int:
	var mix: Variant = rules.get("starter_item_mix", [3, 2, 1])
	var counts: Array = mix if typeof(mix) == TYPE_ARRAY else [3, 2, 1]
	var n := 0
	for raw in counts:
		n += int(raw)
	return maxi(1, n)


static func roll_mudroom_hooks(rules: Dictionary, rng: RandomNumberGenerator, items: Array, exclude: Array = []) -> Array:
	## One item id per starter_item_mix slot (tier totals unchanged).
	var tiers: Array = starter_tiers(rules, rng)
	var out: Array = []
	var used: Array = exclude.duplicate()
	for raw_t in tiers:
		var tier: int = int(raw_t)
		var pick: Array = _pick_n(rng, items, tier, used, 1)
		if pick.is_empty():
			pick = _pick_n(rng, items, tier, [], 1)
		if pick.is_empty():
			pick = _pick_n(rng, items, 0, used, 1)
		if pick.is_empty():
			pick = _pick_n(rng, items, 0, [], 1)
		if pick.is_empty():
			continue
		var id := str(pick[0])
		out.append(id)
		used.append(id)
	return out


static func set_mudroom_loadout(state: Dictionary, ids: Array) -> void:
	normalize(state)
	var clean: Array = []
	for raw in ids:
		var id := str(raw)
		if id != "":
			clean.append(id)
	state["mudroom_loadout"] = clean


static func mudroom_loadout_of(state: Dictionary) -> Array:
	normalize(state)
	return state.get("mudroom_loadout", [])


## Previous tip biome's pool (Cinder Forge / b4) — Abyss start gate per #571.
static func abyss_gate_pool_id(rules: Dictionary) -> String:
	var biomes := biomes_of(rules)
	if biomes.size() < 2:
		return "b4"
	return str((biomes[biomes.size() - 2] as Dictionary).get("id", "b4"))


static func tithe_lantern_owned(state: Dictionary) -> bool:
	normalize(state)
	return bool(state.get("tithe_lantern_owned", false))


static func tithe_ceremony_pending(state: Dictionary) -> bool:
	normalize(state)
	return bool(state.get("tithe_ceremony_pending", false))


static func tithe_loadout_lit(state: Dictionary) -> bool:
	normalize(state)
	if not bool(state.get("tithe_lantern_owned", false)):
		return false
	var loadout: Array = state.get("mudroom_loadout", [])
	return loadout.has("tithe_lantern")


## SPI-14: grant Grandpa's Lantern into the opening six only for a Verdant
## Hollow origin start (biome index 0). Mid-map / Crystal+ / Endless starts
## get the normal six with no lantern — pegboard lit does not override.
static func should_grant_tithe_lantern_on_start(state: Dictionary) -> bool:
	normalize(state)
	if not bool(state.get("tithe_lantern_owned", false)):
		return false
	var run: Variant = state.get("run", {})
	if typeof(run) != TYPE_DICTIONARY:
		return false
	if not bool((run as Dictionary).get("active", false)):
		return false
	if bool((run as Dictionary).get("endless", false)):
		return false
	return int((run as Dictionary).get("biome_index", -1)) == 0


## Random starter draws when lantern takes one of the six opening slots.
## Total opening hand stays starter_hook_count (lantern + this many randoms).
static func opening_random_starter_count(rules: Dictionary, grant_lantern: bool) -> int:
	var total: int = starter_hook_count(rules)
	if grant_lantern:
		return maxi(0, total - 1)
	return total


## Planned opening hand size (always the mix total; lantern is never a 7th).
static func planned_opening_hand_size(rules: Dictionary, grant_lantern: bool) -> int:
	return opening_random_starter_count(rules, grant_lantern) + (1 if grant_lantern else 0)


## Lit = bring on next delve; dim = leave home. Ownership is unchanged.
static func set_tithe_loadout_lit(state: Dictionary, lit: bool) -> void:
	normalize(state)
	if not bool(state.get("tithe_lantern_owned", false)):
		return
	var loadout: Array = (state.get("mudroom_loadout", []) as Array).duplicate()
	var idx: int = loadout.find("tithe_lantern")
	if lit:
		if idx < 0:
			loadout.append("tithe_lantern")
	elif idx >= 0:
		loadout.remove_at(idx)
	state["mudroom_loadout"] = loadout
	_sanitize_optional_loadout(state)


## Queue the one-time Abyss-open letter when Cinder cabinet hits quota.
## Never sets ownership — ceremony grants that. Idempotent.
static func queue_tithe_ceremony_if_needed(rules: Dictionary, state: Dictionary) -> bool:
	normalize(state)
	if bool(state.get("tithe_ceremony_seen", false)) or bool(state.get("tithe_lantern_owned", false)):
		state["tithe_ceremony_pending"] = false
		return false
	var gate := abyss_gate_pool_id(rules)
	if gate == "" or cabinet_count(state, gate) < quota_of(rules):
		return false
	state["tithe_ceremony_pending"] = true
	return true


## After the letter beat: permanent ownership + lit on pegboard by default.
static func complete_tithe_ceremony(state: Dictionary) -> void:
	normalize(state)
	state["tithe_lantern_owned"] = true
	state["tithe_ceremony_seen"] = true
	state["tithe_ceremony_pending"] = false
	set_tithe_loadout_lit(state, true)


## Optional peg items only (Package A retired the six hanging starters).
static func _sanitize_optional_loadout(state: Dictionary) -> void:
	var owned_lantern := bool(state.get("tithe_lantern_owned", false))
	var clean: Array = []
	var loadout: Variant = state.get("mudroom_loadout", [])
	if typeof(loadout) == TYPE_ARRAY or typeof(loadout) == TYPE_PACKED_STRING_ARRAY:
		for raw in loadout:
			var lid := str(raw)
			if lid == "tithe_lantern" and owned_lantern and not clean.has(lid):
				clean.append(lid)
	state["mudroom_loadout"] = clean


static func preview_rerolls(rules: Dictionary, state: Dictionary) -> int:
	## What the jar shows before a delve starts: base + map-piece perk.
	var add: int = maxi(1, int(rules.get("rerolls_per_delve", 1)))
	var per_piece: int = maxi(0, int(rules.get("rerolls_per_map_piece", 1)))
	var pieces: Array = state.get("map_pieces", [])
	if per_piece > 0 and typeof(pieces) == TYPE_ARRAY:
		add += per_piece * pieces.size()
	return add


static func take_pair(rng: RandomNumberGenerator, items: Array, tier: int, exclude: Array) -> Array:
	var picked := _pick_n(rng, items, tier, exclude, 2)
	if picked.size() < 2:
		picked = _pick_n(rng, items, tier, [], 2)
	if picked.size() < 2:
		picked = _pick_n(rng, items, 0, [], 2)
	return picked


static func compose(rules: Dictionary, rng: RandomNumberGenerator, monsters: Array, biome_id: String, used_deadly: Variant = null) -> Dictionary:
	var banned := {}
	if typeof(used_deadly) == TYPE_ARRAY:
		for raw_used in used_deadly:
			var uid := str(raw_used)
			if uid != "":
				banned[uid] = true
	var open: Array = []
	for raw_m in monsters:
		if typeof(raw_m) != TYPE_DICTIONARY:
			continue
		var m: Dictionary = raw_m
		var mid := str(m.get("id", ""))
		if mid == "":
			continue
		if int(m.get("tier", 0)) == 3 and banned.has(mid):
			continue
		open.append(m)
	var mix := mix_for(rules, biome_id)
	var counts := deck_counts(rules)
	var need: int = counts.x + counts.y
	var want := {
		1: int(mix.get("weak", 0)),
		2: int(mix.get("tough", 0)),
		3: int(mix.get("deadly", 0)),
	}
	var chosen: Array = []
	for tier in [3, 1, 2]:
		var left: int = int(want.get(tier, 0))
		while left > 0:
			var id := _pull(rng, open, chosen, tier, false)
			if id == "":
				break
			chosen.append(id)
			left -= 1
	while chosen.size() < need:
		var filler := _pull(rng, open, chosen, 0, true)
		if filler == "":
			break
		var ft := _tier_of_id(open, filler)
		if ft == 3 and _count_tier(open, chosen, 3) >= int(want.get(3, 0)):
			var other := _pull(rng, open, chosen, -3, true)
			if other != "":
				filler = other
		chosen.append(filler)
	if chosen.size() < need and not open.is_empty():
		var guard := 0
		while chosen.size() < need and guard < need * 4:
			guard += 1
			var any: Dictionary = open[rng.randi_range(0, open.size() - 1)]
			var aid := str(any.get("id", ""))
			if aid == "":
				continue
			if int(any.get("tier", 0)) == 3 and (chosen.has(aid) or _count_tier(open, chosen, 3) >= int(want.get(3, 0))):
				continue
			chosen.append(aid)
	if chosen.size() > need:
		chosen = chosen.slice(0, need)
	_shuffle(rng, chosen)
	var telegraph: Array = []
	for id2 in chosen:
		if _tier_of_id(open, str(id2)) == 3:
			var boss := str(id2)
			telegraph.append(boss)
			if typeof(used_deadly) == TYPE_ARRAY and not used_deadly.has(boss):
				used_deadly.append(boss)
	return {"ids": chosen, "telegraph": telegraph, "short": chosen.size() < need}


## Seed every biome's next-run deck once, with Deadlies unique across b1..b5.
## Does not touch state.seen_deadly — that stays a per-run memory.
static func seed_next_run(rules: Dictionary, state: Dictionary, rows: Array, seed: int) -> void:
	normalize(state)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed if seed != 0 else 1
	var used: Array = []
	var deals: Dictionary = {}
	for n in range(1, 6):
		var pool := "b%d" % n
		var slice: Array = rows_for_biome(rules, state, rows, pool)
		var deal: Dictionary = compose(rules, rng, slice, pool, used)
		deals[pool] = {
			"ids": (deal.get("ids", []) as Array).duplicate(),
			"telegraph": (deal.get("telegraph", []) as Array).duplicate(),
		}
	state["next_run"] = {
		"seed": seed,
		"deals": deals,
	}


## Record the dungeon they are on (entered, including a death on this floor).
static func note_endless_depth(state: Dictionary, dungeon_n: int) -> void:
	normalize(state)
	state["endless_best"] = maxi(int(state.get("endless_best", 0)), maxi(1, dungeon_n))


## Consume a seeded biome deal for arm_delve. Filters against seen_deadly, refills
## via compose when short, then appends the final telegraph to seen_deadly.
static func consume_next_run_deal(
	rules: Dictionary,
	state: Dictionary,
	rows: Array,
	biome_id: String,
	rng: RandomNumberGenerator
) -> Dictionary:
	normalize(state)
	var used: Array = state["seen_deadly"]
	var nr: Variant = state.get("next_run", {})
	var deals: Dictionary = {}
	if typeof(nr) == TYPE_DICTIONARY:
		var raw_deals: Variant = (nr as Dictionary).get("deals", {})
		if typeof(raw_deals) == TYPE_DICTIONARY:
			deals = raw_deals
	if not deals.has(biome_id):
		var fallback: Dictionary = compose(rules, rng, rows, biome_id, used)
		state["seen_deadly"] = used
		return fallback
	var seeded: Dictionary = deals[biome_id]
	var ids: Array = []
	var telegraph: Array = []
	for raw_id in seeded.get("ids", []):
		var sid := str(raw_id)
		if sid != "" and not used.has(sid):
			ids.append(sid)
	for raw_tel in seeded.get("telegraph", []):
		var tid := str(raw_tel)
		if tid != "" and not used.has(tid):
			telegraph.append(tid)
	var mix := mix_for(rules, biome_id)
	var want_deadly: int = int(mix.get("deadly", 0))
	var counts := deck_counts(rules)
	var need: int = counts.x + counts.y
	if telegraph.size() < want_deadly or ids.size() < need:
		var banned: Array = used.duplicate()
		for keep_t in telegraph:
			if not banned.has(keep_t):
				banned.append(keep_t)
		var refill: Dictionary = compose(rules, rng, rows, biome_id, banned)
		for add_t in refill.get("telegraph", []):
			var ats := str(add_t)
			if telegraph.size() >= want_deadly:
				break
			if ats == "" or telegraph.has(ats):
				continue
			telegraph.append(ats)
			if not ids.has(ats):
				ids.append(ats)
		for add_id in refill.get("ids", []):
			if ids.size() >= need:
				break
			var aid := str(add_id)
			if aid == "" or ids.has(aid) or used.has(aid):
				continue
			ids.append(aid)
		if ids.size() > need:
			ids = ids.slice(0, need)
	for boss in telegraph:
		var bid := str(boss)
		if bid != "" and not used.has(bid):
			used.append(bid)
	state["seen_deadly"] = used
	return {"ids": ids, "telegraph": telegraph, "short": ids.size() < need}


func _copy_state(disk: Dictionary) -> void:
	## Older user://campaign_save.json files omit keys added later (map_pieces,
	## mudroom_loadout, pencil_fresh, endless_best, shortcuts, …). Never hard-index
	## a key after disk.get(key, default): the default makes typeof pass even when
	## the key is absent, then disk[key] crashes.
	state = fresh_state()
	if disk.has("banked") and typeof(disk["banked"]) == TYPE_DICTIONARY:
		state["banked"] = (disk["banked"] as Dictionary).duplicate(true)
	if disk.has("seen_deadly") and typeof(disk["seen_deadly"]) == TYPE_ARRAY:
		state["seen_deadly"] = (disk["seen_deadly"] as Array).duplicate()
	state["map_pieces"] = _clean_id_list(disk.get("map_pieces", []))
	state["pencil_fresh"] = _clean_id_list(disk.get("pencil_fresh", []))
	## Temporary: copy retired shortcut fields so Slice 4 can union them into map_pieces.
	if disk.has("shortcuts"):
		state["shortcuts"] = _clean_id_list(disk.get("shortcuts", []))
	if disk.has("shortcut_fresh"):
		state["shortcut_fresh"] = _clean_id_list(disk.get("shortcut_fresh", []))
	if disk.has("shortcut_badge_seen"):
		state["shortcut_badge_seen"] = _clean_id_list(disk.get("shortcut_badge_seen", []))
	state["board_complete_seen"] = _clean_id_list(disk.get("board_complete_seen", []))
	state["migrated_board_v1"] = bool(disk.get("migrated_board_v1", false))
	state["migrated_board_v2"] = bool(disk.get("migrated_board_v2", false))
	if disk.has("mudroom_loadout") and typeof(disk["mudroom_loadout"]) == TYPE_ARRAY:
		state["mudroom_loadout"] = (disk["mudroom_loadout"] as Array).duplicate()
	state["tithe_lantern_owned"] = bool(disk.get("tithe_lantern_owned", false))
	state["tithe_ceremony_seen"] = bool(disk.get("tithe_ceremony_seen", false))
	state["tithe_ceremony_pending"] = bool(disk.get("tithe_ceremony_pending", false))
	var disk_end := str(disk.get("tithe_ending_pending", "")).strip_edges().to_lower()
	state["tithe_ending_pending"] = disk_end if (disk_end == "true" or disk_end == "hint") else ""
	## Older saves omit next_run — default {} (never hard-index a missing key).
	if disk.has("next_run") and typeof(disk["next_run"]) == TYPE_DICTIONARY:
		state["next_run"] = (disk["next_run"] as Dictionary).duplicate(true)
	else:
		state["next_run"] = {}
	state["endless_unlocked"] = bool(disk.get("endless_unlocked", false))
	state["endless_best"] = maxi(0, int(disk.get("endless_best", 0)))
	state["won"] = bool(disk.get("won", false))
	state["drawer_seen"] = bool(disk.get("drawer_seen", false))
	state["final_dungeon_cleared"] = bool(disk.get("final_dungeon_cleared", false))
	if disk.has("run") and typeof(disk["run"]) == TYPE_DICTIONARY:
		state["run"] = (disk["run"] as Dictionary).duplicate(true)


## One-time silent migration (AUDIT R3). Never revokes earned access.
static func _migrate_board_v1(rules: Dictionary, state: Dictionary) -> void:
	if bool(state.get("migrated_board_v1", false)):
		return
	var biomes := biomes_of(rules)
	var q := quota_of(rules)
	var pieces: Array = state["map_pieces"]
	## R3: deferred stamp saves (5 banked, portal open via old count, no map piece).
	for i in biomes.size():
		var pool := str((biomes[i] as Dictionary).get("id", ""))
		if pool == "":
			continue
		if _cabinet_count_stored(state, pool) < q:
			continue
		var nxt := next_after_pool(rules, pool)
		var next_id := str(nxt.get("id", ""))
		if next_id == "":
			continue
		if bool(nxt.get("endless", false)):
			state["endless_unlocked"] = true
			continue
		if not pieces.has(next_id):
			pieces.append(next_id)
	state["migrated_board_v1"] = true


## Slice 4: union leftover shortcuts into map_pieces (Known → startable), then drop
## shortcut fields (via _strip_retired_shortcut_fields). Idempotent when shortcut
## keys are already gone. Never touches banked / trophies / settings / anon id.
## No numeric save_version (none exists on this save).
static func _migrate_board_v2(_rules: Dictionary, state: Dictionary) -> void:
	var pieces: Array = state.get("map_pieces", [])
	if typeof(pieces) != TYPE_ARRAY:
		pieces = []
		state["map_pieces"] = pieces
	## Shortcut-only start floors stay startable under #571 (portal / map_pieces).
	## Re-run safe: only appends missing ids from leftover shortcut keys.
	var shorts: Array = _clean_id_list(state.get("shortcuts", []))
	for raw in shorts:
		var sid := str(raw)
		if sid == "" or sid == "b1":
			continue
		if not pieces.has(sid):
			pieces.append(sid)
	state["migrated_board_v2"] = true


## Always erase retired shortcut keys so the next write never rewrites them.
static func _strip_retired_shortcut_fields(state: Dictionary) -> void:
	state.erase("shortcuts")
	state.erase("shortcut_fresh")
	state.erase("shortcut_badge_seen")


## Stored-pool count only — used by migration so membership moves never revoke access.
static func _cabinet_count_stored(state: Dictionary, pool: String) -> int:
	var n := 0
	var banked: Dictionary = state.get("banked", {})
	if typeof(banked) != TYPE_DICTIONARY:
		return 0
	for id in banked.keys():
		if str(banked[id]) == pool:
			n += 1
	return n


static func _clean_id_list(raw: Variant) -> Array:
	var clean: Array = []
	if typeof(raw) != TYPE_ARRAY and typeof(raw) != TYPE_PACKED_STRING_ARRAY:
		return clean
	for item in raw:
		var sid := str(item)
		if sid != "" and not clean.has(sid):
			clean.append(sid)
	return clean


static func _idle_run() -> Dictionary:
	return {
		"active": false,
		"biome_index": 0,
		"endless": false,
		"shortcut": false,
		"rerolls": 0,
		"delve_granted": false,
		"final_clear_eligible": false,
		"started_verdant": false,
		"abyss_cleared": false,
	}


static func _pick_n(rng: RandomNumberGenerator, items: Array, tier: int, exclude: Array, n: int) -> Array:
	var skip := {}
	for raw in exclude:
		skip[str(raw)] = true
	var bag: Array = []
	for raw_it in items:
		var it: Dictionary = raw_it
		var id := str(it.get("id", ""))
		if id == "" or skip.has(id):
			continue
		var t := int(it.get("tier", 0))
		if tier > 0 and t != tier:
			continue
		if tier == -3 and t == 3:
			continue
		bag.append(id)
	_shuffle(rng, bag)
	var out: Array = []
	for i in mini(n, bag.size()):
		out.append(bag[i])
	return out


static func _pull(rng: RandomNumberGenerator, monsters: Array, chosen: Array, tier: int, relax: bool) -> String:
	var bag: Array = []
	for raw in monsters:
		var m: Dictionary = raw
		var id := str(m.get("id", ""))
		if id == "" or chosen.has(id):
			continue
		var t := int(m.get("tier", 0))
		if tier == -3 and t == 3:
			continue
		if tier > 0 and t != tier:
			continue
		if not relax and _blocked(monsters, chosen, m):
			continue
		bag.append(id)
	if bag.is_empty():
		return ""
	return str(bag[rng.randi_range(0, bag.size() - 1)])


static func _blocked(monsters: Array, chosen: Array, monster: Dictionary) -> bool:
	var id := str(monster.get("id", ""))
	var mine: Array = monster.get("contra", [])
	if typeof(mine) != TYPE_ARRAY:
		mine = []
	for raw in chosen:
		var other := str(raw)
		if other == id or mine.has(other):
			return true
		for raw_m in monsters:
			var prev: Dictionary = raw_m
			if str(prev.get("id", "")) != other:
				continue
			var theirs: Array = prev.get("contra", [])
			if typeof(theirs) == TYPE_ARRAY and theirs.has(id):
				return true
	return false


static func _tier_of_id(monsters: Array, id: String) -> int:
	for raw in monsters:
		var m: Dictionary = raw
		if str(m.get("id", "")) == id:
			return int(m.get("tier", 0))
	return 0


static func _count_tier(monsters: Array, chosen: Array, tier: int) -> int:
	var n := 0
	for raw in chosen:
		if _tier_of_id(monsters, str(raw)) == tier:
			n += 1
	return n


static func _shuffle(rng: RandomNumberGenerator, arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
