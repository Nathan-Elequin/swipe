extends SceneTree
## Headless checks for Dec 9 art preview flags.
## - Flag-off restores the original texture on each swap path.
## - Wheel rect is unchanged with all flags on (assert after layout frames).
## Run: godot --headless --path . -s res://scripts/dev/art_preview_flags_selftest.gd


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	ArtPreviewFlags.clear_test_force()

	failed = _check(failed, "DEV_PREVIEW_BUILD on", ArtPreviewFlags.DEV_PREVIEW_BUILD) or failed
	failed = _check(failed, "master_open in debug/editor", ArtPreviewFlags.master_open()) or failed

	## --- I01 / I02 dungeon_bg textures ---
	var Bg = load("res://scripts/dungeon_bg.gd")
	failed = _check(failed, "dungeon_bg loads", Bg != null) or failed
	if Bg != null:
		var host := Control.new()
		host.size = Vector2(1680, 1040)
		root.add_child(host)
		## Stand-in wheel — must not move when preview layers are on.
		var wheel := Control.new()
		wheel.name = "WheelView"
		wheel.position = Vector2(520, 200)
		wheel.size = Vector2(640, 640)
		wheel.z_index = 0
		host.add_child(wheel)
		var locked := Rect2(wheel.position, wheel.size)

		var bg = Bg.new()
		host.add_child(bg)
		bg.setup(null)
		## Wait layout frames before asserting rects (not right after add_child).
		await process_frame
		await process_frame
		await process_frame

		ArtPreviewFlags.clear_test_force()
		bg.set_biome("b1")
		await process_frame
		await process_frame
		failed = _check(
			failed,
			"I01 on shows ParallaxLayers",
			bg.get_node_or_null("ParallaxLayers") != null
			and bg.get_node("ParallaxLayers").visible
		) or failed
		var biome_tint: TextureRect = bg.get_node_or_null("BiomeTint")
		failed = _check(
			failed,
			"I01 on hides BiomeTint",
			biome_tint != null and not biome_tint.visible
		) or failed

		## Flag off → original full plate on BiomeTint.
		ArtPreviewFlags.test_force["i01_parallax"] = false
		bg.set_biome("b1")
		await process_frame
		await process_frame
		var expected_b1: Texture2D = load("res://assets/ui/biome_full/bg_wheel_b1.png") as Texture2D
		failed = _check(
			failed,
			"I01 off restores bg_wheel_b1",
			biome_tint != null
			and biome_tint.visible
			and biome_tint.texture == expected_b1
		) or failed
		var para = bg.get_node_or_null("ParallaxLayers")
		failed = _check(
			failed,
			"I01 off hides parallax",
			para == null or not para.visible
		) or failed

		## I02 boss plate vs original b4.
		ArtPreviewFlags.clear_test_force()
		bg.set_biome("b4")
		bg.set_boss_facing(true)
		await process_frame
		await process_frame
		var boss_tex: Texture2D = load("res://assets/ui/mj_preview/boss/bg_boss_full.png") as Texture2D
		failed = _check(
			failed,
			"I02 on uses boss plate",
			biome_tint != null and biome_tint.texture == boss_tex
		) or failed
		ArtPreviewFlags.test_force["i02_boss_full"] = false
		bg.set_boss_facing(true) ## force re-apply
		bg.set_biome("b4")
		await process_frame
		var expected_b4: Texture2D = load("res://assets/ui/biome_full/bg_wheel_b4.png") as Texture2D
		failed = _check(
			failed,
			"I02 off restores bg_wheel_b4",
			biome_tint != null and biome_tint.texture == expected_b4
		) or failed

		## Wheel rect unchanged with all flags on.
		ArtPreviewFlags.clear_test_force()
		bg.set_biome("b1")
		bg.set_boss_facing(false)
		await process_frame
		await process_frame
		await process_frame
		failed = _check(
			failed,
			"wheel rect unchanged with flags on",
			Rect2(wheel.position, wheel.size) == locked
		) or failed
		host.queue_free()

	## --- I03 callout plate ---
	ArtPreviewFlags.clear_test_force()
	var Stage = load("res://scripts/combat_stage.gd")
	if Stage != null:
		var stage = Stage.new()
		root.add_child(stage)
		stage.setup(null)
		await process_frame
		var plate: TextureRect = stage.get_node_or_null("CalloutPlate")
		failed = _check(failed, "CalloutPlate is first child", plate != null and plate.get_index() == 0) or failed
		stage.show_monster("dragon", 3)
		await process_frame
		failed = _check(failed, "I03 on shows plate for Boss-rank", plate != null and plate.visible) or failed
		ArtPreviewFlags.test_force["i03_boss_callout"] = false
		stage.show_monster("dragon", 3)
		await process_frame
		failed = _check(failed, "I03 off hides plate", plate != null and not plate.visible) or failed
		var stage_sz: Vector2 = stage.size
		stage.show_monster("goblin", 1)
		await process_frame
		failed = _check(failed, "I03 does not resize combat_stage", stage.size == stage_sz) or failed
		stage.queue_free()

	## --- I08 death preview ---
	ArtPreviewFlags.clear_test_force()
	var Defeat = load("res://scripts/ui/defeat_spotlight.gd")
	if Defeat != null:
		var ui = Defeat.new()
		root.add_child(ui)
		ui.debug_show_settled(null, null)
		await process_frame
		var death: TextureRect = ui.get_node_or_null("Root/PreviewBgDeath")
		var spot: CanvasItem = ui.get_node_or_null("Root/Spotlight")
		failed = _check(failed, "I08 on adds PreviewBgDeath", death != null) or failed
		failed = _check(failed, "I08 on hides Spotlight", spot != null and not spot.visible) or failed
		ui.queue_free()
		## Rebuild with flag off — no preview plate, Spotlight visible.
		ArtPreviewFlags.test_force["i08_death"] = false
		var ui2 = Defeat.new()
		root.add_child(ui2)
		ui2.debug_show_settled(null, null)
		await process_frame
		failed = _check(
			failed,
			"I08 off has no PreviewBgDeath",
			ui2.get_node_or_null("Root/PreviewBgDeath") == null
		) or failed
		var spot2: CanvasItem = ui2.get_node_or_null("Root/Spotlight")
		failed = _check(failed, "I08 off Spotlight visible", spot2 != null and spot2.visible) or failed
		ui2.queue_free()

	## --- I10 sack panel ---
	ArtPreviewFlags.clear_test_force()
	var KIT = load("res://scripts/cabin/cabin_kit.gd")
	var original_panel: Texture2D = null
	if KIT != null:
		var nine: NinePatchRect = KIT.ui_nine("panel/parchment_panel_9.png", 24, 24, 24, 24)
		original_panel = nine.texture
		failed = _check(failed, "original parchment loads", original_panel != null) or failed
		nine.free()
	var Sack = load("res://scripts/cabin/sack_peek.gd")
	if Sack != null and original_panel != null:
		var peek = Sack.new()
		root.add_child(peek)
		peek.setup(null, {}, null, null)
		await process_frame
		var preview_tex: Texture2D = load("res://assets/ui/mj_preview/panel/panel_9slice.png") as Texture2D
		var found_preview := false
		var found_original := false
		for c in peek.get_children():
			if c is NinePatchRect:
				if (c as NinePatchRect).texture == preview_tex:
					found_preview = true
				if (c as NinePatchRect).texture == original_panel:
					found_original = true
		failed = _check(failed, "I10 on uses panel_9slice", found_preview) or failed
		peek.queue_free()
		ArtPreviewFlags.test_force["i10_panel_9slice"] = false
		var peek2 = Sack.new()
		root.add_child(peek2)
		peek2.setup(null, {}, null, null)
		await process_frame
		found_preview = false
		found_original = false
		for c2 in peek2.get_children():
			if c2 is NinePatchRect:
				if (c2 as NinePatchRect).texture == preview_tex:
					found_preview = true
				if (c2 as NinePatchRect).texture == original_panel:
					found_original = true
		failed = _check(failed, "I10 off restores parchment_panel_9", found_original and not found_preview) or failed
		peek2.queue_free()

	## --- I11 pause / title settings ---
	ArtPreviewFlags.clear_test_force()
	var Settings = load("res://scripts/settings_menu.gd")
	if Settings != null:
		var menu = Settings.new()
		root.add_child(menu)
		menu.setup(null)
		await process_frame
		var camp: TextureRect = menu.get_node_or_null("PreviewPauseBg")
		failed = _check(failed, "I11 on adds PreviewPauseBg", camp != null) or failed
		if camp != null:
			failed = _check(failed, "I11 PreviewPauseBg is first child", camp.get_index() == 0) or failed
		menu.queue_free()
		ArtPreviewFlags.test_force["i11_pause_campfire"] = false
		var menu2 = Settings.new()
		root.add_child(menu2)
		menu2.setup(null)
		await process_frame
		failed = _check(
			failed,
			"I11 off has no PreviewPauseBg",
			menu2.get_node_or_null("PreviewPauseBg") == null
		) or failed
		menu2.queue_free()

	## --- I05 ember weather ---
	ArtPreviewFlags.clear_test_force()
	var Ambient = load("res://scripts/fx/biome_ambient.gd")
	if Ambient != null:
		var amb = Ambient.new()
		root.add_child(amb)
		amb.setup(Vector2(1680, 1040))
		amb.set_enabled(true)
		amb.set_biome("b4")
		await process_frame
		failed = _check(failed, "I05 on adds EmberDrift", amb.get_node_or_null("EmberDrift") != null) or failed
		amb.queue_free()
		ArtPreviewFlags.test_force["i05_weather"] = false
		var amb2 = Ambient.new()
		root.add_child(amb2)
		amb2.setup(Vector2(1680, 1040))
		amb2.set_enabled(true)
		amb2.set_biome("b4")
		await process_frame
		failed = _check(failed, "I05 off has no EmberDrift", amb2.get_node_or_null("EmberDrift") == null) or failed
		amb2.queue_free()

	ArtPreviewFlags.clear_test_force()
	if failed:
		push_error("art_preview_flags self-test failed")
		quit(1)
	else:
		print("SELFTEST_OK art_preview_flags")
		quit(0)


func _check(failed: bool, label: String, ok: bool) -> bool:
	if ok:
		print("ok  ", label)
		return failed
	push_error("FAIL " + label)
	return true
