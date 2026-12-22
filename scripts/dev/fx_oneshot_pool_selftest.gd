extends SceneTree
## SPI-4 PR2: FxOneShot pool reuses sprites; no leak after N plays.
## Run: godot --headless --path . --script res://scripts/dev/fx_oneshot_pool_selftest.gd

const OK_MARK := "FX_ONESHOT_POOL_OK"
const FAIL_MARK := "FX_ONESHOT_POOL_FAIL"
const FX := preload("res://scripts/fx_oneshot.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _source_locks() or failed
	failed = await _reuse_same_instance() or failed
	failed = await _no_leak_after_burst() or failed
	failed = await _scrub_after_freed_idle() or failed
	failed = _frames_cache_hits() or failed
	failed = _empty_pool_fallback() or failed
	FX.clear_pool_for_tests()
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _source_locks() -> bool:
	var failed := false
	var fx_src := FileAccess.get_file_as_string("res://scripts/fx_oneshot.gd")
	var warm := FileAccess.get_file_as_string("res://scripts/web_resolve_fx_warm.gd")
	var smoke := FileAccess.get_file_as_string("res://tools/qa/run_tip_smoke.sh")
	var audit := FileAccess.get_file_as_string("res://docs/perf/web-lag-audit-2026-12-01.md")
	failed = _check(failed, "pool.acquire", fx_src.find("func _acquire") >= 0) or failed
	failed = _check(failed, "pool.release", fx_src.find("func release") >= 0) or failed
	failed = _check(failed, "pool.max", fx_src.find("POOL_MAX") >= 0) or failed
	failed = _check(failed, "scrub.valid.first", fx_src.find("func _as_live_sprite") >= 0) or failed
	failed = _check(failed, "frames.cache", fx_src.find("_frames_cache") >= 0) or failed
	failed = _check(failed, "loop.skips.pool", fx_src.find("Looping FX") >= 0 or fx_src.find("loop:") >= 0) or failed
	failed = _check(failed, "warm.uses.release", warm.find("FX_ONESHOT.release") >= 0) or failed
	failed = _check(failed, "tip_smoke.wired", smoke.find("fx_oneshot_pool_selftest.gd") >= 0) or failed
	failed = _check(failed, "audit.post_fix", audit.find("## Post-fix status") >= 0) or failed
	return failed


func _tex() -> Texture2D:
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 0, 1, 1))
	return ImageTexture.create_from_image(img)


func _reuse_same_instance() -> bool:
	var failed := false
	FX.clear_pool_for_tests()
	var host := Node2D.new()
	host.name = "FxPoolHost"
	root.add_child(host)
	var frames: Array = [_tex(), _tex()]
	var a: AnimatedSprite2D = FX.play(host, frames, Vector2(10, 10), 4.0, 60.0, false, 40)
	failed = _check(failed, "reuse.first", a != null and is_instance_valid(a)) or failed
	if a != null and a.is_playing():
		await a.animation_finished
	## Allow release handler to run.
	await process_frame
	failed = _check(failed, "reuse.idle.after", FX.pool_idle_count() >= 1) or failed
	failed = _check(failed, "reuse.detached", a.get_parent() == null) or failed
	var b: AnimatedSprite2D = FX.play(host, frames, Vector2(20, 20), 4.0, 60.0, false, 40)
	failed = _check(failed, "reuse.same.instance", a == b) or failed
	if b != null and b.is_playing():
		await b.animation_finished
	await process_frame
	host.queue_free()
	await process_frame
	return failed


