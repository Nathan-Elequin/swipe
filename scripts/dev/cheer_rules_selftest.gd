extends SceneTree
## Cheers: every cheer's trigger, the ranks, the off switch, the counters, and that every
## cheer has its banner line. Pure rules, no scene.
## Run: godot --headless --path . --script res://scripts/dev/cheer_rules_selftest.gd
## Expect CHEER_RULES_OK.

const C := preload("res://scripts/cheer_rules.gd")
const Record := preload("res://scripts/run_record.gd")
const COPY := preload("res://scripts/player_copy.gd")

var failed := false
## Every id a trigger below produced; each cheer must show up at least once.
var seen := {}


func _init() -> void:
	C.set_off([])
	_kills()
	_others()
	_clears()
	_tally()
	_ranks_and_switch()
	_words()
	for id in C.all_ids():
		_check("cheer %s has a tested trigger" % id, seen.has(id))
	print("CHEER_RULES_FAIL" if failed else "CHEER_RULES_OK")
	quit(1 if failed else 0)


func _kill(f: Dictionary) -> Array:
	var base := {"cause": "item", "rank": 1, "card_id": "goblin", "hp_before": -1, "dmg": -1, "player_hp": 5, "player_poison": 0, "fight_uses": 1, "uses_on_it": 1}
	base.merge(f, true)
	var out: Array = C.kill_cheers(base)
	for id in out:
		seen[id] = true
	return out


func _kills() -> void:
	_check("a plain kill earns nothing", _kill({}).is_empty())
	_check("exact kill", _kill({"hp_before": 5, "dmg": 5}).has("exact"))
	_check("overkill", _kill({"hp_before": 2, "dmg": 7}).has("overkill"))
	_check("exact on a Boss", _kill({"rank": 3, "hp_before": 9, "dmg": 9}).has("boss_exact"))
	_check("exact on an Elite is not a Boss exact", not _kill({"rank": 2, "hp_before": 9, "dmg": 9}).has("boss_exact"))
	_check("way too much at 10 over", _kill({"hp_before": 2, "dmg": 12}).has("way_too_much") and not _kill({"hp_before": 2, "dmg": 11}).has("way_too_much"))
	_check("combo on the third item", _kill({"fight_uses": 3}).has("combo") and not _kill({"fight_uses": 2}).has("combo"))
	_check("big combo on the fourth and later", _kill({"fight_uses": 4}).has("big_combo") and _kill({"fight_uses": 6}).has("big_combo") and not _kill({"fight_uses": 4}).has("combo"))
	_check("combo needs your item", not _kill({"cause": "other", "fight_uses": 3}).has("combo"))
	_check("friendly fire", _kill({"cause": "monster"}) == ["friendly_fire"])
	_check("friendly fire keeps the hit's own cheer", _kill({"cause": "monster", "hp_before": 5, "dmg": 5}).has("exact"))
	_check("friendly fire is never your whisker", not _kill({"cause": "monster", "player_hp": 1}).has("whisker"))
	_check("slow and steady", _kill({"cause": "poison", "ever_hit": false}).has("slow_steady"))
	_check("not slow and steady if you hit it", not _kill({"cause": "poison", "ever_hit": true}).has("slow_steady"))
	_check("one hit on a Boss", _kill({"rank": 3, "uses_on_it": 1}).has("one_hit"))
	_check("not one hit after two items", not _kill({"rank": 3, "uses_on_it": 2}).has("one_hit"))
	_check("one hit is for Bosses", not _kill({"rank": 2, "uses_on_it": 1}).has("one_hit"))
	_check("fresh from the pot", _kill({"from_soup": true}).has("fresh_pot") and not _kill({"from_soup": true, "cause": "poison"}).has("fresh_pot"))
	_check("last one counted", _kill({"last_item": true}).has("last_item"))
	_check("by a whisker", _kill({"player_hp": 1}).has("whisker") and not _kill({"player_hp": 2}).has("whisker"))
	_check("Boss down on one heart", _kill({"player_hp": 1, "rank": 3}).has("boss_whisker") and not _kill({"player_hp": 1, "rank": 2}).has("boss_whisker"))
	_check("running on poison", _kill({"player_hp": 1, "player_poison": 2}).has("poison_whisker") and not _kill({"player_hp": 2, "player_poison": 2}).has("poison_whisker"))
	_check("straight to the point", _kill({"rank": 3, "first_spin": true}).has("straight_point") and not _kill({"rank": 3}).has("straight_point"))
	_check("straight to the point counts a full block", _kill({"rank": 3, "first_spin": true, "cause": "block"}).has("straight_point"))
	_check("watered down", _kill({"rank": 2, "watered": true}).has("watered_down") and not _kill({"rank": 1, "watered": true}).has("watered_down"))
	_check("Dragon with no Block item", _kill({"card_id": "dragon", "rank": 3, "block_items": 0}).has("no_shield") and not _kill({"card_id": "dragon", "rank": 3, "block_items": 1}).has("no_shield"))
	_check("not so fast: Scaredcrow", _kill({"card_id": "scaredcrow"}).has("not_so_fast"))
	_check("not so fast: Commander after his Flee", _kill({"card_id": "commander", "fled_once": true}).has("not_so_fast") and not _kill({"card_id": "commander"}).has("not_so_fast"))


