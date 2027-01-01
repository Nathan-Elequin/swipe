extends SceneTree
## Rope Exit Sprout idle pose at HUB_SPROUT_SCALE: feet match old scale-2.0 spot.
## Standalone room (setup + open_exit) so the shot is Rest Area Sprout under the shaft.
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 --script res://scripts/dev/rope_exit_sprout_pose_verify.gd

const ROPE := preload("res://scripts/cabin/rope_exit.gd")
const OUT := "res://design/audit-shots/cursor/dec31_reversion/06-rope-exit-sprout-pose.png"

func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1680, 1040))
	await process_frame
	var rx = ROPE.new()
	get_root().add_child(rx)
	rx.setup(null, {})
	rx.visible = true
	rx.open_exit(1, [])
	for _i in 30:
		await process_frame
	rx._reset_hero_pose()
	## Dismiss lesson dialog if it covers Sprout.
	if rx.get("_dialog") != null and rx.has_method("lesson_open"):
		for _j in 60:
			if not rx.lesson_open():
				break
			rx._dialog.advance_or_pick()
			await process_frame
	await process_frame
	await RenderingServer.frame_post_draw

	var grow: float = 64.0 * (ROPE.SPROUT_SCALE - 2.0)
	if absf(grow - 9.28) > 0.001:
		print("FAIL grow want 9.28 got %s" % grow)
		quit(1)
		return
	if rx._hero == null:
		print("FAIL no hero after open_exit")
		quit(1)
		return
	var want: Vector2 = Vector2(ROPE.SPROUT_X, ROPE.SPROUT_Y) * 4.0
	var pos: Vector2 = rx._hero.position
	if absf(pos.x - want.x) > 0.05 or absf(pos.y - want.y) > 0.05:
		print("FAIL pose want %s got %s (design %s,%s)" % [want, pos, ROPE.SPROUT_X, ROPE.SPROUT_Y])
		quit(1)
		return
	var px := 4.0
	var feet_y: float = pos.y + 64.0 * ROPE.SPROUT_SCALE * px
	var old_feet_y: float = (208.0 + 64.0 * 2.0) * px
	if absf(feet_y - old_feet_y) > 0.05:
		print("FAIL feet_y want %s got %s" % [old_feet_y, feet_y])
		quit(1)
		return

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	var img: Image = get_root().get_viewport().get_texture().get_image()
	if img:
		img.save_png(OUT)
		print("shot ", OUT, " ", img.get_width(), "x", img.get_height())
	print("ROPE_EXIT_SPROUT_POSE_OK grow=%s pos=%s feet_y=%s" % [grow, pos, feet_y])
	quit(0)
