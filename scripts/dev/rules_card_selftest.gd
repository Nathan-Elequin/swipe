extends SceneTree
## The rules card: a right-side drawer with the basics and the keyword list.
## Run: godot --headless --path . --script res://scripts/dev/rules_card_selftest.gd
## Expect RULES_CARD_OK.

const MAIN_SCENE := "res://scenes/main.tscn"
const CARD := preload("res://scripts/ui/rules_card.gd")
const KEYWORD_DEFS := preload("res://scripts/keyword_defs.gd")
const UX := preload("res://scripts/ux_style.gd")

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
	## 3 Laws of the Wheel — separate capsule, not counted in the lean basics budget.
	var laws: Array[String] = CARD.laws_lines()
	_check("three Laws lines", laws.size() == 3)
	_check("Laws title", CARD.laws_title().find("3 Laws") >= 0)
	_check("Law 1 names On Spin before bonus Spin", laws[0].find("On Spin") >= 0 and laws[0].find("bonus Spin") >= 0)
	_check("Law 2 is Full Block = Defeat", laws[1].find("Full Block") >= 0 and laws[1].find("Defeat") >= 0)
	_check("Law 3 is Lose HP bypasses Block", laws[2].find("Lose HP") >= 0 and laws[2].find("Block") >= 0)
	for ln in laws:
		_check("Law line stays short: " + ln.left(40), ln.length() <= 72)
	var rows: Array = CARD.keyword_rows()
	_check("keyword list is not empty", rows.size() >= 10)
	for id in KEYWORD_DEFS.all_ids():
		if not KEYWORD_DEFS.player_shows(id):
			for row in rows:
				_check("hidden keyword stays hidden: " + id, str(row[2]) != id)
		else:
			var cat: String = CARD.keyword_category(id)
			_check("category for " + id, cat == "core" or cat == "items" or cat == "monsters")
	var sorted_ok := true
	for i in range(1, rows.size()):
		if str(rows[i - 1][0]).naturalnocasecmp_to(str(rows[i][0])) > 0:
			sorted_ok = false
	_check("keywords are A to Z", sorted_ok)
	## Ban "Tier" as a progression label. Keyword *bodies* may say "tier" for
	## Common / Uncommon / Rare (live Swap def) — only titles stay clean.
	var tier := RegEx.create_from_string("(?i)\\btier\\b")
	for ln in lines:
		_check("no Tier in the basics: " + ln.left(30), tier.search(ln) == null)
	for ln in laws:
		_check("no Tier in the Laws: " + ln.left(30), tier.search(ln) == null)
	for row in rows:
		_check("no Tier in keyword title " + str(row[2]), tier.search(str(row[0])) == null)
	_check("the drawer is compact (%.0f)" % CARD.DRAWER_W, CARD.DRAWER_W >= 320.0 and CARD.DRAWER_W <= 480.0)
	for token in ["marble", "curse", "toll"]:
		_check("token chips know " + token, CARD.TOKEN_CARDS.has(token))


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
	var wheel_before: Rect2 = main.wheel_view.get_global_rect()
	main.rules_btn.pressed.emit()
	await process_frame
	var card = main.rules_card
	_check("pressing ? opens the card", card != null and card.is_open())
	if card == null:
		return
	await _settle(card)
	_check("the game is paused while it is open", paused)
	_check("it opens on the basics", card.page() == "basics" and card.body_text().find("Spin") >= 0)
	_check("it is a right-side drawer", card.is_right_drawer() and is_equal_approx(card.drawer_width(), CARD.DRAWER_W))
	var view: Vector2 = main.get_viewport_rect().size
	var pr: Rect2 = card._panel.get_global_rect()
	_check("the drawer is fully on screen (%s)" % pr, pr.position.x >= 0.0 and pr.position.y >= 0.0 and pr.end.x <= view.x + 0.5 and pr.end.y <= view.y + 0.5)
	_check("the drawer hugs the right edge (%s)" % pr, absf(pr.end.x - view.x) <= 1.0 and absf(pr.size.x - CARD.DRAWER_W) <= 1.0)
	_check("the dim is soft", is_equal_approx(card._dim.color.a, CARD.DIM_ALPHA) and card._dim.color.a < 0.4)
	_check("the wheel did not move", main.wheel_view.get_global_rect() == wheel_before and main.wheel_view.is_visible_in_tree())
	var title_font: Font = card._title.get_theme_font("font")
	_check("the header is Crimson Pro", title_font != null and title_font.resource_path.find("CrimsonPro") >= 0)
	var laws_panel: Control = card.find_child("LawsCard", true, false) as Control
	_check("Laws card is on The basics", laws_panel != null and laws_panel.visible)
	_check("Laws text is in the page", card.laws_text().find("Full Block") >= 0 and card.body_text().find("Lose HP") >= 0)
	if laws_panel != null:
		var laws_r: Rect2 = laws_panel.get_global_rect()
		_check("Laws card stays inside the drawer (%s)" % laws_r, laws_r.position.x >= pr.position.x - 1.0 and laws_r.end.x <= pr.end.x + 1.0)

	card._tab_keywords.pressed.emit()
	await process_frame
	_check("the keyword tab lists keywords", card.page() == "keywords" and card.body_text().length() > 200)
	_check("Laws card hides on Keywords", laws_panel == null or not laws_panel.visible)
	var capsules: int = card._kw_box.find_children("Cat_*", "PanelContainer", false, false).size()
	_check("keywords sit in category capsules (%d)" % capsules, capsules >= 3)
	var chip: RichTextLabel = _find_rtl(card._kw_box, "kw_")
	_check("keyword chips carry their icons", chip != null and chip.text.find("[img") >= 0 and chip.text.find("[color=") >= 0)
	## Wave 3 (Nathan, 2026-12-26): no tinted highlight box behind a keyword.
	_check("keyword chips have no highlight box", chip != null and chip.text.find("[bgcolor") < 0)
	## Option B: each keyword keeps its own ink (Spin cyan, Defeated purple), not the capsule accent.
	## Attack/Block are player_show:false so they never land in this list — use live Core chips.
	var spin_rtl: RichTextLabel = _find_rtl(card._kw_box, "kw_spin.png")
	var defeated_rtl: RichTextLabel = _find_rtl(card._kw_box, "kw_defeated.png")
	_check(
		"Spin chip uses Option B cyan",
		spin_rtl != null and spin_rtl.text.find(UX.SPIN) >= 0
	)
	_check(
		"Defeated chip uses Option B purple",
		defeated_rtl != null and defeated_rtl.text.find(UX.VAR) >= 0
	)
	_check(
		"Spin and Defeated chip inks differ",
		spin_rtl != null and defeated_rtl != null and UX.SPIN != UX.VAR
	)
	_check("token chips preview a card", _find_rtl(card._kw_box, "[url=token:marble") != null)
	for i in 2:
		await process_frame
	pr = card._panel.get_global_rect()
	_check("the keyword page keeps the drawer width (%s)" % pr, absf(pr.size.x - CARD.DRAWER_W) <= 1.0)

	card._show_token_preview("marble")
	await process_frame
	var preview: Rect2 = card._token_preview.get_global_rect()
	_check("the token preview sits left of the drawer (%s)" % preview, card._token_preview.visible and preview.end.x <= pr.position.x and preview.position.x >= 0.0)

	card._btn_cat_az.pressed.emit()
	await process_frame
	_check("A→Z is one plain list", card.kw_mode() == "az" and card._kw_box.get_child_count() == 1)
	card._btn_cat_az.pressed.emit()
	await process_frame
	_check("clicking the active filter returns to the categories", card.kw_mode() == "cats" and card._kw_box.get_child_count() == 3)

	card._btn_close.pressed.emit()
	await process_frame
	_check("Close shuts it", not card.is_open())
	## Re-open keywords and prove Close never covers Spin (Dec 24 audit screen 16).
	card.open_card("keywords")
	await process_frame
	await process_frame
	var close_btn: Button = card.get("_btn_close")
	var foot: Control = card.find_child("CloseFooter", true, false) as Control
	_check("Close footer present", foot != null and close_btn != null and close_btn.get_parent() == foot)
	## Reuse a fresh name — `spin_rtl` is already declared above for Option B ink checks.
	var spin_row_rtl: RichTextLabel = null
	var kw_box: Control = card.get("_kw_box")
	if kw_box != null:
		for n in kw_box.find_children("*", "RichTextLabel", true, false):
			var rtl: RichTextLabel = n as RichTextLabel
			if rtl != null and str(rtl.get_parsed_text()).findn("Spin") >= 0:
				spin_row_rtl = rtl
				break
	_check("Spin row present for Close clearance", spin_row_rtl != null)
	if spin_row_rtl != null and close_btn != null:
		_check("Close does not cover Spin",
			not spin_row_rtl.get_global_rect().intersects(close_btn.get_global_rect()))
	card.close_card()
	await process_frame
	_check("the game goes back to how it was", paused == was_paused)

	main.rules_btn.pressed.emit()
	await process_frame
	_check("? opens it again", card.is_open())
	main.rules_btn.pressed.emit()
	await process_frame
	_check("? a second time closes it", not card.is_open())
	_check("the toggle leaves the game as it was", paused == was_paused)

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


## Headless frames are short, so wait for the slide itself, then snap to the docked spot.
func _settle(card) -> void:
	for i in 600:
		if absf(card._panel.offset_left + CARD.DRAWER_W) < 1.0:
			break
		await process_frame
	_check("the drawer slides into place", absf(card._panel.offset_left + CARD.DRAWER_W) < 1.0)
	card._panel.offset_left = -CARD.DRAWER_W
	card._panel.offset_right = 0.0
	await process_frame


## The first RichTextLabel under `node` whose BBCode contains `needle`.
func _find_rtl(node: Node, needle: String) -> RichTextLabel:
	for child in node.get_children():
		if child is RichTextLabel and (child as RichTextLabel).text.find(needle) >= 0:
			return child
		var found: RichTextLabel = _find_rtl(child, needle)
		if found != null:
			return found
	return null


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
