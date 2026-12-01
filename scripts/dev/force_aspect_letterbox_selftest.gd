extends SceneTree
## Force design aspect (1680×1040) with letterbox/pillarbox — never expand.
## Run: godot --headless --path . --script res://scripts/dev/force_aspect_letterbox_selftest.gd
## Expect: FORCE_ASPECT_LETTERBOX_OK


const OK_MARK := "FORCE_ASPECT_LETTERBOX_OK"
const FAIL_MARK := "FORCE_ASPECT_LETTERBOX_FAIL"
const DESIGN := Vector2(1680.0, 1040.0)
const DESIGN_ASPECT := 1680.0 / 1040.0
const CLEAR := Color(0.102, 0.09, 0.078, 1.0)

## Browser / itch iframe shapes Nathan hit (and a few stress sizes).
const WINDOWS: Array[Vector2] = [
	Vector2(1024, 683),
	Vector2(1680, 1040),
	Vector2(900, 900),
	Vector2(640, 960),
	Vector2(2560, 1080),
]


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _source_locks() or failed
	failed = _keep_letterbox_math() or failed
	failed = await _splash_covers_design() or failed
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _source_locks() -> bool:
	var failed := false
	var proj := FileAccess.get_file_as_string("res://project.godot")
	failed = _check(failed, "proj.viewport_w", proj.find("window/size/viewport_width=1680") >= 0) or failed
	failed = _check(failed, "proj.viewport_h", proj.find("window/size/viewport_height=1040") >= 0) or failed
	failed = _check(failed, "proj.stretch_canvas", proj.find('window/stretch/mode="canvas_items"') >= 0) or failed
	## aspect=keep is Godot's default — --import may drop the explicit line from
	## project.godot while ProjectSettings still reports keep. Ban expand either way.
	failed = _check(
		failed,
		"proj.aspect_keep",
		str(ProjectSettings.get_setting("display/window/stretch/aspect", "")) == "keep"
	) or failed
	failed = _check(failed, "proj.no_expand", proj.find('aspect="expand"') < 0) or failed
	failed = _check(
		failed,
		"proj.clear_dark",
		proj.find("environment/defaults/default_clear_color=Color(0.102, 0.09, 0.078, 1)") >= 0
	) or failed

	var splash := FileAccess.get_file_as_string("res://scripts/ui/biome_splash.gd")
	failed = _check(failed, "splash.full_backing", splash.find('name = "FullBacking"') >= 0) or failed
	failed = _check(failed, "splash.backing_opaque", splash.find("Color(0.102, 0.09, 0.078, 1.0)") >= 0) or failed

	var main := FileAccess.get_file_as_string("res://scripts/main.gd")
	failed = _check(failed, "main.hide_ui_splash", main.find("_ui_root.visible = false") >= 0 and main.find("_present_campaign_splash") >= 0) or failed
	failed = _check(failed, "main.restore_ui_splash", main.find("func _on_biome_splash_tree_exiting") >= 0) or failed

	var smoke := FileAccess.get_file_as_string("res://tools/qa/run_tip_smoke.sh")
	failed = _check(failed, "tip_smoke.wired", smoke.find("force_aspect_letterbox_selftest.gd") >= 0) or failed
	## Must not const-preload scripts/dev from shipped scripts.
	failed = _check(failed, "no.dev.preload.splash", splash.find('preload("res://scripts/dev/') < 0) or failed
	failed = _check(failed, "no.dev.preload.main", main.find('preload("res://scripts/dev/') < 0) or failed
	return failed


## With aspect=keep, content area inside any window keeps DESIGN aspect; bars are outside.
func _keep_letterbox_math() -> bool:
	var failed := false
	for win in WINDOWS:
		var content: Rect2 = _keep_content_rect(win)
		var tag := "%dx%d" % [int(win.x), int(win.y)]
		failed = _check(failed, "%s.inside_window" % tag, Rect2(Vector2.ZERO, win).encloses(content)) or failed
		failed = _check(failed, "%s.nonempty" % tag, content.size.x > 1.0 and content.size.y > 1.0) or failed
		var aspect: float = content.size.x / maxf(1.0, content.size.y)
		failed = _check(failed, "%s.aspect_design" % tag, is_equal_approx(aspect, DESIGN_ASPECT)) or failed
		## Content never exceeds design logical size when scale ≤ 1; when window is
		## larger, scale > 1 but aspect still matches (uniform scale of DESIGN).
		var scale: float = content.size.x / DESIGN.x
		failed = _check(
			failed,
			"%s.uniform_scale" % tag,
			is_equal_approx(content.size.y, DESIGN.y * scale)
		) or failed
	return failed


func _splash_covers_design() -> bool:
	var failed := false
	var BiomeSplash = load("res://scripts/ui/biome_splash.gd")
	var host := Control.new()
	host.size = DESIGN
	host.custom_minimum_size = DESIGN
	root.add_child(host)
	var splash = BiomeSplash.new()
	host.add_child(splash)
	## Force build without full play_in (needs copy keys); call _build via play_in skip path.
	splash.call("_build")
	await process_frame
	var backing: ColorRect = splash.find_child("FullBacking", true, false) as ColorRect
	failed = _check(failed, "splash.backing_node", backing != null) or failed
	if backing != null:
		## Anchored full-rect under a DESIGN host → covers the design viewport.
		var br: Rect2 = backing.get_rect()
		## After one frame anchors resolve; fall back to host size if still zero.
		if br.size.x < 1.0 or br.size.y < 1.0:
			br = Rect2(Vector2.ZERO, host.size)
			failed = _check(failed, "splash.backing_anchors", backing.anchor_right >= 0.99 and backing.anchor_bottom >= 0.99) or failed
		else:
			failed = _check(failed, "splash.backing_covers_w", br.size.x >= DESIGN.x - 1.0) or failed
			failed = _check(failed, "splash.backing_covers_h", br.size.y >= DESIGN.y - 1.0) or failed
		failed = _check(failed, "splash.backing_opaque", backing.color.a >= 0.999) or failed
		failed = _check(
			failed,
			"splash.backing_clear_match",
			is_equal_approx(backing.color.r, CLEAR.r)
			and is_equal_approx(backing.color.g, CLEAR.g)
			and is_equal_approx(backing.color.b, CLEAR.b)
		) or failed
	host.queue_free()
	await process_frame
	return failed


func _keep_content_rect(window: Vector2) -> Rect2:
	var sx: float = window.x / DESIGN.x
	var sy: float = window.y / DESIGN.y
	var s: float = minf(sx, sy)
	var size := DESIGN * s
	var pos := (window - size) * 0.5
	return Rect2(pos, size)


func _check(failed: bool, label: String, ok: bool) -> bool:
	print(("PASS " if ok else "FAIL ") + label)
	return failed or not ok
