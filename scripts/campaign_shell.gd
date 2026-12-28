class_name CampaignShell
extends RefCounted
## Campaign rules for the 5-biome shell. main.gd calls these. The selftest does too.


const SAVE_PATH := "user://campaign_save.json"
## The descent left at the soup room, so closing the tab there does not lose it.
const DESCENT_PATH := "user://descent_save.dat"
const DATA_PATH := "res://data/campaign.json"
const AREA_RULES := preload("res://scripts/area_rules.gd")
const PROMOTE := preload("res://scripts/monster_promote.gd")
const WILL := preload("res://scripts/will_rules.gd")

var rules: Dictionary = {}
var state: Dictionary = {}
## The run that was cut short (tab closed mid-dungeon) and ended by load_all, as it was
## saved. main.gd sends it to the playtest board once, then clears it. Empty otherwise.
var cut_short_run: Dictionary = {}


func load_all() -> void:
	rules = read_json(DATA_PATH)
	var disk: Dictionary = read_json(SAVE_PATH)
	state = fresh_state()
	var from_disk := not disk.is_empty()
	## Everyone starts Grandpa's Will from nothing. A save from before it is set aside,
	## not thrown away.
	if from_disk and WILL.is_on(rules) and not bool(disk.get("will_started", false)):
		_store(SAVE_PATH.get_basename() + "_before_will.json", disk)
		state["endless_best"] = maxi(0, int(disk.get("endless_best", 0)))
		from_disk = false
		normalize_with_rules(rules, state)
		write()
	if from_disk:
		_copy_state(disk)
	var had_v2 := bool(state.get("migrated_board_v2", false))
	normalize_with_rules(rules, state)
	var need_write := false
	## A run still marked active at boot was cut short. It is thrown away unless the
	## player left it at the soup room, where the game saves a way back in
	## (DESCENT_PATH). main.gd checks that save and offers to pick the descent back up.
	if bool(state.get("run", {}).get("active", false)) and not FileAccess.file_exists(DESCENT_PATH):
		cut_short_run = (state.get("run", {}) as Dictionary).duplicate()
		end_run(state)
		need_write = true
	## Persist Slice 4 migration so disk drops retired shortcut fields on next write.
	if from_disk and not had_v2 and bool(state.get("migrated_board_v2", false)):
		need_write = true
	if need_write:
		write()


func write() -> void:
	normalize_with_rules(rules, state)
	state["will_started"] = WILL.is_on(rules)
	_store(SAVE_PATH, state)


static func _store(path: String, data: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))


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
		## Set once the Lantern has been thrown into the Abyss (the true ending).
		"tithe_true_ending_done": false,
		## Trophy-board Package D. Shortcut arrays retired in Slice 4 (migrated_board_v2).
		"board_complete_seen": [],
		"migrated_board_v1": false,
		"migrated_board_v2": false,
		## Grandpa's Will: points, notches and revealed cards (scripts/will_rules.gd).
		"will": WILL.blank(),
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
	state["tithe_true_ending_done"] = bool(state.get("tithe_true_ending_done", false))
	state["will"] = WILL.clean(state.get("will", {}))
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
	run.erase("carry_saved")
	if typeof(run.get("ahead", {})) != TYPE_DICTIONARY:
		run["ahead"] = {}
	run["delve_granted"] = bool(run.get("delve_granted", false))
	run["final_clear_eligible"] = bool(run.get("final_clear_eligible", false))
	## Slice 10: Verdant-start chain + Abyss clear tracking for Tithe throw ending.
	run["started_verdant"] = bool(run.get("started_verdant", false))
	run["abyss_cleared"] = bool(run.get("abyss_cleared", false))
	run["mill_seen_monsters"] = _coerce_mill_seen(run.get("mill_seen_monsters", {}))
	run["mill_seen_items"] = _coerce_mill_seen(run.get("mill_seen_items", {}))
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
	if WILL.is_on(rules):
		return WILL.area_open(rules, _will_of(state), str(biome.get("id", "")))
	return portal_opened(state, str(biome.get("id", "")))


static func _will_of(state: Dictionary) -> Dictionary:
	var w: Variant = state.get("will", {})
	return w if typeof(w) == TYPE_DICTIONARY else {}


## Can this card be dealt to this player? Grandpa's Will opens cards one by one, the same
## in Endless; without it a card is open when its whole area is.
static func card_open(rules: Dictionary, state: Dictionary, id: String, pool: String) -> bool:
	if WILL.is_on(rules):
		return pool != "" and WILL.card_open(rules, _will_of(state), id, pool)
	return mill_pool_open(rules, state, pool)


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
		if p == "" or card_open(rules, state, str(row.get("id", "")), p):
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
	## Lit Grandpa's Lantern: the outing has to start in Verdant Hollow so the
	## Lantern can be carried all the way down. Dim it at the cabin to start later.
	if tithe_loadout_lit(state):
		return false
	var biomes := biomes_of(rules)
	if index >= biomes.size():
		return false
	var id := str((biomes[index] as Dictionary).get("id", ""))
	if id == "":
		return false
	## Grandpa's Will: any area it has opened, but never the last one. Its door only opens
	## for the Lantern, which is only given at the top.
	if WILL.is_on(rules):
		return index < biomes.size() - 1 and biome_unlocked(rules, state, index)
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
	return biome_unlocked(rules, state, nxt) and not lantern_door_shut(rules, state)


## The area below is the Shadow Abyss, Grandpa's Will has opened it, and the Lantern is not
## in hand. main.gd keeps run.lantern true to the hand.
static func lantern_door_shut(rules: Dictionary, state: Dictionary) -> bool:
	if not WILL.is_on(rules):
		return false
	var run: Dictionary = state.get("run", {})
	var nxt: int = int(run.get("biome_index", 0)) + 1
	return nxt == biomes_of(rules).size() - 1 and biome_unlocked(rules, state, nxt) and not bool(run.get("lantern", false))


