extends SceneTree
## Map slips retired; living-walker hover capsule restored (lazy build).
## Run: godot --headless --path . --script res://scripts/dev/held_map_hover_selftest.gd
## Expect: HELD_MAP_HOVER_OK

const OK_MARK := "HELD_MAP_HOVER_OK"
const FAIL_MARK := "HELD_MAP_HOVER_FAIL"
const SHELL := preload("res://scripts/campaign_shell.gd")
const CAMPAIGN_MAP := preload("res://scripts/campaign_map.gd")
const HELD := preload("res://scripts/cabin/held_map.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	var src := FileAccess.get_file_as_string("res://scripts/cabin/held_map.gd")
	failed = _check(failed, "no.DareSlip.build", src.find("name = \"DareSlip\"") < 0) or failed
	failed = _check(failed, "no.DailySlip.build", src.find("name = \"DailySlip\"") < 0) or failed
	failed = _check(failed, "lazy.ensure_tag", src.find("_ensure_tag") >= 0) or failed
	failed = _check(failed, "hover.lift", src.find("_body_base_y - 14.0") >= 0) or failed
	failed = _check(failed, "seal.avoid", src.find("SEAL_HALF") >= 0) or failed

	HELD.clear_facing_cache_for_tests()
	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	var map: Control = CAMPAIGN_MAP.new()
	root.add_child(map)
	map.setup()

	var state: Dictionary = SHELL.fresh_state()
	_seed_telegraphs(state, {"b1": ["goblin"]})
	map.show_map(rules, state, _stub_monsters(), {"dare": "Twice in one outing, hit a monster for exactly its HP.", "daily": "20 December"})
	await process_frame
	await process_frame
	var held: Control = map.held_map()
	failed = _check(failed, "held.open", held != null and held.visible) or failed
	failed = _check(failed, "slip.dare.empty", str(held.call("dare_slip_text")) == "") or failed
	failed = _check(failed, "slip.daily.empty", str(held.call("daily_slip_text")) == "") or failed
	failed = _check(failed, "no.DareSlip.node", held.get_node_or_null("Sheet/DareSlip") == null) or failed
	failed = _check(failed, "no.DailySlip.node", held.get_node_or_null("Sheet/DailySlip") == null) or failed
	failed = _check(failed, "walker.spawned", int(held.call("living_monster_count")) == 1) or failed

	var goblin: Node = held.get_node_or_null("Sheet/Monsters/MapMonster_goblin")
	failed = _check(failed, "walker.node", goblin != null) or failed
	failed = _check(failed, "tag.lazy.before", goblin == null or goblin.get_node_or_null("Tag") == null) or failed
	failed = _check(failed, "hover.force", bool(held.call("force_living_hover", "goblin", true))) or failed
	await process_frame
	await process_frame
	failed = _check(failed, "tag.visible", bool(held.call("living_hover_tag_visible", "goblin"))) or failed
	var tag: Control = null
	if goblin != null:
		tag = goblin.get_node_or_null("Tag") as Control
	failed = _check(failed, "tag.built", tag != null) or failed
	if tag != null:
		failed = _check(failed, "tag.has.hp", tag.get_node_or_null("Col/Head/Hp") != null) or failed
		failed = _check(failed, "tag.has.name", tag.get_node_or_null("Col/Head/Name") != null) or failed
		failed = _check(failed, "tag.has.atk", tag.get_node_or_null("Col/Head/Atk") != null) or failed
		failed = _check(failed, "tag.has.ability", tag.get_node_or_null("Col/Ability") != null) or failed
		## Illuminated parchment capsule: ability is RichTextLabel with Option B chips.
		var abl: Node = tag.get_node_or_null("Col/Ability")
		failed = _check(failed, "ability.is.rtl", abl is RichTextLabel) or failed
		if abl is RichTextLabel:
			failed = _check(failed, "ability.chips", str((abl as RichTextLabel).text).find("[bgcolor") >= 0 or str((abl as RichTextLabel).text).find("[color") >= 0) or failed
		## Capsule must not cover the Verdant Hollow seal centre.
		var seal_c: Vector2 = HELD.TRAIL[1]
		var seal := Rect2(
			seal_c - Vector2(HELD.STAMP_HALF, HELD.STAMP_HALF),
			Vector2(HELD.STAMP_SIZE, HELD.STAMP_SIZE)
		)
		var tag_world := Rect2(goblin.position + tag.position, tag.size)
		failed = _check(failed, "tag.clear.of.seal", not tag_world.intersects(seal)) or failed
		## Capsule stays on the sheet.
		failed = _check(
			failed,
			"tag.on.sheet",
			tag_world.position.x >= 0.0
			and tag_world.position.y >= 0.0
			and tag_world.end.x <= HELD.SHEET.x + 1.0
			and tag_world.end.y <= HELD.SHEET.y + 1.0
		) or failed

	failed = _check(failed, "hover.off", bool(held.call("force_living_hover", "goblin", false))) or failed
	await process_frame
	failed = _check(failed, "tag.hidden", not bool(held.call("living_hover_tag_visible", "goblin"))) or failed

	if held != null and held.has_method("_set_living_active"):
		held.call("_set_living_active", false)
	if held != null and held.has_method("_clear_monsters"):
		held.call("_clear_monsters")
	if is_instance_valid(map):
		root.remove_child(map)
		map.free()
	await process_frame
	await process_frame
	HELD.clear_facing_cache_for_tests()
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _seed_telegraphs(state: Dictionary, by_pool: Dictionary) -> void:
	var deals: Dictionary = {}
	for pool in by_pool.keys():
		deals[str(pool)] = {"ids": [], "telegraph": (by_pool[pool] as Array).duplicate()}
	state["next_run"] = {"seed": 1, "deals": deals}


func _stub_monsters() -> Dictionary:
	return {
		"goblin": {
			"name": "Goblin",
			"hp": {"base": 3},
			"atk": {"base": 2},
			"ability": "Cannot take Attack damage.",
			"call_name": "Sneaky",
		}
	}


func _check(failed: bool, label: String, ok: bool) -> bool:
	print(("PASS " if ok else "FAIL ") + label)
	return failed or not ok
