class_name NibHost
extends RefCounted
## Package E — resolve the live Nib host (main or hall) and play react / gasp / talk.
## Cabin owns the save flag; this helper only finds sprites and hotspots.


const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const MODEL := preload("res://scripts/cabin/trophy_board_model.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
## Idle X stays right of the board; Y keeps feet on HALL_FLOOR_Y at NIB_SCALE.
## Cabin slice 2: 382 (was 386) so all of Nib is on screen, and he still stands clear of
## the right end of the board's lower rail (the dais ends at x 1528).
const IDLE_NATIVE_X := 382.0
## Scale hooks live on CabinKit so Pixel mock-ups retune one place.
const NIB_SCALE := 1.5 ## mirrors CabinKit.SCALE_HALL_NIB
## Shipped idle frame is already 96×128 (24×32 ×4). Scale 1.5 → 144×192 on screen.
const NIB_FRAME_PX := Vector2(96, 128)
## Front room: Trophy-Hall height (same as NIB_SCALE), feet on the same floorboard.
const MAIN_SCALE := 1.5 ## mirrors CabinKit.SCALE_MAIN_NIB
const MAIN_IDLE_NATIVE := Vector2(210, 156) ## mirrors CabinKit.MAIN_NIB_IDLE_NATIVE


static func hall_floor_y() -> float:
	return MODEL.HALL_FLOOR_Y


static func nib_drawn_size() -> Vector2:
	return NIB_FRAME_PX * NIB_SCALE


static func hall_idle_top_left() -> Vector2:
	## Top-left so feet sit on the hall floor line.
	var drawn: Vector2 = nib_drawn_size()
	return Vector2(IDLE_NATIVE_X * KIT.PX, hall_floor_y() - drawn.y)


static func hall_idle_native() -> Vector2:
	var px: Vector2 = hall_idle_top_left()
	return Vector2(px.x / KIT.PX, px.y / KIT.PX)


## Back-compat aliases used across cabin scripts.
const IDLE_NATIVE := Vector2(382, 164) ## approximate; prefer hall_idle_native()
const IDLE_PX := Vector2(1528, 656)


static func room_id(cabin) -> String:
	if cabin != null and bool(cabin.get("nib_in_hall")):
		return "hall"
	return "main"


static func room_node(cabin):
	if cabin == null:
		return null
	var rooms = cabin.get("_rooms")
	if typeof(rooms) != TYPE_DICTIONARY:
		return null
	return rooms.get(room_id(cabin))


static func sprite(cabin) -> AnimatedSprite2D:
	var room = room_node(cabin)
	if room == null:
		return null
	var nib = room.get("nib")
	if nib is AnimatedSprite2D:
		return nib
	return null


static func hotspot(cabin):
	var room = room_node(cabin)
	if room == null:
		return null
	var spots = room.get("spots")
	if typeof(spots) != TYPE_DICTIONARY:
		return null
	return spots.get("Nib", null)


static func talk(cabin, on: bool) -> void:
	var nib := sprite(cabin)
	if nib == null or nib.sprite_frames == null:
		return
	if on:
		nib.play("talk")
		return
	var gate_on := false
	if cabin != null and cabin.has_method("_gate_on"):
		gate_on = bool(cabin.call("_gate_on")) and room_id(cabin) == "main"
	nib.play("psst" if gate_on else "idle")


static func play(cabin, anim: String) -> void:
	var nib := sprite(cabin)
	if nib == null or nib.sprite_frames == null:
		return
	if nib.sprite_frames.has_animation(anim):
		nib.play(anim)


static func react(cabin, sfx = null) -> void:
	## Delighted hop on light / lever ready / gild.
	play(cabin, "react" if _has_anim(cabin, "react") else "talk")
	KIT.cue(sfx, &"nib.react")
	_hop_juice(cabin, 3.0, 0.12)
	## Fall back to talk briefly if react frames are missing — caller restores idle.


static func gasp(cabin, sfx = null) -> void:
	play(cabin, "gasp")
	KIT.cue(sfx, &"speech.nib_gasp")
	_gasp_juice(cabin)


static func _reduce_on(cabin) -> bool:
	if cabin != null and bool(cabin.get("reduce_motion")):
		return true
	var nib := sprite(cabin)
	return JuiceUi.reduce_motion_enabled(nib if nib else cabin)


static func _base_scale_for(cabin, nib: AnimatedSprite2D) -> Vector2:
	## Hall Nib uses NIB_SCALE; main Nib is typically 1×. Multiply, don't overwrite.
	if room_id(cabin) == "hall":
		return Vector2(NIB_SCALE, NIB_SCALE)
	if nib != null and nib.scale != Vector2.ZERO:
		## Prefer stored base if present.
		if nib.has_meta("nib_base_scale"):
			return nib.get_meta("nib_base_scale") as Vector2
	return Vector2.ONE


static func _gasp_juice(cabin) -> void:
	var nib := sprite(cabin)
	if nib == null or _reduce_on(cabin):
		return
	var base: Vector2 = _base_scale_for(cabin, nib)
	nib.set_meta("nib_base_scale", base)
	var base_y: float = nib.position.y
	if nib.has_meta("nib_juice_tw"):
		var old: Variant = nib.get_meta("nib_juice_tw")
		if old is Tween and is_instance_valid(old):
			(old as Tween).kill()
	var tw := nib.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	nib.set_meta("nib_juice_tw", tw)
	## scale 0.9/1.1 → 1.06 → 1.0 (0.06/0.08/0.1 BACK) + 6px hop (y −6 → 0, 0.16).
	tw.set_parallel(true)
	tw.tween_property(nib, "scale", Vector2(base.x * 0.9, base.y * 1.1), 0.06) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(nib, "position:y", base_y - 6.0, 0.08) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().set_parallel(false)
	tw.tween_property(nib, "scale", base * 1.06, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(nib, "scale", base, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	## Hop settle runs alongside the scale settle (started at chain).
	tw.parallel().tween_property(nib, "position:y", base_y, 0.08) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


static func _hop_juice(cabin, lift_px: float, dur_s: float) -> void:
	var nib := sprite(cabin)
	if nib == null or _reduce_on(cabin):
		return
	var base_y: float = nib.position.y
	if nib.has_meta("nib_juice_tw"):
		var old: Variant = nib.get_meta("nib_juice_tw")
		if old is Tween and is_instance_valid(old):
			(old as Tween).kill()
	var tw := nib.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	nib.set_meta("nib_juice_tw", tw)
	tw.tween_property(nib, "position:y", base_y - lift_px, dur_s * 0.45) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(nib, "position:y", base_y, dur_s * 0.55) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


static func cheer(cabin) -> void:
	play(cabin, "cheer")


static func shrug(cabin) -> void:
	play(cabin, "shrug")


static func bubble_anchor_native(cabin) -> Vector2:
	var nib := sprite(cabin)
	if nib == null:
		return MAIN_IDLE_NATIVE if room_id(cabin) == "main" else hall_idle_native()
	var px: float = 4.0
	if cabin != null and cabin.get("PX") != null:
		px = float(cabin.PX)
	return Vector2(nib.position.x / px, nib.position.y / px)


static func apply_visibility(cabin) -> void:
	## After the move: hide main Nib; show hall Nib. Before: opposite.
	if cabin == null:
		return
	var rooms = cabin.get("_rooms")
	if typeof(rooms) != TYPE_DICTIONARY:
		return
	var in_hall: bool = bool(cabin.get("nib_in_hall"))
	_set_room_nib_visible(rooms.get("main"), not in_hall)
	_set_room_nib_visible(rooms.get("hall"), in_hall)
	if in_hall:
		_snap_hall_idle(rooms.get("hall"), cabin)


static func apply_hall_scale(nib: AnimatedSprite2D) -> void:
	if nib == null:
		return
	nib.scale = Vector2(NIB_SCALE, NIB_SCALE)
	nib.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


static func plant_feet_on_floor(nib: Node2D, x_px: float = -1.0) -> void:
	## Keep feet on HALL_FLOOR_Y; optionally set x.
	if nib == null:
		return
	var drawn: Vector2 = nib_drawn_size()
	var x: float = nib.position.x if x_px < 0.0 else x_px
	nib.position = Vector2(x, hall_floor_y() - drawn.y)


static func _set_room_nib_visible(room, on: bool) -> void:
	if room == null:
		return
	var nib = room.get("nib")
	if nib is CanvasItem:
		(nib as CanvasItem).visible = on
	var spots = room.get("spots")
	if typeof(spots) == TYPE_DICTIONARY:
		var hs = spots.get("Nib", null)
		if hs is CanvasItem:
			(hs as CanvasItem).visible = on
			if hs is Control:
				(hs as Control).mouse_filter = (
					Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
				)


static func _snap_hall_idle(room, cabin) -> void:
	if room == null:
		return
	var idle: Vector2 = hall_idle_top_left()
	var drawn: Vector2 = nib_drawn_size()
	var nib = room.get("nib")
	if nib is AnimatedSprite2D:
		apply_hall_scale(nib as AnimatedSprite2D)
	if nib is Node2D:
		(nib as Node2D).position = idle
	var spots = room.get("spots")
	if typeof(spots) == TYPE_DICTIONARY:
		var hs = spots.get("Nib", null)
		if hs is Control:
			(hs as Control).position = idle
			(hs as Control).size = drawn


static func _has_anim(cabin, anim: String) -> bool:
	var nib := sprite(cabin)
	return nib != null and nib.sprite_frames != null and nib.sprite_frames.has_animation(anim)