## Nib blocks Push while the next portal is still shut — including 5 lights lit
## but the lever not yet pulled.
static func push_needs_nib(rules: Dictionary, state: Dictionary) -> bool:
	var run: Dictionary = state.get("run", {})
	if not bool(run.get("active", false)) or bool(run.get("endless", false)):
		return false
	var nxt: int = int(run.get("biome_index", 0)) + 1
	return not biome_unlocked(rules, state, nxt) or lantern_door_shut(rules, state)


## Player-facing push-block key. Lever line when this board is at quota but the
## next portal is still shut; otherwise the lights-count line.
static func push_block_key(rules: Dictionary, state: Dictionary) -> String:
	if not push_needs_nib(rules, state):
		return ""
	if WILL.is_on(rules):
		return "nib.push_block.lantern" if lantern_door_shut(rules, state) else "nib.push_block.will"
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


## Who is waiting one area down, without dealing anything: the Bosses the soup room
## can name, and how many more will be there that it cannot. `rows` is what arm_delve
## would pass for the next area. Mirrors consume_next_run_deal's keep-or-drop rule and
## changes nothing in `state`.
static func peek_next_bosses(rules: Dictionary, state: Dictionary, rows: Array) -> Dictionary:
	var out := {"biome": "", "ids": [], "more": 0}
	var biome_id := next_biome_id(rules, state)
	if biome_id == "" or not can_push(rules, state):
		return out
	out["biome"] = biome_id
	var want: int = maxi(0, int(mix_for(rules, biome_id).get("boss", 0)))
	var run: Dictionary = state.get("run", {})
	var raw_seen: Variant = run.get("mill_seen_monsters", {})
	var seen: Dictionary = _coerce_mill_seen((raw_seen as Dictionary).duplicate(true) if typeof(raw_seen) == TYPE_DICTIONARY else {})
	## A rank whose bag is used up starts over, exactly as the real deal does.
	if _rank_leftover_empty(rows, seen, 3):
		(seen["3"] as Array).clear()
	var ids: Array = []
	var nr: Variant = state.get("next_run", {})
	if typeof(nr) == TYPE_DICTIONARY and typeof((nr as Dictionary).get("deals", {})) == TYPE_DICTIONARY:
		var deals: Dictionary = (nr as Dictionary).get("deals", {})
		if typeof(deals.get(biome_id, null)) == TYPE_DICTIONARY:
			for raw_id in (deals[biome_id] as Dictionary).get("ids", []):
				var sid := str(raw_id)
				if sid == "" or ids.has(sid) or _tier_of_id(rows, sid) != 3:
					continue
				if _rank_leftover_has(rows, seen, 3, sid):
					ids.append(sid)
	if want > 0 and ids.size() > want:
		ids = ids.slice(0, want)
	out["ids"] = ids
	out["more"] = maxi(0, want - ids.size())
	return out


static func mix_for_state(rules: Dictionary, state: Dictionary) -> Dictionary:
	return mix_for(rules, mix_biome_id(rules, state))


static func mix_for(rules: Dictionary, biome_id: String) -> Dictionary:
	if biome_id == str(rules.get("endless", {}).get("id", "endless")):
		return mix_for(rules, last_tip_biome_id(rules) if last_tip_biome_id(rules) != "" else "b5")
	for raw in biomes_of(rules):
		var b: Dictionary = raw
		if str(b.get("id", "")) == biome_id:
			var mix: Dictionary = b.get("mix", {})
			return _rank_mix(mix)
	return _rank_mix({"minion": 6, "elite": 3, "boss": 1})


## An area's mix of monster ranks. The data says minion / elite / boss. Data that still
## says weak / tough / deadly is read the same way, and both sets of words are on the
## answer, so nothing that reads either can come up empty.
static func _rank_mix(raw: Dictionary) -> Dictionary:
	var a: int = int(raw.get("minion", raw.get("weak", 0)))
	var b: int = int(raw.get("elite", raw.get("tough", 0)))
	var c: int = int(raw.get("boss", raw.get("deadly", 0)))
	return {"minion": a, "elite": b, "boss": c, "weak": a, "tough": b, "deadly": c}


static func begin_run(state: Dictionary, biome_index: int, shortcut: bool, endless: bool) -> void:
	normalize(state)
	var idx: int = 0 if endless else biome_index
	state["run"] = {
		"active": true,
		"biome_index": idx,
		## Slice 3 Delve Again: restart at the biome this outing opened on.
		"start_biome_index": idx,
		"endless": endless,
		"shortcut": shortcut,
		"rerolls": 0,
		"delve_granted": false,
		## Set only by note_tip_dungeon_cleared after a real clear commit on last tip.
		"final_clear_eligible": false,
		## Slice 10: true ending needs Verdant start + full chain (one continuous run).
		"started_verdant": (not endless) and idx == 0,
		"abyss_cleared": false,
		"mill_seen_monsters": empty_mill_seen(),
		"mill_seen_items": empty_mill_seen(),
	}
	## Legacy field; mill bags on the run are the live uniqueness lists.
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


## Rerolls are a run resource like Moves (Nathan, 2026-12-20): an outing starts with
## `rerolls_at_start` (1), unspent ones carry into the next dungeon, and the soup can
## add more. Granted once per outing; going deeper does not add any.
static func grant_delve_reroll(rules: Dictionary, state: Dictionary) -> void:
	normalize(state)
	var run: Dictionary = state["run"]
	if bool(run.get("delve_granted", false)):
		return
	run["rerolls"] = int(run.get("rerolls", 0)) + maxi(0, int(rules.get("rerolls_at_start", 1)))
	run["delve_granted"] = true


