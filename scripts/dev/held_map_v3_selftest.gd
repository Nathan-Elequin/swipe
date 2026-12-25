extends SceneTree
## Map v4 B plate + scaled badges/stamps/walkers; no START HERE; no code biome names.
## Run: godot --headless --path . --script res://scripts/dev/held_map_v3_selftest.gd
## Expect: HELD_MAP_V3_OK

const OK_MARK := "HELD_MAP_V3_OK"
const FAIL_MARK := "HELD_MAP_V3_FAIL"
const SHELL := preload("res://scripts/campaign_shell.gd")
const CAMPAIGN_MAP := preload("res://scripts/campaign_map.gd")
const HELD := preload("res://scripts/cabin/held_map.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	var src := FileAccess.get_file_as_string("res://scripts/cabin/held_map.gd")
	failed = _check(failed, "plate.v4b", src.find("map_in_hands_v4b.png") >= 0) or failed
	failed = _check(failed, "plate.v3.fallback", src.find("map_in_hands_v3.png") >= 0) or failed
	failed = _check(failed, "badge.size.220", src.find("Vector2(220, 220)") >= 0) or failed
	failed = _check(failed, "stamp.size.70", src.find("STAMP_SIZE := 70.0") >= 0) or failed
	failed = _check(failed, "route.trim.108", src.find("ROUTE_TRIM := 108.0") >= 0) or failed
	failed = _check(failed, "walker.scale.1", src.find("BODY_SCALE_IDLE := Vector2(1.0, 1.0)") >= 0) or failed
	failed = _check(failed, "badges.helper", src.find("func _add_badge") >= 0) or failed
	failed = _check(failed, "no.start_banner.fn", src.find("func _add_start_banner") < 0) or failed
	failed = _check(failed, "route.trim", src.find("ROUTE_TRIM") >= 0) or failed
	failed = _check(failed, "slips.still.gone", src.find("name = \"DareSlip\"") < 0) or failed
	failed = _check(failed, "map_words.off", FileAccess.get_file_as_string("res://scripts/cabin/map_words.gd").find("const PRINT := false") >= 0) or failed

	HELD.clear_facing_cache_for_tests()
	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	## The five-of-a-cabinet rules, kept behind Grandpa's Will's switch.
	rules["will"]["on"] = false
	var map: Control = CAMPAIGN_MAP.new()
	root.add_child(map)
	map.setup()

	## Fogged Shadow: portals through Ashen (Cinder known); do not fill Cinder quota.
	var fogged: Dictionary = SHELL.fresh_state()
	_fill_pool(rules, fogged, "b1", 5)
	_fill_pool(rules, fogged, "b2", 5)
	_fill_pool(rules, fogged, "b3", 5)
	SHELL.open_portal(rules, fogged, "b1")
	SHELL.open_portal(rules, fogged, "b2")
	SHELL.open_portal(rules, fogged, "b3")
	_seed_telegraphs(fogged, {"b1": ["goblin"], "b2": ["bandit"], "b3": ["dragon"], "b4": ["ogre"]})
	map.show_map(rules, fogged, _stub_monsters(), {"web_idle_budget": true, "reduce_motion": true})
	await process_frame
	await process_frame
	var held: Control = map.held_map()
	failed = _check(failed, "held.open", held != null and held.visible) or failed
	failed = _check(failed, "plate.v3.loaded", bool(held.get("_badges_carry_names"))) or failed
	## Illuminated Parchment Chart chrome (Option A) rides on the v4 B plate.
	failed = _check(failed, "illuminated.folio", held.get_node_or_null("Sheet/IlluminatedFolio") != null) or failed
	failed = _check(failed, "lantern.stops", held.get_node_or_null("Sheet/LanternStops") != null) or failed
	failed = _check(failed, "no.LaunchHit_start", _pins(held).get_node_or_null("LaunchHit_start") == null) or failed
	failed = _check(failed, "badge.verdant", _has_badge(held, "verdant_hollow")) or failed
	failed = _check(failed, "badge.cinder.known", _has_badge(held, "cinder_forge")) or failed
	failed = _check(failed, "badge.shadow.fogged", _has_badge(held, "shadow_abyss")) or failed
	failed = _check(failed, "badge.endless", _has_badge(held, "endless")) or failed
	failed = _check(failed, "stamp.centred.verdant", _stamp_centred_on_badge(held, "b1", "verdant_hollow")) or failed
	failed = _check(failed, "fog.shadow", _pins(held).get_node_or_null("Fog_b5") != null) or failed
	failed = _check(failed, "shadow.not.launchable", _pins(held).get_node_or_null("LaunchHit_b5") == null) or failed
	failed = _check(failed, "fogged.badge.tex", _badge_uses_fogged_tex(held, "shadow_abyss")) or failed
	failed = _check(failed, "endless.sealed.stamp", _pins(held).get_node_or_null("Locked_endless") != null) or failed
	## No code biome name Labels for Verdant (badge carries the name).
	failed = _check(failed, "no.code.name.verdant", not _has_plain_name(held, "Verdant")) or failed
	failed = _check(failed, "no.always.on.open.tip", not _has_plain_name(held, "Endless")) or failed

	## All pools unlocked + Endless open with a best score.
	var open: Dictionary = SHELL.fresh_state()
	for pool in ["b1", "b2", "b3", "b4", "b5"]:
		_fill_pool(rules, open, pool, 5)
		SHELL.open_portal(rules, open, pool)
	open["endless_unlocked"] = true
	open["endless_best"] = 12
	_seed_telegraphs(open, {
		"b1": ["goblin"],
		"b2": ["bandit"],
		"b3": ["dragon"],
		"b4": ["ogre"],
		"b5": ["lich"],
	})
	map.show_map(rules, open, _stub_monsters(), {"web_idle_budget": true, "reduce_motion": true})
	await process_frame
	await process_frame
	held = map.held_map()
	failed = _check(failed, "open.badge.cinder", _has_badge(held, "cinder_forge")) or failed
	failed = _check(failed, "open.badge.shadow", _has_badge(held, "shadow_abyss")) or failed
	failed = _check(failed, "open.no.fog.shadow", _pins(held).get_node_or_null("Fog_b5") == null) or failed
	failed = _check(failed, "open.endless.stamp", _pins(held).get_node_or_null("Stamp_endless") != null) or failed
	failed = _check(failed, "open.stamp.centred.shadow", _stamp_centred_on_badge(held, "b5", "shadow_abyss")) or failed
	failed = _check(failed, "open.no.duplicate.endless.tip", not _has_plain_name(held, "Endless")) or failed
	var best_lab := _find_best_label(held)
	failed = _check(failed, "best.label.present", best_lab != null) or failed
	if best_lab != null:
		## Must sit below the Endless badge (badge bottom ≈ 966 at 220 px).
		failed = _check(failed, "best.label.below.badge", best_lab.position.y >= 970.0) or failed
		failed = _check(failed, "best.label.uses.constant", absf(best_lab.position.y - HELD.ENDLESS_BEST_AT.y) < 1.0) or failed

	if held != null and held.has_method("_set_living_active"):
		held.call("_set_living_active", false)
	if held != null and held.has_method("_clear_monsters"):
		held.call("_clear_monsters")
	if is_instance_valid(map):
		root.remove_child(map)
		map.free()
	await process_frame
	HELD.clear_facing_cache_for_tests()
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _pins(held: Control) -> Node:
	if held == null:
		return null
	return held.get_node_or_null("Sheet/Pins")


func _has_badge(held: Control, slug: String) -> bool:
	var pins := _pins(held)
	return pins != null and pins.get_node_or_null("Badge_%s" % slug) != null


func _badge_uses_fogged_tex(held: Control, slug: String) -> bool:
	var pins := _pins(held)
	if pins == null:
		return false
	var badge: TextureRect = pins.get_node_or_null("Badge_%s" % slug) as TextureRect
	if badge == null or badge.texture == null:
		return false
	var path := str(badge.texture.resource_path)
	return path.find("fogged") >= 0


func _stamp_centred_on_badge(held: Control, pool: String, slug: String) -> bool:
	var pins := _pins(held)
	if pins == null:
		return false
	var badge: Control = pins.get_node_or_null("Badge_%s" % slug) as Control
	var stamp: Control = pins.get_node_or_null("Stamp_%s" % pool) as Control
	if badge == null or stamp == null:
		return false
	var badge_c: Vector2 = badge.position + badge.size * 0.5
	var stamp_c: Vector2 = stamp.position + Vector2(HELD.STAMP_HALF, HELD.STAMP_HALF)
	return badge_c.distance_to(stamp_c) < 1.5


func _has_plain_name(held: Control, needle: String) -> bool:
	var pins := _pins(held)
	if pins == null:
		return false
	for child in pins.get_children():
		if child is Label and str((child as Label).text).findn(needle) >= 0:
			return true
		var inner := child.get_node_or_null("Label") as Label
		if inner != null and str(inner.text).findn(needle) >= 0:
			return true
	return false


func _find_best_label(held: Control) -> Control:
	var pins := _pins(held)
	if pins == null:
		return null
	for child in pins.get_children():
		var inner := child.get_node_or_null("Label") as Label
		if inner != null and str(inner.text).findn("12") >= 0:
			return child as Control
	return null


func _fill_pool(rules: Dictionary, state: Dictionary, pool: String, n: int) -> void:
	var ids: Array = []
	var pools: Dictionary = {}
	for i in n:
		var id := "%s_%d" % [pool, i]
		ids.append(id)
		pools[id] = pool
	SHELL.bank(rules, state, ids, pools)


func _seed_telegraphs(state: Dictionary, by_pool: Dictionary) -> void:
	var deals: Dictionary = {}
	for pool in by_pool.keys():
		deals[str(pool)] = {"ids": [], "telegraph": (by_pool[pool] as Array).duplicate()}
	state["next_run"] = {"seed": 1, "deals": deals}


func _stub_monsters() -> Dictionary:
	return {
		"goblin": {"name": "Goblin", "hp": {"base": 2}, "atk": {"base": 1}, "ability": "---"},
		"bandit": {"name": "Bandit", "hp": {"base": 3}, "atk": {"base": 2}, "ability": "---"},
		"dragon": {"name": "Dragon", "hp": {"base": 8}, "atk": {"base": 4}, "ability": "---"},
		"ogre": {"name": "Ogre", "hp": {"base": 6}, "atk": {"base": 3}, "ability": "---"},
		"lich": {"name": "Lich", "hp": {"base": 7}, "atk": {"base": 3}, "ability": "---"},
	}


func _check(failed: bool, label: String, ok: bool) -> bool:
	print(("PASS " if ok else "FAIL ") + label)
	return failed or not ok
