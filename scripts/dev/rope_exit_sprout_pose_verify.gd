extends SceneTree
## Rope Exit Sprout idle pose at HUB_SPROUT_SCALE: feet match old scale-2.0 spot.
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 --script res://scripts/dev/rope_exit_sprout_pose_verify.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const ROPE := preload("res://scripts/cabin/rope_exit.gd")
const OUT := "res://design/audit-shots/cursor/dec31_reversion/06-rope-exit-sprout-pose.png"

func _initialize() -> void:
	await _run()


func _run() -> void:
	var lib = LIB.new()
	lib.boot(self)
	await process_frame
	await process_frame
	var main = lib.main
	if main == null or main.rope_exit == null:
		print("FAIL no rope_exit")
		quit(1)
		return
	var rx = main.rope_exit
	## Open Rest Area so Sprout is posed under the shaft.
	if rx.has_method("open_exit"):
		rx.open_exit(1, [])
	for _i in 20:
		await process_frame
	if rx.has_method("_reset_hero_pose"):
		rx._reset_hero_pose()
	await process_frame
	await RenderingServer.frame_post_draw

	var grow: float = 64.0 * (ROPE.SPROUT_SCALE - 2.0)
	if absf(grow - 9.28) > 0.001:
		print("FAIL grow want 9.28 got %s" % grow)
		quit(1)
		return
	## KIT.pt multiplies design coords by PX (4). Compare in screen space.
	var want: Vector2 = Vector2(ROPE.SPROUT_X, ROPE.SPROUT_Y) * 4.0
	var pos: Vector2 = rx._hero.position if rx._hero != null else Vector2.INF
	if absf(pos.x - want.x) > 0.05 or absf(pos.y - want.y) > 0.05:
		print("FAIL pose want %s got %s (design %s,%s)" % [want, pos, ROPE.SPROUT_X, ROPE.SPROUT_Y])
		quit(1)
		return
	## Feet (bottom of 64×scale sprite) match old scale-2.0 feet at design y 208+128.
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
