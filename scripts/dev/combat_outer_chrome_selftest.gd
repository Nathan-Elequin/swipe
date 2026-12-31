extends SceneTree
## Combat Stage & HUD — Outer-Chrome-Only Option A (Carved Dark-Oak & Brass).
## Asserts corner utility chrome, slim top biome/dungeon strip, combat-log oak frame,
## edge vignette, and (after layout frames) that the wheel / hub stats / Undo / Take
## positions are unchanged and the new chrome never overlaps the wheel or hotbar.
## Run: godot --headless --path . --script res://scripts/dev/combat_outer_chrome_selftest.gd
## Expect COMBAT_OUTER_CHROME_OK.

const MAIN_SCENE := "res://scenes/main.tscn"
const OUTER := preload("res://scripts/ui/combat_outer_chrome.gd")
const VIEW_FRAME := preload("res://scripts/ui/view_frame.gd")

var failed := false


func _initialize() -> void:
	await _unit_chrome()
	if failed:
		print("COMBAT_OUTER_CHROME_FAIL")
		quit(1)
		return
	await _live_layout()
	if failed:
		print("COMBAT_OUTER_CHROME_FAIL")
		quit(1)
		return
	print("COMBAT_OUTER_CHROME_OK")
	## Skip SceneTree teardown of Main (same late abort pattern as combat_log_capsules).
	OS.kill(OS.get_process_id())


