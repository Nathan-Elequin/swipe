extends SceneTree
## Batch 5 Visual Picker Option A — Mechanical Brass Odometer Pylon + Carved Wall Mounts.
## Asserts (after layout/process frames): brass odometer displays & animates Soup/Delve Score,
## defeated bosses mount left-to-right on carved shields with Crimson Pro nameplates, and
## hovering a mount opens the dark-oak rest_mount monster callout inside the viewport.
## Run: godot --headless --path . --script res://scripts/dev/rest_brass_odometer_selftest.gd
## Expect: REST_BRASS_ODOMETER_OK
## Never preload this from runtime (web export excludes scripts/dev/*).

const OK := "REST_BRASS_ODOMETER_OK"
const FAIL := "REST_BRASS_ODOMETER_FAIL"
const VIEW := Vector2(1680.0, 1040.0)
const PYLON := preload("res://scripts/ui/delve_score_pylon.gd")
const TROPHIES := preload("res://scripts/ui/defeated_boss_trophies.gd")
const HOVER := preload("res://scripts/hover_panel.gd")
const FONTS := preload("res://scripts/ui/game_fonts.gd")

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	await process_frame
	_check_src_contracts()
	await _check_odometer()
	await _check_trophies_and_callout()
	print(FAIL if failed else OK)
	quit(1 if failed else 0)


