extends SceneTree
## Headless checks for the campaign shell. Does not boot main.gd.


func _init() -> void:
	var Shell = load("res://scripts/campaign_shell.gd")
	var rules: Dictionary = Shell.read_json("res://data/campaign.json")
	## The five-of-a-cabinet rules, kept behind Grandpa's Will's switch.
	rules["will"]["on"] = false
	var failed := false
	var locked_names: Array[String] = ["Verdant Hollow", "Crystal Cavern", "Ashen Crypt", "Cinder Forge", "Shadow Abyss"]
	failed = _check(failed, "five biomes", Shell.biomes_of(rules).size() == 5) or failed
	var named := 0
	for raw_name in Shell.biomes_of(rules):
		var named_biome: Dictionary = raw_name
		var want: String = locked_names[named] if named < locked_names.size() else ""
		failed = _check(failed, "name %s" % want, str(named_biome.get("name", "")) == want) or failed
		named += 1
	failed = _check(failed, "deck 6+4", Shell.deck_counts(rules) == Vector2i(6, 4)) or failed
	# SP-17 mix.weak/tough/deadly ladder (internal keys; display is Minion/Elite/Boss).
	# Never show "Tier" to players.
	var expect := {
		"b1": Vector3i(6, 3, 1),
		"b2": Vector3i(5, 3, 2),
		"b3": Vector3i(5, 3, 2),
		"b4": Vector3i(4, 4, 2),
		"b5": Vector3i(4, 3, 3),
	}
	for raw in Shell.biomes_of(rules):
		var b: Dictionary = raw
		var id := str(b.get("id", ""))
		var mix: Dictionary = Shell.mix_for(rules, id)
		var w := int(mix.get("weak", 0))
		var t := int(mix.get("tough", 0))
		var d := int(mix.get("deadly", 0))
		var want: Vector3i = expect.get(id, Vector3i(-1, -1, -1))
		failed = _check(failed, "%s totals 10" % id, w + t + d == 10) or failed
		failed = _check(failed, "%s locked mix" % id, want == Vector3i(w, t, d)) or failed
	var fb: Dictionary = Shell.mix_for(rules, "missing")
	failed = _check(failed, "unknown biome uses cellar mix", int(fb.get("weak", 0)) == 6 and int(fb.get("tough", 0)) == 3 and int(fb.get("deadly", 0)) == 1) or failed
	var state: Dictionary = Shell.fresh_state()
	failed = _check(failed, "map open on first visit", Shell.map_unlocked(rules, state)) or failed
	failed = _check(failed, "only verdant hollow starts", Shell.can_start(rules, state, 0) and not Shell.can_start(rules, state, 1)) or failed
	failed = _check(failed, "fresh: invalid negative start", Shell.can_start(rules, state, -1) == false) or failed
	failed = _check(failed, "fresh: out-of-range start", Shell.can_start(rules, state, 5) == false and Shell.can_start(rules, state, 99) == false) or failed
	# Package D: 5 banked does NOT unlock the next biome — the lever / open_portal does.
	var fresh4: Dictionary = Shell.fresh_state()
	Shell.bank(rules, fresh4, ["f0", "f1", "f2", "f3"], {"f0": "b1", "f1": "b1", "f2": "b1", "f3": "b1"})
	failed = _check(failed, "four held: dungeon2 locked", Shell.cabinet_count(fresh4, "b1") == 4 and not Shell.biome_unlocked(rules, fresh4, 1)) or failed
	failed = _check(failed, "four held: only D1 starts", Shell.can_start(rules, fresh4, 0) and not Shell.can_start(rules, fresh4, 1)) or failed
	var pools := {"a": "b1", "b": "b1", "c": "b1", "d": "b1", "e": "b1"}
	Shell.bank(rules, state, ["a", "b", "c"], pools)
	failed = _check(failed, "map still open after 3", Shell.map_unlocked(rules, state)) or failed
	failed = _check(failed, "verdant hollow counts the 3", Shell.cabinet_count(state, "b1") == 3) or failed
	failed = _check(failed, "crystal cavern still locked", Shell.biome_unlocked(rules, state, 1) == false) or failed
	failed = _check(failed, "no push yet", Shell.can_push(rules, state) == false) or failed
	Shell.bank(rules, state, ["d", "e"], pools)
	failed = _check(failed, "verdant hollow full", Shell.cabinet_count(state, "b1") == 5) or failed
	failed = _check(failed, "crystal still locked until lever", Shell.biome_unlocked(rules, state, 1) == false) or failed
	failed = _check(failed, "d1 still startable", Shell.can_start(rules, state, 0)) or failed
	failed = _check(failed, "no crystal start until portal", Shell.can_start(rules, state, 1) == false) or failed
	failed = _check(failed, "ashen crypt stays shut", Shell.can_start(rules, state, 2) == false) or failed
	failed = _check(failed, "shortcut_open.b1 always", Shell.shortcut_open(rules, state, 0)) or failed
	var six: Dictionary = Shell.fresh_state()
	Shell.bank(rules, six, ["s0", "s1", "s2", "s3", "s4", "s5"], {
		"s0": "b1", "s1": "b1", "s2": "b1", "s3": "b1", "s4": "b1", "s5": "b1"
	})
	failed = _check(failed, "six held: still locked until portal", Shell.cabinet_count(six, "b1") == 6 and not Shell.biome_unlocked(rules, six, 1)) or failed
	failed = _check(failed, "six held: still cannot fresh-start d2", Shell.can_start(rules, six, 1) == false) or failed
	# Portal opens only via open_portal / stamp — never bank() alone.
	failed = _check(failed, "bank alone grants no piece", Shell.map_piece_count(state) == 0) or failed
	var stamped: Dictionary = Shell.open_portal(rules, state, "b1")
	failed = _check(failed, "piece stamps crystal cavern", str(stamped.get("id", "")) == "b2") or failed
	failed = _check(failed, "piece name locked", str(stamped.get("name", "")) == "Crystal Cavern") or failed
	failed = _check(failed, "map_pieces has b2", (state["map_pieces"] as Array).has("b2")) or failed
	failed = _check(failed, "pencil_fresh has b2", (state["pencil_fresh"] as Array).has("b2")) or failed
	failed = _check(failed, "portal unlocks crystal", Shell.biome_unlocked(rules, state, 1)) or failed
	var again: Dictionary = Shell.open_portal(rules, state, "b1")
	failed = _check(failed, "stamp idempotent", Shell.map_piece_count(state) == 1 and not bool(again.get("first", true))) or failed
	# Slice 2: portal / lever grants fresh-start on that biome.
	failed = _check(failed, "portal grants d2 start", Shell.can_start(rules, state, 1) == true) or failed
	failed = _check(failed, "is_biome_startable matches can_start", Shell.is_biome_startable(rules, state, 1) == Shell.can_start(rules, state, 1)) or failed
	Shell.clear_pencil_fresh(state)
	failed = _check(failed, "pencil clears after map open", (state["pencil_fresh"] as Array).is_empty()) or failed
	Shell.begin_run(state, 0, false, false)
	failed = _check(failed, "can push into crystal cavern", Shell.can_push(rules, state)) or failed
	failed = _check(failed, "push and can_start d2 both true after portal", Shell.can_push(rules, state) and Shell.can_start(rules, state, 1)) or failed
	failed = _check(failed, "no nib after portal", Shell.push_needs_nib(rules, state) == false) or failed
	# Portals make intermediate biomes startable; Abyss needs Cinder cabinet quota.
	var ladder: Dictionary = Shell.fresh_state()
	_fill_pool(Shell, rules, ladder, "b1", 5)
	_fill_pool(Shell, rules, ladder, "b2", 5)
	Shell.open_portal(rules, ladder, "b1")
	Shell.open_portal(rules, ladder, "b2")
	failed = _check(failed, "portals: d2+d3 destinations", Shell.biome_unlocked(rules, ladder, 1) and Shell.biome_unlocked(rules, ladder, 2)) or failed
	failed = _check(failed, "portals: auto start d2+d3", Shell.can_start(rules, ladder, 1) and Shell.can_start(rules, ladder, 2)) or failed
	## Slice 3/4: grant_shortcut no longer opens start floors or recreates fields.
	var g2: Dictionary = Shell.grant_shortcut(rules, ladder, "b2")
	failed = _check(failed, "grant.retired", bool(g2.get("retired", false))) or failed
	failed = _check(failed, "grant.no_write", not ladder.has("shortcuts")) or failed
	failed = _check(failed, "grant: d2 still via portal", Shell.can_start(rules, ladder, 1)) or failed
	failed = _check(failed, "grant: d1 start preserved", Shell.can_start(rules, ladder, 0)) or failed
	failed = _check(failed, "grant: d3 already startable via portal", Shell.can_start(rules, ladder, 2) == true) or failed
	failed = _check(failed, "grant: shortcut_open matches", Shell.shortcut_open(rules, ladder, 1) == Shell.can_start(rules, ladder, 1)) or failed
	Shell.open_portal(rules, ladder, "b3")
	failed = _check(failed, "portal: d4 fresh start", Shell.can_start(rules, ladder, 3)) or failed
	failed = _check(failed, "portal: prior starts preserved", Shell.can_start(rules, ladder, 0) and Shell.can_start(rules, ladder, 1) and Shell.can_start(rules, ladder, 2)) or failed
	failed = _check(failed, "no d5 without cinder cabinet", Shell.can_start(rules, ladder, 4) == false) or failed
	_fill_pool(Shell, rules, ladder, "b4", 5)
	failed = _check(failed, "d5 startable after cinder quota", Shell.can_start(rules, ladder, 4) == true) or failed
	failed = _check(failed, "ladder out-of-range still false", Shell.can_start(rules, ladder, -3) == false and Shell.can_start(rules, ladder, 5) == false) or failed
	Shell.begin_run(ladder, 0, false, false)
	failed = _check(failed, "push after portals", Shell.can_push(rules, ladder)) or failed
	Shell.end_run(ladder)
	var under: Dictionary = Shell.fresh_state()
	Shell.bank(rules, under, ["u1", "u2"], {"u1": "b1", "u2": "b1"})
	Shell.begin_run(under, 0, false, false)
	failed = _check(failed, "nib under 5 lights", Shell.push_needs_nib(rules, under)) or failed
	failed = _check(failed, "push_block_key count", Shell.push_block_key(rules, under) == "nib.push_block.1") or failed
	failed = _check(failed, "cabinet_count is the ledger", Shell.cabinet_count(under, "b1") == 2) or failed
	var proj_n: int = Shell.project_cabinet_count(
		under, "b1", ["u1", "u3", "u4", "other"], {"u1": "b1", "u3": "b1", "u4": "b1", "other": "b2"}
	)
	failed = _check(failed, "project cabinet adds new pool uniques", proj_n == 4) or failed
	failed = _check(failed, "project skips other pools", proj_n == 4) or failed
	failed = _check(failed, "next biome id", Shell.next_biome_id(rules, state) == "b2") or failed
	failed = _check(failed, "next biome named", Shell.next_biome_name(rules, state) == "Crystal Cavern") or failed
	Shell.begin_run(state, 4, false, false)
	failed = _check(failed, "no next after b5", Shell.next_biome_id(rules, state) == "") or failed
	Shell.begin_run(state, 0, false, false)
	Shell.begin_run(under, 0, false, true)
	failed = _check(failed, "no nib in endless", Shell.push_needs_nib(rules, under) == false) or failed
	Shell.begin_run(state, 0, false, false)
	# An outing starts with 1 Reroll; map pieces add none.
	Shell.grant_delve_reroll(rules, state)
	failed = _check(failed, "outing starts with one reroll", int(state["run"]["rerolls"]) == 1) or failed
	Shell.grant_delve_reroll(rules, state)
	failed = _check(failed, "grant once", int(state["run"]["rerolls"]) == 1) or failed
	failed = _check(failed, "push", Shell.push_deeper(rules, state)) or failed
	failed = _check(failed, "carried the reroll", int(state["run"]["rerolls"]) == 1) or failed
	Shell.grant_delve_reroll(rules, state)
	failed = _check(failed, "going deeper adds none", int(state["run"]["rerolls"]) == 1) or failed
	Shell.add_reroll(state)
	failed = _check(failed, "soup adds one", int(state["run"]["rerolls"]) == 2) or failed
	failed = _check(failed, "spend one", Shell.spend_reroll(state) and int(state["run"]["rerolls"]) == 1) or failed
	failed = _check(failed, "spend last", Shell.spend_reroll(state) and int(state["run"]["rerolls"]) == 0) or failed
	failed = _check(failed, "cannot spend at zero", not Shell.spend_reroll(state) and int(state["run"]["rerolls"]) == 0) or failed
	Shell.begin_run(state, 1, true, false)
	failed = _check(failed, "mid_start clears rerolls", int(state["run"]["rerolls"]) == 0 and bool(state["run"]["shortcut"])) or failed
	Shell.end_run(state)
	failed = _check(failed, "home clears rerolls", int(state["run"]["rerolls"]) == 0 and not bool(state["run"]["active"])) or failed
	failed = _check(failed, "rules key rerolls_at_start", int(rules.get("rerolls_at_start", -1)) == 1) or failed
	failed = _check(failed, "map-piece reroll promise gone", not rules.has("rerolls_per_map_piece")) or failed
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var tiers: Array = Shell.starter_tiers(rules, rng)
	failed = _check(failed, "six offers", tiers.size() == 6) or failed
	failed = _check(failed, "mix 3 weak", _count(tiers, 1) == 3) or failed
	failed = _check(failed, "mix 2 tough", _count(tiers, 2) == 2) or failed
	failed = _check(failed, "mix 1 deadly", _count(tiers, 3) == 1) or failed
	var items: Array = [
		{"id": "w1", "tier": 1}, {"id": "w2", "tier": 1}, {"id": "w3", "tier": 1}, {"id": "w4", "tier": 1},
	]
	var kept: Array = Shell.take_pair(rng, items, 1, ["w1", "w2"])
	failed = _check(failed, "reroll skips discards", kept.size() == 2 and not kept.has("w1") and not kept.has("w2")) or failed
	var fallback: Array = Shell.take_pair(rng, [{"id": "only", "tier": 1}, {"id": "only", "tier": 1}], 1, ["only"])
	failed = _check(failed, "reroll cannot soft-lock", fallback.size() == 2) or failed
	var item_seen: Dictionary = Shell.empty_mill_seen()
	var item_rng := RandomNumberGenerator.new()
	item_rng.seed = 4
	var item_mill: Array = [
		{"id": "i1", "tier": 1}, {"id": "i2", "tier": 1}, {"id": "i3", "tier": 1}, {"id": "i4", "tier": 1},
	]
	var drawn_items: Array = []
	for _n_item in 4:
		var got_i: String = Shell.take_item_from_bag(item_rng, item_mill, item_seen, 1, [])
		failed = _check(failed, "item bag unique %s" % got_i, got_i != "" and not drawn_items.has(got_i)) or failed
		drawn_items.append(got_i)
	var fifth: String = Shell.take_item_from_bag(item_rng, item_mill, item_seen, 1, [])
	failed = _check(failed, "item bag resets after four", fifth != "" and drawn_items.has(fifth)) or failed
	var mons: Array = _roster(8, 8, 4, true)
	var deal: Dictionary = Shell.compose(rules, rng, mons, "b2")
	var ids: Array = deal["ids"]
	var telegraph: Array = deal["telegraph"]
	failed = _check(failed, "ten monsters", ids.size() == 10) or failed
	failed = _check(failed, "b2 two telegraphed", telegraph.size() == 2) or failed
	failed = _check(failed, "b2 weak", _count_ids(ids, mons, 1) == 5) or failed
	failed = _check(failed, "b2 tough", _count_ids(ids, mons, 2) == 3) or failed
	failed = _check(failed, "b2 deadly", _count_ids(ids, mons, 3) == 2) or failed
	for boss in telegraph:
		failed = _check(failed, "boss present %s" % boss, ids.has(boss)) or failed
	failed = _check(failed, "conflict respected", not (ids.has("d0") and ids.has("d1"))) or failed
	var roster: Array = _roster(8, 8, 10, true)
	var mill_seen: Dictionary = Shell.empty_mill_seen()
	var deal_rng := RandomNumberGenerator.new()
	deal_rng.seed = 11
	for biome_id in ["b1", "b2", "b3", "b4", "b5"]:
		var one: Dictionary = Shell.compose(rules, deal_rng, roster, str(biome_id), mill_seen)
		var one_ids: Array = one["ids"]
		var one_tel: Array = one["telegraph"]
		var want2: Vector3i = expect[str(biome_id)]
		failed = _check(failed, "%s deck 10" % biome_id, one_ids.size() == 10) or failed
		failed = _check(failed, "%s deck weak" % biome_id, _count_ids(one_ids, roster, 1) == want2.x) or failed
		failed = _check(failed, "%s deck tough" % biome_id, _count_ids(one_ids, roster, 2) == want2.y) or failed
		failed = _check(failed, "%s deck deadly" % biome_id, _count_ids(one_ids, roster, 3) == want2.z) or failed
		failed = _check(failed, "%s telegraph" % biome_id, one_tel.size() == want2.z) or failed
		for tel_id in one_tel:
			failed = _check(failed, "deadly dealt %s" % tel_id, one_ids.has(str(tel_id))) or failed
	## 8 Weak in the mill. b1 takes 6; b2's first leftover 2 must be the two b1 did not seat.
	var mill_seen2: Dictionary = Shell.empty_mill_seen()
	var bag_rng := RandomNumberGenerator.new()
	bag_rng.seed = 11
	var b1_deal: Dictionary = Shell.compose(rules, bag_rng, roster, "b1", mill_seen2)
	var b1_weak := {}
	for wid2 in b1_deal["ids"]:
		if _count_ids([str(wid2)], roster, 1) == 1:
			b1_weak[str(wid2)] = true
	var leftover_weak: Array = []
	for n in 8:
		var wid3 := "w%d" % n
		if not b1_weak.has(wid3):
			leftover_weak.append(wid3)
	failed = _check(failed, "b1 spends six unique weak", b1_weak.size() == 6) or failed
	var b2_deal: Dictionary = Shell.compose(rules, bag_rng, roster, "b2", mill_seen2)
	var b2_weak: Array = []
	for wid4 in b2_deal["ids"]:
		if _count_ids([str(wid4)], roster, 1) == 1:
			b2_weak.append(str(wid4))
	failed = _check(failed, "b2 still six-or-five weak mix", b2_weak.size() == 5) or failed
	failed = _check(failed, "b2 leftover weak sit first", leftover_weak.size() == 2 and b2_weak.has(leftover_weak[0]) and b2_weak.has(leftover_weak[1])) or failed
	var replay: Dictionary = Shell.compose(rules, deal_rng, roster, "b1", mill_seen)
	var replay_ids: Array = replay["ids"]
	failed = _check(failed, "replay still fills 10", replay_ids.size() == 10) or failed
	failed = _check(failed, "replay still seats mix deadly", _count_ids(replay_ids, roster, 3) == 1) or failed
	var short_roster: Array = _roster(8, 8, 2, false)
	var short_seen: Dictionary = Shell.empty_mill_seen()
	var short_rng := RandomNumberGenerator.new()
	short_rng.seed = 3
	var first: Dictionary = Shell.compose(rules, short_rng, short_roster, "b1", short_seen)
	var second: Dictionary = Shell.compose(rules, short_rng, short_roster, "b2", short_seen)
	var first_deadly := ""
	for fid in first["telegraph"]:
		first_deadly = str(fid)
	failed = _check(failed, "short b1 one deadly", _count_ids(first["ids"], short_roster, 3) == 1 and first["ids"].size() == 10) or failed
	failed = _check(failed, "short b2 keeps deadly mix", _count_ids(second["ids"], short_roster, 3) == 2 and second["ids"].size() == 10) or failed
	var other_deadly := ""
	for n_d in 2:
		var did := "d%d" % n_d
		if did != first_deadly:
			other_deadly = did
	failed = _check(failed, "short b2 spends leftover deadly", other_deadly != "" and second["ids"].has(other_deadly)) or failed
	var memory: Dictionary = Shell.fresh_state()
	Shell.begin_run(memory, 0, false, false)
	var memory_rng := RandomNumberGenerator.new()
	memory_rng.seed = 5
	Shell.compose(rules, memory_rng, roster, "b5", Shell.mill_seen_monsters_of(memory))
	failed = _check(failed, "run remembers deadly", (Shell.mill_seen_monsters_of(memory).get("3", []) as Array).size() == 3) or failed
	Shell.begin_run(memory, 0, false, false)
	failed = _check(failed, "new run forgets mill bags", (Shell.mill_seen_monsters_of(memory).get("3", []) as Array).is_empty()) or failed
	Shell.end_run(memory)
	failed = _check(failed, "home stays empty mill bags", (Shell.mill_seen_monsters_of(memory).get("3", []) as Array).is_empty()) or failed
	var full: Dictionary = Shell.fresh_state()
	for bi in Shell.biomes_of(rules):
		var pool := str((bi as Dictionary).get("id", ""))
		for k in 5:
			Shell.bank(rules, full, ["%s_%s" % [pool, k]], {"%s_%s" % [pool, k]: pool})
	## Package D: bank alone never wins / unlocks Endless.
	failed = _check(failed, "bank alone no win", not bool(full.get("won", false)) and not bool(full.get("endless_unlocked", false))) or failed
	for pool_open in ["b1", "b2", "b3", "b4", "b5"]:
		Shell.open_portal(rules, full, pool_open)
	failed = _check(failed, "b5 lever unlocks endless", bool(full.get("endless_unlocked", false))) or failed
	var bank_again: Dictionary = Shell.bank(rules, full, ["extra"], {"extra": "b1"})
	failed = _check(failed, "bank never shows drawer", bool(bank_again.get("show_drawer", true)) == false) or failed
	## S8 / R5: Endless Push chains and deepest record updates.
	Shell.begin_run(full, 0, false, true)
	failed = _check(failed, "endless can push", Shell.can_push(rules, full)) or failed
	failed = _check(failed, "endless best starts at 1", int(full.get("endless_best", 0)) >= 1) or failed
	failed = _check(failed, "endless push", Shell.push_deeper(rules, full)) or failed
	failed = _check(failed, "endless still pushable", Shell.can_push(rules, full)) or failed
	failed = _check(failed, "endless best grew", int(full.get("endless_best", 0)) >= 2) or failed
	Shell.begin_run(full, 0, false, true)
	failed = _check(failed, "endless first visual verdant", Shell.current_biome_id(rules, full) == "b1") or failed
	failed = _check(failed, "endless first mix verdant", int(Shell.mix_for_state(rules, full).get("deadly", 0)) == 1) or failed
	failed = _check(failed, "endless mill all pools from floor 1", Shell.mill_pool_open(rules, full, "b1") and Shell.mill_pool_open(rules, full, "b5")) or failed
	for _step in 4:
		failed = _check(failed, "endless climb %s" % _step, Shell.push_deeper(rules, full)) or failed
	failed = _check(failed, "endless fifth visual abyss", Shell.current_biome_id(rules, full) == "b5") or failed
	failed = _check(failed, "endless fifth mix three bosses", int(Shell.mix_for_state(rules, full).get("deadly", 0)) == 3) or failed
	var wrap_seen: Dictionary = Shell.mill_seen_monsters_of(full)
	wrap_seen["3"] = ["keep_me"]
	failed = _check(failed, "endless wrap push", Shell.push_deeper(rules, full)) or failed
	failed = _check(failed, "endless sixth visual verdant", Shell.current_biome_id(rules, full) == "b1") or failed
	failed = _check(failed, "endless sixth mix abyss", int(Shell.mix_for_state(rules, full).get("deadly", 0)) == 3) or failed
	failed = _check(failed, "endless loop keeps mill bags", (Shell.mill_seen_monsters_of(full).get("3", []) as Array).has("keep_me")) or failed
	failed = _check(failed, "endless loop mill all pools", Shell.mill_pool_open(rules, full, "b5")) or failed
	Shell.note_endless_depth(full, 6)
	failed = _check(failed, "endless depth includes death floor", int(full.get("endless_best", 0)) >= 6) or failed
	Shell.end_run(full)
	failed = _check(failed, "endless best kept at home", int(full.get("endless_best", 0)) >= 6) or failed
	## Map pieces no longer add rerolls: every outing starts with the same one.
	var piece_state: Dictionary = Shell.fresh_state()
	piece_state["map_pieces"] = ["b2", "b3"]
	Shell.begin_run(piece_state, 0, false, false)
	Shell.grant_delve_reroll(rules, piece_state)
	failed = _check(failed, "map pieces add no rerolls", int(piece_state["run"]["rerolls"]) == 1) or failed
	var hooks: Array = Shell.roll_mudroom_hooks(rules, rng, [
		{"id": "a", "tier": 1}, {"id": "b", "tier": 1}, {"id": "c", "tier": 1}, {"id": "d", "tier": 1},
		{"id": "e", "tier": 2}, {"id": "f", "tier": 2}, {"id": "g", "tier": 2},
		{"id": "h", "tier": 3}, {"id": "i", "tier": 3},
	])
	failed = _check(failed, "mudroom hooks match mix", hooks.size() == 6) or failed
	## Older campaign_save.json (no map_pieces / mudroom_loadout / …) must load.
	var shell_old = Shell.new()
	var old_disk := {
		"banked": {"goblin": "b1", "boot": "b1"},
		"drawer_seen": true,
		"endless_unlocked": false,
		"run": {"active": false},
		"seen_deadly": ["dragon"],
		"won": false,
	}
	shell_old._copy_state(old_disk)
	Shell.normalize(shell_old.state)
	failed = _check(failed, "old save keeps banked", (shell_old.state["banked"] as Dictionary).has("goblin")) or failed
	failed = _check(failed, "old save keeps seen_deadly", (shell_old.state["seen_deadly"] as Array).has("dragon")) or failed
	failed = _check(failed, "old save map_pieces default", (shell_old.state["map_pieces"] as Array).is_empty()) or failed
	failed = _check(failed, "old save mudroom_loadout default", (shell_old.state["mudroom_loadout"] as Array).is_empty()) or failed
	failed = _check(failed, "old save pencil_fresh default", (shell_old.state["pencil_fresh"] as Array).is_empty()) or failed
	failed = _check(failed, "old save endless_best default", int(shell_old.state.get("endless_best", -1)) == 0) or failed
	failed = _check(failed, "old save drawer_seen", bool(shell_old.state.get("drawer_seen", false))) or failed
	## Present keys still copy through.
	var shell_new = Shell.new()
	var new_disk := {
		"banked": {"net": "b1"},
		"seen_deadly": ["hydra"],
		"map_pieces": ["b2", "b3"],
		"mudroom_loadout": ["smoke_bomb", "boot"],
		"pencil_fresh": ["b2"],
		"endless_unlocked": true,
		"endless_best": 4,
		"won": true,
		"drawer_seen": true,
		"run": {"active": false, "biome_index": 2},
	}
	shell_new._copy_state(new_disk)
	Shell.normalize(shell_new.state)
	failed = _check(failed, "new save copies map_pieces", (shell_new.state["map_pieces"] as Array) == ["b2", "b3"]) or failed
	## Package A sanitize keeps only a owned Tithe Lantern on the pegboard.
	failed = _check(failed, "new save copies mudroom_loadout", (shell_new.state["mudroom_loadout"] as Array).is_empty()) or failed
	failed = _check(failed, "new save copies pencil_fresh", (shell_new.state["pencil_fresh"] as Array).has("b2")) or failed
	failed = _check(failed, "new save copies endless_best", int(shell_new.state.get("endless_best", 0)) == 4) or failed
	failed = _check(failed, "new save copies banked", (shell_new.state["banked"] as Dictionary).has("net")) or failed
	failed = _check(failed, "new save copies run biome", int((shell_new.state["run"] as Dictionary).get("biome_index", -1)) == 2) or failed
	failed = _check(failed, "old save next_run default", typeof(shell_old.state.get("next_run", null)) == TYPE_DICTIONARY and (shell_old.state["next_run"] as Dictionary).is_empty()) or failed
	## Living map: seed_next_run fills mix counts; rank bags stay empty until consume.
	var seed_state: Dictionary = Shell.fresh_state()
	var seen_before: Array = (seed_state["seen_deadly"] as Array).duplicate()
	var seed_roster: Array = _roster(8, 8, 12, false)
	Shell.seed_next_run(rules, seed_state, seed_roster, 99)
	var next_run: Dictionary = seed_state.get("next_run", {})
	var deals: Dictionary = next_run.get("deals", {})
	failed = _check(failed, "seed stores seed", int(next_run.get("seed", 0)) == 99) or failed
	failed = _check(failed, "seed leaves seen_deadly", (seed_state["seen_deadly"] as Array) == seen_before) or failed
	failed = _check(failed, "seed leaves run mill bags empty", (Shell.mill_seen_monsters_of(seed_state).get("3", []) as Array).is_empty()) or failed
	var expect_deadly := {"b1": 1, "b2": 2, "b3": 2, "b4": 2, "b5": 3}
	for biome_id2 in ["b1", "b2", "b3", "b4", "b5"]:
		var one_deal: Dictionary = deals.get(biome_id2, {})
		var one_tel2: Array = one_deal.get("telegraph", [])
		var want_n: int = int(expect_deadly[biome_id2])
		failed = _check(failed, "seed %s deadly count" % biome_id2, one_tel2.size() == want_n) or failed
		failed = _check(failed, "seed %s deck 10" % biome_id2, (one_deal.get("ids", []) as Array).size() == 10) or failed
	## Map plan shares one rank bag across b1..b5: 10 Deadly slots < 12 Deadlies, so
	## no Boss telegraph repeats between biomes.
	var plan_bosses := {}
	var plan_boss_repeat := false
	for biome_pb in ["b1", "b2", "b3", "b4", "b5"]:
		for raw_pb in (deals.get(biome_pb, {}) as Dictionary).get("telegraph", []):
			if plan_bosses.has(str(raw_pb)):
				plan_boss_repeat = true
			plan_bosses[str(raw_pb)] = true
	failed = _check(failed, "seed plan never repeats a boss across biomes", not plan_boss_repeat and plan_bosses.size() == 10) or failed
	## Same uniqueness holds across many seeds while unused bosses remain.
	var multi_seed_repeat := false
	for seed_n in range(1, 41):
		var multi_state: Dictionary = Shell.fresh_state()
		Shell.seed_next_run(rules, multi_state, seed_roster, seed_n)
		var multi_deals: Dictionary = (multi_state.get("next_run", {}) as Dictionary).get("deals", {})
		var multi_bosses := {}
		for biome_ms in ["b1", "b2", "b3", "b4", "b5"]:
			for raw_ms in (multi_deals.get(biome_ms, {}) as Dictionary).get("telegraph", []):
				var mid := str(raw_ms)
				if multi_bosses.has(mid):
					multi_seed_repeat = true
					break
				multi_bosses[mid] = true
			if multi_seed_repeat:
				break
		if multi_seed_repeat:
			break
	failed = _check(failed, "seed plan never repeats a boss across biomes for many seeds", not multi_seed_repeat) or failed
	## Big roster (no rank bag empties over 5 biomes): every seeded id is unique.
	var wide_state: Dictionary = Shell.fresh_state()
	var wide_roster: Array = _roster(30, 30, 12, false)
	Shell.seed_next_run(rules, wide_state, wide_roster, 77)
	var wide_deals: Dictionary = (wide_state.get("next_run", {}) as Dictionary).get("deals", {})
	var wide_seen := {}
	var wide_repeat := false
	var wide_total := 0
	for biome_w in ["b1", "b2", "b3", "b4", "b5"]:
		for raw_w in (wide_deals.get(biome_w, {}) as Dictionary).get("ids", []):
			wide_total += 1
			if wide_seen.has(str(raw_w)):
				wide_repeat = true
			wide_seen[str(raw_w)] = true
	failed = _check(failed, "seed plan never repeats any monster while bags last", not wide_repeat and wide_total == 50) or failed
	## Mid-run reseed: plan skips Bosses already in the live bag, and never spends it.
	var mid_state: Dictionary = Shell.fresh_state()
	Shell.begin_run(mid_state, 0, false, false)
	var mid_bosses: Array = ["d0", "d1"]
	(mid_state["run"] as Dictionary)["mill_seen_monsters"] = {"1": [], "2": [], "3": mid_bosses.duplicate()}
	Shell.seed_next_run(rules, mid_state, seed_roster, 55)
	var mid_deals: Dictionary = (mid_state.get("next_run", {}) as Dictionary).get("deals", {})
	var mid_hit := false
	for biome_m in ["b1", "b2", "b3", "b4", "b5"]:
		for raw_m in (mid_deals.get(biome_m, {}) as Dictionary).get("telegraph", []):
			if mid_bosses.has(str(raw_m)):
				mid_hit = true
	failed = _check(failed, "mid-run plan skips bosses already dealt", not mid_hit) or failed
	failed = _check(failed, "mid-run plan leaves the live bag alone", (Shell.mill_seen_monsters_of(mid_state).get("3", []) as Array) == mid_bosses and (Shell.mill_seen_monsters_of(mid_state).get("1", []) as Array).is_empty()) or failed
	## Consume spends rank bags in outing order; repeats wait until that rank is empty.
	var consume_rng := RandomNumberGenerator.new()
	consume_rng.seed = 123
	Shell.begin_run(seed_state, 0, false, false)
	failed = _check(failed, "begin_run clears mill bags", (Shell.mill_seen_monsters_of(seed_state).get("3", []) as Array).is_empty()) or failed
	var consumed_weak := {}
	var weak_repeat_before_empty := false
	var weak_total := 8
	for biome_id3 in ["b1", "b2", "b3", "b4", "b5"]:
		var got: Dictionary = Shell.consume_next_run_deal(rules, seed_state, seed_roster, str(biome_id3), consume_rng)
		failed = _check(failed, "consume %s deck 10" % biome_id3, (got.get("ids", []) as Array).size() == 10) or failed
		failed = _check(failed, "consume %s telegraph size" % biome_id3, (got.get("telegraph", []) as Array).size() == int(expect_deadly[biome_id3])) or failed
		for tid3 in got.get("ids", []):
			if _count_ids([str(tid3)], seed_roster, 1) != 1:
				continue
			var wid := str(tid3)
			if consumed_weak.has(wid) and consumed_weak.size() < weak_total:
				weak_repeat_before_empty = true
			consumed_weak[wid] = true
	failed = _check(failed, "consume does not repeat weak before the bag empties", not weak_repeat_before_empty) or failed
	failed = _check(failed, "consume marks mill seen", not (Shell.mill_seen_monsters_of(seed_state).get("1", []) as Array).is_empty()) or failed
	var pooled: Array = []
	for n in 8:
		pooled.append({"id": "b1w%d" % n, "tier": 1, "pool": "b1", "contra": []})
		pooled.append({"id": "b2w%d" % n, "tier": 1, "pool": "b2", "contra": []})
	for n2 in 5:
		pooled.append({"id": "b1t%d" % n2, "tier": 2, "pool": "b1", "contra": []})
		pooled.append({"id": "b2t%d" % n2, "tier": 2, "pool": "b2", "contra": []})
	for n3 in 3:
		pooled.append({"id": "b1d%d" % n3, "tier": 3, "pool": "b1", "contra": []})
		pooled.append({"id": "b2d%d" % n3, "tier": 3, "pool": "b2", "contra": []})
	var locked_state: Dictionary = Shell.fresh_state()
	Shell.seed_next_run(rules, locked_state, pooled, 21)
	var b1_ids: Array = ((locked_state.get("next_run", {}) as Dictionary).get("deals", {}) as Dictionary).get("b1", {}).get("ids", [])
	var leaked := false
	for raw_b1 in b1_ids:
		if str(raw_b1).begins_with("b2"):
			leaked = true
			break
	failed = _check(failed, "verdant stays pool 1 until portal opens", b1_ids.size() == 10 and not leaked) or failed
	var endless_mill: Dictionary = Shell.fresh_state()
	Shell.begin_run(endless_mill, 0, false, true)
	Shell.seed_next_run(rules, endless_mill, pooled, 22)
	var endless_b1: Array = ((endless_mill.get("next_run", {}) as Dictionary).get("deals", {}) as Dictionary).get("b1", {}).get("ids", [])
	var endless_has_b2 := false
	for raw_eb1 in endless_b1:
		if str(raw_eb1).begins_with("b2"):
			endless_has_b2 = true
			break
	failed = _check(failed, "endless verdant mill mixes later pools", endless_b1.size() == 10 and endless_has_b2) or failed
	var endless_slice: Array = Shell.rows_for_biome(rules, endless_mill, pooled, "b1")
	failed = _check(failed, "endless floor 1 mill includes crystal rows", endless_slice.size() == pooled.size()) or failed
	var item_entries: Array = []
	for biome_id4 in ["b1", "b2", "b3", "b4", "b5"]:
		for k in 5:
			item_entries.append({"id": "%s_i%d" % [biome_id4, k], "pool": biome_id4})
	var open_state: Dictionary = Shell.fresh_state()
	Shell.debug_unlock_all_pools(rules, open_state, item_entries)
	failed = _check(failed, "fill every cabinet completes", Shell.cabinets_complete(rules, open_state)) or failed
	failed = _check(failed, "fill every cabinet inks later stamps", (open_state["map_pieces"] as Array).has("b5")) or failed
	failed = _check(failed, "fill every cabinet skips win drawer", bool(open_state.get("drawer_seen", false))) or failed
	failed = _check(failed, "fill marks board ceremonies seen", (open_state["board_complete_seen"] as Array).has("b1") and (open_state["board_complete_seen"] as Array).has("b5")) or failed
	failed = _check(failed, "fill clears pencil flash", (open_state["pencil_fresh"] as Array).is_empty()) or failed
	failed = _check(failed, "fill unlocks endless", bool(open_state.get("endless_unlocked", false))) or failed
	failed = _check(failed, "fill marks final dungeon cleared", bool(open_state.get("final_dungeon_cleared", false))) or failed
	var locked_slice: Array = Shell.rows_for_biome(rules, locked_state, pooled, "b1")
	var open_slice: Array = Shell.rows_for_biome(rules, open_state, pooled, "b1")
	failed = _check(failed, "locked verdant slice is pool 1", locked_slice.size() == 16) or failed
	failed = _check(failed, "opened portals mix every pool into verdant", open_slice.size() == pooled.size()) or failed
	## Half-open: b2 portal only → b1+b2 monsters mix into verdant, not b3.
	var half: Dictionary = Shell.fresh_state()
	half["map_pieces"] = ["b2"]
	Shell.normalize_with_rules(rules, half)
	var half_slice: Array = Shell.rows_for_biome(rules, half, pooled, "b1")
	var half_ids: Array = []
	for raw_h in half_slice:
		half_ids.append(str(raw_h.get("id", "")))
	var has_b2 := false
	for hid in half_ids:
		if str(hid).begins_with("b2"):
			has_b2 = true
	failed = _check(failed, "half-open includes b2 monsters", has_b2) or failed
	failed = _check(failed, "half-open size 32", half_slice.size() == pooled.size()) or failed
	if failed:
		print("CAMPAIGN_SHELL_FAIL")
		quit(1)
		return
	print("CAMPAIGN_SHELL_OK")
	quit(0)


