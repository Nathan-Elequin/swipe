extends SceneTree
## The rules card: how a fight works, plus the keyword list.
## Run: godot --headless --path . --script res://scripts/dev/rules_card_selftest.gd
## Expect RULES_CARD_OK.

const MAIN_SCENE := "res://scenes/main.tscn"
const CARD := preload("res://scripts/ui/rules_card.gd")
const KEYWORD_DEFS := preload("res://scripts/keyword_defs.gd")

var main: Node
var failed := false


func _initialize() -> void:
	_unit()
	change_scene_to_file(MAIN_SCENE)
	for i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	_check("main boots", main != null)
	if main != null:
		for i in 30:
			await process_frame
		paused = false
		await _in_game()
	print("RULES_CARD_FAIL" if failed else "RULES_CARD_OK")
	quit(1 if failed else 0)


func _unit() -> void:
	var lines: Array[String] = CARD.basics_lines()
	_check("at least ten rules", lines.size() >= 10)
	var all: String = " ".join(lines).to_lower()
	for word in ["spin", "block", "move", "keep", "undo", "10 items", "defeated", "loot"]:
		_check("the basics mention " + word, all.find(word) >= 0)
	var total_chars := 0
	for ln in lines:
		total_chars += ln.length()
		_check("short enough to read at a glance: " + ln.left(30), ln.length() <= 90)
	## B1-46: cut roughly in half from the old ~900-char basics page.
	_check("basics word-count is lean (%d chars)" % total_chars, total_chars <= 550)
	var rows: Array = CARD.keyword_rows()
	_check("keyword list is not empty", rows.size() >= 10)
	for id in KEYWORD_DEFS.all_ids():
		if not KEYWORD_DEFS.player_shows(id):
			for row in rows:
				_check("hidden keyword stays hidden: " + id, str(row[0]) != KEYWORD_DEFS.title_of(id) or KEYWORD_DEFS.def_of(id) != str(row[1]))
		else:
			var cat: String = KEYWORD_DEFS.category_of(id)
			_check("category for " + id, cat == "core" or cat == "items" or cat == "monsters")
	var sorted_ok := true
	for i in range(1, rows.size()):
		if str(rows[i - 1][0]).naturalnocasecmp_to(str(rows[i][0])) > 0:
			sorted_ok = false
	_check("keywords are A to Z", sorted_ok)
	_check("token capsules know Marble", CARD.TOKEN_CARDS.has("marble"))
	_check("token capsules know Curse", CARD.TOKEN_CARDS.has("curse"))
	_check("token capsules know Toll", CARD.TOKEN_CARDS.has("toll"))


func _in_game() -> void:
	var staged: String = str(main.qa_staging_fight(["ogre", "goblin"], "ogre", ["shield"], false))
	_check("fight staged", staged.begins_with("ok"))
	main.in_tutorial = false
	main._sync_log_panel()
	for i in 4:
		await process_frame
	_check("the ? button exists", main.rules_btn != null)
	if main.rules_btn == null:
		return
	main._place_log_overlay()
	_check("? sits just right of the Log button", main.rules_btn.position.x >= main.log_btn.position.x + main.log_btn.size.x and is_equal_approx(main.rules_btn.position.y, main.log_btn.position.y))
	_check("? follows the Log button's visibility", main.rules_btn.visible == main.log_btn.visible)

	var was_paused: bool = paused
	main.rules_btn.pressed.emit()
	await process_frame
	var card = main.rules_card
	_check("pressing ? opens the card", card != null and card.is_open())
	if card == null:
		return
	_check("the game is paused while it is open", paused)
	_check("it opens on the basics", card.page() == "basics" and card.body_text().find("Spin") >= 0)
	var view: Vector2 = main.get_viewport_rect().size
	var pr: Rect2 = card._panel.get_global_rect()
	_check("the card is fully on screen (%s)" % pr, pr.position.x >= 0.0 and pr.position.y >= 0.0 and pr.end.x <= view.x and pr.end.y <= view.y)
	card._tab_keywords.pressed.emit()
	await process_frame
	_check("the keyword tab lists keywords", card.page() == "keywords" and card.body_text().length() > 200)
	card._btn_close.pressed.emit()
	await process_frame
	_check("Close shuts it", not card.is_open())
	_check("the game goes back to how it was", paused == was_paused)

	## From the pause menu.
	main.settings_ui.show_rules = true
	main.settings_ui.open_menu(true)
	await process_frame
	_check("pause menu has How to play in a run", main.settings_ui._btn_rules != null and main.settings_ui._btn_rules.visible)
	main.settings_ui._btn_rules.pressed.emit()
	for i in 120:
		await process_frame
		if card.is_open():
			break
	_check("How to play opens the card", card.is_open())
	_check("and puts the pause menu away", not main.settings_ui.visible)
	for i in 30:
		await process_frame
	_check("the game stays paused behind the card", paused)
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	Input.parse_input_event(esc)
	for i in 3:
		await process_frame
	_check("Esc closes the card", not card.is_open())
	_check("Esc did not also open the pause menu", not main.settings_ui.visible)
	paused = false

	## Never in the tutorial.
	main.in_tutorial = true
	main._open_rules_card()
	_check("the card stays shut in the tutorial", not card.is_open())
	main.settings_ui.show_rules = false
	main.settings_ui.open_menu(true)
	_check("no How to play row in the tutorial", not main.settings_ui._btn_rules.visible)
	main.settings_ui.close_menu()
	main.in_tutorial = false
	paused = false


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
