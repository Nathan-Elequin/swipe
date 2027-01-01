extends SceneTree
## Victory seal wheel exit: source contracts + live layout asserts.
## After show_victory_seal: seal node in tree, icons on the band between measured
## radii, Sprout scale unchanged, wheel rect unchanged before exit.
## Run: godot --headless --path . -s res://scripts/dev/victory_seal_exit_selftest.gd
## Prints VICTORY_SEAL_EXIT_OK or VICTORY_SEAL_EXIT_FAIL.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const HeldMap := preload("res://scripts/cabin/held_map.gd")
const BAND_INNER := 178.0
const BAND_OUTER := 262.0
const RING_R := 221.0
const HUB_PX := 137.0
const SPIN_S := 1.56

var lib
var main
var _failed := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_failed = _source_contracts() or _failed
	_failed = await _runtime_layout() or _failed
	if _failed:
		print("VICTORY_SEAL_EXIT_FAIL")
		quit(1)
	else:
		print("VICTORY_SEAL_EXIT_OK")
		quit(0)


func _source_contracts() -> bool:
	var failed := false
	var wheel_src: String = FileAccess.get_file_as_string("res://scripts/boss_wheel.gd")
	var parade_src: String = FileAccess.get_file_as_string("res://scripts/cabin/clear_parade.gd")
	var main_src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	var face_src: String = FileAccess.get_file_as_string("res://scripts/cabin/victory_seal_face.gd")

	failed = _check(failed, "spin_untouched", wheel_src.find("const SPIN_DURATION := 1.56") >= 0)
	failed = _check(failed, "show_victory_seal", wheel_src.find("func show_victory_seal") >= 0)
	failed = _check(failed, "hide_victory_seal", wheel_src.find("func hide_victory_seal") >= 0)
	failed = _check(failed, "set_victory_seal_t", wheel_src.find("func set_victory_seal_t") >= 0)
	failed = _check(failed, "seal_duration_400", wheel_src.find("VICTORY_SEAL_DURATION := 4.0") >= 0)
	failed = _check(failed, "seal_impact_2583", wheel_src.find("VICTORY_SEAL_GRIND_START := 2.583") >= 0)
	failed = _check(failed, "seal_face_swap_t", wheel_src.find("VICTORY_SEAL_FACE_SWAP_T := 1.458") >= 0)
	failed = _check(failed, "hub_sprout_draw_px", wheel_src.find("func hub_sprout_draw_px()") >= 0)

	failed = _check(failed, "parade_drives_seal", parade_src.find("show_victory_seal") >= 0)
	failed = _check(failed, "parade_no_fold_drive", parade_src.find("_wheel.fold = 0.0") >= 0)
	failed = _check(failed, "parade_proud_at_grind", parade_src.find("T_PROUD_START = minf(BossWheel.VICTORY_SEAL_GRIND_START") >= 0)
	failed = _check(failed, "parade_pool_slug", parade_src.find("HeldMap.POOL_SLUG") >= 0)

	failed = _check(failed, "victory_seed_ids", main_src.find("var victory_seed_ids") >= 0)
	failed = _check(failed, "snapshot_victory_seeds", main_src.find("func _snapshot_victory_seeds") >= 0)
	failed = _check(failed, "snapshot_uses_seeded_id", main_src.find("_seeded_id(wheel[i])") >= 0)
	failed = _check(failed, "snapshot_clockwise", main_src.find("_order_seats_clockwise_from_top") >= 0)
	failed = _check(failed, "outing_calls_snapshot", main_src.find("_snapshot_victory_seeds()") >= 0)
	failed = _check(failed, "pool_id_helper", main_src.find("func _victory_seal_pool_id") >= 0)

	failed = _check(failed, "face_ring_221", face_src.find("RING_R := 221.0") >= 0)
	failed = _check(failed, "face_band_inner", face_src.find("BAND_INNER_R := 178.0") >= 0)
	failed = _check(failed, "face_band_outer", face_src.find("BAND_OUTER_R := 262.0") >= 0)
	failed = _check(failed, "face_upright", face_src.find("never rotate") >= 0 or face_src.find("Upright") >= 0)
	failed = _check(failed, "face_pivot_name", face_src.find("VictorySealPivot") >= 0)
	failed = _check(failed, "face_fit_rise", face_src.find("FIT_RISE_PX := 12.0") >= 0)
	failed = _check(failed, "face_stone_fx_dir", face_src.find("stone_dust_puff_") >= 0)
	failed = _check(failed, "no_tier_word", face_src.to_lower().find("tier") < 0)
	failed = _check(failed, "no_swipe_word", face_src.to_lower().find("swipe") < 0)
	failed = _check(failed, "no_boss_rush_word", face_src.to_lower().find("boss-rush") < 0 and face_src.to_lower().find("boss_rush") < 0)
	failed = _check(failed, "victory_exit_blank_flag", wheel_src.find("var victory_exit_blank") >= 0)
	failed = _check(failed, "draw_blanks_on_exit", wheel_src.find("if victory_exit_blank:") >= 0)
	failed = _check(failed, "no_shared_wood_dust_on_outro",
		wheel_src.find("spawn_wheel_dust_puff(atg, 1, false)") < 0)

	## Assets present.
	for slug in ["verdant_hollow", "crystal_cavern", "ashen_crypt", "cinder_forge", "shadow_abyss", "endless"]:
		var p: String = "res://assets/ui/wheel/victory_seal/seal_%s.png" % slug
		failed = _check(failed, "plate_%s" % slug, ResourceLoader.exists(p))
	for mid in ["goblin", "dire_wolf", "ogre", "wizard", "mimic", "hornet_swarm"]:
		var rp: String = "res://assets/ui/wheel/victory_seal/relief/relief_%s.png" % mid
		failed = _check(failed, "relief_%s" % mid, ResourceLoader.exists(rp))
	for i in 6:
		failed = _check(failed, "stone_dust_%d" % i,
			ResourceLoader.exists("res://assets/fx/wheel/victory_seal/stone_dust_puff_%d.png" % i))
		failed = _check(failed, "stone_chip_%d" % i,
			ResourceLoader.exists("res://assets/fx/wheel/victory_seal/stone_chip_%d.png" % i))
	failed = _check(failed, "motion_keys_json",
		FileAccess.file_exists("res://data/victory_seal_motion_keys.json"))
	failed = _check(failed, "bake_script", FileAccess.file_exists("res://tools/art/bake_relief.py"))
	failed = _check(failed, "pool_slug_b1", str(HeldMap.POOL_SLUG.get("b1", "")) == "verdant_hollow")
	return failed