func _note(out: Array) -> Array:
	for id in out:
		seen[id] = true
	return out


func _others() -> void:
	_check("two for one", _note(C.use_end_cheers(2)) == ["two_for_one"])
	_check("clean sweep", _note(C.use_end_cheers(3)) == ["clean_sweep"] and C.use_end_cheers(5) == ["clean_sweep"])
	_check("one kill is no sweep", C.use_end_cheers(1).is_empty() and C.use_end_cheers(0).is_empty())
	_check("old faithful on the third use only", _note(C.use_cheers(3)) == ["old_faithful"] and C.use_cheers(2).is_empty() and C.use_cheers(4).is_empty())
	## Boss blocked keeps its own rule (whole swing, last hit) in moment_rules.gd.
	if C.MOMENT.boss_blocked(3, 6, 0, false, 8) and not C.MOMENT.boss_blocked(2, 6, 0, false, 8):
		seen["boss_blocked"] = true
	_check("wall", _note(C.swing_cheers(8, 0, false, 10, 2)).has("wall"))
	_check("no wall under 8", not C.swing_cheers(7, 0, false, 10, 3).has("wall"))
	_check("perfect block", _note(C.swing_cheers(5, 0, false, 5, 0)) == ["perfect_block"])
	_check("a block that leaks is nothing", C.swing_cheers(9, 2, false, 7, 0).is_empty())
	_check("a block through pierce is nothing", C.swing_cheers(9, 0, true, 9, 9).is_empty())
	_check("a perfect wall is both", C.swing_cheers(8, 0, false, 8, 0).size() == 2)
	_check("still standing", _note(C.hp_lost_cheers(1)) == ["still_standing"] and C.hp_lost_cheers(2).is_empty() and C.hp_lost_cheers(0).is_empty())
	_check("back from the brink", _note(C.heal_cheers(6, 6, 1)) == ["brink"] and C.heal_cheers(5, 6, 1).is_empty() and C.heal_cheers(6, 6, 2).is_empty())
	_check("close one", _note(C.move_cheers(0, 5, 3, 1, false)) == ["close_one"])
	_check("not close when Block would hold", C.move_cheers(0, 3, 3, 1, false).is_empty())
	_check("close one against pierce ignores Block", C.move_cheers(0, 3, 3, 5, true) == ["close_one"])
	_check("not your last Move, not close", C.move_cheers(1, 9, 3, 0, false).is_empty())
	_check("again on the third landing", _note(C.spin_cheers(3)) == ["again"] and C.spin_cheers(2).is_empty() and C.spin_cheers(4).is_empty())
	_check("full pockets", _note(C.home_cheers(10, 0, false)) == ["full_pockets"] and C.home_cheers(9, 0, false).is_empty())
	_check("haul", _note(C.home_cheers(3, 3, false)) == ["haul"] and C.home_cheers(3, 2, false).is_empty())
	_check("shiny", _note(C.home_cheers(1, 1, true)) == ["shiny"])