## The soup bought a Reroll.
static func add_reroll(state: Dictionary, n: int = 1) -> void:
	normalize(state)
	var run: Dictionary = state["run"]
	run["rerolls"] = maxi(0, int(run.get("rerolls", 0)) + n)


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
	if bool(run.get("endless", false)):
		var depth: int = maxi(1, int(run.get("biome_index", 0)) + 1)
		state["endless_best"] = maxi(int(state.get("endless_best", 0)), depth)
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
	if kind == "true":
		state["tithe_true_ending_done"] = true
	return kind


## The map shows the Lantern's road once Nib has handed it over and said where it must
## go, and stops once it has been carried there.
static func lantern_trail_showing(state: Dictionary) -> bool:
	normalize(state)
	return bool(state.get("tithe_lantern_owned", false)) and bool(state.get("tithe_ceremony_seen", false)) and not bool(state.get("tithe_true_ending_done", false))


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
	## With Grandpa's Will there is no last cabinet to fill: clearing the Abyss is what
	## opens Endless.
	if WILL.is_on(rules):
		state["endless_unlocked"] = true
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
	if WILL.is_on(rules):
		## The Lantern comes with the gold seal that opens the last area.
		if not WILL.area_open(rules, _will_of(state), last_tip_biome_id(rules)):
			return false
	else:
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


static func preview_rerolls(rules: Dictionary, _state: Dictionary) -> int:
	## Rerolls an outing starts with. Map pieces no longer add any.
	return maxi(0, int(rules.get("rerolls_at_start", 1)))


static func take_pair(rng: RandomNumberGenerator, items: Array, tier: int, exclude: Array) -> Array:
	var picked := _pick_n(rng, items, tier, exclude, 2)
	if picked.size() < 2:
		picked = _pick_n(rng, items, tier, [], 2)
	if picked.size() < 2:
		picked = _pick_n(rng, items, 0, [], 2)
	return picked


static func empty_mill_seen() -> Dictionary:
	return {"1": [], "2": [], "3": []}


static func mill_seen_monsters_of(state: Dictionary) -> Dictionary:
	normalize(state)
	var run: Dictionary = state.get("run", {})
	if typeof(run) != TYPE_DICTIONARY:
		return empty_mill_seen()
	var seen: Dictionary = _coerce_mill_seen(run.get("mill_seen_monsters", {}))
	run["mill_seen_monsters"] = seen
	return seen


static func mill_seen_items_of(state: Dictionary) -> Dictionary:
	normalize(state)
	var run: Dictionary = state.get("run", {})
	if typeof(run) != TYPE_DICTIONARY:
		return empty_mill_seen()
	var seen: Dictionary = _coerce_mill_seen(run.get("mill_seen_items", {}))
	run["mill_seen_items"] = seen
	return seen


static func telegraph_seen_ids(state: Dictionary) -> Array:
	## Map walkers: hide Deadlies already seated this outing.
	var out: Array = []
	var run: Dictionary = state.get("run", {})
	if typeof(run) == TYPE_DICTIONARY and bool(run.get("active", false)):
		var seen: Dictionary = _coerce_mill_seen(run.get("mill_seen_monsters", {}))
		## Dealt early for the next dungeon: not met yet, so the map still shows them.
		var coming: Array = ahead_left(ahead_ready(state), "telegraph")
		for raw in seen.get("3", []):
			var sid := str(raw)
			if sid != "" and not out.has(sid) and not coming.has(sid):
				out.append(sid)
	var legacy: Variant = state.get("seen_deadly", [])
	if typeof(legacy) == TYPE_ARRAY or typeof(legacy) == TYPE_PACKED_STRING_ARRAY:
		for raw_l in legacy:
			var lid := str(raw_l)
			if lid != "" and not out.has(lid):
				out.append(lid)
	return out


## Pick one id of this rank out of its bag. Mutates `seen[tier]` (the cards already drawn).
## `available` is who may be picked right now; `universe` is the whole bag for the rank
## (defaults to `available`). The bag only reshuffles when every card in `universe` has
## been drawn: if undrawn cards exist but none may be picked right now, this returns ""
## and the caller relaxes its own rule instead. On a reshuffle the cards of this rank
## already in `chosen` (this dungeon) stay out, like cards still on the table. Only when
## the whole rank is on the table may a name repeat inside one dungeon (keep the mix).
static func pull_from_rank_bag(
	rng: RandomNumberGenerator,
	available: Array,
	seen: Dictionary,
	tier: int,
	chosen: Array,
	exclude: Array = [],
	universe: Array = []
) -> String:
	var key := str(maxi(1, tier))
	_coerce_mill_seen(seen)
	var used: Array = seen[key]
	var skip := {}
	for raw_ex in exclude:
		var eid := str(raw_ex)
		if eid != "":
			skip[eid] = true
	var cands: Array = []
	for raw_a in available:
		var aid := str(raw_a)
		if aid != "" and not cands.has(aid):
			cands.append(aid)
	if cands.is_empty():
		return ""
	var whole: Array = []
	for raw_w in (universe if not universe.is_empty() else cands):
		var wid := str(raw_w)
		if wid != "" and not whole.has(wid):
			whole.append(wid)
	for c in cands:
		if not whole.has(c):
			whole.append(c)
	var leftover: Array = []
	for c in cands:
		if not skip.has(c) and not used.has(c):
			leftover.append(c)
	if leftover.is_empty():
		for w in whole:
			if not used.has(w):
				## Undrawn cards remain, they just may not be picked right now.
				return ""
		## The bag is empty: every card of this rank shuffles back in, except the ones
		## this dungeon already holds.
		used.clear()
		for raw_c in chosen:
			var held := str(raw_c)
			if whole.has(held) and not used.has(held):
				used.append(held)
		for c in cands:
			if not skip.has(c) and not used.has(c):
				leftover.append(c)
		if leftover.is_empty():
			for c in cands:
				if not used.has(c):
					leftover.append(c)
		if leftover.is_empty():
			## The whole rank is already in this dungeon.
			for c in cands:
				if not skip.has(c):
					leftover.append(c)
		if leftover.is_empty():
			leftover = cands.duplicate()
	var pick := str(leftover[rng.randi_range(0, leftover.size() - 1)])
	if pick != "" and not used.has(pick):
		used.append(pick)
	seen[key] = used
	return pick


