extends SceneTree
## Headless checks for the AAA 2D dungeon FX layer.
## Run: godot --headless --path . -s res://scripts/dev/aaa_fx_selftest.gd
## Expect: AAA_FX_SELFTEST_OK


const AAA_FX := preload("res://scripts/fx/aaa_fx.gd")


class RMHost extends Node:
	## JuiceCombat.reduce_motion_on walks ancestors for this property.
	var reduce_motion: bool = true


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _check_scripts_parse() or failed
	failed = await _check_layer_on_and_off() or failed
	failed = await _check_wheel_rect_stable() or failed
	failed = await _check_reduce_motion() or failed
	failed = _check_rim_bake() or failed
	if failed:
		print("AAA_FX_SELFTEST_FAIL")
		quit(1)
		return
	print("AAA_FX_SELFTEST_OK")
	quit(0)


func _check(failed: bool, label: String, ok: bool) -> bool:
	if not ok:
		print("FAIL: ", label)
		return true
	print("ok: ", label)
	return failed


func _check_scripts_parse() -> bool:
	var failed := false
	var paths := [
		"res://scripts/fx/aaa_fx.gd",
		"res://scripts/main.gd",
		"res://scripts/boss_wheel.gd",
		"res://scripts/combat_stage.gd",
		"res://shaders/aaa_vignette.gdshader",
		"res://shaders/aaa_grade.gdshader",
		"res://shaders/aaa_rim.gdshader",
		"res://shaders/aaa_rim_outline.gdshader",
	]
	for p in paths:
		failed = _check(failed, "exists %s" % p, ResourceLoader.exists(p)) or failed
		if p.ends_with(".gd"):
			var scr: Variant = load(p)
			failed = _check(failed, "loads %s" % p, scr is GDScript) or failed
		elif p.ends_with(".gdshader"):
			var sh: Variant = load(p)
			failed = _check(failed, "loads %s" % p, sh is Shader) or failed
	failed = _check(failed, "master default on", AAA_FX.AAA_FX_ENABLED == true) or failed
	failed = _check(failed, "undo doc exists", FileAccess.file_exists("res://docs/aaa-fx-undo.md")) or failed
	failed = _check(
		failed,
		"repot request exists",
		FileAccess.file_exists("res://playtest/repot/inbox/REQ-20261216-aaa-fx.md")
	) or failed
	var fog0 := "res://assets/fx/aaa/fx_fog_loop_00.png"
	failed = _check(failed, "fog asset", ResourceLoader.exists(fog0)) or failed
	return failed


