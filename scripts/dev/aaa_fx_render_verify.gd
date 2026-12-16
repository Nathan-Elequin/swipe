extends SceneTree
## Render AAA FX diagnostics (shadow alone + full FX stack on a mid BG).
## Prefer a display / xvfb so ViewportTexture is real:
##   xvfb-run -a $GODOT --path . --rendering-driver opengl3 \
##     --script res://scripts/dev/aaa_fx_render_verify.gd
## Writes design/audit-shots/aaa-fx-fix/*.png


const AAA_FX := preload("res://scripts/fx/aaa_fx.gd")
const OUT_DIR := "design/audit-shots/aaa-fx-fix"
const W := 1680
const H := 1040


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var abs_out: String = ProjectSettings.globalize_path("res://") + OUT_DIR
	DirAccess.make_dir_recursive_absolute(abs_out)

	ProjectSettings.set_setting("aaa_fx/enabled", true)

	var shadow_ok := await _render_shadow_only(abs_out)
	var fx_ok := await _render_fx_stack(abs_out, true, "fx_on_composite.png")
	ProjectSettings.set_setting("aaa_fx/enabled", false)
	var off_ok := await _render_fx_stack(abs_out, false, "fx_off_composite.png")
	ProjectSettings.set_setting("aaa_fx/enabled", true)

	if not shadow_ok or not fx_ok or not off_ok:
		print("AAA_FX_RENDER_FAIL")
		quit(1)
		return
	print("AAA_FX_RENDER_OK -> %s" % OUT_DIR)
	quit(0)


func _make_disc_tex(size: int, col: Color) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := Vector2(size * 0.5, size * 0.5)
	var r: float = size * 0.48
	for y in size:
		for x in size:
			var d: float = Vector2(float(x) + 0.5, float(y) + 0.5).distance_to(c)
			if d <= r:
				img.set_pixel(x, y, col)
			else:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(img)


func _new_vp() -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = false
	vp.handle_input_locally = false
	root.add_child(vp)
	return vp


func _save_vp(vp: SubViewport, abs_path: String) -> bool:
	for _i in 8:
		await process_frame
	var tex: ViewportTexture = vp.get_texture()
	if tex == null:
		print("FAIL: no viewport texture for %s" % abs_path)
		return false
	var img: Image = tex.get_image()
	if img == null or img.get_width() < 8:
		print("FAIL: empty image for %s" % abs_path)
		return false
	var err: Error = img.save_png(abs_path)
	if err != OK:
		print("FAIL: save %s err=%s" % [abs_path, err])
		return false
	print("ok: wrote %s (%sx%s)" % [abs_path, img.get_width(), img.get_height()])
	return true


func _analyze_shadow_pixels(abs_path: String) -> bool:
	var img: Image = Image.load_from_file(abs_path)
	if img == null:
		print("FAIL: cannot reload %s" % abs_path)
		return false
	## Mid-tone BG is ~0.35 grey. A black rectangle would drop large regions near 0.
	var sample_pts := [
		Vector2i(W / 2, 80),
		Vector2i(W / 2 - 380, 200),
		Vector2i(W / 2 + 380, 200),
		Vector2i(W / 2 - 380, 520),
		Vector2i(W / 2 + 380, 520),
		Vector2i(40, 40),
		Vector2i(W - 40, 40),
		Vector2i(40, H - 40),
		Vector2i(W - 40, H - 40),
	]
	var near_black := 0
	for p in sample_pts:
		var c: Color = img.get_pixelv(p)
		var luma: float = c.r * 0.299 + c.g * 0.587 + c.b * 0.114
		if luma < 0.08:
			near_black += 1
	if near_black > 0:
		print("FAIL: near-black samples outside soft shadow (%s pts)" % near_black)
		return false
	## Edge of a 256px tex scaled ~2.8 around center — corners of the sprite quad
	## must not form a hard dark step vs BG.
	var bg: Color = img.get_pixel(80, 80)
	var near_quad := img.get_pixel(W / 2 + 420, 80)
	var step: float = absf(
		(bg.r + bg.g + bg.b) / 3.0 - (near_quad.r + near_quad.g + near_quad.b) / 3.0
	)
	if step > 0.12:
		print("FAIL: hard edge near shadow quad (step=%s)" % step)
		return false
	print("ok: shadow pixel check (no black box / hard edge)")
	return true