func _no_leak_after_burst() -> bool:
	var failed := false
	FX.clear_pool_for_tests()
	var host := Node2D.new()
	host.name = "FxPoolBurst"
	root.add_child(host)
	var frames: Array = [_tex()]
	var n := 12
	var live: Array = []
	for i in n:
		var spr: AnimatedSprite2D = FX.play(host, frames, Vector2(i * 4, 0), 4.0, 60.0, false, 40)
		if spr != null:
			live.append(spr)
	failed = _check(failed, "burst.spawned", live.size() == n) or failed
	for spr_v in live:
		var spr: AnimatedSprite2D = spr_v
		if spr != null and is_instance_valid(spr) and spr.is_playing():
			await spr.animation_finished
	await process_frame
	await process_frame
	var kids := 0
	for c in host.get_children():
		if c is AnimatedSprite2D:
			kids += 1
	failed = _check(failed, "burst.no.host.children", kids == 0) or failed
	failed = _check(failed, "burst.pool.bounded", FX.pool_idle_count() <= FX.POOL_MAX) or failed
	failed = _check(failed, "burst.pool.nonzero", FX.pool_idle_count() >= 1) or failed
	## Sequential reuse should not grow past prior idle count much.
	var idle_before := FX.pool_idle_count()
	for i in 8:
		var spr2: AnimatedSprite2D = FX.play(host, frames, Vector2.ZERO, 4.0, 60.0, false, 40)
		if spr2 != null and spr2.is_playing():
			await spr2.animation_finished
		await process_frame
	failed = _check(failed, "burst.reuse.no.grow", FX.pool_idle_count() <= idle_before) or failed
	host.queue_free()
	await process_frame
	return failed


## Toss / parent free can leave a recycled sprite already gone. Scrub must
## not use `is` on that freed ref (Godot: "Left operand of 'is' is a previously freed instance").
func _scrub_after_freed_idle() -> bool:
	var failed := false
	FX.clear_pool_for_tests()
	var host := Node2D.new()
	host.name = "FxPoolFreedIdle"
	root.add_child(host)
	var frames: Array = [_tex(), _tex()]
	var a: AnimatedSprite2D = FX.play(host, frames, Vector2(10, 10), 4.0, 60.0, false, 40)
	failed = _check(failed, "freed.first", a != null and is_instance_valid(a)) or failed
	if a != null and a.is_playing():
		await a.animation_finished
	await process_frame
	failed = _check(failed, "freed.idle", FX.pool_idle_count() >= 1) or failed
	if a != null and is_instance_valid(a):
		a.free()
	await process_frame
	failed = _check(failed, "freed.scrub.silent", FX.pool_idle_count() == 0) or failed
	var b: AnimatedSprite2D = FX.play(host, frames, Vector2(20, 20), 4.0, 60.0, false, 40)
	failed = _check(failed, "freed.play.after", b != null and is_instance_valid(b)) or failed
	if b != null and is_instance_valid(b) and b.is_playing():
		await b.animation_finished
	await process_frame
	host.queue_free()
	await process_frame
	return failed


func _frames_cache_hits() -> bool:
	var failed := false
	FX.clear_pool_for_tests()
	var host := Node2D.new()
	root.add_child(host)
	var t := _tex()
	var frames: Array = [t]
	FX.play(host, frames, Vector2.ZERO, 4.0, 14.0, false, 40)
	var size1 := FX.frames_cache_size()
	FX.play(host, frames, Vector2.ZERO, 4.0, 14.0, false, 40)
	var size2 := FX.frames_cache_size()
	failed = _check(failed, "cache.populated", size1 >= 1) or failed
	failed = _check(failed, "cache.stable", size2 == size1) or failed
	host.queue_free()
	return failed


func _empty_pool_fallback() -> bool:
	var failed := false
	FX.clear_pool_for_tests()
	failed = _check(failed, "fallback.empty", FX.pool_idle_count() == 0) or failed
	var host := Node2D.new()
	root.add_child(host)
	var spr: AnimatedSprite2D = FX.play(host, [_tex()], Vector2.ZERO, 4.0, 30.0, false, 40)
	failed = _check(failed, "fallback.allocates", spr != null) or failed
	host.queue_free()
	return failed


func _check(failed: bool, label: String, ok: bool) -> bool:
	print(("PASS " if ok else "FAIL ") + label)
	return failed or not ok