func _check_layer_on_and_off() -> bool:
	var failed := false
	var root_n := Node.new()
	root.add_child(root_n)

	var bg := Control.new()
	bg.name = "DungeonBgStandIn"
	bg.z_index = -8
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_n.add_child(bg)

	var ui := Control.new()
	ui.name = "UiRoot"
	ui.z_index = 40
	ui.position = Vector2(20, 20)
	ui.size = Vector2(200, 400)
	root_n.add_child(ui)

	var wheel := Control.new()
	wheel.name = "WheelView"
	wheel.z_index = 0
	wheel.position = Vector2(520, 120)
	wheel.size = Vector2(640, 640)
	root_n.add_child(wheel)

	ProjectSettings.set_setting("aaa_fx/enabled", true)
	var layer_on: Node2D = AAA_FX.attach(root_n, Vector2(1680, 1040), bg)
	failed = _check(failed, "ON attach returns layer", layer_on != null) or failed
	failed = _check(
		failed,
		"ON named AaaFxLayer",
		layer_on != null and layer_on.name == AAA_FX.LAYER_NAME
	) or failed
	failed = _check(
		failed,
		"ON child of host",
		layer_on != null and layer_on.get_parent() == root_n
	) or failed
	if layer_on != null:
		layer_on.bind_wheel(wheel)
		await process_frame
		await process_frame
		failed = _check(failed, "ON fog present", layer_on.get_node_or_null("AaaFog") != null) or failed
		failed = _check(failed, "ON vignette present", layer_on.get_node_or_null("AaaVignette") != null) or failed
		failed = _check(failed, "ON grade present", layer_on.get_node_or_null("AaaGrade") != null) or failed
		failed = _check(failed, "ON dust present", layer_on.get_node_or_null("AaaDust") != null) or failed
		failed = _check(
			failed,
			"ON wheel shadow present",
			layer_on.get_node_or_null("AaaWheelShadow") != null
		) or failed
		failed = _check(failed, "ON shaft0 present", layer_on.get_node_or_null("AaaShaft0") != null) or failed
		var fog: CanvasItem = layer_on.get_node_or_null("AaaFog")
		failed = _check(
			failed,
			"ON fog z behind wheel",
			fog != null and fog.z_index < wheel.z_index
		) or failed
		failed = _check(
			failed,
			"ON fog z behind UI",
			fog != null and fog.z_index < ui.z_index
		) or failed
		var shadow: CanvasItem = layer_on.get_node_or_null("AaaWheelShadow")
		failed = _check(
			failed,
			"ON shadow z behind wheel",
			shadow != null and shadow.z_index < wheel.z_index
		) or failed
		var dust: CPUParticles2D = layer_on.get_node_or_null("AaaDust")
		failed = _check(
			failed,
			"ON dust capped",
			dust != null and dust.amount <= AAA_FX.DUST_MAX
		) or failed
		failed = _check(
			failed,
			"ON no labels",
			layer_on.find_children("*", "Label", true, false).is_empty()
		) or failed

	## OFF: no FX nodes; tree matches old layout (bg + ui + wheel only extras removed).
	if layer_on != null:
		layer_on.free()
	ProjectSettings.set_setting("aaa_fx/enabled", false)
	var layer_off: Node2D = AAA_FX.attach(root_n, Vector2(1680, 1040), bg)
	failed = _check(failed, "OFF attach returns null", layer_off == null) or failed
	failed = _check(
		failed,
		"OFF no AaaFxLayer node",
		root_n.get_node_or_null(AAA_FX.LAYER_NAME) == null
	) or failed
	failed = _check(failed, "OFF bg still present", root_n.get_node_or_null("DungeonBgStandIn") != null) or failed
	failed = _check(failed, "OFF wheel still present", root_n.get_node_or_null("WheelView") != null) or failed
	failed = _check(failed, "OFF ui still present", root_n.get_node_or_null("UiRoot") != null) or failed

	## Restore default for later checks / other scripts in-process.
	ProjectSettings.set_setting("aaa_fx/enabled", true)
	root_n.queue_free()
	await process_frame
	return failed


func _check_wheel_rect_stable() -> bool:
	var failed := false
	var root_n := Node.new()
	root.add_child(root_n)
	root_n.set("position", Vector2.ZERO)

	var bg := Control.new()
	bg.z_index = -8
	bg.size = Vector2(1680, 1040)
	root_n.add_child(bg)

	var wheel := Control.new()
	wheel.name = "WheelView"
	wheel.z_index = 0
	wheel.position = Vector2(520, 120)
	wheel.size = Vector2(640, 640)
	root_n.add_child(wheel)

	await process_frame
	var before: Rect2 = wheel.get_global_rect()

	ProjectSettings.set_setting("aaa_fx/enabled", true)
	var layer: Node2D = AAA_FX.attach(root_n, Vector2(1680, 1040), bg)
	failed = _check(failed, "wheel test layer on", layer != null) or failed
	if layer != null:
		layer.bind_wheel(wheel)
	for _i in 4:
		await process_frame
	var after_on: Rect2 = wheel.get_global_rect()
	failed = _check(
		failed,
		"wheel rect identical with FX on",
		before.is_equal_approx(after_on)
	) or failed
	failed = _check(
		failed,
		"wheel position unchanged",
		wheel.position.is_equal_approx(Vector2(520, 120))
	) or failed
	failed = _check(
		failed,
		"wheel size unchanged",
		wheel.size.is_equal_approx(Vector2(640, 640))
	) or failed

	if layer != null:
		layer.free()
	ProjectSettings.set_setting("aaa_fx/enabled", false)
	var layer2: Node2D = AAA_FX.attach(root_n, Vector2(1680, 1040), bg)
	failed = _check(failed, "wheel test layer off null", layer2 == null) or failed
	for _i in 4:
		await process_frame
	var after_off: Rect2 = wheel.get_global_rect()
	failed = _check(
		failed,
		"wheel rect identical with FX off",
		before.is_equal_approx(after_off)
	) or failed
	failed = _check(
		failed,
		"on/off wheel rect match",
		after_on.is_equal_approx(after_off)
	) or failed

	ProjectSettings.set_setting("aaa_fx/enabled", true)
	root_n.queue_free()
	await process_frame
	return failed