func _unit_chrome() -> void:
	## Corner button styles: oak fill + brass rim + cream Nunito.
	var b := Button.new()
	b.text = "Log"
	root.add_child(b)
	OUTER.dress_corner_button(b, OUTER.CORNER_FONT_PX)
	await process_frame
	var sb: StyleBoxFlat = b.get_theme_stylebox("normal") as StyleBoxFlat
	_check("corner.style", sb != null)
	if sb != null:
		_check("corner.oak", _near(sb.bg_color, OUTER.OAK, 0.06))
		_check("corner.brass", sb.border_width_left >= 2 and _near(sb.border_color, OUTER.BRASS_DIM, 0.08))
	_check("corner.meta", bool(b.get_meta("combat_outer_chrome", false)))
	_check("corner.nunito", b.get_theme_font("font") != null)
	b.queue_free()

	## Log panel: translucent oak + brass.
	var log_sb: StyleBoxFlat = OUTER.log_panel_style()
	_check("log.translucent", log_sb.bg_color.a < 0.85)
	_check("log.brass", log_sb.border_width_left >= 2 and _near(log_sb.border_color, OUTER.BRASS_DIM, 0.08))

	## Strip: existing copy only (splash.chrome.dungeon + biome name).
	var host := Control.new()
	host.size = Vector2(1680, 1040)
	host.custom_minimum_size = Vector2(1680, 1040)
	root.add_child(host)
	var plate: PanelContainer = OUTER.make_biome_strip()
	host.add_child(plate)
	OUTER.refresh_biome_strip(plate, "Verdant Hollow", 2)
	await process_frame
	_check("strip.visible", plate.visible)
	var biome: Label = plate.find_child("BiomeName", true, false) as Label
	var dungeon: Label = plate.find_child("DungeonN", true, false) as Label
	_check("strip.biome", biome != null and biome.text == "Verdant Hollow")
	_check("strip.dungeon", dungeon != null and dungeon.text.find("2") >= 0)
	_check("strip.no_tier", biome != null and biome.text.to_lower().find("tier") < 0)
	_check("strip.no_tier_d", dungeon != null and dungeon.text.to_lower().find("tier") < 0)
	## With a centered wheel avoid-rect, strip must slide into a clear gutter.
	var fake_wheel := Rect2(Vector2(540, 40), Vector2(600, 600))
	OUTER.place_biome_strip(plate, host, fake_wheel)
	await process_frame
	_check("strip.top", plate.position.y <= 12.0)
	_check("strip.in_design", plate.position.x >= 0.0 and plate.position.x + plate.size.x <= 1680.0)
	_check("strip.clear_of_wheel", not OUTER.overlaps_wheel(Rect2(plate.position, plate.size), fake_wheel, 2.0))
	if failed:
		print("strip.debug pos=%s size=%s avoid=%s" % [plate.position, plate.size, fake_wheel])
	## Beside the playtest moon: dock just right of the ring with a small gap.
	var moon := Rect2(Vector2(16, 16), Vector2(78, 78))
	OUTER.place_biome_strip(plate, host, Rect2(), moon)
	await process_frame
	var expect_x: float = moon.position.x + moon.size.x + OUTER.STRIP_BESIDE_GAP
	_check("strip.beside_moon", absf(plate.position.x - expect_x) <= 1.5)
	_check("strip.not_on_moon", plate.position.x >= moon.end.x + OUTER.STRIP_BESIDE_GAP - 1.0)
	_check(
		"strip.beside_clears_wheel",
		not OUTER.overlaps_wheel(Rect2(plate.position, plate.size), fake_wheel, 2.0)
	)
	## Re-place with moon + wheel that would collide if centered — still clear of both.
	OUTER.place_biome_strip(plate, host, fake_wheel, moon)
	await process_frame
	_check("strip.moon_and_wheel_clear", not OUTER.overlaps_wheel(Rect2(plate.position, plate.size), fake_wheel, 2.0))
	_check("strip.moon_and_wheel_off_moon", plate.position.x + 0.5 >= moon.end.x or plate.position.x + plate.size.x <= moon.position.x)

	## Vignette: ignore mouse, named, radial warm edge.
	var vig: TextureRect = OUTER.make_stage_vignette()
	_check("vig.name", vig.name == "CombatOuterVignette")
	_check("vig.ignore", vig.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	_check("vig.tex", vig.texture != null)
	vig.queue_free()
	host.queue_free()
	for _i in 2:
		await process_frame


func _live_layout() -> void:
	## Tip smoke already wires this file by glob; also assert the curated line exists.
	var smoke := FileAccess.get_file_as_string("res://tools/qa/run_tip_smoke.sh")
	_check(
		"tip_smoke.wired",
		smoke.find("combat_outer_chrome_selftest.gd") >= 0
		or smoke.find("scripts/dev/*selftest") >= 0
		or smoke.find("*selftest*.gd") >= 0
	)

	change_scene_to_file(MAIN_SCENE)
	var main: Node = null
	for i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	_check("main.boots", main != null)
	if main == null:
		return
	for i in 20:
		await process_frame
	paused = false

	## Dress markers present on corner utility chrome.
	_check("log_btn.dressed", main.log_btn != null and bool(main.log_btn.get_meta("combat_outer_chrome", false)))
	_check("rules_btn.dressed", main.rules_btn != null and bool(main.rules_btn.get_meta("combat_outer_chrome", false)))
	var copy_btn: Button = main.find_child("CopyHandTag", true, false) as Button
	_check("copy.dressed", copy_btn != null and bool(copy_btn.get_meta("combat_outer_chrome", false)))
	if main.playtest_fab != null and main.playtest_fab.visible:
		_check("fab.dressed", bool(main.playtest_fab.get_meta("combat_outer_chrome", false)))

	var staged: String = str(main.qa_staging_fight(["ogre", "goblin"], "ogre", ["shield"], false))
	_check("fight.staged", staged.begins_with("ok"))
	main.in_tutorial = false
	main.in_delve = true
	## Force campaign chrome path so the strip has a biome name.
	if main._campaign != null:
		main._campaign_on = true
	main._sync_log_panel()
	main._layout_play_field()
	main._sync_combat_outer_chrome()
	for i in 6:
		await process_frame

	_check("wheel.exists", main.wheel_view != null)
	if main.wheel_view == null:
		return

	## Capture locked geometry BEFORE chrome refresh/toggle.
	var wheel_before: Rect2 = main.wheel_view.get_global_rect()
	var undo_before: Rect2 = main.btn_undo.get_global_rect() if main.btn_undo != null else Rect2()
	var take_before: Rect2 = Rect2()
	if main.take_arc != null and main.take_arc.visible:
		take_before = main.take_arc.get_global_rect()
	var hub_before: Vector2 = Vector2.ZERO
	if main.wheel_view.has_method("hub_hearts_global"):
		hub_before = main.wheel_view.hub_hearts_global()

	## Strip + vignette present and inside the design frame.
	var strip: PanelContainer = main.combat_biome_strip as PanelContainer
	_check("strip.exists", strip != null)
	if strip != null:
		main._sync_combat_outer_chrome()
		await process_frame
		await process_frame
		_check("strip.on", strip.visible)
		var sr: Rect2 = strip.get_global_rect()
		var design := Rect2(Vector2.ZERO, VIEW_FRAME.design_size())
		## Convert to play_field-local if needed — strip lives under play_field.
		_check("strip.in_vp", sr.size.x > 8.0 and sr.position.y < 80.0)
		_check("strip.no_wheel", not OUTER.overlaps_wheel(sr, wheel_before))
		var biome: Label = strip.find_child("BiomeName", true, false) as Label
		var dungeon: Label = strip.find_child("DungeonN", true, false) as Label
		_check("strip.no_tier_word", (biome == null or biome.text.to_lower().find("tier") < 0) and (dungeon == null or dungeon.text.to_lower().find("tier") < 0))

	var vig: TextureRect = main.combat_outer_vignette as TextureRect
	_check("vig.exists", vig != null)
	if vig != null:
		_check("vig.on", vig.visible)
		_check("vig.ignore", vig.mouse_filter == Control.MOUSE_FILTER_IGNORE)

	## Combat log frame: brass rim when open.
	if not bool(main._log_open):
		main._toggle_log()
		await process_frame
	_check("log.open", bool(main._log_open))
	if main.log_label != null:
		var lsb: StyleBoxFlat = main.log_label.get_theme_stylebox("panel") as StyleBoxFlat
		_check("log.brass_live", lsb != null and lsb.border_width_left >= 2)
		var lr: Rect2 = main.log_label.get_global_rect()
		_check("log.no_wheel", not OUTER.overlaps_wheel(lr, wheel_before))

	## Hotbar stand-in: ensure strip/log don't overlap the bottom hotbar band.
	if main.hotbar_box != null and main.hotbar_box.is_visible_in_tree():
		var hb: Rect2 = main.hotbar_box.get_global_rect()
		if strip != null and strip.visible:
			_check("strip.no_hotbar", not strip.get_global_rect().intersects(hb))
		if main.log_label != null and main.log_label.visible:
			_check("log.no_hotbar", not main.log_label.get_global_rect().intersects(hb))

	## Toggle log closed/open — wheel / hub / Undo / Take must not move.
	main._toggle_log()
	await process_frame
	await process_frame
	main._layout_play_field()
	await process_frame
	_check("wheel.same_closed", main.wheel_view.get_global_rect() == wheel_before)
	main._toggle_log()
	await process_frame
	await process_frame
	main._layout_play_field()
	await process_frame
	_check("wheel.same_open", main.wheel_view.get_global_rect() == wheel_before)
	if undo_before.size.x > 1.0 and main.btn_undo != null:
		_check("undo.same", main.btn_undo.get_global_rect() == undo_before)
	if take_before.size.x > 1.0 and main.take_arc != null and main.take_arc.visible:
		_check("take.same", main.take_arc.get_global_rect() == take_before)
	if hub_before != Vector2.ZERO and main.wheel_view.has_method("hub_hearts_global"):
		_check("hub.same", main.wheel_view.hub_hearts_global() == hub_before)

	## Source lock: chrome helper never writes Tier into player copy.
	var chrome_src := FileAccess.get_file_as_string("res://scripts/ui/combat_outer_chrome.gd")
	_check("src.no_tier_literal", chrome_src.find("\"Tier\"") < 0 and chrome_src.find("'Tier'") < 0)
	_check("src.wheel_lock_comment", chrome_src.find("NEVER moves/resizes the wheel") >= 0)


func _near(a: Color, b: Color, eps: float = 0.04) -> bool:
	return absf(a.r - b.r) <= eps and absf(a.g - b.g) <= eps and absf(a.b - b.b) <= eps and absf(a.a - b.a) <= eps


func _check(name: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("COMBAT_OUTER_CHROME check failed: ", name)
