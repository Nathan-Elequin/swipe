extends SceneTree
## The outing record: tally, journal entry, postcard, Grandpa's dare.
## Checks the pure rules, then walks real outings: one that comes home through the rope
## and one that ends in a fall and a limp home, and reads what the journal kept.
## Run: godot --headless --path . --script res://scripts/dev/outing_record_selftest.gd
## Expect OUTING_RECORD_OK.

const Shell := preload("res://scripts/campaign_shell.gd")
const Record := preload("res://scripts/run_record.gd")
const Dares := preload("res://scripts/run_dares.gd")
const Bests := preload("res://scripts/run_bests.gd")

var failed := false


func _init() -> void:
	_boot.call_deferred()


func _rules() -> void:
	## Dares are hidden from players for now (Nathan, 2026-12-20). Most checks below are
	## about how they read when shown; the hidden checks switch them off.
	Dares.shown = true
	## --- Dares. ---
	var ids: Array = Dares.all_ids()
	_check("there are dares", ids.size() >= 6)
	for id in ids:
		_check("dare %s has words" % id, Dares.text_of(id).strip_edges() != "")
		_check("dare %s is never done on a lost outing" % id, not Dares.done(id, {"home": false, "dungeons": 9, "exact": 9, "boss_blocked": true, "last_heart": true, "clean_clears": 9, "bosses": ["A", "B"], "hand": 10, "rare_unused": true}))
		_check("dare %s can be done" % id, Dares.done(id, {"home": true, "dungeons": 9, "moves": 0, "exact": 9, "boss_blocked": true, "last_heart": true, "clean_clears": 9, "bosses": ["A", "B"], "hand": 10, "rare_unused": true}))
		_check("dare %s is not done by an empty outing" % id, not Dares.done(id, {"home": true, "dungeons": 0, "moves": 3}))
	## With only the first area open, no slip asks for a second one.
	for n in 40:
		var got: String = Dares.pick(n, {}, false)
		_check("pick %d is a real dare" % n, Dares.exists(got))
		_check("pick %d needs no second area" % n, got != "two_deep" and got != "two_bosses")
	## Dares not yet done come first.
	var stamps := {}
	for id in ids:
		stamps[id] = 1
	stamps.erase("full_hand")
	for n in 12:
		_check("the one unstamped dare is offered (%d)" % n, Dares.pick(n, stamps, true) == "full_hand")
	stamps["full_hand"] = 1
	var seen := {}
	for n in 40:
		seen[Dares.pick(n, stamps, true)] = true
	_check("once all are stamped they come round again", seen.size() == ids.size())

	## --- Records. ---
	_check("best moment prefers the rarer one", Record.best_moment("exact", "boss_blocked") == "boss_blocked" and Record.best_moment("", "exact") == "exact" and Record.best_moment("last_heart", "overkill") == "last_heart" and Record.best_moment("", "nonsense") == "")
	var home: Dictionary = Record.build({"when": "2026-12-15", "outcome": "home", "start": "Verdant Hollow", "area": "Crystal Cavern", "dungeons": 2, "items": ["Shield", "Sai", "Fangs"], "new": ["Sai"], "bosses": ["Dragon"], "moment": "exact", "dare": "two_deep", "dare_done": true, "quip": 2, "junk": 5})
	_check("unknown facts are dropped", not home.has("junk"))
	var text: String = "\n".join(PackedStringArray(Record.lines(home)))
	_check("postcard says where it went", text.contains("Verdant Hollow") and text.contains("Crystal Cavern"))
	_check("postcard shows the Dungeon Delve Score", text.contains("Dungeon Delve Score"))
	## Sign-off / wish-you-were-here flavor is tabled on the core-only postcard (Dec 25 2026).
	_check("postcard ends with the score (no sign-off)", text.contains("Dungeon Delve Score") and not text.contains("Missing you already"))
	_check("share text still names the new find", Record.share_text(home).contains("new") and (home["new"] as Array).has("Sai"))
	_check("share text names the Boss and the moment", Record.share_text(home).contains("Dragon") and Record.share_text(home).contains("exact"))
	_check("share text says the dare was done", Record.share_text(home).contains(Dares.text_of("two_deep")))
	_check("no name tags are left unfilled", not text.contains("{") and not Record.headline(home).contains("{"))
	_check("headline for a trip home", Record.headline(home).contains("Crystal Cavern") and Record.came_home(home))
	var share: String = Record.share_text(home)
	_check("share text is short and plain", share.split("\n").size() <= 6 and not share.contains("[") and share.contains("Spinheritance"))
	var lost: Dictionary = Record.build({"outcome": "lost", "area": "Ashen Crypt", "dungeons": 1, "by": "Dragon", "items": ["Shield"], "new": [], "dare": "full_hand", "dare_done": true})
	_check("a lost outing never counts its dare", not bool(lost["dare_done"]))
	var ltext: String = "\n".join(PackedStringArray(Record.lines(lost)))
	_check("a loss says who did it", ltext.contains("Beaten by") and ltext.contains("Dragon") and Record.headline(lost).contains("Dragon"))
	_check("a loss still keeps what was left on the record", (lost["items"] as Array).has("Shield"))
	Dares.shown = false
	var hidden_text: String = "\n".join(PackedStringArray(Record.lines(home)))
	_check("hidden: the postcard never mentions a dare", not hidden_text.contains(Dares.text_of("two_deep")) and not hidden_text.contains("dare"))
	_check("hidden: the share text never mentions a dare", not Record.share_text(home).contains("dare"))
	_check("hidden: the dare is still judged and kept", str(home["dare"]) == "two_deep" and bool(home["dare_done"]))
	Dares.shown = true
	var quit_rec: Dictionary = Record.build({"outcome": "lost", "area": "Verdant Hollow"})
	_check("turning back has its own headline", not Record.headline(quit_rec).contains("Lost to") and Record.headline(quit_rec).contains("Verdant Hollow"))
	var hist: Array = []
	for i in Record.KEEP + 4:
		hist = Record.push(hist, Record.build({"outcome": "home", "area": "A%d" % i}))
	_check("more than ten outings are kept, newest first", Record.KEEP > 10 and hist.size() == Record.KEEP and str(hist[0]["area"]) == "A%d" % (Record.KEEP + 3) and str(hist[Record.KEEP - 1]["area"]) == "A4")
	## A personal best is never pushed off the end.
	hist = Record.push([], Record.build({"outcome": "home", "area": "Best", "dungeons": 5, "items": ["A", "B", "C", "D"], "bosses": ["X", "Y"]}))
	for i in Record.KEEP + 4:
		hist = Record.push(hist, Record.build({"outcome": "home", "area": "B%d" % i, "dungeons": 1, "items": ["A"]}))
	_check("a personal best stays on the list", hist.size() == Record.KEEP and str(hist[Record.KEEP - 1]["area"]) == "Best" and str(hist[Record.KEEP - 2]["area"]) == "B5")