func _render_shadow_only(abs_out: String) -> bool:
	var vp := _new_vp()
	var host := Node2D.new()
	vp.add_child(host)

	var bg := ColorRect.new()
	bg.color = Color(0.35, 0.38, 0.36, 1.0)
	bg.size = Vector2(W, H)
	bg.z_as_relative = false
	bg.z_index = -10
	host.add_child(bg)

	## Build only the shadow the same way AaaFx does (via attach, then hide others).
	var layer: Node2D = AAA_FX.attach(host, Vector2(W, H), bg)
	if layer == null:
		print("FAIL: attach returned null for shadow-only")
		vp.queue_free()
		await process_frame
		return false
	for c in layer.get_children():
		if c.name != "AaaWheelShadow":
			(c as CanvasItem).visible = false
	var shadow: Sprite2D = layer.get_node_or_null("AaaWheelShadow")
	if shadow == null:
		print("FAIL: missing AaaWheelShadow")
		vp.queue_free()
		await process_frame
		return false
	shadow.position = Vector2(W * 0.5, 312.0)
	shadow.scale = Vector2(2.8, 2.4)

	var path := abs_out.path_join("diag_shadow_only_fixed.png")
	var ok := await _save_vp(vp, path)
	if ok:
		ok = _analyze_shadow_pixels(path)
	vp.queue_free()
	await process_frame
	return ok


func _render_fx_stack(abs_out: String, want_fx: bool, filename: String) -> bool:
	var vp := _new_vp()
	var host := Node2D.new()
	vp.add_child(host)

	## Prefer the approved mockup "before" plate so we can eye-compare mood.
	var bg := Sprite2D.new()
	bg.centered = false
	bg.z_as_relative = false
	bg.z_index = -10
	var before_abs := ProjectSettings.globalize_path("res://") + OUT_DIR + "/before_ref.png"
	var before_img := Image.load_from_file(before_abs)
	if before_img != null:
		bg.texture = ImageTexture.create_from_image(before_img)
		host.add_child(bg)
	else:
		## Flat stand-in when the ref plate is absent.
		var flat := ColorRect.new()
		flat.color = Color(0.18, 0.16, 0.14, 1.0)
		flat.size = Vector2(W, H)
		flat.z_as_relative = false
		flat.z_index = -10
		host.add_child(flat)
		bg = null

	var wheel := Control.new()
	wheel.name = "WheelView"
	wheel.z_as_relative = false
	wheel.z_index = 0
	wheel.position = Vector2(520, 120)
	wheel.size = Vector2(640, 640)
	host.add_child(wheel)
	## Soft circular stand-in (not a hard rect) so the shadow edge stays readable.
	var disc := Sprite2D.new()
	disc.centered = true
	disc.position = wheel.size * 0.5
	disc.texture = _make_disc_tex(256, Color(0.42, 0.28, 0.16, 0.88))
	disc.scale = Vector2(640.0 / 256.0, 640.0 / 256.0)
	wheel.add_child(disc)

	if want_fx:
		ProjectSettings.set_setting("aaa_fx/enabled", true)
		var after_node: Node = bg if bg != null and bg.get_parent() != null else null
		var layer: Node2D = AAA_FX.attach(host, Vector2(W, H), after_node)
		if layer == null:
			print("FAIL: FX attach null")
			vp.queue_free()
			await process_frame
			return false
		layer.bind_wheel(wheel)
	else:
		ProjectSettings.set_setting("aaa_fx/enabled", false)
		var layer_off: Node2D = AAA_FX.attach(host, Vector2(W, H), null)
		if layer_off != null:
			print("FAIL: FX off still attached a layer")
			vp.queue_free()
			await process_frame
			return false

	var path := abs_out.path_join(filename)
	var ok := await _save_vp(vp, path)
	vp.queue_free()
	await process_frame
	return ok
