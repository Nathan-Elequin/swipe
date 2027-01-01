extends SceneTree
## Soup downgrade picker shots: enlarged RestMount tiles, no prompt line.
## Captures a 2-source Boss case (Death Bell + Vampire style) and a 1-source Elite case.
##
## MUST run windowed (xvfb + opengl3) — headless dummy viewport is blank.
##   xvfb-run -a -s "-screen 0 1680x1040x24" godot --path . --rendering-driver opengl3 \
##     --resolution 1680x1040 --audio-driver Dummy \
##     --script res://scripts/dev/soup_monster_card_shots.gd

const MAIN_SCENE := "res://scenes/main.tscn"
const VIEWPORT := Vector2i(1680, 1040)
const OUT_REPO := "playtest/repot/outbox/REQ-20260101-soup-picker-enlarge/shots"
const ARTIFACTS := "/opt/cursor/artifacts/soup-picker-enlarge"

var main: Node
var _failed := false


func _initialize() -> void:
	DisplayServer.window_set_size(VIEWPORT)
	var saves := OS.get_user_data_dir().to_lower()
	if saves.find("/temp/") < 0 and saves.find("/tmp") < 0:
		print("SOUP_MONSTER_CARD_SHOTS_FAIL refuse: save folder is not a temp sandbox (%s)" % saves)
		quit(1)
		return
	change_scene_to_file(MAIN_SCENE)
	for i in 300:
		await process_frame
		main = root.get_node_or_null("Main")
		if main != null and main.get("_campaign") != null:
			break
	if main == null:
		print("SOUP_MONSTER_CARD_SHOTS_FAIL boot")
		quit(1)
		return
	await _frames(20)
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier", "home_cabin"]:
		if main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false
	paused = false
	main.descent_save_headless = true
	DirAccess.make_dir_recursive_absolute(OUT_REPO)
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	await _capture()
	print("SOUP_MONSTER_CARD_SHOTS_FAIL" if _failed else "SOUP_MONSTER_CARD_SHOTS_OK")
	quit(1 if _failed else 0)


