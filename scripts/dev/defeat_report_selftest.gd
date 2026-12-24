extends SceneTree
## Defeat screen report: who got you and where, what you lost, how close the haul was.
## Run: godot --headless --path . --script res://scripts/dev/defeat_report_selftest.gd
## Expect DEFEAT_REPORT_OK.

const MAIN_SCENE := "res://scenes/main.tscn"
const REPORT := preload("res://scripts/defeat_report.gd")

var main: Node
var failed := false


func _initialize() -> void:
	_unit()
	await _boot()
	if main == null:
		_check("main boots", false)
	else:
		await _in_game()
	print("DEFEAT_REPORT_FAIL" if failed else "DEFEAT_REPORT_OK")
	quit(1 if failed else 0)


func _unit() -> void:
	var full: Array[String] = REPORT.lines({
		"monster": "Dragon", "area": "Crystal Cavern", "dungeon": 3,
		"items": [{"name": "Stone Wall", "new": true}, {"name": "Shield", "new": false}],
		"board_have": 3, "board_would": 4, "board_quota": 5,
	})
	_check("three lines", full.size() == 3)
	_check("names the monster, area and dungeon", full.size() > 0 and full[0].find("Dragon") >= 0 and full[0].find("Crystal Cavern") >= 0 and full[0].find("3") >= 0)
	_check("lists what was lost, new ones marked", full.size() > 1 and full[1].find("Stone Wall (new)") >= 0 and full[1].find("Shield") >= 0 and full[1].find("Shield (new)") < 0)
	_check("near miss counts the haul", full.size() > 2 and full[2].find("4 of 5") >= 0)

	var fill: Array[String] = REPORT.lines({"monster": "Ogre", "area": "Verdant Hollow", "dungeon": 1, "items": [{"name": "Sai", "new": true}], "board_have": 4, "board_would": 5, "board_quota": 5})
	_check("says when the haul would have finished the board", fill.size() == 3 and fill[2].find("finished") >= 0)

	var empty: Array[String] = REPORT.lines({"monster": "Imp", "area": "Ashen Crypt", "dungeon": 2, "items": []})
	_check("empty hand: two lines, nothing lost", empty.size() == 2 and empty[1].find("nothing") >= 0)

	var no_gain: Array[String] = REPORT.lines({"monster": "Imp", "area": "Ashen Crypt", "dungeon": 2, "items": [{"name": "Shield", "new": false}], "board_have": 2, "board_would": 2, "board_quota": 5})
	_check("no board line when the haul adds nothing", no_gain.size() == 2)

	var done: Array[String] = REPORT.lines({"monster": "Imp", "area": "Ashen Crypt", "dungeon": 2, "items": [{"name": "Sai", "new": true}], "board_have": 5, "board_would": 5, "board_quota": 5})
	_check("no board line when the board is already full", done.size() == 2)

	var many: Array = []
	for i in 8:
		many.append({"name": "Item %d" % i, "new": false})
	var capped: Array[String] = REPORT.lines({"monster": "Imp", "area": "Ashen Crypt", "dungeon": 2, "items": many})
	_check("long hands are capped", capped.size() == 2 and capped[1].find("3 more") >= 0 and capped[1].find("Item 7") < 0)

	var nobody: Array[String] = REPORT.lines({"area": "Ashen Crypt", "dungeon": 2, "items": []})
	_check("no monster: still says where", nobody.size() == 2 and nobody[0].find("Ashen Crypt") >= 0)

	for l in full + fill + empty + capped:
		_check("no unfilled placeholder in: " + l, l.find("{") < 0)


func _boot() -> void:
	change_scene_to_file(MAIN_SCENE)
	for i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	for i in 30:
		await process_frame
	paused = false


func _in_game() -> void:
	var staged: String = str(main.qa_staging_fight(["ogre", "goblin"], "ogre", ["shield", "sai"], false))
	_check("fight staged", staged.begins_with("ok"))
	main.dungeon_index = 2
	var ctx: Dictionary = main._defeat_report_ctx()
	_check("ctx names the facing monster", str(ctx.get("monster", "")).to_lower().find("ogre") >= 0)
	_check("ctx lists both items", (ctx.get("items", []) as Array).size() == 2)
	_check("ctx has the dungeon number", int(ctx.get("dungeon", 0)) == 2)

	## An item used up this fight is not "lost".
	main.hotbar[0]["spent"] = true
	main.hotbar[0]["keep_after"] = false
	var ctx2: Dictionary = main._defeat_report_ctx()
	_check("a used-up item is left out", (ctx2.get("items", []) as Array).size() == 1)
	main.hotbar[0]["spent"] = false

	var spot = main.defeat_spotlight
	_check("defeat screen exists", spot != null)
	if spot == null:
		return
	spot.configure_report(REPORT.lines({"monster": "Dragon", "area": "Crystal Cavern", "dungeon": 3, "items": [{"name": "Stone Wall", "new": true}]}))
	spot.debug_show_settled(main.wheel_view, main.art)
	for i in 5:
		await process_frame
	var root_n: Control = spot.get_node_or_null("Root") as Control
	if root_n != null:
		root_n.size = Vector2(1680, 1040)
	if spot.has_method("_layout"):
		spot._layout()
	for j in 3:
		await process_frame
	_check("report shows on the settled screen", spot.report_text().find("Dragon") >= 0 and spot.report_text().find("Stone Wall (new)") >= 0)
	## Option C: first report line is the Crimson scorecard header; the rest sit under the quote inside the folio.
	var where: Label = spot.get("_where") as Label if spot.get("_where") != null else null
	_check("scorecard header names Dragon", where != null and where.visible and where.text.find("Dragon") >= 0)
	var scorecard: Control = root_n.find_child("Scorecard", true, false) as Control if root_n != null else null
	_check("scorecard folio present", scorecard != null and scorecard.visible)
	var quote_g := (spot._quote_box as Control).get_global_rect() if spot._quote_box != null else Rect2()
	var report_g := (spot._report as Control).get_global_rect() if spot._report != null else Rect2()
	var btn_g := (spot._btn_row as Control).get_global_rect() if spot._btn_row != null else Rect2()
	var card_g := scorecard.get_global_rect() if scorecard != null else Rect2()
	_check("report sits below the quote in the folio", report_g.position.y >= quote_g.position.y)
	_check(
		"report stays inside the scorecard",
		card_g.size != Vector2.ZERO and (card_g.encloses(report_g) or card_g.intersects(report_g))
	)
	_check("buttons sit below the scorecard", btn_g.position.y >= card_g.end.y - 8.0)
	spot.dismiss()
	_check("dismiss clears the report", spot.report_text() == "" and (spot._report == null or not spot._report.visible))

	## Line endings differ between Windows and the Linux build machine: compare on one kind.
	var src := FileAccess.get_file_as_string("res://scripts/main.gd").replace("\r\n", "\n")
	_check("report is gathered before the hand is cleared", src.find("configure_report(DEFEAT_REPORT.lines(_defeat_report_ctx()))") >= 0 and src.find("configure_report(DEFEAT_REPORT.lines(_defeat_report_ctx()))") < src.find("\t_kick_defeat_spotlight(skip_pose)\n\n\n## Facts for the defeat"))


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