func _runtime_layout() -> bool:
	var failed := false
	lib = LIB.new()
	if not await lib.boot(self):
		push_error("main boot failed")
		return true
	main = lib.main
	Engine.time_scale = 1.0
	paused = false
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier"]:
		var n = main.get(key)
		if n is CanvasItem:
			(n as CanvasItem).visible = false
	if main.home_cabin != null:
		main.home_cabin.visible = false
	main._playtest_boot = false

	## Stage a small delve-like wheel with 6 monsters + 4 reserve.
	main.in_delve = true
	main.in_tutorial = false
	main.phase = "ready"
	main._empty_wheel(6)
	var ids: Array[String] = ["goblin", "dire_wolf", "skeleton", "ogre", "wizard", "golem"]
	for i in 6:
		main.wheel[i] = main._make_monster(ids[i])
		main.wheel[i]["slot"] = main.SLOT_ORDER[i] if "SLOT_ORDER" in main else str(i)
	main.delve_deck = ["hornet_swarm", "living_armor", "eel", "mimic"]
	main._stamp_atk_variants()
	main.wheel_view.set_slices(main.wheel, -1, "none")
	main.wheel_view.hub_sprout_on = true
	main.wheel_view.hub_parade_hide = false
	main.wheel_view.fold = 0.0
	main._layout_play_field()
	for _i in 12:
		await process_frame

	## Snapshot after layout (mirrors post-upgrade begin-play).
	main._snapshot_victory_seeds()
	failed = _check(failed, "seed_count_10", main.victory_seed_ids.size() == 10) or failed
	print("VICTORY_SEEDS %s" % str(main.victory_seed_ids))

	var rect_before: Rect2 = main.wheel_view.get_global_rect()
	var sprout_before: float = main.wheel_view.hub_sprout_draw_px()
	failed = _check(failed, "sprout_137_before", absf(sprout_before - HUB_PX) < 0.6) or failed
	failed = _check(failed, "spin_const", absf(float(main.wheel_view.SPIN_DURATION) - SPIN_S) < 0.001) or failed

	## Show seal without live atlas capture (headless frame_post_draw can stall).
	## Front face may be null; plate + icons are what we assert.
	var plate: Texture2D = load("res://assets/ui/wheel/victory_seal/seal_verdant_hollow.png")
	main.wheel_view.show_victory_seal(plate, main.victory_seed_ids)
	for _j in 6:
		await process_frame

	var rect_after: Rect2 = main.wheel_view.get_global_rect()
	failed = _check(failed, "wheel_rect_unchanged",
		absf(rect_before.position.x - rect_after.position.x) < 0.5
		and absf(rect_before.position.y - rect_after.position.y) < 0.5
		and absf(rect_before.size.x - rect_after.size.x) < 0.5
		and absf(rect_before.size.y - rect_after.size.y) < 0.5
	) or failed
	failed = _check(failed, "sprout_scale_unchanged",
		absf(main.wheel_view.hub_sprout_draw_px() - sprout_before) < 0.01
	) or failed
	failed = _check(failed, "seal_node_in_tree", main.wheel_view.has_victory_seal()) or failed

	var face = main.wheel_view.victory_seal_node()
	failed = _check(failed, "seal_face_named", face != null and str(face.name) == "VictorySealFace") or failed
	## Before face swap, base wheel still held (front face showing).
	main.wheel_view.set_victory_seal_t(0.30)
	await process_frame
	failed = _check(failed, "not_blank_before_swap", not main.wheel_view.victory_exit_blank) or failed

	## Etchings stay lit on the front during the early hold.
	var visible_icons := 0
	var textured_icons := 0
	if face != null and "icons" in face:
		failed = _check(failed, "icon_count_10", face.icons.size() == 10) or failed
		for spr3 in face.icons:
			if spr3 == null or not is_instance_valid(spr3):
				continue
			if spr3.visible and float(spr3.modulate.a) > 0.5:
				visible_icons += 1
			if spr3.texture != null:
				textured_icons += 1
	failed = _check(failed, "ten_icons_textured", textured_icons == 10) or failed
	failed = _check(failed, "ten_icons_lit_at_hold", visible_icons == 10) or failed

	## After first edge-on swap, base wheel blanks (no disc/rim/+ seats/hub hearts).
	main.wheel_view.set_victory_seal_t(1.46)
	await process_frame
	failed = _check(failed, "blank_after_seal_open", main.wheel_view.victory_exit_blank) or failed

	## Seated back-face (scale 1) so ring radii match RING_R without flip foreshortening.
	main.wheel_view.set_victory_seal_t(2.90)
	await process_frame
	if face != null and "icons" in face:
		var icons: Array = face.icons
		var hub: Vector2 = main.wheel_view.rim_global()
		var min_r := 9999.0
		var max_r := 0.0
		for spr in icons:
			if spr == null or not is_instance_valid(spr):
				continue
			var gp: Vector2 = spr.get_global_transform() * Vector2.ZERO
			## Icon extents ≈ ±24px from center.
			var r: float = gp.distance_to(hub)
			min_r = minf(min_r, r - 24.0)
			max_r = maxf(max_r, r + 24.0)
		print("VICTORY_SEAL_ICON_RADII min=%.1f max=%.1f band=%.0f..%.0f" % [min_r, max_r, BAND_INNER, BAND_OUTER])
		failed = _check(failed, "icons_inside_band",
			min_r >= BAND_INNER - 2.0 and max_r <= BAND_OUTER + 2.0
		) or failed
		## Ring centers near 221.
		var centers_ok := true
		for spr2 in icons:
			if spr2 == null:
				continue
			var gp2: Vector2 = spr2.get_global_transform() * Vector2.ZERO
			if absf(gp2.distance_to(hub) - RING_R) > 3.0:
				centers_ok = false
		failed = _check(failed, "icon_centers_on_ring", centers_ok) or failed

	## Final seated frame is exactly the wheel rect center (offset 0, scale 1).
	main.wheel_view.set_victory_seal_t(4.0)
	await process_frame
	if face != null and "pivot" in face and face.pivot != null:
		var hub_local: Vector2 = main.wheel_view.size * 0.5
		var seated_ok: bool = (
			absf(face.pivot.position.x - hub_local.x) < 1.5
			and absf(face.pivot.position.y - hub_local.y) < 1.5
			and absf(face.pivot.scale.x - 1.0) < 0.02
			and absf(face.pivot.scale.y - 1.0) < 0.02
			and absf(face.pivot.rotation_degrees) < 0.5
		)
		failed = _check(failed, "final_frame_seated", seated_ok) or failed
		failed = _check(failed, "final_face_is_back",
			face.plate_spr != null and face.plate_spr.visible and (face.front_spr == null or not face.front_spr.visible)
		) or failed
	## After outro completes + hide, blank stays (Pixel #1091).
	main.wheel_view.hide_victory_seal()
	await process_frame
	failed = _check(failed, "blank_after_seal_hide", main.wheel_view.victory_exit_blank) or failed
	failed = _check(failed, "no_seal_node_after_hide", not main.wheel_view.has_victory_seal()) or failed

	## fold stays 0 for the whole seal path (no wood-collapse resize).
	failed = _check(failed, "fold_stays_zero", main.wheel_view.fold < 0.001) or failed
	## Sprout draw size stays hub-sized (crouch squash is overlay scale, not hub_px).
	failed = _check(failed, "sprout_still_137",
		absf(main.wheel_view.hub_sprout_draw_px() - HUB_PX) < 0.6
	) or failed
	return failed


func _check(failed: bool, name: String, ok: bool) -> bool:
	if ok:
		print("ok %s" % name)
		return failed
	push_error("FAIL %s" % name)
	print("FAIL %s" % name)
	return true