static func take_item_from_bag(
	rng: RandomNumberGenerator,
	items: Array,
	seen: Dictionary,
	tier: int,
	exclude: Array = []
) -> String:
	_coerce_mill_seen(seen)
	var available: Array = []
	var tier_of := {}
	for raw in items:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var it: Dictionary = raw
		var id := str(it.get("id", ""))
		if id == "":
			continue
		var t: int = maxi(1, int(it.get("tier", 1)))
		if tier > 0 and t != tier:
			continue
		if not available.has(id):
			available.append(id)
		tier_of[id] = t
	if available.is_empty() and tier > 0:
		return take_item_from_bag(rng, items, seen, 0, exclude)
	if available.is_empty():
		return ""
	if tier > 0:
		## Items keep their own rule: the bag counts as empty once every item that is not
		## excluded has been handed out.
		var pickable: Array = []
		for raw_p in available:
			if not exclude.has(raw_p) and not exclude.has(str(raw_p)):
				pickable.append(raw_p)
		if pickable.is_empty():
			pickable = available
		return pull_from_rank_bag(rng, pickable, seen, tier, [], [])
	var skip := {}
	for raw_ex in exclude:
		var eid := str(raw_ex)
		if eid != "":
			skip[eid] = true
	var leftover: Array = []
	for aid in available:
		var sid := str(aid)
		if skip.has(sid):
			continue
		var rt: int = int(tier_of.get(sid, 1))
		var used: Array = seen.get(str(rt), [])
		if typeof(used) == TYPE_ARRAY and used.has(sid):
			continue
		leftover.append(sid)
	if leftover.is_empty():
		for tclear in [1, 2, 3]:
			var bucket: Variant = seen.get(str(tclear), [])
			if typeof(bucket) == TYPE_ARRAY:
				(bucket as Array).clear()
		for aid2 in available:
			var sid2 := str(aid2)
			if sid2 != "" and not skip.has(sid2):
				leftover.append(sid2)
		if leftover.is_empty():
			leftover = available.duplicate()
	if leftover.is_empty():
		return ""
	var pick := str(leftover[rng.randi_range(0, leftover.size() - 1)])
	_mark_seen_tier(seen, int(tier_of.get(pick, 1)), pick)
	return pick


static func compose(rules: Dictionary, rng: RandomNumberGenerator, monsters: Array, biome_id: String, used_deadly: Variant = null) -> Dictionary:
	var seen: Dictionary = _seen_from_compose_arg(used_deadly)
	var open: Array = []
	for raw_m in monsters:
		if typeof(raw_m) != TYPE_DICTIONARY:
			continue
		var m: Dictionary = raw_m
		var mid := str(m.get("id", ""))
		if mid == "":
			continue
		open.append(m)
	var mix := mix_for(rules, biome_id)
	var counts := deck_counts(rules)
	var need: int = counts.x + counts.y
	var want := {
		1: int(mix.get("minion", 0)),
		2: int(mix.get("elite", 0)),
		3: int(mix.get("boss", 0)),
	}
	## House rules, off unless switched on: an area deals its own monsters first.
	var home: Array = []
	if AREA_RULES.favour_home():
		for hm in open:
			if str((hm as Dictionary).get("pool", "")) == biome_id:
				home.append(hm)
	var chosen: Array = []
	for tier in [3, 1, 2]:
		var left: int = int(want.get(tier, 0))
		while left > 0:
			var id := ""
			if not home.is_empty():
				id = _pull_bagged(rng, home, chosen, tier, seen, false, open)
			if id == "":
				id = _pull_bagged(rng, open, chosen, tier, seen, false)
			if id == "":
				id = _pull_bagged(rng, open, chosen, tier, seen, true)
			if id == "":
				break
			chosen.append(id)
			left -= 1
	## Short of the mix (a rank with nobody in it): fill from the other ranks' own bags,
	## Bosses last and never past the Boss count.
	while chosen.size() < need:
		var filler := ""
		for ftier in [1, 2, 3]:
			if ftier == 3 and _count_tier(open, chosen, 3) >= int(want.get(3, 0)):
				continue
			if not home.is_empty():
				filler = _pull_bagged(rng, home, chosen, ftier, seen, false, open)
			if filler == "":
				filler = _pull_bagged(rng, open, chosen, ftier, seen, false)
			if filler == "":
				filler = _pull_bagged(rng, open, chosen, ftier, seen, true)
			if filler != "":
				break
		if filler == "":
			break
		chosen.append(filler)
	if chosen.size() < need and not open.is_empty():
		var guard := 0
		while chosen.size() < need and guard < need * 4:
			guard += 1
			var any: Dictionary = open[rng.randi_range(0, open.size() - 1)]
			var aid := str(any.get("id", ""))
			if aid == "":
				continue
			chosen.append(aid)
			_mark_seen_id(seen, open, aid)
	if chosen.size() > need:
		chosen = chosen.slice(0, need)
	_shuffle(rng, chosen)
	var telegraph: Array = []
	for id2 in chosen:
		if _tier_of_id(open, str(id2)) == 3:
			var boss := str(id2)
			telegraph.append(boss)
	_sync_legacy_deadly(used_deadly, seen)
	return {"ids": chosen, "telegraph": telegraph, "short": chosen.size() < need}


