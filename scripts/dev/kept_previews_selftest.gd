extends SceneTree
## Headless checks for the five kept Dec 9 art previews (permanent, no flags).
## - Each plate hides when its overlay closes.
## - Wheel rect is unchanged after layout frames.
## Run: godot --headless --path . -s res://scripts/dev/kept_previews_selftest.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false

	## Stand-in wheel — must never move/resize when plates open or close.
	var host := Control.new()
	host.name = "Host"
	host.size = Vector2(1680, 1040)
	root.add_child(host)
	var wheel := Control.new()
	wheel.name = "WheelView"
	wheel.position = Vector2(520, 200)
	wheel.size = Vector2(640, 640)
	wheel.z_index = 0
	host.add_child(wheel)
	await process_frame
	await process_frame
	var locked := Rect2(wheel.position, wheel.size)

	## --- I08 death plate ---
	var Defeat = load("res://scripts/ui/defeat_spotlight.gd")
	failed = _check(failed, "defeat_spotlight loads", Defeat != null) or failed
	if Defeat != null:
		var ui = Defeat.new()
		root.add_child(ui)
		ui.debug_show_settled(null, null)
		await process_frame
		await process_frame
		await process_frame
		var plate: TextureRect = ui.get_node_or_null("Root/DeathPlate") as TextureRect
		failed = _check(failed, "I08 DeathPlate present when open", plate != null and plate.visible) or failed
		var spot: CanvasItem = ui.get_node_or_null("Root/Spotlight") as CanvasItem
		failed = _check(
			failed,
			"I08 procedural Spotlight hidden while plate shows",
			spot != null and not spot.visible
		) or failed
		ui.dismiss()
		await process_frame
		await process_frame
		failed = _check(failed, "I08 layer hidden on dismiss", not ui.visible) or failed
		failed = _check(
			failed,
			"I08 DeathPlate hidden on dismiss",
			plate == null or not plate.visible or plate.modulate.a < 0.05
		) or failed
		ui.queue_free()

	## --- I11 pause campfire ---
	var Settings = load("res://scripts/settings_menu.gd")
	failed = _check(failed, "settings_menu loads", Settings != null) or failed
	if Settings != null:
		var menu = Settings.new()
		host.add_child(menu)
		## setup needs an audio stand-in; call only the visual build path via setup(null).
		menu.setup(null)
		await process_frame
		await process_frame
		var camp: TextureRect = menu.get_node_or_null("PauseCampfireBg") as TextureRect
		failed = _check(failed, "I11 PauseCampfireBg built", camp != null) or failed
		menu.visible = true
		await process_frame
		failed = _check(
			failed,
			"I11 campfire visible with menu open",
			camp != null and camp.is_visible_in_tree()
		) or failed
		menu.visible = false
		await process_frame
		await process_frame
		failed = _check(
			failed,
			"I11 campfire not in tree when menu closed",
			camp == null or not camp.is_visible_in_tree()
		) or failed
		menu.queue_free()

	## --- I11 title Settings backdrop ---
	var Title = load("res://scripts/ui/title_screen.gd")
	failed = _check(failed, "title_screen loads", Title != null) or failed
	if Title != null:
		var title = Title.new()
		## Skip full BIOME wiring noise; _ready still builds SettingsScreen.
		title.preview_mode = true
		host.add_child(title)
		await process_frame
		await process_frame
		await process_frame
		var settings_host: Control = title.get_node_or_null("SettingsScreen") as Control
		failed = _check(failed, "I11 SettingsScreen built", settings_host != null) or failed
		var backdrop: TextureRect = null
		if settings_host != null:
			backdrop = settings_host.get_node_or_null("Backdrop") as TextureRect
		var camp_tex: Texture2D = load("res://assets/ui/mj_preview/pause/bg_pause_campfire.png") as Texture2D
		failed = _check(
			failed,
			"I11 title Settings uses campfire backdrop",
			backdrop != null and backdrop.texture == camp_tex
		) or failed
		if title.has_method("open_settings"):
			title.open_settings()
		await process_frame
		failed = _check(
			failed,
			"I11 title Settings open shows backdrop",
			backdrop != null and backdrop.is_visible_in_tree()
		) or failed
		if title.has_method("close_settings"):
			title.close_settings()
		await process_frame
		await process_frame
		failed = _check(
			failed,
			"I11 title Settings backdrop hidden when host closed",
			settings_host == null or not settings_host.visible
		) or failed
		failed = _check(
			failed,
			"I11 backdrop not visible_in_tree when closed",
			backdrop == null or not backdrop.is_visible_in_tree()
		) or failed
		title.queue_free()

	## --- I07 / I10 sack peek ---
	var Sack = load("res://scripts/cabin/sack_peek.gd")
	failed = _check(failed, "sack_peek loads", Sack != null) or failed
	if Sack != null:
		var peek = Sack.new()
		host.add_child(peek)
		peek.setup(null, {}, null, null)
		await process_frame
		await process_frame
		await process_frame
		var fill: ColorRect = peek.get_node_or_null("SackOpaqueFill") as ColorRect
		var sack_bg: TextureRect = peek.get_node_or_null("SackInteriorBg") as TextureRect
		var panel: NinePatchRect = peek.get_node_or_null("SackPanel") as NinePatchRect
		var panel_tex: Texture2D = load("res://assets/ui/mj_preview/panel/panel_9slice.png") as Texture2D
		var interior_tex: Texture2D = load("res://assets/ui/mj_preview/sack/bg_sack_interior.png") as Texture2D
		failed = _check(failed, "I07 opaque fill present", fill != null) or failed
		failed = _check(
			failed,
			"I07 sack interior tex",
			sack_bg != null and sack_bg.texture == interior_tex
		) or failed
		failed = _check(
			failed,
			"I10 panel uses 9-slice",
			panel != null and panel.texture == panel_tex
		) or failed
		peek.visible = true
		await process_frame
		## close() awaits JuiceHome overlay close before clearing visible.
		await peek.close()
		await process_frame
		await process_frame
		failed = _check(failed, "I07/I10 sack peek hidden on close", not peek.visible) or failed
		failed = _check(
			failed,
			"I07 SackInteriorBg not visible_in_tree when closed",
			sack_bg == null or not sack_bg.is_visible_in_tree()
		) or failed
		failed = _check(
			failed,
			"I10 SackPanel not visible_in_tree when closed",
			panel == null or not panel.is_visible_in_tree()
		) or failed
		peek.queue_free()

	## --- I06 rarity burst on draft gate ---
	var Gate = load("res://scripts/draft_gate.gd")
	failed = _check(failed, "draft_gate loads", Gate != null) or failed
	if Gate != null:
		var gate = Gate.new()
		host.add_child(gate)
		gate.setup(null, null)
		await process_frame
		await process_frame
		var item := {"card_id": "grimoire", "rarity": "uncommon", "pack_tier": 2, "name": "Grimoire"}
		gate.present_mystery(item, 2, null, 3)
		await process_frame
		await process_frame
		await process_frame
		var burst: TextureRect = null
		## Walk the panel tree for RarityBurst (nested under stage).
		burst = _find_named(gate, "RarityBurst") as TextureRect
		var silver: Texture2D = load("res://assets/ui/mj_preview/rarity/burst_silver.png") as Texture2D
		failed = _check(
			failed,
			"I06 burst visible on present_mystery",
			burst != null and burst.visible and burst.texture == silver
		) or failed
		failed = _check(
			failed,
			"I06 burst ignores mouse",
			burst != null and burst.mouse_filter == Control.MOUSE_FILTER_IGNORE
		) or failed
		gate.hide_gate()
		await process_frame
		await process_frame
		failed = _check(failed, "I06 gate hidden", not gate.visible) or failed
		failed = _check(
			failed,
			"I06 burst hidden when gate closed",
			burst == null or not burst.visible or not burst.is_visible_in_tree()
		) or failed
		## Common → copper
		gate.present_mystery({"card_id": "throwing_knife", "rarity": "starter", "pack_tier": 1}, 1, null, 2)
		await process_frame
		await process_frame
		burst = _find_named(gate, "RarityBurst") as TextureRect
		var copper: Texture2D = load("res://assets/ui/mj_preview/rarity/burst_copper.png") as Texture2D
		failed = _check(
			failed,
			"I06 starter/common uses copper",
			burst != null and burst.visible and burst.texture == copper
		) or failed
		gate.hide_gate()
		await process_frame
		## Rare → gold
		gate.present_mystery({"card_id": "tithe_lantern", "rarity": "rare", "pack_tier": 3}, 3, null, 1)
		await process_frame
		await process_frame
		burst = _find_named(gate, "RarityBurst") as TextureRect
		var gold: Texture2D = load("res://assets/ui/mj_preview/rarity/burst_gold.png") as Texture2D
		failed = _check(
			failed,
			"I06 rare uses gold",
			burst != null and burst.visible and burst.texture == gold
		) or failed
		gate.hide_gate()
		await process_frame
		gate.queue_free()

	## Wheel never moved.
	await process_frame
	await process_frame
	await process_frame
	failed = _check(
		failed,
		"wheel rect unchanged after plates",
		Rect2(wheel.position, wheel.size) == locked
	) or failed

	## Assets exist (Nearest imports already staged).
	for path in [
		"res://assets/ui/mj_preview/death/bg_death.png",
		"res://assets/ui/mj_preview/pause/bg_pause_campfire.png",
		"res://assets/ui/mj_preview/panel/panel_9slice.png",
		"res://assets/ui/mj_preview/sack/bg_sack_interior.png",
		"res://assets/ui/mj_preview/rarity/burst_copper.png",
		"res://assets/ui/mj_preview/rarity/burst_silver.png",
		"res://assets/ui/mj_preview/rarity/burst_gold.png",
	]:
		failed = _check(failed, "asset %s" % path.get_file(), ResourceLoader.exists(path)) or failed

	## No ArtPreviewFlags / F12 room on this permanent ship.
	failed = _check(
		failed,
		"no ArtPreviewFlags script",
		not ResourceLoader.exists("res://scripts/dev/art_preview_flags.gd")
	) or failed
	failed = _check(
		failed,
		"no ArtPreviewRoom script",
		not ResourceLoader.exists("res://scripts/dev/art_preview_room.gd")
	) or failed

	host.queue_free()
	if failed:
		push_error("kept_previews self-test failed")
		print("KEPT_PREVIEWS_SELFTEST_FAIL")
		quit(1)
	else:
		print("SELFTEST_OK kept_previews")
		print("KEPT_PREVIEWS_SELFTEST_OK")
		quit(0)


func _find_named(root_n: Node, nm: String) -> Node:
	if root_n == null:
		return null
	if root_n.name == nm:
		return root_n
	return root_n.find_child(nm, true, false)


func _check(failed: bool, label: String, ok: bool) -> bool:
	if ok:
		print("ok  ", label)
		return failed
	push_error("FAIL " + label)
	print("FAIL ", label)
	return true
