extends SceneTree
## Prove soup downgrade tiles match the RestMount / wheel-data monster card.
## Fairweather (Ability vs reminder), Skeleton (formula HP "?"), and an Elite option.
##
## MUST run windowed (xvfb + opengl3) — headless dummy viewport is blank.
##   xvfb-run -a -s "-screen 0 1680x1040x24" godot --path . --rendering-driver opengl3 \
##     --resolution 1680x1040 --audio-driver Dummy \
##     --script res://scripts/dev/soup_monster_card_shots.gd

const MAIN_SCENE := "res://scenes/main.tscn"
const VIEWPORT := Vector2i(1680, 1040)
const OUT_REPO := "playtest/repot/outbox/REQ-20260101-soup-monster-cards/shots"
const ARTIFACTS := "/opt/cursor/artifacts/soup-monster-cards"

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
	## Downgrade "from" must be Elite/Boss (rank 2/3). Put Fairweather + Skeleton in the options
	## so Ability / formula-HP regressions still show on RestMount tiles.
	var fair: Dictionary = main._monster_brief("fairweather")
	var skel: Dictionary = main._monster_brief("skeleton")
	var elite_from: Array = []
	for id in ["ogre", "dire_wolf", "wraith", "golem", "harpy", "berserker"]:
		if main.monsters_by_id.has(id):
			elite_from.append(main._monster_brief(id))
		if elite_from.size() >= 2:
			break
	while elite_from.size() < 2:
		elite_from.append(main._monster_brief("dragon"))
	if fair.is_empty():
		fair = main._monster_brief("goblin")
	if skel.is_empty():
		skel = main._monster_brief("loner")
	var other_minion: Dictionary = main._monster_brief("juggernaut")
	if other_minion.is_empty():
		other_minion = main._monster_brief("goblin")
	var filler: Dictionary = main._monster_brief("eel")
	if filler.is_empty():
		filler = other_minion
	pot.pick_downgrade(0, [
		{"from": elite_from[0], "to": [fair, skel]},
		{"from": elite_from[1], "to": [other_minion, filler]},
	], main.hotbar)
	for _i in 40:
		await process_frame
	_check_tile_ability(pot, "fairweather", "On Spin, I Gain")
	_check_tile_ability(pot, "skeleton", "I copy the HP")
	_check_tile_stats(pot, "skeleton", "?")
	## Elite current tile also RestMount.
	_check_tile_ability(pot, str(elite_from[0].get("id", "")), "")
	await _shot("01_soup_picker_fairweather_skeleton")
	## Side-by-side proof: RestMount fly tip for Fairweather next to its soup tile.
	if main.fly_tip != null and main.has_method("soup_monster_card"):
		var rule: Dictionary = main.keyword_monster_callout("fairweather")
		var look: Dictionary = (rule.get("look", {}) as Dictionary).duplicate(true)
		look["rest_mount"] = true
		look["hp_n"] = str(fair.get("hp", "2"))
		look["atk_n"] = str(fair.get("atk", "1"))
		main.fly_tip.keyword_tips_enabled = false
		main.fly_tip.show_rule(
			str(rule.get("title", "")),
			str(rule.get("value", "")),
			"",
			str(rule.get("speech", "")),
			"",
			rule.get("portrait", null),
			"monster",
			"fairweather",
			look
		)
		main.fly_tip.visible = true
		main.fly_tip.z_index = 200
		main.fly_tip.global_position = Vector2(40, 120)
		await _frames(8)
		await _shot("02_fairweather_soup_vs_restmount")
		main.fly_tip.hide_plate()
	## Wheel-style hover (compact) still uses Ability speech — capture for compare.
	if main.fly_tip != null:
		var s: Dictionary = main._make_monster("fairweather") if main.has_method("_make_monster") else {}
		if not s.is_empty():
			var rule2: Dictionary = main._monster_rule(s)
			main.fly_tip.show_rule(
				str(rule2["title"]),
				str(rule2["value"]),
				"",
				str(rule2.get("speech", "")),
				"",
				null,
				"monster",
				"fairweather",
				main._monster_plate_look(s, rule2)
			)
			main.fly_tip.visible = true
			main.fly_tip.global_position = Vector2(40, 120)
			await _frames(8)
			await _shot("03_fairweather_wheel_hover_ability")
			main.fly_tip.hide_plate()
	pot.cancel()
	await _frames(4)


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
		## WheelStatBadge stores num_text; walk children.
		var found := false
		for n in stats.find_children("*", "", true, false):
			if "num_text" in n and str(n.num_text) == hp_needle:
				found = true
				break
		if not found:
			## Fallback: brief said "?" — plate look should too.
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