## Seed every biome's next-run deck once. b1..b5 share ONE preview bag so Grandpa's
## Map follows the same no-repeat-per-rank rule as live deals. The bag stays local —
## run mill_seen is still empty until consume — so a Crystal start is not starved by
## an unused Verdant preview. Mid-run redraws start from a copy of the live bag.
static func seed_next_run(rules: Dictionary, state: Dictionary, rows: Array, seed: int) -> void:
	normalize(state)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed if seed != 0 else 1
	var bag: Dictionary = empty_mill_seen()
	var run: Variant = state.get("run", {})
	if typeof(run) == TYPE_DICTIONARY and bool((run as Dictionary).get("active", false)):
		var live: Variant = (run as Dictionary).get("mill_seen_monsters", {})
		if typeof(live) == TYPE_DICTIONARY:
			bag = _coerce_mill_seen((live as Dictionary).duplicate(true))
	var deals: Dictionary = {}
	for n in range(1, 6):
		var pool := "b%d" % n
		var slice: Array = rows_for_biome(rules, state, rows, pool)
		var deal: Dictionary = compose(rules, rng, slice, pool, bag)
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


## Consume a seeded biome deal for arm_delve. Drops names already in this outing's
## rank bags, refills via compose (which spends those bags), then writes mill seen.
static func consume_next_run_deal(
	rules: Dictionary,
	state: Dictionary,
	rows: Array,
	biome_id: String,
	rng: RandomNumberGenerator
) -> Dictionary:
	normalize(state)
	var seen: Dictionary = mill_seen_monsters_of(state)
	for tpre in [1, 2, 3]:
		if _rank_leftover_empty(rows, seen, tpre):
			var kpre := str(tpre)
			if typeof(seen.get(kpre, null)) == TYPE_ARRAY:
				(seen[kpre] as Array).clear()
	var nr: Variant = state.get("next_run", {})
	var deals: Dictionary = {}
	if typeof(nr) == TYPE_DICTIONARY:
		var raw_deals: Variant = (nr as Dictionary).get("deals", {})
		if typeof(raw_deals) == TYPE_DICTIONARY:
			deals = raw_deals
	if not deals.has(biome_id):
		var fallback: Dictionary = compose(rules, rng, rows, biome_id, seen)
		_write_monster_seen(state, seen)
		return fallback
	var seeded: Dictionary = deals[biome_id]
	var ids: Array = []
	for raw_id in seeded.get("ids", []):
		var sid := str(raw_id)
		if sid == "":
			continue
		var t: int = _tier_of_id(rows, sid)
		if t < 1:
			t = 1
		if _rank_leftover_has(rows, seen, t, sid):
			ids.append(sid)
			_mark_seen_tier(seen, t, sid)
	var mix := mix_for(rules, biome_id)
	var want := {
		1: int(mix.get("minion", 0)),
		2: int(mix.get("elite", 0)),
		3: int(mix.get("boss", 0)),
	}
	var counts := deck_counts(rules)
	var need: int = counts.x + counts.y
	var short := false
	for tcheck in [1, 2, 3]:
		if _count_tier(rows, ids, tcheck) < int(want.get(tcheck, 0)):
			short = true
			break
	if ids.size() < need or short:
		_fill_remaining(rules, rng, rows, biome_id, ids, seen)
		if ids.size() > need:
			ids = ids.slice(0, need)
	var telegraph: Array = []
	for id2 in ids:
		if _tier_of_id(rows, str(id2)) == 3:
			telegraph.append(str(id2))
	_write_monster_seen(state, seen)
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
	state["will"] = WILL.clean(disk.get("will", {}))
	if disk.has("mudroom_loadout") and typeof(disk["mudroom_loadout"]) == TYPE_ARRAY:
		state["mudroom_loadout"] = (disk["mudroom_loadout"] as Array).duplicate()
	state["tithe_lantern_owned"] = bool(disk.get("tithe_lantern_owned", false))
	state["tithe_ceremony_seen"] = bool(disk.get("tithe_ceremony_seen", false))
	state["tithe_ceremony_pending"] = bool(disk.get("tithe_ceremony_pending", false))
	var disk_end := str(disk.get("tithe_ending_pending", "")).strip_edges().to_lower()
	state["tithe_ending_pending"] = disk_end if (disk_end == "true" or disk_end == "hint") else ""
	state["tithe_true_ending_done"] = bool(disk.get("tithe_true_ending_done", false))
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


static func _coerce_mill_seen(raw: Variant) -> Dictionary:
	var d: Dictionary = empty_mill_seen()
	if typeof(raw) == TYPE_DICTIONARY:
		d = raw
	for t in [1, 2, 3]:
		var key := str(t)
		var bucket: Variant = d.get(key, d.get(t, []))
		var clean: Array = []
		if typeof(bucket) == TYPE_ARRAY or typeof(bucket) == TYPE_PACKED_STRING_ARRAY:
			for raw_id in bucket:
				var sid := str(raw_id)
				if sid != "" and not clean.has(sid):
					clean.append(sid)
		d[key] = clean
		if d.has(t) and typeof(t) == TYPE_INT:
			d.erase(t)
	return d


static func _seen_from_compose_arg(used_deadly: Variant) -> Dictionary:
	if typeof(used_deadly) == TYPE_DICTIONARY:
		return _coerce_mill_seen(used_deadly)
	var seen := empty_mill_seen()
	if typeof(used_deadly) == TYPE_ARRAY:
		seen["3"] = used_deadly
	return seen


static func _sync_legacy_deadly(used_deadly: Variant, seen: Dictionary) -> void:
	if typeof(used_deadly) != TYPE_ARRAY:
		return
	var t3: Array = seen.get("3", [])
	for raw in t3:
		var sid := str(raw)
		if sid != "" and not used_deadly.has(sid):
			used_deadly.append(sid)


static func _write_monster_seen(state: Dictionary, seen: Dictionary) -> void:
	var run: Dictionary = state.get("run", {})
	if typeof(run) != TYPE_DICTIONARY:
		run = _idle_run()
	run["mill_seen_monsters"] = _coerce_mill_seen(seen)
	state["run"] = run
	state["seen_deadly"] = (run["mill_seen_monsters"].get("3", []) as Array).duplicate()