func _clear(f: Dictionary) -> Array:
	var base := {"hp": 4, "moves_spent": 1, "moves_left": 2, "full_moves": 4, "hp_lost": 2, "blocked": true, "bosses": 1, "streak": 1, "dungeons": 1, "final_area": false, "lantern_areas": 0, "undos": 1}
	base.merge(f, true)
	return _note(C.clear_cheers(base))


func _clears() -> void:
	_check("a plain clear earns nothing", _clear({}).is_empty())
	_check("last heart", _clear({"hp": 1}).has("last_heart"))
	_check("didn't budge", _clear({"moves_spent": 0}).has("didnt_budge") and not _clear({"moves_spent": 0, "moves_left": 0}).has("didnt_budge"))
	_check("didn't need them", _clear({"moves_spent": 0, "moves_left": 4}).has("didnt_need") and not _clear({"moves_spent": 0, "moves_left": 3}).has("didnt_need"))
	_check("ran on fumes", _clear({"moves_left": 0}).has("fumes") and not _clear({"moves_left": 0, "moves_spent": 0}).has("fumes"))
	_check("untouched", _clear({"hp_lost": 0}).has("untouched") and not _clear({"hp_lost": 0}).has("nothing_touched"))
	_check("nothing touched you", _clear({"hp_lost": 0, "blocked": false}).has("nothing_touched"))
	_check("boss parade", _clear({"bosses": 3}).has("boss_parade") and not _clear({"bosses": 2}).has("boss_parade"))
	_check("tough as boots", _clear({"streak": 2}).has("tough_boots"))
	_check("you did it", _clear({"final_area": true}).has("abyss_clear") and not _clear({"final_area": true}).has("all_the_way"))
	_check("all the way down", _clear({"final_area": true, "dungeons": 5}).has("all_the_way") and not _clear({"dungeons": 5}).has("all_the_way"))
	_check("steady hands on the third area", _clear({"lantern_areas": 3}).has("steady_hands") and not _clear({"lantern_areas": 2}).has("steady_hands") and not _clear({"lantern_areas": 4}).has("steady_hands"))
	_check("no take-backs", _clear({"undos": 0}).has("no_takebacks"))