func _capture() -> void:
	var pot = main.rope_exit.soup
	main.phase = "rest"
	main._reset_soup_for_rest()
	main._refresh()
	await _frames(10)

	## --- 2-source Boss case (Nathan screenshot shape) ---
	var death: Dictionary = _brief_prefer(["death_bell", "dragon", "lich", "hydra"])
	var vamp: Dictionary = _brief_prefer(["vampire", "beholder", "minotaur", "golem"])
	var cloud: Dictionary = _brief_prefer(["cloud_of_daggers", "ogre", "dire_wolf", "wraith"])
	var fungal: Dictionary = _brief_prefer(["fungal_colony", "harpy", "berserker", "golem"])
	var book: Dictionary = _brief_prefer(["bookworm", "skeleton", "fairweather", "eel"])
	var shark: Dictionary = _brief_prefer(["shark", "juggernaut", "loner", "goblin"])
	pot.pick_downgrade(0, [
		{"from": death, "to": [cloud, fungal]},
		{"from": vamp, "to": [book, shark]},
	], main.hotbar)
	for _i in 90:
		await process_frame
	_assert_picker(pot, "boss2", true)
	_assert_prompt(pot, "Boss")
	_assert_clear_of_chrome(pot)
	_assert_no_tile_overlap(pot)
	_assert_ability_unclipped(pot)
	_assert_uses_mid_band(pot)
	await _shot("01_staged_boss_two_sources")
	pot.cancel()
	await _frames(6)

	## --- 1-source Elite case (2 options → side-by-side row, prefer 2×) ---
	var elite: Dictionary = _brief_prefer(["ogre", "dire_wolf", "wraith", "harpy"])
	var m1: Dictionary = _brief_prefer(["fairweather", "skeleton", "goblin"])
	var m2: Dictionary = _brief_prefer(["skeleton", "eel", "loner", "juggernaut"])
	pot.pick_downgrade(0, [
		{"from": elite, "to": [m1, m2]},
	], main.hotbar)
	for _i in 50:
		await process_frame
	_assert_picker(pot, "elite1", false)
	_assert_prompt(pot, "Elite")
	_assert_clear_of_chrome(pot)
	_assert_no_tile_overlap(pot)
	_assert_ability_unclipped(pot)
	var saw_large := false
	for tile in _tiles(pot):
		var sc: float = float(tile.get_meta("plate_scale")) if tile.has_meta("plate_scale") else 0.0
		var bw: float = float(tile.get_meta("plate_boost_w")) if tile.has_meta("plate_boost_w") else tile.size.x
		if sc >= 1.99 or bw >= 500.0 or tile.size.x >= 500.0:
			saw_large = true
			break
	if not saw_large:
		print("SOUP_MONSTER_CARD_SHOTS_FAIL elite1 cards not enlarged (want 2× or ≥500px)")
		_failed = true
	else:
		print("ok elite1 enlarged cards")
	await _shot("02_staged_elite_one_source")
	pot.cancel()
	await _frames(4)

	## --- 1-source Elite with 3 options (row or 2+1 grid, never overlapping) ---
	var elite3: Dictionary = _brief_prefer(["ogre", "dire_wolf", "wraith", "harpy"])
	var o1: Dictionary = _brief_prefer(["fairweather", "goblin", "eel"])
	var o2: Dictionary = _brief_prefer(["skeleton", "loner", "shark"])
	var o3: Dictionary = _brief_prefer(["bookworm", "fungal_colony", "cloud_of_daggers", "juggernaut"])
	pot.pick_downgrade(0, [
		{"from": elite3, "to": [o1, o2, o3]},
	], main.hotbar)
	for _i in 60:
		await process_frame
	_assert_picker(pot, "elite3", false)
	_assert_prompt(pot, "Elite")
	_assert_clear_of_chrome(pot)
	_assert_no_tile_overlap(pot)
	_assert_ability_unclipped(pot)
	if _tiles(pot).size() < 4:
		print("SOUP_MONSTER_CARD_SHOTS_FAIL elite3 expected 4 tiles got %d" % _tiles(pot).size())
		_failed = true
	else:
		print("ok elite3 RestMount tiles (%d)" % _tiles(pot).size())
	await _shot("03_staged_elite_three_options")
	pot.cancel()
	await _frames(4)

	## Keep Ability regression coverage from the RestMount match pass.
	var fair: Dictionary = main._monster_brief("fairweather")
	var skel: Dictionary = main._monster_brief("skeleton")
	if fair.is_empty():
		fair = main._monster_brief("goblin")
	if skel.is_empty():
		skel = main._monster_brief("loner")
	var elite_from: Dictionary = _brief_prefer(["ogre", "dire_wolf", "wraith"])
	pot.pick_downgrade(0, [
		{"from": elite_from, "to": [fair, skel]},
	], main.hotbar)
	for _i in 40:
		await process_frame
	_check_tile_ability(pot, "fairweather", "On Spin, I Gain")
	_check_tile_ability(pot, "skeleton", "I copy the HP")
	_check_tile_stats(pot, "skeleton", "?")
	_assert_no_tile_overlap(pot)
	_assert_ability_unclipped(pot)
	await _shot("04_staged_fairweather_skeleton_ability")
	pot.cancel()
	await _frames(4)


func _brief_prefer(ids: Array) -> Dictionary:
	for id in ids:
		if main.monsters_by_id.has(id):
			var b: Dictionary = main._monster_brief(str(id))
			if not b.is_empty():
				return b
	## Last resort: any live monster.
	for id in main.monsters_by_id:
		if str(main.monsters_by_id[id].get("status", "")) == "live":
			return main._monster_brief(str(id))
	return {}


