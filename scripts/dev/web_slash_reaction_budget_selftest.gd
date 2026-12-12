extends SceneTree
## SPI-4 PR3+PR4: coalesce `_refresh` under slash/reactions; web skips get_image;
## slash snap overlay uses FxOneShot pool. Asserts source + light runtime budget.
## Run: godot --headless --path . --script res://scripts/dev/web_slash_reaction_budget_selftest.gd
## Expect: WEB_SLASH_REACTION_BUDGET_OK
## Cloud cannot measure itch FPS / audible feel.


const OK_MARK := "WEB_SLASH_REACTION_BUDGET_OK"
const FAIL_MARK := "WEB_SLASH_REACTION_BUDGET_FAIL"
const SLASH := preload("res://scripts/ability_slash.gd")
const FX := preload("res://scripts/fx_oneshot.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _source_locks() or failed
	failed = await _runtime_budget() or failed
	FX.clear_pool_for_tests()
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _source_locks() -> bool:
	var failed := false
	var main := FileAccess.get_file_as_string("res://scripts/main.gd")
	var slash := FileAccess.get_file_as_string("res://scripts/ability_slash.gd")
	var stage := FileAccess.get_file_as_string("res://scripts/combat_stage.gd")
	var wheel := FileAccess.get_file_as_string("res://scripts/boss_wheel.gd")
	var player := FileAccess.get_file_as_string("res://scripts/player_stage.gd")
	var smoke := FileAccess.get_file_as_string("res://tools/qa/run_tip_smoke.sh")
	## docs/* is export-excluded — may be empty via res://; prefer project path.
	var audit := FileAccess.get_file_as_string("res://docs/perf/web-lag-audit-2026-12-01.md")
	if audit == "" and FileAccess.file_exists("res://docs/perf/web-lag-audit-2026-12-01.md") == false:
		var f := FileAccess.open("docs/perf/web-lag-audit-2026-12-01.md", FileAccess.READ)
		if f != null:
			audit = f.get_as_text()

	failed = _check(failed, "main.hold_helper", main.find("func _should_hold_full_refresh") >= 0) or failed
	failed = _check(failed, "main.refresh_light", main.find("func _refresh_light") >= 0) or failed
	failed = _check(failed, "main.flush", main.find("func _flush_deferred_refresh") >= 0) or failed
	failed = _check(failed, "main.hold_slaying", main.find('phase == "slaying"') >= 0) or failed
	failed = _check(failed, "main.hold_item_depth", main.find("_item_resolve_depth > 0") >= 0) or failed
	failed = _check(failed, "main.hold_draining", main.find("is_draining()") >= 0) or failed
	failed = _check(failed, "main.refresh_gates", main.find("_should_hold_full_refresh()") >= 0 and main.find("_refresh_deferred = true") >= 0) or failed
	failed = _check(failed, "main.flush_on_done", main.find("_flush_deferred_refresh()") >= 0) or failed
	var light_i: int = main.find("func _refresh_light")
	var light_end: int = main.find("\nfunc ", light_i + 1) if light_i >= 0 else -1
	var light_body: String = main.substr(light_i, light_end - light_i) if light_i >= 0 and light_end > light_i else ""
	failed = _check(failed, "main.light_syncs_hotbar", light_body.find("_sync_hotbar()") >= 0) or failed
	failed = _check(failed, "main.flush_on_drain", main.find("func _on_slash_drain_finished") >= 0) or failed
	failed = _check(failed, "slash.drain_finished", slash.find("signal drain_finished") >= 0) or failed

	failed = _check(failed, "slash.is_draining", slash.find("func is_draining") >= 0) or failed
	failed = _check(failed, "slash.snap_uses_pool", slash.find("FX_ONESHOT.play") >= 0) or failed
	failed = _check(failed, "slash.snap_names", slash.find('spr.name = "SnapFx"') >= 0) or failed
	failed = _check(failed, "slash.no_animatedsprite_new", slash.find("AnimatedSprite2D.new()") < 0) or failed
	failed = _check(failed, "slash.no_spriteframes_new", slash.find("SpriteFrames.new()") < 0) or failed

	failed = _check(failed, "stage.web_skip_get_image", stage.find('OS.has_feature("web")') >= 0 and stage.find("get_image()") >= 0) or failed
	failed = _check(failed, "wheel.web_skip_get_image", wheel.find('OS.has_feature("web")') >= 0 and wheel.find("_tex_used") >= 0) or failed
	failed = _check(failed, "player.web_skip_get_image", player.find('OS.has_feature("web")') >= 0 and player.find("get_image()") >= 0) or failed

	failed = _check(failed, "tip_smoke.wired", smoke.find("web_slash_reaction_budget_selftest.gd") >= 0) or failed
	failed = _check(failed, "tip_smoke.ok_token", smoke.find("WEB_SLASH_REACTION_BUDGET_OK") >= 0) or failed
	failed = _check(
		failed,
		"audit.pr3_pr4",
		audit.find("Coalesce `_refresh`") >= 0
		and audit.find("Web-safe opaque") >= 0
		and audit.find("WEB_SLASH_REACTION_BUDGET_OK") >= 0
	) or failed
	failed = _check(failed, "no.dev.preload.main", main.find('preload("res://scripts/dev/') < 0) or failed
	return failed


func _tex() -> Texture2D:
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 0, 1, 1))
	## Transparent edge so desktop crop would shrink; web must keep full 8×8.
	img.set_pixel(0, 0, Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(img)


func _runtime_budget() -> bool:
	var failed := false
	FX.clear_pool_for_tests()

	## --- Slash drain flag + queued compact ---
	var host := Control.new()
	host.name = "SlashBudgetHost"
	host.size = Vector2(1680, 1040)
	root.add_child(host)
	var slash = SLASH.new()
	host.add_child(slash)
	slash.setup(null)
	failed = _check(failed, "runtime.not_draining_idle", not slash.is_draining()) or failed

	## Two tickets: second should compact; both release_early.
	var t1 := {"title": "Needleback", "call": "Thorns", "tex": _tex(), "card_id": "needleback", "release_early": true}
	var t2 := {"title": "Ogre", "call": "Empath", "tex": _tex(), "card_id": "ogre", "release_early": true}
	slash.play(t1)
	slash.play(t2)
	## Drain should be active while queue/hold runs.
	var saw_drain := false
	for _i in 30:
		if slash.is_draining():
			saw_drain = true
			break
		await process_frame
	failed = _check(failed, "runtime.saw_drain", saw_drain) or failed
	await slash.await_released()
	## Hold/out may still drain after release_early. Bound by wall clock, not frame
	## count — headless CI can burn hundreds of process_frames in under a second
	## while create_timer holds still have real milliseconds left.
	var t0_ms: int = Time.get_ticks_msec()
	while slash.is_draining() and (Time.get_ticks_msec() - t0_ms) < 5000:
		await process_frame
	failed = _check(failed, "runtime.drain_ended", not slash.is_draining()) or failed

	## --- Snap overlay reuses FxOneShot pool (2 plays → same idle growth pattern) ---
	FX.clear_pool_for_tests()
	var idle0: int = FX.pool_idle_count()
	await slash._play_snap_overlay([_tex(), _tex()], true)
	await process_frame
	await process_frame
	var idle1: int = FX.pool_idle_count()
	failed = _check(failed, "runtime.snap_pooled_idle", idle1 >= idle0 + 1 or idle1 >= 1) or failed
	var before_second: int = FX.frames_cache_size()
	await slash._play_snap_overlay([_tex(), _tex()], true)
	await process_frame
	await process_frame
	## Frames cache should not explode; pool idle stays bounded.
	failed = _check(failed, "runtime.snap_frames_cache_bounded", FX.frames_cache_size() <= before_second + 2) or failed
	failed = _check(failed, "runtime.snap_pool_cap", FX.pool_idle_count() <= 24) or failed
	## No orphan SnapFx children left on slash after release.
	var orphans := 0
	for c in slash.get_children():
		if c is AnimatedSprite2D and str(c.name).begins_with("Snap"):
			orphans += 1
	failed = _check(failed, "runtime.no_orphan_snap", orphans == 0) or failed

	## --- Opaque rect web branch exists; headless is not web so crop may shrink ---
	## Assert combat_stage helper path via source already; here confirm desktop still crops.
	var CombatStage = load("res://scripts/combat_stage.gd")
	var stage = CombatStage.new()
	root.add_child(stage)
	var rect: Rect2 = stage._opaque_rect(_tex())
	if OS.has_feature("web"):
		failed = _check(failed, "runtime.web_full_rect", rect.size.x >= 8.0 and rect.size.y >= 8.0) or failed
	else:
		## Desktop may crop transparent pixel — either full or smaller is fine; just callable.
		failed = _check(failed, "runtime.desktop_opaque_ok", rect.size.x >= 1.0 and rect.size.y >= 1.0) or failed

	host.queue_free()
	stage.queue_free()
	await process_frame
	return failed


func _check(failed: bool, label: String, ok: bool) -> bool:
	if ok:
		print("OK  ", label)
		return failed
	print("FAIL ", label)
	return true