func _fill_pool(Shell, rules: Dictionary, state: Dictionary, pool: String, n: int) -> void:
	var ids: Array = []
	var pools: Dictionary = {}
	for i in n:
		var id := "%s_fill_%s" % [pool, i]
		ids.append(id)
		pools[id] = pool
	Shell.bank(rules, state, ids, pools)


func _roster(weak_n: int, tough_n: int, deadly_n: int, contra: bool) -> Array:
	var mons: Array = []
	for n in weak_n:
		mons.append({"id": "w%d" % n, "tier": 1, "contra": []})
	for n2 in tough_n:
		mons.append({"id": "t%d" % n2, "tier": 2, "contra": []})
	for n3 in deadly_n:
		var contra_ids: Array = ["d1"] if contra and n3 == 0 else []
		mons.append({"id": "d%d" % n3, "tier": 3, "contra": contra_ids})
	return mons


func _count_ids(ids: Array, monsters: Array, tier: int) -> int:
	var n := 0
	for raw_id in ids:
		var id := str(raw_id)
		for raw in monsters:
			var m: Dictionary = raw
			if str(m.get("id", "")) == id and int(m.get("tier", 0)) == tier:
				n += 1
				break
	return n


func _count(arr: Array, want: int) -> int:
	var n := 0
	for v in arr:
		if int(v) == want:
			n += 1
	return n


func _check(failed: bool, label: String, ok: bool) -> bool:
	if ok:
		return failed
	push_error(label)
	return true