static func _mark_seen_tier(seen: Dictionary, tier: int, id: String) -> void:
	if id == "":
		return
	_coerce_mill_seen(seen)
	var key := str(maxi(1, tier))
	if typeof(seen.get(key, null)) != TYPE_ARRAY:
		seen[key] = []
	if not (seen[key] as Array).has(id):
		(seen[key] as Array).append(id)


static func _mark_seen_id(seen: Dictionary, monsters: Array, id: String) -> void:
	_mark_seen_tier(seen, _tier_of_id(monsters, id), id)


static func _ids_of_tier(monsters: Array, tier: int) -> Array:
	var out: Array = []
	for raw in monsters:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var m: Dictionary = raw
		var id := str(m.get("id", ""))
		if id == "" or out.has(id):
			continue
		var t := int(m.get("tier", 0))
		if tier > 0 and t != tier:
			continue
		if tier == -3 and t == 3:
			continue
		out.append(id)
	return out


static func _rank_leftover_has(monsters: Array, seen: Dictionary, tier: int, id: String) -> bool:
	if id == "":
		return false
	var used: Array = _coerce_mill_seen(seen).get(str(maxi(1, tier)), [])
	if used.has(id):
		return false
	return _ids_of_tier(monsters, tier).has(id) or _tier_of_id(monsters, id) == tier


static func _rank_leftover_empty(monsters: Array, seen: Dictionary, tier: int) -> bool:
	var ids: Array = _ids_of_tier(monsters, tier)
	if ids.is_empty():
		return true
	var used: Array = _coerce_mill_seen(seen).get(str(maxi(1, tier)), [])
	for id in ids:
		if not used.has(str(id)):
			return false
	return true


static func _fill_remaining(
	rules: Dictionary,
	rng: RandomNumberGenerator,
	rows: Array,
	biome_id: String,
	ids: Array,
	seen: Dictionary
) -> void:
	var mix := mix_for(rules, biome_id)
	var want := {
		1: int(mix.get("minion", 0)),
		2: int(mix.get("elite", 0)),
		3: int(mix.get("boss", 0)),
	}
	var need: int = deck_counts(rules).x + deck_counts(rules).y
	for tier in [3, 1, 2]:
		while _count_tier(rows, ids, int(tier)) < int(want.get(tier, 0)) and ids.size() < need:
			var id := _pull_bagged(rng, rows, ids, int(tier), seen, false)
			if id == "":
				id = _pull_bagged(rng, rows, ids, int(tier), seen, true)
			if id == "":
				break
			ids.append(id)
	while ids.size() < need:
		var filler := ""
		for ftier in [1, 2, 3]:
			if ftier == 3 and _count_tier(rows, ids, 3) >= int(want.get(3, 0)):
				continue
			filler = _pull_bagged(rng, rows, ids, ftier, seen, false)
			if filler == "":
				filler = _pull_bagged(rng, rows, ids, ftier, seen, true)
			if filler != "":
				break
		if filler == "":
			break
		ids.append(filler)


## One monster of `tier` from its bag. `relax` false keeps apart monsters that may not
## share a dungeon; the caller asks again with `relax` true when that leaves nobody.
## `whole` is the list the rank's full bag is read from (defaults to `monsters`).
static func _pull_bagged(
	rng: RandomNumberGenerator,
	monsters: Array,
	chosen: Array,
	tier: int,
	seen: Dictionary,
	relax: bool,
	whole: Array = []
) -> String:
	if tier <= 0:
		for t in [1, 2, 3]:
			var got := _pull_bagged(rng, monsters, chosen, t, seen, relax, whole)
			if got != "":
				return got
		return ""
	var available: Array = _ids_of_tier(monsters, tier)
	var universe: Array = _ids_of_tier(whole if not whole.is_empty() else monsters, tier)
	if not relax:
		var legal: Array = []
		for aid in available:
			var row: Dictionary = {}
			for raw in monsters:
				if str((raw as Dictionary).get("id", "")) == str(aid):
					row = raw
					break
			if row.is_empty() or _blocked(monsters, chosen, row):
				continue
			legal.append(str(aid))
		available = legal
	if available.is_empty():
		return ""
	return pull_from_rank_bag(rng, available, seen, tier, chosen, [], universe)


## One more monster of `tier` (0 = any rank, Minions first) drawn mid-dungeon from the
## outing's bags, for the rare seat the deal could not fill. `chosen` is who the dungeon
## already holds. Same no-repeats rule as a deal.
static func draw_one(state: Dictionary, rng: RandomNumberGenerator, rows: Array, chosen: Array, tier: int) -> String:
	var seen: Dictionary = mill_seen_monsters_of(state)
	var id := _pull_bagged(rng, rows, chosen, tier, seen, false)
	if id == "":
		id = _pull_bagged(rng, rows, chosen, tier, seen, true)
	if id == "" and tier > 0:
		id = _pull_bagged(rng, rows, chosen, 0, seen, true)
	_write_monster_seen(state, seen)
	return id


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
		## Per-rank mill bags for this outing. Cabin / death / Brand New replace the run.
		"mill_seen_monsters": empty_mill_seen(),
		"mill_seen_items": empty_mill_seen(),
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


## --- The next dungeon, dealt early. ---
## The rest room deals the next dungeon's monsters as the player walks in, so the soup
## pot can weaken some. Kept on the run as `ahead`: {index, biome, ids, telegraph, swaps}.
## swaps is {id dealt: id it turned into}; the deal itself is never rewritten, so a resumed
## descent starts again from the same ten.

static func ahead_of(state: Dictionary) -> Dictionary:
	var run: Variant = state.get("run", {})
	if typeof(run) != TYPE_DICTIONARY:
		return {}
	var a: Variant = (run as Dictionary).get("ahead", {})
	return a if typeof(a) == TYPE_DICTIONARY else {}


