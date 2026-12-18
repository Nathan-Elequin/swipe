extends SceneTree
## Block forge / ice ring must not linger after Block→0, Spin, or explicit clear.
## Run: godot --headless --path . --script res://scripts/dev/block_ring_clear_selftest.gd
## Expect: BLOCK_RING_CLEAR_OK

const JUICE := preload("res://scripts/fx/juice_combat.gd")
const FX_ONESHOT := preload("res://scripts/fx_oneshot.gd")
const DUNGEON_ART := preload("res://scripts/dungeon_art.gd")

var _failed := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	FX_ONESHOT.clear_pool_for_tests()
	JUICE.clear_block_ring_fx(null)

	var host := Node2D.new()
	host.name = "BlockRingHost"
	root.add_child(host)

	## Contract: clear helper + call sites.
	var juice_src := FileAccess.get_file_as_string("res://scripts/fx/juice_combat.gd")
	_check("clear_block_ring_fx defined", juice_src.find("static func clear_block_ring_fx(") >= 0)
	_check("spawn_ice_ring tracks", juice_src.find("_track_block_ring(parts") >= 0)
	_check("play_fx tracks block_forge", juice_src.find("stem == \"block_forge\"") >= 0 or juice_src.find("stem == 'block_forge'") >= 0)
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	_check("main clears on undo", main_src.find("JUICE.clear_block_ring_fx(self)") >= 0)
	_check("main clears on blk refresh", main_src.find("if blk <= 0 and _blk_shown > 0") >= 0)
	var wheel_src := FileAccess.get_file_as_string("res://scripts/boss_wheel.gd")
	_check("spin_to clears block ring", wheel_src.find("JUICE.clear_block_ring_fx(host)") >= 0)
	_check("blk punch uses hub_blk_pos", wheel_src.find("_hub_blk_pos") >= 0)
	_check("play_slay clears stamp", wheel_src.find("func _clear_slay_stamp(") >= 0)

	## Spawn forge + ice ring, interrupt mid-play, then clear — nothing visible left.
	var art := DUNGEON_ART.new()
	var at := Vector2(420, 640)
	var spr: AnimatedSprite2D = JUICE.play_fx_or_fallback(
		host, art, "block_forge", at, func() -> void:
			JUICE.spawn_ice_ring(host, at, 6)
	, 3.0, 14.0, 48
	)
	if spr == null:
		JUICE.spawn_ice_ring(host, at, 8)
	else:
		if spr.is_playing():
			spr.stop()
		spr.visible = true
	JUICE.spawn_ice_ring(host, at + Vector2(8, 0), 6)
	await process_frame
	_check("spawned some block ring child", _count_block_named(host) >= 1 or spr != null)

	JUICE.clear_block_ring_fx(host)
	await process_frame
	await process_frame
	_check("no JuiceIceRing after clear", _count_named(host, "JuiceIceRing") == 0)
	_check("no JuiceBlockForge after clear", _count_named(host, "JuiceBlockForge") == 0)
	_check("no visible FxOneShot block ring", _count_visible_block_fx(host) == 0)

	## Second pass: clear is idempotent.
	JUICE.clear_block_ring_fx(host)
	_check("idempotent clear", _count_block_named(host) == 0)

	host.queue_free()
	FX_ONESHOT.clear_pool_for_tests()

	if _failed > 0:
		print("BLOCK_RING_CLEAR_FAIL")
		quit(1)
		return
	print("BLOCK_RING_CLEAR_OK")
	quit(0)


func _count_named(nroot: Node, nm: String) -> int:
	var n := 0
	for c in nroot.get_children():
		if str(c.name) == nm and is_instance_valid(c):
			n += 1
		if c.get_child_count() > 0:
			n += _count_named(c, nm)
	return n


func _count_block_named(nroot: Node) -> int:
	return _count_named(nroot, "JuiceIceRing") + _count_named(nroot, "JuiceBlockForge")


func _count_visible_block_fx(nroot: Node) -> int:
	var n := 0
	for c in nroot.get_children():
		if c is AnimatedSprite2D and is_instance_valid(c) and (c as CanvasItem).visible:
			var spr := c as AnimatedSprite2D
			if str(spr.name) == "JuiceBlockForge":
				n += 1
			elif str(spr.name) == "FxOneShot" and spr.sprite_frames != null:
				var sf: SpriteFrames = spr.sprite_frames
				if sf.has_animation(&"fx") and sf.get_frame_count(&"fx") > 0:
					var tex: Texture2D = sf.get_frame_texture(&"fx", 0)
					if tex != null:
						var path: String = tex.resource_path
						if path.find("block_forge") >= 0 or path.find("block_clang") >= 0:
							n += 1
		if c.get_child_count() > 0:
			n += _count_visible_block_fx(c)
	return n


func _check(label: String, ok: bool) -> void:
	print("CASE %s ok=%s" % [label, ok])
	if not ok:
		_failed += 1
		push_error("CASE failed: %s" % label)
