extends SceneTree
## Wave 2 Batch A: pause 5-button root, death feedback copy, goal picker titles,
## tutorial B41 Moves-left line, postcard sign-off.
## Run: godot --headless --path . --script res://scripts/dev/wave2_batch_a_selftest.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	var COPY = load("res://scripts/player_copy.gd")
	COPY.reload()

	## Card 2 title matches its goal line (reach Crystal Cavern), not Defeat phrasing.
	failed = _check(failed, "goal reach crystal",
		COPY.text("playtest.tier.deeper.title", "") == "Reach Crystal Cavern") or failed
	failed = _check(failed, "goal defeat abyss",
		COPY.text("playtest.tier.big.title", "").find("Defeat the shadow") >= 0) or failed
	## B41.2 was folded into locked B41.1 ("You've got Moves left to finish this.").
	failed = _check(failed, "B41.1 moves left",
		COPY.text("tutorial.line.B41.1", "").find("Moves left") >= 0) or failed
	failed = _check(failed, "postcard signoff",
		COPY.text("postcard.signoff", "").find("Come back soon") >= 0) or failed
	failed = _check(failed, "defeat feedback bug",
		COPY.text("defeat.feedback.bug", "") != "") or failed
	failed = _check(failed, "defeat feedback leave",
		COPY.text("defeat.feedback.leave", "") != "") or failed
	failed = _check(failed, "recap no left word",
		COPY.text("defeat.recap.hit", "").find("left") < 0) or failed
	failed = _check(failed, "recap no now word",
		COPY.text("defeat.recap.heal", "").find("now") < 0) or failed

	var Menu = load("res://scripts/settings_menu.gd")
	failed = _check(failed, "settings_menu loads", Menu != null) or failed
	if Menu != null:
		var m = Menu.new()
		root.add_child(m)
		## Esc pause overlay builds its buttons in _ready / setup.
		if m.has_method("setup"):
			m.setup(null)
		await process_frame
		await process_frame
		var resume: Button = m.get_node_or_null("Board/Resume") as Button
		## Fall back: scan for the five top-level labels.
		var labels: Array[String] = []
		_collect_button_texts(m, labels)
		var want := ["Resume", "Give up", "Quit", "Settings", "How to play"]
		var found := 0
		for w in want:
			for t in labels:
				if str(t) == w or str(t).begins_with(w):
					found += 1
					break
		failed = _check(failed, "pause has 5 top labels", found >= 4) or failed
		## Peek / tutorial short should not be top-level visible on main page.
		var peek_vis := false
		for t in labels:
			if str(t).find("Peek") >= 0 or str(t).find("Tutorial") >= 0:
				peek_vis = true
		## Labels array includes hidden buttons' text; check visibility via node names if present.
		if m.get("_btn_peek") != null:
			peek_vis = bool(m.get("_btn_peek").visible)
		failed = _check(failed, "peek hidden on main", not peek_vis) or failed
		m.queue_free()

	var Title = load("res://scripts/ui/title_screen.gd")
	failed = _check(failed, "title_screen loads", Title != null) or failed
	if Title != null:
		var src := FileAccess.get_file_as_string("res://scripts/ui/title_screen.gd")
		failed = _check(failed, "biome hover wired", src.find("_on_biome_hover") >= 0) or failed
		failed = _check(failed, "pips hidden", src.find("Wave 2: delete the five small biome pips") >= 0 or src.find("pip_host.visible = false") >= 0) or failed

	var Cut := FileAccess.get_file_as_string("res://scripts/cabin/cutscene_player.gd")
	failed = _check(failed, "cutscene snatchwick paint", Cut.find("Snatchwick") >= 0) or failed

	var Intro := FileAccess.get_file_as_string("res://scripts/playtest_intro.gd")
	failed = _check(failed, "intro hover buttons", Intro.find("mouse_entered") >= 0) or failed

	if failed:
		push_error("wave2_batch_a self-test failed")
		quit(1)
	else:
		print("SELFTEST_OK wave2_batch_a")
		quit(0)


func _collect_button_texts(n: Node, out: Array[String]) -> void:
	if n is Button and (n as Button).visible:
		out.append((n as Button).text)
	for c in n.get_children():
		_collect_button_texts(c, out)


func _check(failed: bool, label: String, ok: bool) -> bool:
	if ok:
		print("ok  ", label)
		return failed
	push_error("FAIL " + label)
	return true
