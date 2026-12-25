extends SceneTree
## Carved Tabletop Crest Menu (Visual Picker Option A) — pause + Give Up chrome.
## Run: godot --headless --path . --script res://scripts/dev/carved_pause_menu_selftest.gd
## Expect: CARVED_PAUSE_MENU_OK

const OK := "CARVED_PAUSE_MENU_OK"
const FAIL := "CARVED_PAUSE_MENU_FAIL"
const VIEW := Vector2(1680.0, 1040.0)
const SETTINGS := preload("res://scripts/settings_menu.gd")
const Crest := preload("res://scripts/ui/carved_crest_chrome.gd")
const GameFonts := preload("res://scripts/ui/game_fonts.gd")

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	await process_frame
	_check_src_rules()
	await _check_live_menu()
	print(FAIL if failed else OK)
	quit(1 if failed else 0)


func _check(what: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("  ok  ", what)
	else:
		failed = true
		print("  FAIL ", what, ((" — " + detail) if detail != "" else ""))


func _check_src_rules() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/settings_menu.gd")
	var chrome := FileAccess.get_file_as_string("res://scripts/ui/carved_crest_chrome.gd")
	_check("settings_menu uses carved crest chrome", src.find("carved_crest_chrome.gd") >= 0)
	_check("settings_menu builds OakShell", src.find('name = "OakShell"') >= 0)
	_check("settings_menu builds CrestHeader", src.find('name = "CrestHeader"') >= 0)
	_check("settings_menu builds TableInset", src.find('name = "TableInset"') >= 0)
	_check("give-up uses danger dress", src.find("dress_danger_button") >= 0)
	_check("give-up uses safe dress", src.find("dress_safe_button") >= 0)
	_check("chrome has oak panel style", chrome.find("oak_panel_style") >= 0)
	_check("chrome has crest header style", chrome.find("crest_header_style") >= 0)
	_check("chrome has inset style", chrome.find("inset_style") >= 0)
	_check("chrome crest title uses Crimson Pro", chrome.find("dress_card_title") >= 0 or chrome.find("set_card_title_face") >= 0)
	_check("chrome menu buttons use Nunito dress_title", chrome.find("GameFonts.dress_title") >= 0)
	## No player-facing Tier / Swipe / boss-rush baked into chrome.
	_check("chrome has no Tier string", chrome.find("Tier") < 0)
	_check("chrome has no Swipe string", chrome.find("Swipe") < 0)
	_check("chrome has no boss-rush string", chrome.find("boss-rush") < 0)
	## Behavior strings still present (copy keys, not invented).
	_check("pause collect order preserved",
		src.find("_btn_resume, _btn_tutorial, _btn_tutorial_short, _btn_rules, _btn_settings, _btn_give_up, _btn_quit") >= 0)
	_check("editor chrome still gated on not in_run",
		src.find("_editor_row.visible = (not _in_run)") >= 0)


func _check_live_menu() -> void:
	var menu = SETTINGS.new()
	menu.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(menu)
	menu.setup(null)
	menu.show_rules = true
	menu.open_menu(true)
	await process_frame
	await process_frame

	var board: Control = menu.get("_board")
	_check("board present", board != null)
	if board != null:
		_check("board footprint 800×720",
			is_equal_approx(board.size.x, 800.0) and is_equal_approx(board.size.y, 720.0),
			"size=%s" % board.size)
		## Fully inside 1680×1040 with ≥48 px margin (Dec 24 audit screen 14).
		var br: Rect2 = Rect2(board.position, board.size)
		_check("board top inside viewport", br.position.y >= 48.0 - 0.5,
			"y=%.1f" % br.position.y)
		_check("board bottom inside viewport", br.end.y <= VIEW.y - 48.0 + 0.5,
			"end=%.1f" % br.end.y)
		_check("board left inside viewport", br.position.x >= 48.0 - 0.5,
			"x=%.1f" % br.position.x)
		_check("board right inside viewport", br.end.x <= VIEW.x - 48.0 + 0.5,
			"end=%.1f" % br.end.x)
		_check("OakShell present", board.find_child("OakShell", true, false) != null)
		_check("CrestHeader present", board.find_child("CrestHeader", true, false) != null)
		_check("TableInset present", board.find_child("TableInset", true, false) != null)
	## Developer Mode stays hidden without `--dev-menu`.
	var dev_btn = menu.get("_btn_dev")
	_check("Developer Mode hidden without --dev-menu", dev_btn == null or not bool(dev_btn.visible))
	var menu_src := FileAccess.get_file_as_string("res://scripts/settings_menu.gd")
	_check("Developer Mode gated on --dev-menu", menu_src.find("--dev-menu") >= 0 and menu_src.find("_dev_menu_enabled") >= 0)

	var title = menu.get("_title")
	_check("crest title present", title != null)
	if title != null:
		Crest.dress_crest_title(title)
		## Dec 25: crest reads "Paused"; Settings button stays "Settings".
		var crest_txt := ""
		if title.has_method("get") and title.get("_label") != null:
			crest_txt = str((title.get("_label") as Label).text)
		elif title is Label:
			crest_txt = str((title as Label).text)
		else:
			crest_txt = str(title.get("text")) if title.get("text") != null else str(title)
		_check("crest title is Paused", crest_txt.findn("Paused") >= 0, crest_txt)
		_check("crest title is not Settings", crest_txt.findn("Settings") < 0, crest_txt)
		var lab: Label = null
		if title.has_method("get") and title.get("_label") != null:
			lab = title.get("_label") as Label
		elif title is Label:
			lab = title as Label
		if lab != null:
			var f: Font = lab.get_theme_font("font")
			var path := str(f.resource_path) if f else ""
			_check("crest title is Crimson Pro",
				path.find("CrimsonPro-Bold") >= 0 or f == GameFonts.card_title(),
				path)
	var settings_btn: Button = menu.get("_btn_settings")
	_check("Settings button present", settings_btn != null)
	if settings_btn != null:
		_check("Settings button says Settings",
			str(settings_btn.text).findn("Settings") >= 0
			and str(settings_btn.text).findn("Paused") < 0,
			str(settings_btn.text))

	var resume_btn: Button = menu.get("_btn_resume")
	_check("in-run Resume visible", resume_btn != null and resume_btn.visible)
	if resume_btn != null:
		_check("Resume has carved_crest meta", bool(resume_btn.get_meta("carved_crest", false)))
		var rf: Font = resume_btn.get_theme_font("font")
		var rpath := str(rf.resource_path) if rf else ""
		_check("Resume button is Nunito",
			rpath.find("Nunito") >= 0 or rf == GameFonts.display() or rf == GameFonts.body_bold(),
			rpath)
		## No Tier in button face.
		_check("Resume text has no Tier", str(resume_btn.text).find("Tier") < 0)

	## Open Give Up confirm and check destructive vs safe.
	menu._on_give_up()
	await process_frame
	var confirm: Control = menu.get("_confirm")
	var yes_btn: Button = menu.get("_confirm_yes")
	var no_btn: Button = menu.get("_confirm_no")
	_check("Give Up confirm visible", confirm != null and confirm.visible)
	_check("confirm Yes is danger", yes_btn != null and bool(yes_btn.get_meta("carved_danger", false)))
	_check("confirm No is safe", no_btn != null and bool(no_btn.get_meta("carved_safe", false)))
	if yes_btn != null and no_btn != null:
		var yes_sb: StyleBox = yes_btn.get_theme_stylebox("normal")
		var no_sb: StyleBox = no_btn.get_theme_stylebox("normal")
		_check("Yes uses StyleBoxFlat danger", yes_sb is StyleBoxFlat)
		_check("No uses StyleBoxFlat safe", no_sb is StyleBoxFlat)
		if yes_sb is StyleBoxFlat and no_sb is StyleBoxFlat:
			var ybg: Color = (yes_sb as StyleBoxFlat).bg_color
			var nbg: Color = (no_sb as StyleBoxFlat).bg_color
			_check("Yes bg is ember (not parchment)", ybg.r > 0.3 and ybg.g < 0.35,
				"yes=%s" % ybg)
			_check("No bg is parchment-ish", nbg.r > 0.8 and nbg.g > 0.8,
				"no=%s" % nbg)

	## Cancel confirm; cabin pause still hides Give up.
	menu._on_give_up_no()
	await process_frame
	menu.visible = false
	paused = false
	menu.open_menu(false)
	await process_frame
	var give_btn = menu.get("_btn_give_up")
	_check("cabin pause hides Give up", give_btn == null or not give_btn.visible)
	paused = false
	menu.queue_free()
	await process_frame