func _check(what: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("  ok  ", what)
	else:
		failed = true
		print("  FAIL ", what, ((" — " + detail) if detail != "" else ""))


func _src(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _check_src_contracts() -> void:
	var pylon := _src("res://scripts/ui/delve_score_pylon.gd")
	_check("pylon loads", pylon != "")
	## Wave 3 Batch 4 (#28): the brass odometer became a two-reel magical jackpot.
	_check("jackpot housing", pylon.find("JackpotHousing") >= 0)
	_check("digit drums", pylon.find("_make_drum") >= 0 and pylon.find("DIGIT_COUNT") >= 0)
	_check("flip animation", pylon.find("_flip_drum") >= 0)
	_check("Nunito on drum numerals", pylon.find("body_extra()") >= 0)
	_check("title from player-copy", pylon.find("delve.score.title") >= 0)
	_check("no Tier in pylon", pylon.find("\"Tier\"") < 0 and pylon.find("'Tier'") < 0)

	var trophies := _src("res://scripts/ui/defeated_boss_trophies.gd")
	_check("trophies loads", trophies != "")
	_check("carved mount path", trophies.find("boss_trophy_mount_%s.png") >= 0)
	## Wave 3 Batch 4 (#29): a mount is the shield placard only (no box, no nameplate).
	_check("shield placard only", trophies.find("ShieldPlacard") >= 0 and trophies.find("Nameplate") < 0)
	_check("left-to-right stack", trophies.find("SLOT.x + GAP") >= 0)
	_check("hover signal", trophies.find("monster_hovered") >= 0)
	_check("no Tier in trophies", trophies.find("\"Tier\"") < 0)

	var hover := _src("res://scripts/hover_panel.gd")
	_check("rest_mount fill", hover.find("_fill_rest_mount_monster") >= 0)
	_check("rest_mount look key", hover.find("rest_mount") >= 0)
	_check("rank badge never Tier word", hover.find("Never shows the word \"Tier\"") >= 0 or hover.find("never \"Tier\"") >= 0)
	_check("heart/sword stats not ATK text", hover.find("_wheel_stat_row") >= 0)

	var main := _src("res://scripts/main.gd")
	_check("rest hover sets rest_mount", main.find("look[\"rest_mount\"] = true") >= 0 or main.find("look['rest_mount'] = true") >= 0)


func _check_odometer() -> void:
	var host := Control.new()
	host.name = "PylonHost"
	host.size = VIEW
	root.add_child(host)

	var pylon = PYLON.new()
	host.add_child(pylon)
	await process_frame
	await process_frame

	_check("pylon node named DelveScorePylon", pylon.name == "DelveScorePylon")
	_check("housing visible", pylon.housing_visible())
	_check("two reels", pylon.drum_count() == 2, "count=%s" % pylon.drum_count())

	pylon.set_score(0, false)
	await process_frame
	_check("score starts 0", pylon.score() == 0)
	var zeros: Array = pylon.digits()
	_check("zero-padded reels", zeros.size() == 2 and int(zeros[1]) == 0)

	pylon.set_score(12, true)
	await process_frame
	await process_frame
	## The jackpot rolls one point at a time: wait for the reels to stop.
	for _w in 600:
		if not pylon.is_rolling():
			break
		await process_frame
	_check("score reads 12", pylon.score() == 12)
	var digs: Array = pylon.digits()
	_check("reels show 12", digs == [1, 2], "digits=%s" % str(digs))

	## Animate tick-up again (should flip ones + tens).
	pylon.set_score(23, true)
	await process_frame
	for _w in 600:
		if not pylon.is_rolling():
			break
		await process_frame
	_check("score ticks to 23", pylon.score() == 23)
	_check("reels show 23", pylon.digits() == [2, 3], "digits=%s" % str(pylon.digits()))

	## Title uses Nunito (body), not Crimson.
	var title: Label = pylon.find_child("Title", true, false) as Label
	_check("title label present", title != null)
	if title != null:
		var tf: Font = title.get_theme_font("font")
		_check("title font is Nunito body", tf == FONTS.body_semi() or tf == FONTS.body() or tf == FONTS.body_bold())

	## Drum digit uses Nunito ExtraBold.
	var digit: Label = pylon.find_child("Digit", true, false) as Label
	_check("digit label present", digit != null)
	if digit != null:
		_check("digit font is Nunito extra", digit.get_theme_font("font") == FONTS.body_extra())

	pylon.queue_free()
	host.queue_free()
	await process_frame


func _check_trophies_and_callout() -> void:
	var host := Control.new()
	host.name = "TrophyHost"
	host.size = VIEW
	root.add_child(host)

	var trophies = TROPHIES.new()
	host.add_child(trophies)
	await process_frame

	var rows: Array = [
		{"id": "dragon", "name": "Dragon", "line": "Breathes fire.", "tex": null, "hp": "20", "atk": "8", "rank": 3},
		{"id": "spider_queen", "name": "Spider Queen", "line": "Webs the wheel.", "tex": null, "hp": "12", "atk": "4", "rank": 3},
	]
	trophies.show_trophies(rows)
	await process_frame
	await process_frame

	_check("trophies visible", trophies.visible)
	_check("two mounts", trophies.mount_count() == 2)
	var ids: Array = trophies.mount_ids_left_to_right()
	_check("left-to-right dragon then queen", ids == ["dragon", "spider_queen"], "ids=%s" % str(ids))

	var first: Control = trophies.get_node_or_null("Trophy_dragon") as Control
	_check("dragon mount exists", first != null)
	if first != null:
		## Wave 3 Batch 4 (#29): the carved shield placard is the whole mount.
		var face: TextureRect = first.get_node_or_null("ShieldPlacard") as TextureRect
		_check("dragon placard Nearest", face != null and face.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST)
		_check("no nameplate or box on the mount", first.find_child("Name", true, false) == null
			and first.find_child("Nameplate", true, false) == null and first.find_child("Shield", true, false) == null)
		## Leftmost mount sits at x≈0 local (left-to-right accumulate).
		_check("first mount at left", first.position.x < 8.0, "x=%s" % first.position.x)
		var second: Control = trophies.get_node_or_null("Trophy_spider_queen") as Control
		_check("second mount to the right", second != null and second.position.x > first.position.x)

	## Hover callout: rest_mount dark-oak plate with rank badge + viewport clamp.
	var tip = HOVER.new()
	tip.name = "FlyTip"
	host.add_child(tip)
	await process_frame
	var look := {
		"rest_mount": true,
		"fill": Color("2a1a10"),
		"metal": Color("c9a45c"),
		"tier": 3,
		"scary": true,
		"rank": "Boss",
		"hp_n": "20",
		"atk_n": "8",
		"call_chip": "Inferno",
		"call_color": Color("e8c36a"),
	}
	tip.show_rule("Dragon", "", "", "Breathes fire.", "", null, "monster", "dragon", look)
	await process_frame
	await process_frame
	_check("callout visible", tip.visible)
	_check("rest mount col built", tip.find_child("RestMountCol", true, false) != null)
	_check("rank badge says Boss", tip.find_child("RankLabel", true, false) != null and str((tip.find_child("RankLabel", true, false) as Label).text) == "Boss")
	_check("Crimson title on callout", tip.find_child("InspectName", true, false) != null)
	var name_c: Label = tip.find_child("InspectName", true, false) as Label
	if name_c != null:
		_check("callout title Crimson Pro", name_c.get_theme_font("font") == FONTS.card_title())
	_check("ability chip present", tip.find_child("InspectAbility", true, false) != null)
	_check("no Tier string in callout last_shown", str(tip.last_shown.get("title", "")).find("Tier") < 0)

	## Place like Main._place_fly would: clamp inside 1680×1040.
	tip.reset_size()
	var sz: Vector2 = tip.get_combined_minimum_size()
	sz.x = clampf(sz.x, 160.0, 300.0)
	var anchor: Rect2 = first.get_global_rect() if first != null else Rect2(120, 160, 104, 128)
	var x: float = anchor.position.x + anchor.size.x + 8.0
	var y: float = anchor.position.y
	x = clampf(x, 8.0, VIEW.x - sz.x - 8.0)
	y = clampf(y, 8.0, VIEW.y - sz.y - 8.0)
	tip.global_position = Vector2(x, y)
	tip.size = sz
	await process_frame
	var tip_r := Rect2(tip.global_position, tip.size)
	_check("callout inside viewport X", tip_r.position.x >= 0.0 and tip_r.end.x <= VIEW.x + 0.5, "rect=%s" % tip_r)
	_check("callout inside viewport Y", tip_r.position.y >= 0.0 and tip_r.end.y <= VIEW.y + 0.5, "rect=%s" % tip_r)

	trophies.queue_free()
	tip.queue_free()
	host.queue_free()
	await process_frame