func _assert_prompt(pot, rank_word: String) -> void:
	var got: String = str(pot._heading.text).strip_edges()
	var want := "Pick what the %s becomes." % rank_word
	if not pot._heading.visible or got != want:
		print("SOUP_MONSTER_CARD_SHOTS_FAIL prompt want '%s' got visible=%s text='%s'" % [want, pot._heading.visible, got])
		_failed = true
		return
	if got.to_lower().find("feels funny") >= 0 or got.to_lower().find("had some soup") >= 0:
		print("SOUP_MONSTER_CARD_SHOTS_FAIL old soup prompt still present: %s" % got)
		_failed = true
		return
	print("ok prompt line: %s" % got)


func _assert_picker(pot, label: String, want_two_trees: bool) -> void:
	var tiles: Array = _tiles(pot)
	if tiles.is_empty():
		print("SOUP_MONSTER_CARD_SHOTS_FAIL %s no tiles" % label)
		_failed = true
		return
	var trees: int = pot._trees.get_child_count()
	if want_two_trees and trees < 2:
		print("SOUP_MONSTER_CARD_SHOTS_FAIL %s expected 2 trees got %d" % [label, trees])
		_failed = true
	elif not want_two_trees and trees != 1:
		print("SOUP_MONSTER_CARD_SHOTS_FAIL %s expected 1 tree got %d" % [label, trees])
		_failed = true
	for tile in tiles:
		if tile.find_child("RestMountCol", true, false) == null:
			print("SOUP_MONSTER_CARD_SHOTS_FAIL %s missing RestMount" % label)
			_failed = true
			return
	print("ok %s RestMount tiles (%d)" % [label, tiles.size()])


func _assert_clear_of_chrome(pot) -> void:
	var blocked: Array = [
		pot.BIOME_CLEAR,
		pot.WILL_CLEAR,
		pot.WAITING_CLEAR,
		pot.DELVE_CLEAR,
		pot.POT_HIT,
		pot.SPROUT_CLEAR,
		pot.FEEDBACK_CLEAR,
		pot.HEAD_CLEAR,
	]
	## Live heading rect too — cards covered it once this morning.
	if pot._heading != null and pot._heading.visible:
		blocked.append(Rect2(pot._heading.global_position, pot._heading.size))
	for tile in _tiles(pot):
		var r := Rect2(tile.global_position, tile.size)
		for b in blocked:
			if r.intersects(b as Rect2):
				print("SOUP_MONSTER_CARD_SHOTS_FAIL tile hit chrome %s at %s" % [b, r])
				_failed = true
				return
	print("ok tiles clear of chrome / pot / Sprout / Feedback / prompt")


func _assert_no_tile_overlap(pot) -> void:
	var tiles: Array = _tiles(pot)
	for i in tiles.size():
		var a := Rect2(tiles[i].global_position, tiles[i].size)
		for j in range(i + 1, tiles.size()):
			var b := Rect2(tiles[j].global_position, tiles[j].size)
			if a.intersects(b):
				print("SOUP_MONSTER_CARD_SHOTS_FAIL tiles overlap %s vs %s" % [a, b])
				_failed = true
				return
	print("ok no tile overlap")


func _assert_ability_unclipped(pot) -> void:
	for tile in _tiles(pot):
		var body: RichTextLabel = tile.find_child("InspectBody", true, false) as RichTextLabel
		if body == null:
			print("SOUP_MONSTER_CARD_SHOTS_FAIL missing InspectBody")
			_failed = true
			return
		var got: String = body.get_parsed_text().strip_edges()
		if got == "":
			print("SOUP_MONSTER_CARD_SHOTS_FAIL empty Ability text")
			_failed = true
			return
		var max_w: float = maxf(80.0, tile.size.x - 16.0)
		## Stock RestMount locks body at 324 — that must be overridden in narrower slots.
		if body.custom_minimum_size.x > max_w + 2.0:
			print("SOUP_MONSTER_CARD_SHOTS_FAIL Ability wrap width %.0f > slot %.0f text=%s" % [body.custom_minimum_size.x, max_w, got.substr(0, 48)])
			_failed = true
			return
		var bh: float = maxf(body.size.y, body.get_content_height())
		var bottom: float = body.global_position.y + bh
		if bottom > tile.global_position.y + tile.size.y + 2.0:
			print("SOUP_MONSTER_CARD_SHOTS_FAIL Ability clipped vertically bottom=%.0f tile_end=%.0f text=%s" % [bottom, tile.global_position.y + tile.size.y, got.substr(0, 48)])
			_failed = true
			return
	print("ok Ability text fully inside each card")


