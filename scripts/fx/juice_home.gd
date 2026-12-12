extends RefCounted
class_name JuiceHome
## Lane R2-A helpers — cabin / title / meta overlay juice.
## Additive only. Uses JuiceUi process-pause tweens and reduce-motion guards.


const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const AwaitUtil := preload("res://scripts/await_util.gd")


## Shared cabin modal open: panel scale 0.95→1.0 BACK 0.18 + optional scrim fade 0.12.
static func overlay_open(host: Node, panel: CanvasItem, scrim: CanvasItem = null) -> Tween:
	if host == null or panel == null or not is_instance_valid(panel):
		return null
	if JuiceUi.reduce_motion_enabled(host):
		panel.modulate.a = 1.0
		if panel is Control:
			(panel as Control).scale = Vector2.ONE
		if scrim != null and is_instance_valid(scrim):
			scrim.modulate.a = 1.0
		var tw_rm := JuiceUi.process_tween(host)
		if tw_rm != null:
			tw_rm.tween_property(panel, "modulate:a", 1.0, 0.08)
		return tw_rm
	if panel is Control:
		var ctl := panel as Control
		if ctl.pivot_offset == Vector2.ZERO and ctl.size != Vector2.ZERO:
			ctl.pivot_offset = ctl.size * 0.5
		ctl.scale = Vector2.ONE * 0.95
	panel.modulate.a = 0.0
	if scrim != null and is_instance_valid(scrim):
		scrim.modulate.a = 0.0
	var tw := JuiceUi.process_tween(host)
	tw.set_parallel(true)
	tw.tween_property(panel, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if panel is Control:
		tw.tween_property(panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if scrim != null and is_instance_valid(scrim):
		tw.tween_property(scrim, "modulate:a", 1.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return tw


## Shared cabin modal close: scale 0.97 + fade 0.12, then hide + optional emit.
## Caller should await, then set visible=false and emit closed.
static func overlay_close(host: Node, panel: CanvasItem, scrim: CanvasItem = null) -> Tween:
	if host == null or panel == null or not is_instance_valid(panel):
		return null
	if JuiceUi.reduce_motion_enabled(host):
		var tw_rm := JuiceUi.process_tween(host)
		if tw_rm != null:
			tw_rm.set_parallel(true)
			tw_rm.tween_property(panel, "modulate:a", 0.0, 0.08)
			if scrim != null and is_instance_valid(scrim):
				tw_rm.tween_property(scrim, "modulate:a", 0.0, 0.08)
		return tw_rm
	var tw := JuiceUi.process_tween(host)
	tw.set_parallel(true)
	if panel is Control:
		tw.tween_property(panel, "scale", Vector2.ONE * 0.97, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(panel, "modulate:a", 0.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if scrim != null and is_instance_valid(scrim):
		tw.tween_property(scrim, "modulate:a", 0.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	return tw


static func await_overlay_close(host: Node, panel: CanvasItem, scrim: CanvasItem = null) -> void:
	var tw := overlay_close(host, panel, scrim)
	if tw != null:
		await AwaitUtil.bound_tween(host, tw)


## Quadratic bezier ghost flight for pack-screen card moves.
static func fly_ghost(
	host: Node,
	ghost: Control,
	from_g: Vector2,
	to_g: Vector2,
	peak_lift: float = -40.0,
	dur_s: float = 0.22
) -> Tween:
	if host == null or ghost == null or not is_instance_valid(ghost):
		return null
	if JuiceUi.reduce_motion_enabled(host):
		ghost.global_position = to_g
		return null
	ghost.global_position = from_g
	var mid := (from_g + to_g) * 0.5 + Vector2(0.0, peak_lift)
	var tw := JuiceUi.process_tween(host)
	## Capture the id, not the node: if the ghost is freed mid-flight, every remaining
	## step would print "Lambda capture at index 0 was freed".
	var ghost_id: int = ghost.get_instance_id()
	tw.tween_method(
		func(t: float) -> void:
			var g := instance_from_id(ghost_id) as Control
			if g == null:
				return
			var u := 1.0 - t
			g.global_position = u * u * from_g + 2.0 * u * t * mid + t * t * to_g,
		0.0,
		1.0,
		dur_s
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	return tw


## Metal claim colour for trophy slot rings (copper / silver / gold).
static func claim_metal_color(metal: String) -> Color:
	match str(metal).strip_edges().to_lower():
		"gold":
			return Color("ffd84a")
		"silver":
			return Color("c9d1d9")
		"copper", "bronze":
			return Color("c27a3a")
		_:
			return Color("c27a3a")


static func forbidden_r2b_paths() -> PackedStringArray:
	return PackedStringArray([
		"scripts/main.gd",
		"scripts/boss_wheel.gd",
		"scripts/item_card.gd",
		"scripts/hook_fx.gd",
		"scripts/player_stage.gd",
		"scripts/speech_bubble.gd",
		"scripts/fx/juice_combat.gd",
	])
