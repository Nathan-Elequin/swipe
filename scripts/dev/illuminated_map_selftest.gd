extends SceneTree
## Illuminated Parchment Chart (Visual Picker Option A) — Grandpa's Map chrome.
## Run: godot --headless --path . --script res://scripts/dev/illuminated_map_selftest.gd
## Expect: ILLUMINATED_MAP_OK

const OK_MARK := "ILLUMINATED_MAP_OK"
const FAIL_MARK := "ILLUMINATED_MAP_FAIL"
const SHELL := preload("res://scripts/campaign_shell.gd")
const CAMPAIGN_MAP := preload("res://scripts/campaign_map.gd")
const HELD := preload("res://scripts/cabin/held_map.gd")
const CHROME := preload("res://scripts/ui/illuminated_map_chrome.gd")
const GameFonts := preload("res://scripts/ui/game_fonts.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	var src := FileAccess.get_file_as_string("res://scripts/cabin/held_map.gd")
	var chrome_src := FileAccess.get_file_as_string("res://scripts/ui/illuminated_map_chrome.gd")
	failed = _check(failed, "chrome.file", chrome_src.find("Illuminated Parchment Chart") >= 0) or failed
	failed = _check(failed, "held.chrome.preload", src.find("illuminated_map_chrome.gd") >= 0) or failed
	failed = _check(failed, "held.folio.class", src.find("class IlluminatedFolio") >= 0) or failed
	failed = _check(failed, "held.stops.class", src.find("class LanternStops") >= 0) or failed
	failed = _check(failed, "held.capsule.chrome", src.find("CHROME.capsule_style()") >= 0) or failed
	failed = _check(failed, "held.ability.paint", src.find("CHROME.paint_ability") >= 0) or failed
	failed = _check(failed, "held.no.tier.word", src.to_lower().find("\"tier\"") < 0) or failed
	failed = _check(failed, "fonts.card_title", GameFonts.card_title() != null) or failed
	failed = _check(failed, "fonts.body", GameFonts.body() != null) or failed
	failed = _check(failed, "chrome.gilt", CHROME.GILT.r > 0.7) or failed

	## Capsule paint uses Option B chips on parchment.
	var painted: String = CHROME.paint_ability("Cannot take Attack damage.")
	failed = _check(failed, "paint.ability.bbcode", painted.find("[bgcolor") >= 0 or painted.find("[color") >= 0) or failed
	failed = _check(failed, "paint.ability.no.tier", painted.to_lower().find("tier") < 0) or failed

	HELD.clear_facing_cache_for_tests()
	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	rules["will"]["on"] = false
	var map: Control = CAMPAIGN_MAP.new()
	root.add_child(map)
	map.setup()

	var state: Dictionary = SHELL.fresh_state()
	_seed_telegraphs(state, {"b1": ["goblin"]})
	map.show_map(rules, state, _stub_monsters(), {"web_idle_budget": true, "reduce_motion": true})
	await process_frame
	await process_frame
	var held: Control = map.held_map()
	failed = _check(failed, "held.open", held != null and held.visible) or failed
	failed = _check(failed, "folio.on", held != null and bool(held.call("illuminated_folio_on"))) or failed
	failed = _check(failed, "folio.node", held != null and held.get_node_or_null("Sheet/IlluminatedFolio") != null) or failed
	failed = _check(failed, "stops.node", held != null and held.get_node_or_null("Sheet/LanternStops") != null) or failed
	failed = _check(failed, "stops.count", held != null and int(held.call("lantern_stop_count")) >= 2) or failed
	failed = _check(failed, "tip.parchment", _tip_uses_gilt(held)) or failed
	## First hover must size StampTip correctly (no ~520×4600 blank cream slab).
	failed = _check(failed, "tip.first.hover.size", _first_tip_sizes_ok(held)) or failed

	## Hover capsule: parchment + Crimson Pro name + keyword-chip ability.
	failed = _check(failed, "hover.force", held != null and bool(held.call("force_living_hover", "goblin", true))) or failed
	await process_frame
	await process_frame
	failed = _check(failed, "tag.visible", held != null and bool(held.call("living_hover_tag_visible", "goblin"))) or failed
	var goblin: Node = held.get_node_or_null("Sheet/Monsters/MapMonster_goblin") if held else null
	var tag: Control = goblin.get_node_or_null("Tag") as Control if goblin else null
	failed = _check(failed, "tag.built", tag != null) or failed
	if tag != null:
		failed = _check(failed, "tag.has.name", tag.get_node_or_null("Col/Head/Name") != null) or failed
		failed = _check(failed, "tag.has.ability", tag.get_node_or_null("Col/Ability") != null) or failed
		var abl: Node = tag.get_node_or_null("Col/Ability")
		failed = _check(failed, "ability.is.rtl", abl is RichTextLabel) or failed
		if abl is RichTextLabel:
			var rtl: RichTextLabel = abl as RichTextLabel
			failed = _check(failed, "ability.bbcode.on", rtl.bbcode_enabled) or failed
			failed = _check(failed, "ability.has.chip", str(rtl.text).find("[bgcolor") >= 0 or str(rtl.text).find("[color") >= 0) or failed
		var name_lab: Label = tag.get_node_or_null("Col/Head/Name/Label") as Label
		failed = _check(failed, "name.is.label", name_lab != null) or failed
		if name_lab != null:
			var title_font: Font = name_lab.get_theme_font("font")
			var crimson: Font = GameFonts.card_title()
			failed = _check(failed, "name.crimson", title_font == crimson or (title_font != null and crimson != null and title_font.resource_path == crimson.resource_path)) or failed
		var sb: StyleBox = tag.get_theme_stylebox("panel")
		failed = _check(failed, "capsule.is.flat", sb is StyleBoxFlat) or failed
		if sb is StyleBoxFlat:
			var flat: StyleBoxFlat = sb as StyleBoxFlat
			failed = _check(failed, "capsule.gilt.border", flat.border_color.is_equal_approx(CHROME.GILT) or flat.border_color.r > 0.7) or failed
			## Parchment fill (warm, not the old near-black inspect).
			failed = _check(failed, "capsule.parchment.fill", flat.bg_color.r > 0.7 and flat.bg_color.g > 0.7) or failed

	failed = _check(failed, "hover.off", held != null and bool(held.call("force_living_hover", "goblin", false))) or failed

	## Unlock progression still works under the chrome (Verdant launchable).
	failed = _check(failed, "nav.b1.launchable", map.destination_launchable("b1")) or failed
	failed = _check(failed, "nav.b2.hidden", not map.destination_visible("b2")) or failed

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


func _tip_uses_gilt(held: Control) -> bool:
	if held == null:
		return false
	var tip: Label = held.get_node_or_null("Sheet/StampTip") as Label
	if tip == null:
		return false
	var sb: StyleBox = tip.get_theme_stylebox("normal")
	return sb is StyleBoxFlat and (sb as StyleBoxFlat).border_color.r > 0.6


## Single _show_tip_at per string (no second call) — matches normal first hover.
func _first_tip_sizes_ok(held: Control) -> bool:
	if held == null or not held.has_method("_show_tip_at"):
		return false
	var tip: Label = held.get_node_or_null("Sheet/StampTip") as Label
	if tip == null:
		return false
	var samples: Array = [
		"Click to set off",
		"START HERE",
		"This floor is not a start right now.",
		"Shadow Abyss door. Carry Grandpa's Lantern unlit from Verdant Hollow to open Grandpa's Bellyvault — or break it earlier for 3 Defeats.",
	]
	for sample in samples:
		if held.has_method("clear_sticky_tip"):
			held.clear_sticky_tip()
		tip.visible = false
		held.call("_show_tip_at", Vector2(840, 420), str(sample))
		if not tip.visible:
			return false
		if tip.size.x < 8.0 or tip.size.x > 520.5:
			return false
		if tip.size.y < 8.0 or tip.size.y > 280.0:
			return false
		if str(tip.text).strip_edges() == "":
			return false
	if held.has_method("clear_sticky_tip"):
		held.clear_sticky_tip()
	tip.visible = false
	return true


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