func _tally() -> void:
	var t = C.Tally.new()
	t.begin_outing()
	## Spins and landings.
	t.begin_fight()
	_check("first landing", t.land(7) == 1 and t.first_spin(7))
	t.begin_fight()
	_check("second landing on the same one", t.land(7) == 2 and not t.first_spin(7))
	t.begin_fight()
	_check("third landing", t.land(7) == 3)
	t.begin_fight()
	_check("a different one starts again", t.land(8) == 1 and t.first_spin(8))
	## Uses, hits and kills.
	t.note_soup_item(42)
	_check("a use is counted", t.note_use(41, 3) == 1 and t.fight_uses == 1 and not t.use_last and not t.use_soup)
	_check("the same use logged twice counts once", t.note_use(41, 3) == 0 and t.fight_uses == 1)
	t.note_hit(8)
	t.note_item_kill(9)
	t.note_item_kill(10)
	_check("two fell to that use", t.close_use() == 2)
	_check("the hit is remembered", t.ever_hit(8) and t.uses_on(8) == 1 and not t.ever_hit(11))
	_check("a soup item, the last in hand", t.note_use(42, 1) == 1 and t.use_last and t.use_soup and t.fight_uses == 2)
	t.note_hit(8)
	t.close_use()
	_check("a second item hit it", t.uses_on(8) == 2)
	t.note_use(41, 2)
	t.close_use()
	_check("a Keep item's second use this fight", t.item_uses[41] == 2)
	_check("its third", t.note_use(41, 2) == 3)
	t.close_use()
	t.begin_fight()
	_check("a new fight starts the uses again", t.fight_uses == 0 and t.note_use(41, 2) == 1)
	t.close_use()
	_check("a kill with no use open is not an item kill", t.close_use() == 0)
	## Brink.
	t.note_hp(3)
	_check("no brink above 1 HP", not t.take_brink())
	t.note_hp(1)
	_check("brink once", t.take_brink() and not t.take_brink())
	t.begin_dungeon()
	_check("a new dungeon forgets the low point", t.low_hp == 99 and not t.take_brink())
	## The run.
	var f: Dictionary = t.clear(true, false)
	_check("first clear", int(f["streak"]) == 1 and int(f["lantern_areas"]) == 1 and not bool(f["final_area"]))
	f = t.clear(true, false)
	_check("second clear, no healing between", int(f["streak"]) == 2 and int(f["lantern_areas"]) == 2)
	t.note_rest_heal()
	f = t.clear(false, true)
	_check("healing breaks the streak, a lost Lantern the count", int(f["streak"]) == 1 and int(f["lantern_areas"]) == 0 and bool(f["final_area"]))
	f = t.clear(false, true)
	_check("the last area cheers once an outing", not bool(f["final_area"]))
	t.note_watered("orc")
	_check("watered remembered", t.watered.has("orc"))
	t.begin_outing()
	_check("a new outing forgets it all", t.watered.is_empty() and t.streak == 0 and t.soup_uids.is_empty() and not t.final_done)


func _ranks_and_switch() -> void:
	var ranks := {}
	for id in C.all_ids():
		var r: int = C.rank(id)
		_check("%s has a rank" % id, r > 0)
		_check("%s rank is its own" % id, not ranks.has(r))
		ranks[r] = id
		_check("%s shows at a known moment" % id, [C.FIGHT, C.DUNGEON, C.HOME].has(C.scope(id)))
	_check("the four old moments keep their order", C.rank("last_heart") > C.rank("boss_blocked") and C.rank("boss_blocked") > C.rank("overkill") and C.rank("overkill") > C.rank("exact"))
	_check("the Abyss is the best of all", C.best(C.all_ids()) == "abyss_clear")
	_check("best picks the rarer", C.best(["exact", "boss_exact", "combo"]) == "boss_exact")
	_check("best of nothing", C.best([]) == "" and C.best(["nonsense"]) == "")
	_check("the postcard keeps the better", Record.best_moment("exact", "clean_sweep") == "clean_sweep" and Record.best_moment("", "haul") == "haul" and Record.best_moment("nonsense", "") == "")
	_check("dungeon and home cheers are not fight cheers", C.scope("last_heart") == C.DUNGEON and C.scope("haul") == C.HOME and C.scope("exact") == C.FIGHT)
	C.set_off(["boss_exact"])
	_check("a switched-off cheer is skipped", not C.is_on("boss_exact") and C.best(["exact", "boss_exact"]) == "exact")
	C.set_off([])
	_check("all on again", C.is_on("boss_exact"))
	var f := FileAccess.open(C.OFF_PATH, FileAccess.READ)
	_check("the off list file is there", f != null)
	if f != null:
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		_check("every cheer starts switched on", typeof(parsed) == TYPE_DICTIONARY and (parsed as Dictionary).get("off", null) is Array and ((parsed as Dictionary)["off"] as Array).is_empty())


func _words() -> void:
	COPY.reload()
	for id in C.all_ids():
		var line: String = COPY.text(C.copy_key(id), "")
		_check("%s has a banner line" % id, line.strip_edges() != "")
		_check("%s banner never says ATK" % id, line.find("ATK") < 0)
		_check("%s reads on the postcard" % id, Record.moment_text(id) != "")


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
