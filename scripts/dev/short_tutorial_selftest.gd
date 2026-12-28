extends SceneTree
## The short tutorial: the full one's own lines up to the end of the Goblin fight, a
## two-line handover, then the usual closing advice.
## Run: godot --headless --path . --script res://scripts/dev/short_tutorial_selftest.gd
## Expect SHORT_TUTORIAL_OK.

const GUIDE := preload("res://scripts/tutorial_guide.gd")
const COPY := preload("res://scripts/player_copy.gd")
const COACH := preload("res://scripts/run_coach.gd")

var failed := false


func _init() -> void:
	COPY.reload()
	var all: Array = COPY.tutorial_lines()
	## Slice 4 trimmed the guided script to ~60–70 loaded lines; short mode still cuts earlier.
	_check("the full tutorial has its lines", all.size() >= 40)
	var wrap: Array = ["one", "two"]
	var short: Array = GUIDE.short_beats(all, wrap)
	_check("the short one is shorter", short.size() < all.size())
	_check("and at most two thirds as long", short.size() * 3 <= all.size() * 2)
	## Same words, same order, up to the cut.
	var cut := -1
	for i in short.size():
		if str(short[i].get("beat", "")) == "W1":
			cut = i
			break
	_check("the handover is in the list", cut > 0)
	var same := true
	for i in maxi(cut, 0):
		if str(short[i].get("key", "")) != str(all[i].get("key", "")) or str(short[i].get("text", "")) != str(all[i].get("text", "")):
			same = false
	_check("everything before the handover is the full tutorial, untouched", same)
	if cut > 0:
		_check("the last taught beat is the Goblin choice", str(short[cut - 1].get("beat", "")).begins_with("B27"))
		_check("handover line one", str(short[cut].get("text", "")) == "one" and str(short[cut].get("wait", "")) == "continue")
		_check("handover line two", str(short[cut + 1].get("text", "")) == "two" and str(short[cut + 1].get("beat", "")) == "W1")
		_check("then the closing advice", str(short[cut + 2].get("beat", "")) == "B50")
		_check("handover lines never force a fight", str(short[cut].get("force", "")) == "" and str(short[cut].get("rig", "")) == "" and str(short[cut].get("branch", "")) == "")
	var beats := {}
	var fights := 0
	for row in short:
		beats[str(row.get("beat", ""))] = true
		var w: String = str(row.get("wait", ""))
		if w == "spin" or w == "auto_spin":
			fights += 1
	## The Wizard is spun onto, the Golem follows his defeat, the Goblin is the second Spin row.
	_check("two Spin rows are left of the full five", fights == 2)
	_check("three fights: Wizard, Golem, Goblin", beats.has("B06") and beats.has("B14") and beats.has("B22"))
	for gone in ["B28", "B29", "B34", "B38a", "B40", "B47", "B49"]:
		_check("no " + gone + " in the short one", not beats.has(gone))
	for kept in ["B01", "B06", "B16", "B23", "B26", "B50"]:
		_check(kept + " is still there", beats.has(kept))
	var has_home := false
	for row in short:
		if str(row.get("beat", "")) == "B50" and int(row.get("line", 0)) == 3:
			has_home = true
	_check("it still ends on the walk home line", has_home)
	## A list without the marker beats comes back whole, so a script rewrite cannot break it.
	var odd: Array = [{"beat": "X1", "text": "a"}, {"beat": "X2", "text": "b"}]
	_check("an unfamiliar script is left whole", GUIDE.short_beats(odd, wrap).size() == 2)
	## The real handover lines.
	for pair in GUIDE.SHORT_WRAP:
		_check("handover has words: " + str(pair[0]), str(pair[1]).length() > 20 and str(pair[1]).find("—") < 0)
	## What the short one leaves out is taught later, once each, when it first matters.
	var f := {"said": {}, "tutorial_done": true, "needs_late": true, "spins": 0, "last_hint_spin": -100,
		"hand": 4, "hand_limit": 10, "hovered": true, "blocked": true, "moved": false, "undone": true,
		"holds_block": true, "moves_left": 3, "boss_on_wheel": false}
	_check("nothing before the first fight", COACH.due(f) == "")
	f["spins"] = 1
	_check("the automatic re-Spin, after the first fight", COACH.due(f) == "late_chain")
	f["said"] = {"late_chain": true}
	f["last_hint_spin"] = 1
	f["spins"] = 2
	_check("quiet for a fight", COACH.due(f) == "")
	f["spins"] = 3
	## The Move arrow explainer is retired (Wave 1), so nothing comes next on its own.
	_check("no Moves lesson any more", COACH.due(f) == "")
	f["boss_on_wheel"] = true
	_check("a Boss on the wheel comes next", COACH.due(f) == "late_boss")
	f["said"] = {"late_chain": true, "late_boss": true, "late_moves": true}
	f["spins"] = 40
	f["last_hint_spin"] = 3
	_check("Moves are not explained twice", COACH.due(f) == "")
	f["needs_late"] = false
	f["said"] = {}
	f["spins"] = 3
	f["moved"] = true
	_check("a full-tutorial player gets none of the late lessons", COACH.due(f) == "")
	for h in ["late_chain", "late_boss"]:
		for k in COACH.keys(h):
			_check("late lesson fits Nib's box: " + k, COACH.fallback(k).length() > 20 and COACH.fallback(k).length() <= 150)
	_boot.call_deferred()