func _check_reduce_motion() -> bool:
	var failed := false
	var root_n := RMHost.new()
	root_n.reduce_motion = true
	root.add_child(root_n)

	var bg := Control.new()
	bg.z_index = -8
	root_n.add_child(bg)

	ProjectSettings.set_setting("aaa_fx/enabled", true)
	var layer: Node2D = AAA_FX.attach(root_n, Vector2(1680, 1040), bg)
	failed = _check(failed, "RM layer on", layer != null) or failed
	if layer != null:
		layer._sync_reduce_motion()
		await process_frame
		await process_frame
		failed = _check(failed, "RM flag latched", layer._reduce_motion == true) or failed
		var fog: Sprite2D = layer.get_node_or_null("AaaFog")
		var dust: CPUParticles2D = layer.get_node_or_null("AaaDust")
		failed = _check(failed, "RM fog static frame 08", fog != null and fog.texture != null) or failed
		if fog != null and fog.texture != null and layer._fog_frames.size() > 8:
			failed = _check(
				failed,
				"RM fog uses frame 08",
				fog.texture == layer._fog_frames[8]
			) or failed
		failed = _check(
			failed,
			"RM dust hidden or frozen",
			dust != null and (not dust.emitting or is_equal_approx(dust.speed_scale, 0.0))
		) or failed
		var pool: Sprite2D = layer.get_node_or_null("AaaCandlePool0")
		if pool != null:
			var a0: float = pool.modulate.a
			layer._t = 1.7
			layer._process(0.16)
			failed = _check(
				failed,
				"RM no candle flicker",
				is_equal_approx(pool.modulate.a, a0)
			) or failed
		var shaft: Sprite2D = layer.get_node_or_null("AaaShaft0")
		if shaft != null and layer._shaft_frames.size() > 8:
			failed = _check(
				failed,
				"RM shaft static frame 08",
				shaft.texture == layer._shaft_frames[8]
			) or failed

	ProjectSettings.set_setting("aaa_fx/enabled", true)
	root_n.queue_free()
	await process_frame
	return failed


func _check_rim_bake() -> bool:
	var failed := false
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	## Opaque body with transparent row above → top edge at y=2.
	for x in range(2, 6):
		for y in range(2, 6):
			img.set_pixel(x, y, Color("6a5a4a"))
	var src := ImageTexture.create_from_image(img)
	AAA_FX.clear_rim_cache()
	var lit: Texture2D = AAA_FX.rim_lit_texture(src, Color("f0e6d2"))
	failed = _check(failed, "rim bake returns texture", lit != null) or failed
	var out: Image = lit.get_image()
	failed = _check(failed, "rim bake image", out != null) or failed
	if out != null:
		var edge: Color = out.get_pixel(3, 2)
		var body: Color = out.get_pixel(3, 4)
		failed = _check(failed, "rim edge pulled toward rim", edge.r > body.r - 0.01) or failed
		failed = _check(failed, "rim edge not identical to body", not edge.is_equal_approx(body)) or failed
	return failed
