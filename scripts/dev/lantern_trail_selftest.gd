extends SceneTree
## The Lantern's road on the map: it appears once Nib has handed the Lantern over and
## said where it must go, dulls when the Lantern is left home, and goes away for good
## once the Lantern has been carried to the bottom. The "done" mark survives a save.
## Run: godot --headless --path . --script res://scripts/dev/lantern_trail_selftest.gd
## Expect LANTERN_TRAIL_OK.

const Shell := preload("res://scripts/campaign_shell.gd")

var failed := false


func _init() -> void:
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
	var state: Dictionary = main._campaign.state

	## --- The rule. ---
	state["tithe_lantern_owned"] = false
	state["tithe_ceremony_seen"] = false
	state["tithe_true_ending_done"] = false
	_check("no road before the Lantern is handed over", not Shell.lantern_trail_showing(state))
	state["tithe_lantern_owned"] = true
	state["tithe_ceremony_seen"] = true
	_check("the road shows once Nib has handed it over", Shell.lantern_trail_showing(state))

	## --- On the map. ---
	if main.playtest_intro != null:
		main.playtest_intro.visible = false
	main._open_home_cabin(false, "win", [], [])
	for i in 40:
		await process_frame
	state["mudroom_loadout"] = ["tithe_lantern"]
	main._open_campaign_map()
	for i in 20:
		await process_frame
	var held = main.campaign_map._held
	_check("the map is open", held != null and held.visible)
	if held != null:
		_check("the road is drawn on the map", held.lantern_trail_on() and held._lantern_trail.lit)
		_check("its note is shown and says something", held._lantern_note.visible and held._lantern_note.text.strip_edges() != "")
		_check("the lit Lantern sits on the road", held.has_method("lantern_route_icon_on") and held.lantern_route_icon_on())
		_check("lit Lantern: Verdant is the only start", Shell.is_biome_startable(main._campaign.rules, state, 0) and not Shell.is_biome_startable(main._campaign.rules, state, 1))
		var lit_text: String = held._lantern_note.text
		var note: Rect2 = Rect2(held._lantern_note.position, held._lantern_note.size)
		_check("the note is on the sheet", Rect2(Vector2.ZERO, held.SHEET).encloses(note))
		for p in held.TRAIL:
			_check("the note does not cover a stamp at %s" % str(p), not note.grow(40.0).has_point(p))
		## Left at home: still shown, but dull, and the note says so.
		state["mudroom_loadout"] = []
		held._rebuild()
		_check("left at home, the road goes dull", held.lantern_trail_on() and not held._lantern_trail.lit)
		_check("and the note changes", held._lantern_note.text != lit_text and held._lantern_note.text.strip_edges() != "")
		_check("dim Lantern: the road icon hides", held.has_method("lantern_route_icon_on") and not held.lantern_route_icon_on())

	## --- Carried to the bottom: the road is finished. ---
	state["tithe_ending_pending"] = "hint"
	_check("a near miss keeps the road", Shell.take_tithe_ending_pending(state) == "hint" and Shell.lantern_trail_showing(state))
	state["tithe_ending_pending"] = "true"
	_check("the true ending is taken once", Shell.take_tithe_ending_pending(state) == "true")
	_check("after the true ending the road is gone", not Shell.lantern_trail_showing(state))
	if held != null:
		held._rebuild()
		_check("and gone from the map", not held.lantern_trail_on() and not held._lantern_note.visible)

	## --- It survives a save and load. ---
	main._campaign.write()
	main._campaign.state["tithe_true_ending_done"] = false
	main._campaign.load_all()
	_check("the finished mark survives a save", bool(main._campaign.state.get("tithe_true_ending_done", false)))
	_done()


func _done() -> void:
	print("LANTERN_TRAIL_FAIL" if failed else "LANTERN_TRAIL_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