func _boot() -> void:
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
	var cabin = main.home_cabin
	var menu = main.settings_ui
	## The pause menu offers both, at the cabin only.
	menu.show_tutorial = true
	menu.open_menu(false)
	for i in 4:
		await process_frame
	_check("Short tutorial row shows at the cabin", menu._btn_tutorial_short.visible and str(menu._btn_tutorial_short.text) == "Short tutorial")
	_check("Replay tutorial row is still there", menu._btn_tutorial.visible)
	await menu.close_menu()
	menu.show_tutorial = false
	## Start it for real.
	cabin.tutorial_done = false
	cabin.tutorial_declined = true
	cabin.tutorial_short = false
	main._start_tutorial_short()
	for i in 40:
		await process_frame
	var tut = main.tut
	_check("the tutorial is running", main.in_tutorial and tut != null and tut.visible)
	_check("in short mode", tut.short_mode and main._tut_short)
	var full_n: int = COPY.tutorial_lines().size()
	_check("with the short list loaded", tut._beats.size() < full_n and tut._beats.size() > 20)
	_check("it opens on the ambush like the full one", str(tut.beat_id).begins_with("B01"))
	## Whichever way the player ends the Goblin fight, Nib's two reaction lines lead
	## straight into the handover, never into the Shark fight that used to follow.
	for pair in [["boot", "B27a"], ["take", "B27b"], ["breastplate", "B27c"]]:
		tut.choice = str(pair[0])
		tut.jump_to_beat(str(pair[1]))
		for i in 4:
			await process_frame
		_check("after '%s' Nib reacts" % str(pair[0]), str(tut.beat_id) == str(pair[1]))
		var steps := 0
		while str(tut.beat_id) == str(pair[1]) and steps < 6:
			steps += 1
			main._tut_on_continue()
			for i in 6:
				await process_frame
		_check("and '%s' leads to the handover (landed on %s)" % [str(pair[0]), str(tut.beat_id)], str(tut.beat_id) == "W1" and main.in_tutorial)
	## Jump to the handover and walk out through the ending.
	tut.jump_to_beat("W1")
	for i in 4:
		await process_frame
	_check("the handover line is on screen", str(tut.beat_id) == "W1" and str(tut.spoken()).find("heart of it") >= 0)
	var guard := 0
	while main.in_tutorial and guard < 12:
		guard += 1
		main._tut_on_continue()
		for i in 6:
			await process_frame
	_check("the ending finishes the tutorial", not main.in_tutorial)
	_check("the save says done", cabin.tutorial_done)
	_check("and that it was the short one", cabin.tutorial_short)
	## The next full run-through clears the short mark.
	main._tut_short = false
	_check("the game now owes this player the late lessons", bool(main._coach_facts().get("needs_late", false)))
	cabin.tutorial_short = false
	_check("a full-tutorial player is owed none", not bool(main._coach_facts().get("needs_late", true)))
	_done()


func _done() -> void:
	print("SHORT_TUTORIAL_FAIL" if failed else "SHORT_TUTORIAL_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
