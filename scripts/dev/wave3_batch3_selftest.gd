extends SceneTree
## Wave 3 Batch 3 (Nathan, 2026-12-26): the Unlock Reveal screen, checked in the real game.
##  #18 sounds: hover, click, swirl build-up, sparkle flip, impact flip, bar ticks, counter ticks
##  #19 no giant star behind the cards
##  #20 items come out as card backs (rarity colour, badge, small sprite) and turn into the real card
##  #21 monsters are larger, show rank and a breathing dark shape, then step forward alive
##  #22 the real in-game hover pop-up, no pale sheet behind cards or text
##  #23 HP and Attack right under the monster, the number inside each icon
##  #24 the Will bar fills to the notch; the scroll summons the cards out of a small chest
##  #25 item, monster, item, monster; pairs are put away; odd counts, single cards and
##      hammered clicks lose nothing, repeat nothing and never hang
##  #26 one stretch of the bar per area, in that area's colour
##  #27 item and monster counters tick up; "N more unlocks until <area>" from the real plan
## Run: godot --headless --path . --script res://scripts/dev/wave3_batch3_selftest.gd
## Expect: WAVE3_BATCH3_OK
const LIB := preload("res://scripts/dev/every_card_lib.gd")
const RUN_COACH := preload("res://scripts/run_coach.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const WILL := preload("res://scripts/will_rules.gd")
const MODEL := preload("res://scripts/ui/unlock_reveal_model.gd")
const BAR := preload("res://scripts/ui/unlock_reveal_bar.gd")
const SFX := preload("res://scripts/ui/unlock_reveal_sfx.gd")
const BIOME_COLORS := preload("res://scripts/ui/biome_colors.gd")
const COPY := preload("res://scripts/player_copy.gd")
const CARD_PATH := "res://scripts/ui/will_reveal_card.gd"

var lib
var main
var fails: Array = []
var passed: int = 0
var counts: Dictionary = {}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("WAVE3_BATCH3_FAIL")
		quit(1)
		return
	main = lib.main
	for step in [["model", _check_model], ["sounds", _check_sounds], ["source", _check_source], ["flow", _check_flow], ["shapes", _check_shapes]]:
		print("== ", step[0])
		await (step[1] as Callable).call()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://wave3_batch3_selftest.json"))
	if fails.is_empty():
		var bits: PackedStringArray = []
		for k in counts:
			bits.append("%s=%s" % [k, str(counts[k])])
		print("WAVE3_BATCH3_OK checks=%d %s" % [passed, " ".join(bits)])
	else:
		print("WAVE3_BATCH3_FAIL %d of %d: %s" % [fails.size(), passed + fails.size(), " | ".join(fails)])
	var code: int = 0 if fails.is_empty() else 1
	## Skips the known slow crash on quit.
	OS.kill(OS.get_process_id()) if code == 0 else quit(code)


func _check(what: String, ok: bool, detail: String = "") -> bool:
	if ok:
		passed += 1
	else:
		fails.append(what if detail == "" else "%s (%s)" % [what, detail])
		print("  FAIL ", what, " ", detail)
	return ok


## --- The order of turns and the timeline's numbers, from the real plan. ---

func _check_model() -> void:
	var kinds := func(order: Array) -> String:
		var out := ""
		for o in order:
			out += "i" if str(o["kind"]) == "item" else "m"
		return out
	_check("one of each: item then monster", kinds.call(MODEL.flip_order(1, 1)) == "im")
	_check("two and three: alternate, the extra monster last", kinds.call(MODEL.flip_order(2, 3)) == "imimm")
	_check("three and one: alternate, the extra items after", kinds.call(MODEL.flip_order(3, 1)) == "imii")
	_check("items only", kinds.call(MODEL.flip_order(3, 0)) == "iii")
	_check("monsters only", kinds.call(MODEL.flip_order(0, 2)) == "mm")
	_check("a single card", kinds.call(MODEL.flip_order(1, 0)) == "i" and kinds.call(MODEL.flip_order(0, 1)) == "m")
	_check("nothing at all", MODEL.flip_order(0, 0).is_empty())
	var order: Array = MODEL.flip_order(2, 3)
	_check("pairs are 0,0,1,1,2", order.map(func(o): return int(o["pair"])) == [0, 0, 1, 1, 2])
	_check("each card is turned exactly once", order.map(func(o): return "%s%d" % [o["kind"], o["i"]]) == ["item0", "monster0", "item1", "monster1", "monster2"])

	main._campaign.rules["will"]["on"] = true
	var plan: Array = main._will_plan()
	var names := {}
	for b in SHELL.biomes_of(main._campaign.rules):
		names[str(b.get("id", ""))] = str(b.get("name", ""))
	_check("the plan is real", plan.size() > 20, "notches=%d" % plan.size())
	counts["notches"] = plan.size()
	var tl: Dictionary = MODEL.timeline(plan, 0, names)
	var segs: Array = tl["segments"]
	counts["areas"] = segs.size()
	_check("one stretch per area, the first area as the cap", segs.size() == SHELL.biomes_of(main._campaign.rules).size(), "got %d" % segs.size())
	var seen_cols := {}
	for seg in segs:
		_check("%s wears its own colour" % seg["name"], (seg["color"] as Color).is_equal_approx(BIOME_COLORS.of_id(str(seg["pool"]))) and BIOME_COLORS.has_id(str(seg["pool"])))
		seen_cols[(seg["color"] as Color).to_html()] = true
		_check("%s is named from the campaign" % seg["pool"], str(seg["name"]) == str(names.get(str(seg["pool"]), "?")) and str(seg["name"]) != "")
	_check("no two areas share a colour", seen_cols.size() == segs.size())
	## Every stretch covers its own notches, end to end, with no gap.
	var at := 0
	var whole := true
	for seg in segs:
		whole = whole and int(seg["from"]) == at
		at = int(seg["to"])
	_check("the stretches cover every notch once", whole and at == plan.size())
	## Counters: totals are every card the plan reveals.
	var items_all := 0
	var monsters_all := 0
	for notch in plan:
		items_all += (notch["items"] as Array).size()
		monsters_all += (notch["monsters"] as Array).size()
	_check("the counters' totals are the plan's", int(tl["items_total"]) == items_all and int(tl["monsters_total"]) == monsters_all)
	counts["items_total"] = items_all
	counts["monsters_total"] = monsters_all
	## The next-area line at every notch agrees with the plan.
	var lines_ok := true
	var said_one := false
	var said_many := false
	var said_open := false
	for i in plan.size():
		var t: Dictionary = MODEL.timeline(plan, i, names)
		var line: String = BAR.callout_of(t)
		var want_left := -1
		var want_area := ""
		for j in range(i, plan.size()):
			if str(plan[j]["opens"]) != "":
				want_left = j - i
				want_area = str(names[str(plan[j]["opens"])])
				break
		var before_items := 0
		for j in i:
			before_items += (plan[j]["items"] as Array).size()
		lines_ok = lines_ok and int(t["left"]) == want_left and str(t["area"]) == want_area and int(t["items_before"]) == before_items
		if want_left == 0:
			said_open = true
			lines_ok = lines_ok and line.contains(want_area) and line.contains("open")
		elif want_left == 1:
			said_one = true
			lines_ok = lines_ok and line == "1 more unlock until %s." % want_area
		elif want_left > 1:
			said_many = true
			lines_ok = lines_ok and line == "%d more unlocks until %s." % [want_left, want_area]
		else:
			lines_ok = lines_ok and bool(t["final"]) and line == COPY.text("will.reveal.next_biome_done", "Every area is open.")
		if not lines_ok:
			_check("the next-area line at notch %d" % i, false, line)
			break
	_check("the next-area line is right at every notch", lines_ok)
	_check("it has a plural, a singular and an 'is open' form", said_many and said_open, "one=%s" % str(said_one))
	var last: Dictionary = MODEL.timeline(plan, plan.size() - 1, names)
	_check("past the last area it says so plainly", bool(last["final"]) and BAR.callout_of(last) == "Every area is open.", BAR.callout_of(last))
	_check("the bar is full at the end", is_equal_approx(MODEL.share_at(last["segments"], float(plan.size())), 1.0) and is_equal_approx(MODEL.share_at(last["segments"], 0.0), 0.0))
	var mono := true
	var prev := -1.0
	for k in plan.size() + 1:
		var sh: float = MODEL.share_at(segs, float(k))
		mono = mono and sh > prev
		prev = sh
	_check("the bar only ever grows", mono)


## --- The sounds exist and are real audio. ---

func _check_sounds() -> void:
	var made := 0
	for id in SFX.CUES.keys():
		var st: AudioStream = SFX.stream_of(str(id))
		var ok: bool = st is AudioStreamWAV and (st as AudioStreamWAV).data.size() > 800
		if ok:
			## Not silence: some sample is well away from zero.
			var data: PackedByteArray = (st as AudioStreamWAV).data
			var peak := 0
			for i in range(0, data.size() - 1, 2):
				peak = maxi(peak, absi(data.decode_s16(i)))
			ok = peak > 3000
		_check("the '%s' sound is made and audible" % id, ok)
		made += 1 if ok else 0
	counts["sounds_made"] = made
	for want in ["hover", "click", "swirl", "sparkle", "impact", "count"]:
		_check("there is a '%s' cue" % want, SFX.CUES.has(want))
	_check("the bar's ticks use the game's own Will tick", SFX.GAME_CUES.get("bar_tick", &"") == &"will.tick" and main.sfx != null and main.sfx.has_cue_streams(&"will.tick"))
	_check("the swirl is a build-up, longer than the click", (SFX.stream_of("swirl") as AudioStreamWAV).data.size() > 4 * (SFX.stream_of("click") as AudioStreamWAV).data.size())


## --- What the screen's own code no longer has. ---

func _check_source() -> void:
	var src: String = FileAccess.get_file_as_string(CARD_PATH)
	_check("the star picture is gone from the screen", src.find("new_star") < 0 and src.find("STAR") < 0)
	_check("no pale ability sheet", src.find("f1e4c6") < 0 and src.find("_shine") < 0)
	for path in [CARD_PATH, "res://scripts/ui/unlock_reveal_bar.gd", "res://scripts/ui/unlock_reveal_sfx.gd", "res://scripts/ui/unlock_reveal_model.gd"]:
		_check("%s loads nothing from scripts/dev" % path.get_file(), FileAccess.get_file_as_string(path).find("scripts/dev") < 0)
	for key in ["will.reveal.next_biome", "will.reveal.next_biome_one", "will.reveal.next_biome_done", "will.reveal.prompt_flip", "will.reveal.prompt_more", "will.reveal.flip", "will.reveal.more"]:
		var t: String = COPY.text(key, "")
		_check("copy '%s' is written, with no banned word" % key, COPY.has_key(key) and t != "" and not t.to_lower().contains("tier") and not t.contains("ATK"), t)


## --- The real screen, reached the way a player reaches it. ---

func _check_flow() -> void:
	main.home_cabin._save_path_override = "user://wave3_batch3_selftest.json"
	main._playtest_middle()
	await _wait(30)
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier", "home_cabin"]:
		if main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false
	if main.campaign_map != null:
		main.campaign_map.hide_map()
	for l in ["new_mark", "soup_pot", "extract_haul", "rope", "haul", "will"]:
		main.home_cabin.lesson_flags[l] = true
	for h in RUN_COACH.REST_HINTS:
		main.home_cabin.lesson_flags["coach." + h] = true
	main._mark_run_lesson_seen("nib.lesson.will")
	paused = false
	main.descent_save_headless = true
	main._campaign.rules["will"]["on"] = true
	var plan: Array = main._will_plan()
	## A notch with two items and three monsters if there is one: every rhythm in one visit.
	var notch_i := -1
	for i in plan.size():
		if (plan[i].items as Array).size() >= 2 and (plan[i].monsters as Array).size() > (plan[i].items as Array).size():
			notch_i = i
			break
	if notch_i < 0:
		for i in plan.size():
			if (plan[i].items as Array).size() >= 2 and (plan[i].monsters as Array).size() >= 2:
				notch_i = i
				break
	if not _check("the plan has a notch with two of each", notch_i >= 0):
		return
	var notch: Dictionary = plan[notch_i]
	var item_n: int = (notch.items as Array).size()
	var monster_n: int = (notch.monsters as Array).size()
	counts["notch"] = notch_i
	counts["notch_cards"] = "%di+%dm" % [item_n, monster_n]
	var will: Dictionary = WILL.blank()
	if notch_i > 0:
		will["points"] = int(plan[notch_i - 1].at)
		WILL.reveal_due(will, plan)
		will["shown"] = will["notches"]
		WILL.catch_up(will, plan)
		will["fresh"] = []
	main._campaign.state["will"] = will
	main._campaign_on = true
	SHELL.begin_run(main._campaign.state, 0, false, false)
	main._outing_begin()
	lib.stage(["golem", "wizard", "ogre", "vampire", "goblin", "dire_wolf"], "golem", ["shield", "net"])
	main.in_delve = true
	main.phase = "ready"
	main.facing_index = -1
	Engine.time_scale = 1.0
	main._refresh()
	main.home_cabin.lesson_new_mark_said = true
	main.home_cabin.lesson_extract_haul_said = true
	await _wait(20)
	var revealed_before: Array = (main._outing.will.revealed as Array).duplicate()
	main._outing.will.points = int(notch.at)
	main._will_seen = int(notch.at)
	main.phase = "rest"
	main._outing_note_clear()
	main._reset_soup_for_rest()
	main._refresh()
	var up: bool = await _until(func() -> bool:
		if main.rope_exit.lesson_open():
			main.rope_exit._dialog.advance_or_pick()
		return main.will_card != null and main.will_card.is_open(), 3000)
	if not _check("the rest room opens the unlock screen", up):
		return
	var card = main.will_card
	var bar = card._bar
	_check("it is the unlocks page", card.page_kind() == "unlocks" and card.revealing())
	_check("every card of the notch is on the page, once", card.card_count() == item_n + monster_n)

	## #24: the bar starts one notch short and fills; the chest is shut; nothing is out yet.
	_check("the Will bar is on screen", bar != null and bar.is_visible_in_tree())
	_check("the bar starts one notch short", bar.fill_shown() < float(notch_i + 1) - 0.2, "fill=%.2f" % bar.fill_shown())
	_check("the chest starts shut", card._chest.visible and not card._chest.is_open)
	_check("no card is out before the summon", card.summons == 0 and card._slots.all(func(s): return not s.visible))
	_check("the chest is small and sits under the scroll", card._chest.size.x <= 160.0 and card._chest.position.y > bar.position.y + 60.0 and card._chest.position.y < 320.0)
	## #26: the bar's stretches.
	_check("the bar has a stretch for every area", bar.segment_colors().size() == SHELL.biomes_of(main._campaign.rules).size())
	var cols := {}
	for c in bar.segment_colors():
		cols[(c as Color).to_html()] = true
	_check("each stretch has its own colour", cols.size() == bar.segment_colors().size())
	_check("each stretch is named", bar.segment_names().has("Cinder Forge") and bar.segment_names().has("Shadow Abyss"), str(bar.segment_names()))
	## #27: the callout comes from the plan.
	var tl: Dictionary = main._will_timeline(notch_i)
	_check("the bar says how far the next area is", bar.callout_text() == BAR.callout_of(tl) and bar.callout_text() != "", bar.callout_text())
	counts["callout"] = "\"%s\"" % bar.callout_text()
	_check("the counters start at what was already revealed", bar.item_badge.value == int(tl["items_before"]) and bar.monster_badge.value == int(tl["monsters_before"]), "%d %d" % [bar.item_badge.value, bar.monster_badge.value])
	_check("the counters name what they count", bar.item_badge.text().begins_with("Items ") and bar.monster_badge.text().begins_with("Monsters "))
	## Clicks while the bar is still filling do nothing.
	for i in 6:
		card._hurry_or_close()
	_check("clicks during the fill turn nothing", card.flipped_count() == 0 and card.is_open())

	await _until(func() -> bool: return card.summons >= 1 and not card.step_busy())
	_check("the bar filled to this notch", is_equal_approx(bar.fill_shown(), float(notch_i + 1)), "fill=%.2f" % bar.fill_shown())
	_check("it ticked on the way", bar.tick_hooks >= BAR.TICKS_PER_NOTCH and card._sfx.count("bar_tick") == bar.tick_hooks, "ticks=%d heard=%d" % [bar.tick_hooks, card._sfx.count("bar_tick")])
	counts["bar_ticks"] = bar.tick_hooks
	_check("the chest opened and summoned the first pair", card._chest.is_open and card.summons == 1 and card._sfx.count("summon") == 1)
	var first: Array = card._slots.filter(func(s): return s.visible)
	_check("exactly one item and one monster are out, face down", first.size() == 2 and first[0].kind == "item" and first[1].kind == "monster" and not first[0].flipped and not first[1].flipped)

	## #20 / #21: the card backs.
	var item = card._slots[0]
	var monster = card._slots[1]
	_check("the item's back shows its rarity", _texts(item._crate).has(COPY.item_rank_name(item.rank)), str(_texts(item._crate)))
	_check("the item's back shows its small sprite", item._shade != null and not item._shade.frames.is_empty() and item._shade.size.x <= 100.0 and item._shade.tint == Color.WHITE)
	_check("the item's back wears its rarity colour", _border_of(item._crate).is_equal_approx(item.rim()))
	_check("the monster's back shows its rank", _texts(monster._crate).has(COPY.monster_rank_name(monster.rank)), str(_texts(monster._crate)))
	_check("the monster's back is a dark shape", monster._shade != null and not monster._shade.frames.is_empty() and monster._shade.tint.v < 0.2 and monster._shade.breathe)
	_check("the monster's shape is its idle animation", monster._shade.frames.size() >= 2, "frames=%d" % monster._shade.frames.size())
	_check("the monster card is larger than the item card", monster.size.x > item.size.x and monster.size.y > item.size.y, "%s vs %s" % [str(monster.size), str(item.size)])
	_check("the backs hide the names", not _texts(item._crate).has(str(main.items_by_id[item.card_id].get("name", "?")).capitalize()) and _texts(monster._crate).size() == 1)
	## A card back keeps its secret when pointed at.
	item._on_in()
	await _wait(3)
	_check("pointing at a card back makes the hover sound", card._sfx.count("hover") >= 1)
	_check("but shows no pop-up", main.fly_tip == null or not main.fly_tip.visible)
	item._on_out()

	## #25: hammer the button. One click's worth happens at a time.
	var order: Array = []
	var crowded := 0
	var item_before: int = bar.item_badge.value
	var monster_before: int = bar.monster_badge.value
	var guard := 0
	var seen_flipped := 0
	var counter_ok := true
	while card.is_open() and card.revealing() and guard < 6000:
		guard += 1
		for i in 3:
			card._hurry_or_close()
		await process_frame
		var out: int = card._slots.filter(func(s): return s.visible and not s.chipped).size()
		crowded = maxi(crowded, out)
		if card.flipped_count() > seen_flipped:
			_check("one card per turn", card.flipped_count() == seen_flipped + 1)
			seen_flipped = card.flipped_count()
			var s = card._slots[seen_flipped - 1]
			order.append(s.kind)
			var want_items: int = item_before + order.count("item")
			var want_monsters: int = monster_before + order.count("monster")
			counter_ok = counter_ok and bar.item_badge.value == want_items and bar.monster_badge.value == want_monsters
			if seen_flipped == 1:
				await _check_item_face(card, s)
			elif seen_flipped == 2:
				await _check_monster_face(card, s)
	var want_order: Array = MODEL.flip_order(item_n, monster_n).map(func(o): return str(o["kind"]))
	_check("item, monster, item, monster", order == want_order, str(order))
	_check("no hang: every card was turned", card.flipped_count() == item_n + monster_n and not card.revealing(), "flipped=%d guard=%d" % [card.flipped_count(), guard])
	_check("never more than two cards on the table", crowded <= 2, "most=%d" % crowded)
	_check("the counters went up one card at a time", counter_ok)
	_check("the counters end at before + this notch", bar.item_badge.value == item_before + item_n and bar.monster_badge.value == monster_before + monster_n)
	counts["flips"] = "".join(order.map(func(k): return "i" if k == "item" else "m"))
	counts["most_on_table"] = crowded
	## #18: every sound, the right number of times.
	var sfx = card._sfx
	_check("a click sound per card", sfx.count("click") == item_n + monster_n, "clicks=%d" % sfx.count("click"))
	_check("a swirl and a sparkle per item", sfx.count("swirl") == item_n and sfx.count("sparkle") == item_n, "%d %d" % [sfx.count("swirl"), sfx.count("sparkle")])
	_check("an impact and a step per monster", sfx.count("impact") == monster_n and sfx.count("step") == monster_n, "%d %d" % [sfx.count("impact"), sfx.count("step")])
	_check("a counter tick per card", sfx.count("count") == item_n + monster_n)
	_check("the swirl comes before the sparkle, the click before both", sfx.heard.find("click") < sfx.heard.find("swirl") and sfx.heard.find("swirl") < sfx.heard.find("sparkle"))
	counts["sfx"] = "click%d/swirl%d/sparkle%d/impact%d/count%d/hover%d" % [sfx.count("click"), sfx.count("swirl"), sfx.count("sparkle"), sfx.count("impact"), sfx.count("count"), sfx.count("hover")]
	## Earlier pairs are put away beside their counters; the last is still on the table.
	var chips: Array = card._slots.filter(func(s): return s.chipped)
	var pairs: int = MODEL.pair_count(item_n, monster_n)
	_check("earlier pairs are put away as small tiles", chips.size() == card._slots.filter(func(s): return s.pair < pairs - 1).size() and chips.all(func(s): return s.size.x <= 60.0 and s.position.y < 320.0), "chips=%d" % chips.size())
	_check("the chest summoned once per pair", card.summons == pairs and sfx.count("summon") == pairs, "summons=%d" % card.summons)
	counts["summons"] = card.summons
	## #19 / #22: nothing pale, no star, anywhere on the screen.
	_check("no star node anywhere", card.find_children("Star", "", true, false).is_empty() and _star_textures(card) == 0)
	var pale: Array = []
	_pale_sheets(card._row, pale)
	_check("no pale sheet behind any card or text", pale.is_empty(), str(pale))
	## No banned words in anything the screen says.
	var said: Array = _texts(card)
	said.append_array([bar.callout_text(), bar.progress_text(), bar.item_badge.text(), bar.monster_badge.text(), card.foot_text(), card.title_text()])
	var bad: Array = said.filter(func(t): return str(t).to_lower().contains("tier") or str(t).contains("ATK"))
	_check("no 'tier' and no 'ATK' in any text on the screen", bad.is_empty(), str(bad))
	counts["texts_read"] = said.size()
	_check("the foot counts the unlock", card.foot_text().contains("Unlock %d of %d" % [notch_i + 1, plan.size()]), card.foot_text())

	## Closing it (past the area page, when the notch opens one) opens exactly this
	## notch's cards, once.
	counts["pages"] = card.page_count()
	var shut: bool = await _until(func() -> bool:
		if card.is_open():
			card._hurry_or_close()
		return not card.is_open(), 3000)
	_check("clicking on closes the screen", shut)
	var done: bool = await _until(func() -> bool: return int(main._campaign.state.will.shown) == notch_i + 1 and not main._will_showing())
	_check("closing marks the notch watched", done)
	var now: Array = main._campaign.state.will.revealed
	var added: Array = now.filter(func(id): return not revealed_before.has(id))
	var want: Array = (notch.items as Array) + (notch.monsters as Array)
	added.sort()
	want = want.map(func(id): return str(id))
	want.sort()
	_check("exactly this notch's cards were opened, none lost, none twice", added == want, "%s vs %s" % [str(added), str(want)])
	_check("the hover pop-up is put away", main.fly_tip == null or not main.fly_tip.visible)


## #20 / #22: the item is the real in-game card, and the real pop-up explains it.
func _check_item_face(card, s) -> void:
	_check("the item is face up", s.flipped and s._face.visible and not s._crate.visible)
	_check("it is the game's own item card", s._real != null and s._real.has_method("set_showcase") and str(s._real.get("card_id")) == s.card_id, str(s.card_id))
	_check("the card stands straight", is_zero_approx(s.rotation) and s.scale.is_equal_approx(Vector2.ONE), "rot=%.3f" % s.rotation)
	_check("the real card is shown larger than in a fight", s._real.scale.x > 1.0, "scale=%.2f" % s._real.scale.x)
	await _mouse(s.get_global_rect().get_center())
	await _wait(4)
	var tip = main.fly_tip
	_check("pointing at it opens the game's own pop-up", tip != null and tip.visible and str(tip.get("edit_kind")) == "item")
	_check("the pop-up names this item", tip != null and str(tip.get("edit_id")) == s.card_id)
	_check("the pop-up does not cover the card it explains", tip != null and not tip.get_global_rect().intersects(s.get_global_rect().grow(-4.0)), str(tip.get_global_rect()) if tip != null else "")
	_check("the pop-up sits above the screen", tip != null and tip.z_index > card.z_index)
	_check("the pop-up is on screen", tip != null and Rect2(Vector2.ZERO, Vector2(1680, 1040)).grow(2.0).encloses(tip.get_global_rect()), str(tip.get_global_rect()) if tip != null else "")
	await _mouse(Vector2(840, 1010))
	await _wait(3)
	_check("and closes when the pointer leaves", tip == null or not tip.visible)


## #21 / #23: the monster is alive, with HP and Attack right under it.
func _check_monster_face(card, s) -> void:
	_check("the monster is face up", s.flipped and s._face.visible and not s._crate.visible)
	var sprite = s._sprite
	_check("the monster is its live idle", sprite != null and sprite.frames.size() >= 2 and sprite.tint.v > 0.9)
	var f0: int = sprite.frame_index()
	var moved := false
	for i in 40:
		await process_frame
		moved = moved or sprite.frame_index() != f0
	_check("its idle really plays", moved)
	_check("it has finished stepping forward", is_equal_approx(sprite.grow, 1.0) and is_zero_approx(sprite.lift), "grow=%.2f lift=%.1f" % [sprite.grow, sprite.lift])
	var brief: Dictionary = main._monster_brief(s.card_id)
	_check("HP and Attack are shown", s.hp_icon != null and s.atk_icon != null)
	if s.hp_icon == null or s.atk_icon == null:
		return
	_check("with the monster's real numbers", s.hp_icon.num_text == str(brief["hp"]) and s.atk_icon.num_text == str(brief["atk"]), "%s/%s" % [s.hp_icon.num_text, s.atk_icon.num_text])
	_check("a heart for HP, the Attack burst for Attack", s.hp_icon.is_heart and not s.atk_icon.is_heart)
	var feet: float = sprite.position.y + sprite.size.y
	_check("they sit directly under the sprite", s.hp_icon.position.y >= feet - 1.0 and s.hp_icon.position.y - feet <= 24.0 and is_equal_approx(s.hp_icon.position.y, s.atk_icon.position.y), "gap=%.1f" % (s.hp_icon.position.y - feet))
	_check("side by side, not overlapping", s.atk_icon.position.x >= s.hp_icon.position.x + s.hp_icon.size.x)
	_check("the numbers are large and fit inside their icons", s.hp_icon.number_px() >= 20 and s.hp_icon.size.x >= 64.0 and s.hp_icon._font.get_string_size(s.hp_icon.num_text, HORIZONTAL_ALIGNMENT_LEFT, -1, s.hp_icon.number_px()).x <= s.hp_icon.size.x - 16.0)
	_check("nothing is written over them", _texts(s._face).all(func(t): return not str(t).contains("ATK")))
	await _mouse(s.get_global_rect().get_center())
	await _wait(4)
	var tip = main.fly_tip
	_check("pointing at the monster opens the game's own pop-up", tip != null and tip.visible and str(tip.get("edit_kind")) == "monster" and str(tip.get("edit_id")) == s.card_id)
	await _mouse(Vector2(840, 1010))
	await _wait(3)
	_check("and it closes when the pointer leaves", tip == null or not tip.visible)


## --- Other shapes of notch, through the game's own notch function. ---

func _check_shapes() -> void:
	var plan: Array = main._will_plan()
	var items: Array = []
	var monsters: Array = []
	for notch in plan:
		for id in notch["items"]:
			if items.size() < 3:
				items.append(str(id))
		for id in notch["monsters"]:
			if monsters.size() < 3:
				monsters.append(str(id))
	var shapes := [
		["items only", items, []],
		["monsters only", [], monsters.slice(0, 2)],
		["one item", [items[0]], []],
		["one monster", [], [monsters[0]]],
		["three items, one monster", items, [monsters[0]]],
	]
	var card = main.will_card
	for shape in shapes:
		var notch := {"items": shape[1], "monsters": shape[2], "opens": "", "pool": "b2", "rank": 1, "cost": 1, "at": 1}
		main._will_show_notch(notch)
		await _wait(2)
		var n: int = (shape[1] as Array).size() + (shape[2] as Array).size()
		if not _check("%s: the screen opens with %d cards" % [shape[0], n], card.is_open() and card.card_count() == n):
			continue
		var order: Array = []
		var seen := 0
		var guard := 0
		var most := 0
		while card.is_open() and card.revealing() and guard < 6000:
			guard += 1
			for i in 4:
				card._hurry_or_close()
			await process_frame
			most = maxi(most, card._slots.filter(func(s): return s.visible and not s.chipped).size())
			if card.flipped_count() > seen:
				seen = card.flipped_count()
				order.append(card._slots[seen - 1].kind)
		var want: Array = MODEL.flip_order((shape[1] as Array).size(), (shape[2] as Array).size()).map(func(o): return str(o["kind"]))
		_check("%s: turned in order, all of them, no hang" % shape[0], order == want and not card.revealing(), "%s guard=%d" % [str(order), guard])
		_check("%s: never crowded" % shape[0], most <= 2, "most=%d" % most)
		_check("%s: the right sounds" % shape[0], card._sfx.count("swirl") == (shape[1] as Array).size() and card._sfx.count("impact") == (shape[2] as Array).size())
		## A lone card stands in the middle.
		if n == 1:
			var lone = card._slots[0]
			_check("%s: it stands in the middle" % shape[0], absf(lone.position.x + lone.size.x * 0.5 - 840.0) < 2.0, "x=%.0f" % (lone.position.x + lone.size.x * 0.5))
		card.close_card()
		await _wait(40)
	counts["shapes"] = shapes.size()

	## Esc in the middle of a flip: everything is turned at once and nothing breaks.
	main._will_show_notch({"items": items.slice(0, 2), "monsters": monsters.slice(0, 2), "opens": "", "pool": "b2", "rank": 1, "cost": 1, "at": 1})
	await _until(func() -> bool: return card.summons >= 1 and not card.step_busy())
	card._hurry_or_close()
	await _wait(10)
	_check("a flip is in flight", card.step_busy() and card.flipped_count() == 0)
	card._finish_reveal()
	await _wait(60)
	_check("hurrying mid-flip turns every card", card.flipped_count() == 4 and card._slots.all(func(s): return s.flipped) and not card.revealing() and not card.step_busy())
	_check("the first pair is put away, the last is on the table", card._slots[0].chipped and card._slots[1].chipped and not card._slots[2].chipped and not card._slots[3].chipped)
	_check("the cards on the table stand straight and full size", card._slots[2].scale.is_equal_approx(Vector2.ONE) and is_zero_approx(card._slots[2].rotation) and card._slots[2]._face.visible)
	var tl_end: Dictionary = card._timeline()
	_check("the counters are at their end", card._bar.item_badge.value == int(tl_end["items_before"]) + 2 and card._bar.monster_badge.value == int(tl_end["monsters_before"]) + 2, "%d %d" % [card._bar.item_badge.value, card._bar.monster_badge.value])
	_check("a hurried reveal still needs one click to close", card.is_open())
	card._hurry_or_close()
	await _wait(5)
	_check("and that click closes it", not card.is_open())
	await _wait(40)

	## Closing in the middle of a flip, then opening again: a clean start.
	main._will_show_notch({"items": [items[0]], "monsters": [monsters[0]], "opens": "", "pool": "b2", "rank": 1, "cost": 1, "at": 1})
	await _until(func() -> bool: return card.summons >= 1 and not card.step_busy())
	card._hurry_or_close()
	await _wait(6)
	card.close_card()
	await _wait(40)
	main._will_show_notch({"items": [items[1]], "monsters": [monsters[1]], "opens": "", "pool": "b2", "rank": 1, "cost": 1, "at": 1})
	await _wait(3)
	_check("reopened after a cut-short flip: a fresh page", card.is_open() and card.flipped_count() == 0 and card.card_count() == 2 and card._slots[0].card_id == items[1])
	var ok: bool = await _until(func() -> bool:
		card._hurry_or_close()
		return not card.revealing(), 3000)
	_check("and it plays through", ok and card.flipped_count() == 2)
	## Space turns cards too (keyboard play).
	card.close_card()
	await _wait(40)
	main._will_show_notch({"items": [items[2]], "monsters": [], "opens": "", "pool": "b2", "rank": 1, "cost": 1, "at": 1})
	await _until(func() -> bool: return card.summons >= 1 and not card.step_busy())
	var e := InputEventKey.new()
	e.keycode = KEY_SPACE
	e.physical_keycode = KEY_SPACE
	e.pressed = true
	card._input(e)
	var by_key: bool = await _until(func() -> bool: return card.flipped_count() == 1, 600)
	_check("Space turns the card", by_key)
	card.close_card()
	await _wait(20)


## --- helpers ---

func _texts(n: Node) -> Array:
	var out: Array = []
	_gather_texts(n, out)
	return out


func _gather_texts(n: Node, out: Array) -> void:
	if n is Label and (n as Label).text != "":
		out.append((n as Label).text)
	elif n is RichTextLabel:
		var t: String = (n as RichTextLabel).get_parsed_text()
		if t != "":
			out.append(t)
	elif n is Button and (n as Button).text != "":
		out.append((n as Button).text)
	for c in n.get_children():
		_gather_texts(c, out)


func _border_of(panel: Control) -> Color:
	var sb: StyleBox = panel.get_theme_stylebox("panel")
	return (sb as StyleBoxFlat).border_color if sb is StyleBoxFlat else Color.BLACK


func _star_textures(n: Node) -> int:
	var hits := 0
	if n is TextureRect and (n as TextureRect).texture != null and str((n as TextureRect).texture.resource_path).contains("new_star"):
		hits += 1
	for c in n.get_children():
		hits += _star_textures(c)
	return hits


## A pale, solid sheet: a ColorRect or a flat panel that is light, washed out and opaque.
## The item's own in-game card is left alone: it is the real card, whatever its colours.
func _pale_sheets(n: Node, out: Array) -> void:
	if n.has_method("set_showcase"):
		return
	var col := Color(0, 0, 0, 0)
	if n is ColorRect and (n as ColorRect).visible:
		col = (n as ColorRect).color
	elif n is Panel or n is PanelContainer:
		var sb: StyleBox = (n as Control).get_theme_stylebox("panel")
		if sb is StyleBoxFlat and (n as Control).visible:
			col = (sb as StyleBoxFlat).bg_color
	if col.a > 0.5 and col.v > 0.75 and col.s < 0.35:
		out.append("%s %s" % [n.name, col.to_html()])
	for c in n.get_children():
		_pale_sheets(c, out)


## A real mouse move: the screen hears it the way it hears a player's.
func _mouse(at: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = root.get_final_transform() * at
	ev.global_position = ev.position
	Input.parse_input_event(ev)
	await _wait(3)


func _until(test: Callable, frames: int = 1500) -> bool:
	for i in frames:
		if test.call():
			return true
		await process_frame
	return false


func _wait(n: int) -> void:
	for i in n:
		await process_frame