## The early deal for the dungeon right after this one, or {}.
static func ahead_ready(state: Dictionary) -> Dictionary:
	var a := ahead_of(state)
	if a.is_empty() or int(a.get("index", -1)) != int(state["run"].get("biome_index", 0)) + 1:
		return {}
	return a


## Who is really coming, in deal order: a weakened monster's place is taken by what it
## turned into. "telegraph" is Bosses only, so a weakened Boss just leaves it.
static func ahead_left(a: Dictionary, key: String = "ids") -> Array:
	var raw_swaps: Variant = a.get("swaps", {})
	var swaps: Dictionary = raw_swaps if typeof(raw_swaps) == TYPE_DICTIONARY else {}
	var out: Array = []
	for raw in a.get(key, []):
		var id := str(raw)
		if not swaps.has(id):
			out.append(id)
		elif key == "ids":
			out.append(str(swaps[id]))
	return out


## What a monster of `rank` in the next dungeon could turn into: one rank lower, open to
## this player, not already coming and not at odds with who is. Ones this outing has not
## dealt yet come first; `fresh` says how many those are.
static func ahead_weaker(state: Dictionary, rows: Array, rank: int) -> Dictionary:
	var a := ahead_ready(state)
	var coming: Array = ahead_left(a)
	var dealt: Array = a.get("ids", [])
	var used: Array = mill_seen_monsters_of(state).get(str(rank - 1), [])
	var fresh: Array = []
	var met: Array = []
	## Is anybody of the lower rank still undrawn this outing? Then only they may be
	## offered: a monster already dealt cannot come back before its rank's bag is empty.
	var bag_left := false
	for raw in rows:
		var row: Dictionary = raw
		var id := str(row.get("id", ""))
		if id == "" or int(row.get("tier", 0)) != rank - 1:
			continue
		if not used.has(id):
			bag_left = true
		if coming.has(id) or dealt.has(id) or _blocked(rows, coming, row):
			continue
		if used.has(id):
			met.append(id)
		else:
			fresh.append(id)
	if bag_left:
		met = []
	return {"fresh": fresh, "met": met}