func _boot() -> void:
	_rules()
	change_scene_to_file("res://scenes/main.tscn")
	var main: Node = null
	for i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	_check("main boots", main != null)
	if main == null:
		_done()
		return
	for i in 30:
		await process_frame
	paused = false
	if main.playtest_intro != null:
		main.playtest_intro.visible = false
	var cabin = main.home_cabin
	cabin.run_history = []
	cabin.bests = Bests.clean({})
	cabin.dare_stamps = {}
	cabin.dare_current = ""
	var state: Dictionary = main._campaign.state

	## --- Opening the map arms a dare; the map no longer pins a slip. ---
	main._open_home_cabin(false, "win", [], [])
	for i in 40:
		await process_frame
	main._open_campaign_map()
	for i in 20:
		await process_frame
	var held = main.campaign_map._held
	_check("opening the map chooses a dare", cabin.dare_current != "")
	_check("the map no longer shows a dare slip", held.dare_slip_text().strip_edges() == "")
	_check("no DareSlip node on the sheet", held.get_node_or_null("Sheet/DareSlip") == null)
	var promised: String = cabin.dare_current
	_check("the chosen dare has words", Dares.text_of(promised).strip_edges() != "")
	main._close_campaign_map()
	for i in 10:
		await process_frame

	## --- Outing one: clear a dungeon, come home by the rope. ---
	Shell.begin_run(state, 0, false, false)
	main._campaign_on = true
	main.in_delve = true
	main._hide_cabin_for_run()
	main._outing_begin()
	_check("the outing takes the dare chosen at the map", str(main._outing.get("dare", "")) == promised)
	_check("the outing knows where it started", str(main._outing.get("start", "")) == Shell.biome_name(main._campaign.rules, "b1"))
	main.qa_staging_fight(["goblin", "ogre"], "goblin", ["shield", "sai"], false)
	## Staging a fight by hand drops the "in a dungeon" mark; a real outing keeps it.
	main.in_delve = true
	for i in 20:
		await process_frame
	## A Boss beaten, an exact kill, one Move spent, one item used.
	var boss_id := ""
	for id in main.monsters_by_id.keys():
		if int(main.monsters_by_id[id].get("tier", 0)) == 3:
			boss_id = str(id)
			break
	main._outing_note_beaten({"kind": "monster", "card_id": boss_id, "name": str(main.monsters_by_id[boss_id].get("name", boss_id)), "tier": 3, "pack_tier": 3})
	main._outing_note_beaten({"kind": "monster", "card_id": "goblin", "name": "goblin", "tier": 1, "pack_tier": 1})
	main._moment("exact")
	main._outing_bump("moves")
	main._outing_note_used(main.hotbar[0])
	_check("only the Boss is listed", (main._outing["bosses"] as Array).size() == 1)
	_check("the moment is tallied even when no banner shows", int(main._outing.get("exact", 0)) == 1 and str(main._outing.get("moment", "")) == "exact")
	## Undo takes the tally back with everything else.
	var snap: Dictionary = main._capture_run()
	main._outing_bump("moves")
	main._moment("boss_blocked")
	_check("tally moved on", int(main._outing["moves"]) == 2 and bool(main._outing["boss_blocked"]))
	await main._restore_run(snap)
	_check("Undo takes the tally back", int(main._outing["moves"]) == 1 and not bool(main._outing["boss_blocked"]))
	## Spins and HP lost are counted for the bests, dungeon by dungeon.
	for i in 3:
		Bests.note_spin(main._outing)
	var hp_was: int = main.hp
	main._apply_hp_damage(1)
	_check("HP lost goes on the tally", int(main._outing.get("spins", 0)) == 3 and int(main._outing.get("hp_lost", 0)) == hp_was - main.hp)
	main.hp = hp_was
	## Clear the dungeon and stand at the rope.
	main.hp_loss_events = 0
	main.dungeons_cleared = 0
	main._clear_committed = false
	main._clear_commit_visual_only = false
	main._commit_dungeon_clear()
	for i in 10:
		await process_frame
	_check("the dungeon counts as cleared without a scratch", main.dungeons_cleared == 1 and int(main._outing.get("clean_clears", 0)) == 1)
	_check("at the rope", main.phase == "rest")
	var rooms: Array = main._outing.get("rooms", [])
	_check("the cleared dungeon is written down with its Spins", rooms.size() == 1 and int(rooms[0]["spins"]) == 3 and str(rooms[0]["area"]) == "b1" and int(main._outing.get("spins", 0)) == 0)
	var carried: int = main._outing_hand()["items"].size()
	_check("the hand is read before it is banked", carried >= 1)
	main._delve_busy = false
	await main._delve_leave()
	for i in 30:
		await process_frame
	_check("one outing is in the journal", cabin.run_history.size() == 1)
	if cabin.run_history.size() == 1:
		var rec: Dictionary = cabin.run_history[0]
		_check("it came home", Record.came_home(rec))
		_check("it kept the area and the count", str(rec["area"]) == Shell.biome_name(main._campaign.rules, "b1") and int(rec["dungeons"]) == 1)
		## Coming home can earn a rarer cheer (a haul of new finds); the record keeps the best.
		_check("it kept the Boss and the moment", (rec["bosses"] as Array).size() == 1 and str(rec["moment"]) != "" and Record.best_moment("exact", str(rec["moment"])) == str(rec["moment"]))
		_check("it kept what came home (%d)" % carried, (rec["items"] as Array).size() == carried)
		_check("it kept the dare", str(rec["dare"]) == promised)
		if promised == "clean_clear":
			_check("the dare was done and stamped", bool(rec["dare_done"]) and int(cabin.dare_stamps.get(promised, 0)) == 1)
		_check("first marks are kept quietly: no \"New best\" on the first postcard", (rec["bests"] as Array).is_empty())
	_check("the bests are kept in the cabin", int(cabin.bests["spins"].get("b1", {}).get("n", 0)) == 3 and int(cabin.bests["dungeons"]) == 1 and int(cabin.bests["items"]) == carried and int(cabin.bests["streak_now"]) == 1)
	_check("the slip is taken down for the next outing", cabin.dare_current == "")
	_check("the outing is closed", not main._outing_open())

	## --- The postcard tag at the cabin. ---
	for i in 60:
		if cabin.dialog_open():
			cabin._dialog.advance_or_pick()
		await process_frame
	_check("a postcard is waiting", not main._postcard_pending.is_empty())
	main._sync_playtest_chrome()
	if main.postcard_btn != null and not main.postcard_btn.visible:
		print("  note: tag hidden; cabin_up=", main._cabin_up(), " talk=", cabin.dialog_open(), " cut=", cabin.cutscene_playing())
	var tags: Array = []
	for b in [main.playtest_fab, main.postcard_btn, main.whats_new_btn]:
		if b != null and b.visible:
			tags.append(b.get_global_rect())
	for i in tags.size():
		for j in range(i + 1, tags.size()):
			_check("corner tags do not overlap", not (tags[i] as Rect2).intersects(tags[j]))
	main._open_postcard()
	for i in 5:
		await process_frame
	var card = main.postcard_card
	_check("the postcard opens", card != null and card.is_open())
	if card != null and card.is_open():
		_check("it is titled for the area", card.title_text().contains(Shell.biome_name(main._campaign.rules, "b1")))
		var shown: Dictionary = cabin.run_history[0] if cabin.run_history.size() > 0 else {}
		## Big score plaque shows the numeral; route carries the biome; no sign-off flavor.
		var score_txt: String = str(card._score_lbl.text) if card._score_lbl != null else ""
		_check("it reads like the record", card._score_lbl != null and score_txt.is_valid_int() and str(card._route.text).contains(Shell.biome_name(main._campaign.rules, "b1")))
		card._on_copy()
		_check("Copy puts the share text on the clipboard", DisplayServer.clipboard_get() == card.share_text() or DisplayServer.get_name() == "headless")
		_check("the button says so", card._btn_copy.text.contains("Copied"))
		card.close_card()
	_check("read once, the tag is put away", main._postcard_pending.is_empty())

	## --- The journal's Outings tab. ---
	cabin._open_journal()
	for i in 20:
		await process_frame
	var journal = cabin._journal
	_check("the journal has five tabs", journal._tab_buttons.size() == 5)
	journal._tab_buttons[3].pressed.emit()
	for i in 5:
		await process_frame
	_check("the Outings page lists the trip", journal.tab == "outings" and journal.outings_left_text().contains("Came home from"))
	var trip: Dictionary = cabin.run_history[0] if cabin.run_history.size() > 0 else {}
	_check("and shows it in full", journal.outings_right_text().contains(Record.score_line(trip)) and not journal.outings_right_text().contains("Missing you already"))
	_check("then the dare sheet, then the Bests", journal.outing_pages() == 3)
	journal.page = 2
	journal._refresh()
	_check("the Bests page lists the fewest Spins by area", journal.outings_right_text().contains("Fewest Spins, %s: 3" % Shell.biome_name(main._campaign.rules, "b1")))
	journal.page = 1
	journal._refresh()
	var sheet: String = journal.outings_right_text()
	for id in Dares.all_ids():
		_check("the dare sheet lists %s" % id, sheet.contains(Dares.text_of(id)))
	## Hidden: no dare sheet, no dare count. One page per outing, then the Bests.
	Dares.shown = false
	journal.page = 1
	journal._refresh()
	var after_trip: String = journal.outings_right_text()
	_check("hidden: no dare sheet page", journal.outing_pages() == 2 and after_trip.contains("Fewest Spins"))
	for id in Dares.all_ids():
		_check("hidden: %s is not listed" % id, not after_trip.contains(Dares.text_of(id)))
	journal.page = 0
	journal._refresh()
	_check("hidden: the list has no dare count", not journal.outings_left_text().contains("dares"))
	_check("hidden: the trip still shows", journal.outings_right_text().contains(Record.score_line(trip)))
	Dares.shown = true
	journal.close()
	for i in 30:
		await process_frame

	## --- Outing two: a fall, an Undo, a second fall, the limp home. ---
	Shell.begin_run(state, 0, false, false)
	main._campaign_on = true
	main.in_delve = true
	main._hide_cabin_for_run()
	main._outing_begin()
	main.qa_staging_fight(["goblin", "ogre"], "ogre", ["shield", "sai"], false)
	main.in_delve = true
	for i in 20:
		await process_frame
	var before_fall: Dictionary = main._capture_run()
	main._outing_note_down()
	_check("the fall is noted with who did it", str((main._outing.get("down", {}) as Dictionary).get("by", "")).to_lower().contains("ogre"))
	await main._restore_run(before_fall)
	_check("Undo takes the fall back", not main._outing.has("down") and main._outing_open())
	_check("nothing is written while the outing is still on", cabin.run_history.size() == 1)
	main._outing_note_down()
	main.phase = "defeat"
	await main._go_home_loss()
	for i in 30:
		await process_frame
	_check("the lost outing is in the journal, newest first", cabin.run_history.size() == 2 and not Record.came_home(cabin.run_history[0]))
	if cabin.run_history.size() == 2:
		var lrec: Dictionary = cabin.run_history[0]
		_check("it says who did it", str(lrec["by"]).to_lower().contains("ogre") and Record.headline(lrec).contains("Lost to"))
		_check("it lists what was left behind", (lrec["items"] as Array).size() >= 1)
		_check("no dare is stamped for a loss", not bool(lrec["dare_done"]))
	_check("a loss ends the row of homecomings, the best row stays", int(cabin.bests["streak_now"]) == 0 and int(cabin.bests["streak"]) == 1)

	## --- Giving up is written down as turning back. ---
	Shell.begin_run(state, 0, false, false)
	main._campaign_on = true
	main.in_delve = true
	main._outing_begin()
	main._campaign_abort()
	_check("turning back is written down", cabin.run_history.size() == 3 and str(cabin.run_history[0]["by"]) == "")
	main._campaign_abort()
	_check("an outing is written down once only", cabin.run_history.size() == 3)

	## --- It all survives a save and load. ---
	cabin._save()
	var kept: int = cabin.run_history.size()
	var kept_stamps: int = cabin.dare_stamps.size()
	var kept_bests: Dictionary = cabin.bests.duplicate(true)
	cabin.run_history = []
	cabin.bests = Bests.clean({})
	cabin.dare_stamps = {}
	cabin._load_save()
	_check("the bests survive a save and load", cabin.bests == kept_bests and int(cabin.bests["spins"].get("b1", {}).get("n", 0)) == 3)
	_check("the journal survives a save and load", cabin.run_history.size() == kept and cabin.dare_stamps.size() == kept_stamps)
	_done()


func _done() -> void:
	print("OUTING_RECORD_FAIL" if failed else "OUTING_RECORD_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
