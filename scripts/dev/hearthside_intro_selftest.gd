extends SceneTree
## Headless checks for Wide Hearthside Dialogue Banner (Visual Picker Option A).
## Run: godot --headless --path . --script res://scripts/dev/hearthside_intro_selftest.gd

const OK_MARK := "HEARTHSIDE_INTRO_OK"
const FAIL_MARK := "HEARTHSIDE_INTRO_FAIL"
const INTRO := preload("res://scripts/playtest_intro.gd")
const HEARTH := preload("res://scripts/ui/hearthside_chrome.gd")
const GameFonts := preload("res://scripts/ui/game_fonts.gd")
const VIEW := Vector2(1680.0, 1040.0)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	await process_frame
	var failed := false
	var rows: Array = []

	failed = _check_source(rows, failed) or failed
	failed = await _check_live(rows, failed) or failed

	for r in rows:
		print(r)
	if failed:
		print("%s: see rows above" % FAIL_MARK)
		quit(1)
	else:
		print(OK_MARK)
		quit(0)


func _check(rows: Array, failed: bool, name: String, ok: bool, detail: String = "") -> bool:
	rows.append("%s %s%s" % ["PASS" if ok else "FAIL", name, (": " + detail) if (not ok and detail != "") else ""])
	return failed or not ok


func _check_source(rows: Array, failed: bool) -> bool:
	var src := FileAccess.get_file_as_string("res://scripts/playtest_intro.gd")
	var chrome := FileAccess.get_file_as_string("res://scripts/ui/hearthside_chrome.gd")
	failed = _check(rows, failed, "chrome.exists", chrome.find("Wide Hearthside") >= 0, "") or failed
	failed = _check(rows, failed, "intro.uses_hearth", src.find("hearthside_chrome.gd") >= 0, "") or failed
	failed = _check(rows, failed, "intro.flip_h", src.find("flip_h = true") >= 0, "") or failed
	failed = _check(rows, failed, "intro.banner_name", src.find("HearthsideBanner") >= 0, "") or failed
	failed = _check(rows, failed, "intro.no_tier", src.find("Tier") < 0 and src.find("ATK") < 0, "") or failed
	failed = _check(rows, failed, "intro.no_swipe_bake",
		src.find("\"Swipe\"") < 0 and src.find("boss-rush") < 0, "") or failed
	## Progression / beats unchanged.
	failed = _check(rows, failed, "beats.playtest.intro.01", src.find("playtest.intro.01") >= 0, "") or failed
	failed = _check(rows, failed, "beats.skip_signal", src.find("signal skipped") >= 0, "") or failed
	failed = _check(rows, failed, "fonts.nunito_body", chrome.find("dress_rtl") >= 0 or chrome.find("GameFonts") >= 0, "") or failed
	failed = _check(rows, failed, "fonts.crimson_speaker", chrome.find("dress_card_title") >= 0 or chrome.find("set_card_title_face") >= 0, "") or failed
	return failed


func _check_live(rows: Array, failed: bool) -> bool:
	var intro = INTRO.new()
	root.add_child(intro)
	intro.setup(null, null, null, null)
	await process_frame
	intro.open_intro()
	await process_frame
	intro.call("_place_talk")
	await process_frame

	failed = _check(rows, failed, "banner.node", intro._talk != null and intro._talk.name == "HearthsideBanner", "") or failed
	failed = _check(rows, failed, "linen.node", intro._linen != null and intro._linen.name == "LinenStrip", "") or failed
	failed = _check(rows, failed, "portrait.well", intro._portrait_well != null, "") or failed
	failed = _check(rows, failed, "portrait.flip_right",
		intro._face != null and intro._face.flip_h == true, str(intro._face.flip_h if intro._face else "?")) or failed

	var ts: Vector2 = intro._talk.size
	failed = _check(rows, failed, "banner.wide",
		ts.x >= 1200.0, str(ts)) or failed
	failed = _check(rows, failed, "banner.strip_height",
		ts.y >= 200.0 and ts.y <= 420.0, str(ts)) or failed
	var vp: Vector2 = intro.get_viewport_rect().size
	if vp.x < 8.0:
		vp = VIEW
	failed = _check(rows, failed, "banner.lower_dock",
		intro._talk.global_position.y >= vp.y * 0.45, str(intro._talk.global_position)) or failed

	## Speaker uses Crimson Pro Bold accent.
	if intro._name != null and intro._name.has_method("set_card_title_face"):
		var lab: Label = intro._name.get_node_or_null("Label") as Label
		var tf: Font = null
		if lab != null:
			tf = lab.get_theme_font("font")
		var crimson_ok := tf != null and (
			tf == GameFonts.card_title()
			or str(tf.resource_path).find("CrimsonPro-Bold") >= 0
		)
		failed = _check(rows, failed, "speaker.crimson", crimson_ok, str(tf.resource_path if tf else "null")) or failed

	## Body uses Nunito via dress_rtl.
	if intro._body != null:
		var bf: Font = intro._body.get_theme_font("normal_font")
		var nunito_ok := bf != null and (
			bf == GameFonts.body()
			or str(bf.resource_path).find("Nunito") >= 0
		)
		failed = _check(rows, failed, "body.nunito", nunito_ok, str(bf.resource_path if bf else "null")) or failed

	## Buttons keep dark ink (readable on parchment).
	if intro._go != null:
		failed = _check(rows, failed, "next.ink",
			intro._go.get_theme_color("font_color") == HEARTH.INK
			or intro._go.get_theme_color("font_color").is_equal_approx(HEARTH.INK),
			str(intro._go.get_theme_color("font_color"))) or failed

	## Title beat: preview above banner, zero overlap.
	while intro.step < 3 and intro.visible:
		intro.call("_advance")
		await process_frame
	for _i in 3:
		intro.call("_place_talk")
		await process_frame
	failed = _check(rows, failed, "title.tag", intro._tag() == "title", str(intro._tag())) or failed
	if intro._panel != null and intro._talk != null:
		var panel_r := Rect2(intro._panel.global_position, intro._panel.size)
		var talk_r := Rect2(intro._talk.global_position, intro._talk.size)
		failed = _check(rows, failed, "title.no_overlap",
			not panel_r.intersects(talk_r), "panel=%s talk=%s" % [panel_r, talk_r]) or failed
		failed = _check(rows, failed, "title.preview_above",
			intro._panel.global_position.y + intro._panel.size.y <= intro._talk.global_position.y + 4.0,
			"panel_end=%s talk_y=%s" % [intro._panel.global_position.y + intro._panel.size.y, intro._talk.global_position.y]) or failed

	## Copy keys still resolve (no rewrite).
	const COPY := preload("res://scripts/player_copy.gd")
	var line1: String = COPY.text("playtest.intro.01", "")
	failed = _check(rows, failed, "copy.intact",
		line1.find("Spinheritance") >= 0 and line1.find("Swipe") < 0, line1.substr(0, 80)) or failed

	intro.queue_free()
	await process_frame
	return failed