func _assert_uses_mid_band(pot) -> void:
	## 2-source Boss: span most of the open band (not a narrow centre column).
	var tiles: Array = _tiles(pot)
	if tiles.is_empty():
		return
	var min_x := 9999.0
	var max_x := 0.0
	for tile in tiles:
		min_x = minf(min_x, tile.global_position.x)
		max_x = maxf(max_x, tile.global_position.x + tile.size.x)
	var span: float = max_x - min_x
	if min_x > 280.0 or span < 1100.0:
		print("SOUP_MONSTER_CARD_SHOTS_FAIL mid-band unused min_x=%.0f span=%.0f (want ≤280 and ≥1100)" % [min_x, span])
		_failed = true
	else:
		print("ok mid-band used (min_x=%.0f span=%.0f)" % [min_x, span])


func _check_tile_ability(pot, id: String, needle: String) -> void:
	if id == "":
		return
	for tile in _tiles(pot):
		var brief: Dictionary = tile.get_meta("brief") if tile.has_meta("brief") else {}
		if str(brief.get("id", "")) != id:
			continue
		var body: RichTextLabel = tile.find_child("InspectBody", true, false) as RichTextLabel
		var got: String = body.get_parsed_text() if body != null else ""
		var mount: Node = tile.find_child("RestMountCol", true, false)
		var stats: Node = tile.find_child("RestMountStats", true, false)
		var ok_text: bool = needle == "" or got.find(needle) >= 0
		if mount == null or stats == null or not ok_text:
			print("SOUP_MONSTER_CARD_SHOTS_FAIL %s ability (mount=%s stats=%s got=%s)" % [id, mount != null, stats != null, got])
			_failed = true
		else:
			print("ok %s RestMount tile%s" % [id, (" Ability" if needle != "" else "")])
		return
	print("SOUP_MONSTER_CARD_SHOTS_FAIL missing tile %s" % id)
	_failed = true


func _check_tile_stats(pot, id: String, hp_needle: String) -> void:
	for tile in _tiles(pot):
		var brief: Dictionary = tile.get_meta("brief") if tile.has_meta("brief") else {}
		if str(brief.get("id", "")) != id:
			continue
		var stats: Node = tile.find_child("RestMountStats", true, false)
		if stats == null:
			print("SOUP_MONSTER_CARD_SHOTS_FAIL %s missing RestMountStats" % id)
			_failed = true
			return
		var found := false
		for n in stats.find_children("*", "", true, false):
			if "num_text" in n and str(n.num_text) == hp_needle:
				found = true
				break
		if not found:
			found = str(brief.get("hp", "")) == hp_needle
		if not found:
			print("SOUP_MONSTER_CARD_SHOTS_FAIL %s formula HP not %s" % [id, hp_needle])
			_failed = true
		else:
			print("ok %s formula HP %s" % [id, hp_needle])
		return


func _tiles(pot) -> Array:
	var out: Array = []
	if pot == null or pot._trees == null:
		return out
	for group in pot._trees.get_children():
		for ch in group.get_children():
			if ch is PanelContainer and (ch as PanelContainer).has_meta("brief"):
				out.append(ch)
	return out


func _shot(name: String) -> void:
	await process_frame
	await process_frame
	var img: Image = root.get_viewport().get_texture().get_image() if root.get_viewport() != null else null
	if img == null:
		print("shot skipped (no viewport): ", name)
		_failed = true
		return
	var file := "%s.png" % name
	img.save_png("%s/%s" % [OUT_REPO, file])
	img.save_png("%s/%s" % [ARTIFACTS, file])
	print("shot ", file)


func _frames(n: int) -> void:
	for i in n:
		await process_frame