## Endless gets harder each time round the five areas: loop L promotes L - 1 of the
## dealt monsters one rank (scripts/monster_promote.gd), up to 5 Bosses and down to 2
## Minions. Stats never change. `deal` is {ids, telegraph}; it comes back with the
## meaner ids, the Bosses among them, and `promoted` (who is new). The no-repeats bag
## is kept true: the newcomer counts as dealt, the one sent away goes back in.
## Does nothing outside Endless, and nothing in loop 1. Silent: nothing on screen says
## who was promoted. A promoted Elite or Boss is just one more Elite or Boss, and the
## soup can water it down like any other.
static func endless_promote(rules: Dictionary, state: Dictionary, rows: Array, deal: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var run: Dictionary = state.get("run", {})
	if not bool(run.get("endless", false)):
		return deal
	var per_loop: int = maxi(1, biomes_of(rules).size())
	var count: int = PROMOTE.endless_count(int(run.get("biome_index", 0)) + 1, per_loop)
	if count <= 0:
		return deal
	var seen: Dictionary = mill_seen_monsters_of(state)
	var got: Dictionary = PROMOTE.promote(deal.get("ids", []), count, rng, PROMOTE.pool_from_rows(rows), {
		"used": seen,
		"contra": PROMOTE.contra_from_rows(rows),
		"max_boss": PROMOTE.ENDLESS_MAX_BOSS,
		"min_minion": PROMOTE.ENDLESS_MIN_MINION,
	})
	var from: Dictionary = got["from"]
	for new_id in from.keys():
		var old_id := str(from[new_id])
		var old_bag: Variant = seen.get(str(maxi(1, _tier_of_id(rows, old_id))), [])
		if typeof(old_bag) == TYPE_ARRAY:
			(old_bag as Array).erase(old_id)
		## A newcomer already drawn this outing only comes when its rank's bag is empty:
		## that rank reshuffles, keeping out who this dungeon already holds.
		var new_rank: int = maxi(1, _tier_of_id(rows, str(new_id)))
		var new_bag: Variant = seen.get(str(new_rank), [])
		if typeof(new_bag) == TYPE_ARRAY and (new_bag as Array).has(str(new_id)):
			(new_bag as Array).clear()
			for held in got["list"]:
				if _tier_of_id(rows, str(held)) == new_rank and str(held) != str(new_id):
					(new_bag as Array).append(str(held))
		_mark_seen_id(seen, rows, str(new_id))
	var out: Dictionary = deal.duplicate()
	out["ids"] = got["list"]
	var telegraph: Array = []
	for id in got["list"]:
		if _tier_of_id(rows, str(id)) == 3:
			telegraph.append(str(id))
	out["telegraph"] = telegraph
	out["promoted"] = got["promoted"]
	return out


## New Minions and Elites from Grandpa's Will take a place in this deal (will_rules.gd).
## Keeps the no-repeats bag true, like endless_promote.
static func will_rig(rules: Dictionary, state: Dictionary, rows: Array, deal: Dictionary) -> Dictionary:
	if not WILL.is_on(rules):
		return deal
	## A new monster takes a seat once per outing. If it was dealt already (and maybe never
	## faced, so it still counts as new), forcing it in again would be a repeat.
	## The outing keeps its own list of them: a bag that has since reshuffled forgets.
	var seen: Dictionary = mill_seen_monsters_of(state)
	var will: Dictionary = _will_of(state).duplicate()
	var run: Dictionary = state.get("run", {})
	var seated: Array = _clean_id_list(run.get("will_dealt", []))
	var due: Array = []
	for raw_f in will.get("fresh", []):
		var fid := str(raw_f)
		var fbag: Variant = seen.get(str(maxi(1, _tier_of_id(rows, fid))), [])
		var in_deal: bool = (deal.get("ids", []) as Array).has(fid)
		var in_bag: bool = typeof(fbag) == TYPE_ARRAY and (fbag as Array).has(fid)
		if in_deal or (not in_bag and not seated.has(fid)):
			due.append(fid)
		if (in_deal or in_bag) and not seated.has(fid):
			seated.append(fid)
	will["fresh"] = due
	var got: Dictionary = WILL.rig_deal(will, deal.get("ids", []), rows)
	var swaps: Dictionary = got["swaps"]
	for new_seat in swaps:
		if not seated.has(str(new_seat)):
			seated.append(str(new_seat))
	if typeof(state.get("run", null)) == TYPE_DICTIONARY:
		(state["run"] as Dictionary)["will_dealt"] = seated
	if swaps.is_empty():
		return deal
	for new_id in swaps:
		var bag: Variant = seen.get(str(_tier_of_id(rows, str(new_id))), [])
		if typeof(bag) == TYPE_ARRAY:
			(bag as Array).erase(swaps[new_id])
		_mark_seen_id(seen, rows, str(new_id))
	_write_monster_seen(state, seen)
	var out: Dictionary = deal.duplicate()
	out["ids"] = got["ids"]
	return out


## The last word on a deal, after any Endless promotion or new monster has taken a seat.
## `before` is the bags before this deal; `deal` is {ids, telegraph}. Two things:
## 1. Nobody comes a second time while a monster of their rank is still undealt. A draw
##    that was made and then swapped away unseen can leave exactly that, so the one who
##    would repeat gives their seat to the one never shown (kept apart from monsters it
##    may not share a dungeon with).
## 2. The bags are then read off the final ten: a rank nobody repeated in just adds its
##    monsters; a rank where somebody came again has run out and reshuffled, so only
##    this dungeon's own are marked.
## Returns the deal with its final ids and Bosses.
static func settle_deal(state: Dictionary, rows: Array, before: Dictionary, deal: Dictionary) -> Dictionary:
	var was: Dictionary = _coerce_mill_seen(before.duplicate(true))
	var ids: Array = []
	for raw in deal.get("ids", []):
		ids.append(str(raw))
	for tier in [1, 2, 3]:
		var key := str(tier)
		var used: Array = was[key]
		var missing: Array = []
		for u in _ids_of_tier(rows, tier):
			if not used.has(str(u)) and not ids.has(str(u)):
				missing.append(str(u))
		for i in ids.size():
			if missing.is_empty():
				break
			var id := str(ids[i])
			if _tier_of_id(rows, id) != tier or not used.has(id):
				continue
			var rest: Array = ids.duplicate()
			rest.remove_at(i)
			for m in missing.size():
				var row: Dictionary = {}
				for raw_r in rows:
					if str((raw_r as Dictionary).get("id", "")) == str(missing[m]):
						row = raw_r
						break
				if row.is_empty() or _blocked(rows, rest, row):
					continue
				ids[i] = str(missing[m])
				missing.remove_at(m)
				break
		var mine: Array = []
		var again := false
		for raw_id in ids:
			var sid := str(raw_id)
			if sid == "" or mine.has(sid) or maxi(1, _tier_of_id(rows, sid)) != tier:
				continue
			mine.append(sid)
			if used.has(sid):
				again = true
		if again:
			was[key] = mine
		else:
			for sid in mine:
				used.append(sid)
	_write_monster_seen(state, was)
	var out: Dictionary = deal.duplicate()
	out["ids"] = ids
	var telegraph: Array = []
	for id2 in ids:
		if _tier_of_id(rows, str(id2)) == 3:
			telegraph.append(str(id2))
	out["telegraph"] = telegraph
	return out


## The early deal is thrown away unused: its monsters go back in their bags, exactly as
## they were before it was dealt, so a preview never costs a draw.
static func ahead_drop(state: Dictionary) -> void:
	var run: Variant = state.get("run", {})
	if typeof(run) != TYPE_DICTIONARY:
		return
	var a: Variant = (run as Dictionary).get("ahead", {})
	if typeof(a) == TYPE_DICTIONARY and typeof((a as Dictionary).get("bag", null)) == TYPE_DICTIONARY:
		_write_monster_seen(state, ((a as Dictionary)["bag"] as Dictionary).duplicate(true))
		if typeof((a as Dictionary).get("will_dealt", null)) == TYPE_ARRAY:
			(state["run"] as Dictionary)["will_dealt"] = ((a as Dictionary)["will_dealt"] as Array).duplicate()
	(state["run"] as Dictionary)["ahead"] = {}


## Walking in: whoever the soup made counts as met this outing, like any dealt monster.
static func ahead_settle(state: Dictionary, rows: Array) -> void:
	var raw_swaps: Variant = ahead_of(state).get("swaps", {})
	if typeof(raw_swaps) != TYPE_DICTIONARY or (raw_swaps as Dictionary).is_empty():
		return
	var seen: Dictionary = mill_seen_monsters_of(state)
	var coming: Array = ahead_left(ahead_of(state))
	for to in (raw_swaps as Dictionary).values():
		## The soup only offers a monster already dealt once its rank's bag is empty, so
		## taking one is that rank's reshuffle: everyone goes back in but this dungeon's own.
		var rank: int = maxi(1, _tier_of_id(rows, str(to)))
		var bag: Variant = seen.get(str(rank), [])
		if typeof(bag) == TYPE_ARRAY and (bag as Array).has(str(to)):
			(bag as Array).clear()
			for held in coming:
				if _tier_of_id(rows, str(held)) == rank and not (bag as Array).has(str(held)):
					(bag as Array).append(str(held))
		_mark_seen_id(seen, rows, str(to))
	_write_monster_seen(state, seen)
