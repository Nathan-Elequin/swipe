extends RefCounted
class_name JuiceUi
## Shared UI / scene / button juice for Art Director Animation Overhaul (PR-B).
## Menus that run while the tree is paused MUST use process-pause tweens.
## Looping and shake effects early-out when reduce-motion is on.


const AwaitUtil := preload("res://scripts/await_util.gd")
const COMFORT := preload("res://scripts/comfort.gd")

const HOVER_SCALE := 1.03
const PRESS_SCALE := 0.97
const RELEASE_OVERSHOOT := 1.02
const HOVER_S := 0.10
const PRESS_S := 0.06
const RELEASE_S := 0.08


## True when reduce-motion is enabled on the host, an ancestor, or Main.settings_ui.
static func reduce_motion_enabled(host: Node = null) -> bool:
	var n: Node = host
	while n != null:
		if "reduce_motion" in n and _truthy(n.get("reduce_motion")):
			return true
		if "_reduce_motion" in n and _truthy(n.get("_reduce_motion")):
			return true
		n = n.get_parent()
	if host == null or not is_instance_valid(host) or not host.is_inside_tree():
		return false
	var tree := host.get_tree()
	if tree == null:
		return false
	var main: Node = tree.root.get_node_or_null("Main")
	if main == null:
		return false
	var settings = main.get("settings_ui")
	if settings != null and "reduce_motion" in settings:
		return _truthy(settings.reduce_motion)
	var cabin = main.get("home_cabin")
	if cabin != null and "reduce_motion" in cabin:
		return _truthy(cabin.reduce_motion)
	return false


## Godot 4.7.2: `bool(Variant)` is not a valid constructor for null/loose Variants.
static func _truthy(v: Variant) -> bool:
	match typeof(v):
		TYPE_BOOL:
			return v
		TYPE_NIL:
			return false
		TYPE_INT, TYPE_FLOAT:
			return int(v) != 0
		TYPE_STRING:
			return str(v) != "" and str(v) != "0" and str(v).to_lower() != "false"
		_:
			return v != null


## create_tween + TWEEN_PAUSE_PROCESS so paused menus still animate.
## Optional ignore_time_scale: wall-clock beats (deck-draw FX) must not stretch under Engine.time_scale.
static func process_tween(host: Node, ignore_time_scale: bool = false) -> Tween:
	if host == null or not is_instance_valid(host):
		return null
	var tw: Tween = host.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if ignore_time_scale:
		tw.set_ignore_time_scale(true)
	return tw


static func await_tween(host: Node, tw: Tween, max_frames: int = 600) -> void:
	await AwaitUtil.bound_tween(host, tw, max_frames)


## Hover 1.03 / press 0.97 / release overshoot 1.02. Idempotent per button.
static func hook_button(b: BaseButton, force_reduce: Variant = null) -> void:
	if b == null or not is_instance_valid(b):
		return
	if _truthy(b.get_meta("juice_ui_hooked", false)):
		return
	b.set_meta("juice_ui_hooked", true)
	b.set_meta("juice_ui_base_scale", b.scale)
	if b.pivot_offset == Vector2.ZERO and b.size != Vector2.ZERO:
		b.pivot_offset = b.size * 0.5
	elif b.pivot_offset == Vector2.ZERO:
		## Size may still be zero at hook time — refresh on first hover.
		b.resized.connect(func() -> void:
			if b.pivot_offset == Vector2.ZERO and b.size != Vector2.ZERO:
				b.pivot_offset = b.size * 0.5
		, CONNECT_ONE_SHOT)
	var reduce_fn := func() -> bool:
		if force_reduce != null:
			return _truthy(force_reduce)
		return reduce_motion_enabled(b)
	b.mouse_entered.connect(func() -> void:
		if reduce_fn.call() or b.disabled:
			return
		_kill_btn_tw(b)
		_ensure_pivot(b)
		var tw := process_tween(b)
		b.set_meta("juice_ui_tw", tw)
		tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "scale", Vector2.ONE * HOVER_SCALE, HOVER_S)
	)
	b.mouse_exited.connect(func() -> void:
		if reduce_fn.call():
			b.scale = Vector2.ONE
			return
		_kill_btn_tw(b)
		var tw := process_tween(b)
		b.set_meta("juice_ui_tw", tw)
		tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "scale", Vector2.ONE, HOVER_S)
	)
	b.button_down.connect(func() -> void:
		if reduce_fn.call() or b.disabled:
			return
		_kill_btn_tw(b)
		_ensure_pivot(b)
		var tw := process_tween(b)
		b.set_meta("juice_ui_tw", tw)
		tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "scale", Vector2.ONE * PRESS_SCALE, PRESS_S)
	)
	b.button_up.connect(func() -> void:
		if reduce_fn.call():
			b.scale = Vector2.ONE
			return
		_kill_btn_tw(b)
		_ensure_pivot(b)
		var tw := process_tween(b)
		b.set_meta("juice_ui_tw", tw)
		tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "scale", Vector2.ONE * RELEASE_OVERSHOOT, RELEASE_S)
		tw.tween_property(b, "scale", Vector2.ONE, RELEASE_S)
	)


static func _ensure_pivot(b: Control) -> void:
	if b.pivot_offset == Vector2.ZERO and b.size != Vector2.ZERO:
		b.pivot_offset = b.size * 0.5


static func _kill_btn_tw(b: Node) -> void:
	## Asking for a mark that is not there logs an error even with a fallback of null,
	## which filled the browser console on every button hover.
	if not b.has_meta("juice_ui_tw"):
		return
	var raw: Variant = b.get_meta("juice_ui_tw", null)
	if raw is Tween and is_instance_valid(raw):
		(raw as Tween).kill()
	b.set_meta("juice_ui_tw", null)


## Scale punch: from → peak → settle. Honors reduce-motion (snaps to settle).
static func punch_scale(
	host: Node,
	node: CanvasItem,
	peak: float = 1.12,
	up_s: float = 0.08,
	down_s: float = 0.10,
	base: float = 1.0
) -> Tween:
	if host == null or node == null or not is_instance_valid(node):
		return null
	if reduce_motion_enabled(host):
		node.scale = Vector2.ONE * base
		return null
	var tw := process_tween(host)
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "scale", Vector2.ONE * peak, up_s)
	tw.tween_property(node, "scale", Vector2.ONE * base, down_s)
	return tw


## Squash → pop → settle (Nib face / stamp thunk).
static func squash_pop(
	host: Node,
	node: CanvasItem,
	squash: Vector2 = Vector2(0.94, 1.06),
	peak: float = 1.05,
	total_s: float = 0.22
) -> Tween:
	if host == null or node == null or not is_instance_valid(node):
		return null
	if reduce_motion_enabled(host):
		node.scale = Vector2.ONE
		return null
	var tw := process_tween(host)
	var a: float = total_s * 0.35
	var b: float = total_s * 0.35
	var c: float = total_s * 0.30
	tw.tween_property(node, "scale", squash, a).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "scale", Vector2.ONE * peak, b).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "scale", Vector2.ONE, c).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	return tw


## Stamp overshoot: scale peak then settle (title stamp, focus stamp).
static func stamp_overshoot(
	host: Node,
	node: CanvasItem,
	peak: float = 1.15,
	up_s: float = 0.12,
	down_s: float = 0.10
) -> Tween:
	if host == null or node == null or not is_instance_valid(node):
		return null
	if reduce_motion_enabled(host):
		node.scale = Vector2.ONE
		return null
	node.scale = Vector2.ONE * peak
	var tw := process_tween(host)
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	## Brief hold on the overshoot, then settle.
	tw.tween_interval(maxf(0.02, up_s * 0.25))
	tw.tween_property(node, "scale", Vector2.ONE, down_s)
	return tw


## Soft scale breath loop. Returns null when reduce-motion (caller should skip).
static func breath_scale_loop(
	host: Node,
	node: CanvasItem,
	lo: float = 1.0,
	hi: float = 1.04,
	period_s: float = 1.6
) -> Tween:
	if host == null or node == null or not is_instance_valid(node):
		return null
	if reduce_motion_enabled(host):
		return null
	var tw := process_tween(host)
	tw.set_loops()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var half: float = maxf(0.05, period_s * 0.5)
	tw.tween_property(node, "scale", Vector2.ONE * hi, half)
	tw.tween_property(node, "scale", Vector2.ONE * lo, half)
	return tw


## Alpha breath loop offset per node. Returns null when reduce-motion.
static func breath_alpha_loop(
	host: Node,
	node: CanvasItem,
	lo: float = 0.6,
	hi: float = 1.0,
	period_s: float = 1.6,
	phase_offset_s: float = 0.0
) -> Tween:
	if host == null or node == null or not is_instance_valid(node):
		return null
	if reduce_motion_enabled(host):
		return null
	var tw := process_tween(host)
	if phase_offset_s > 0.0:
		tw.tween_interval(phase_offset_s)
	tw.set_loops()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var half: float = maxf(0.05, period_s * 0.5)
	tw.tween_property(node, "modulate:a", hi, half)
	tw.tween_property(node, "modulate:a", lo, half)
	return tw


## Local shake on a Control's position. Amplitude in px. Early-out on reduce-motion.
static func shake_offset(
	host: Node,
	node: Control,
	amp_px: float = 6.0,
	duration_s: float = 0.18
) -> Tween:
	if host == null or node == null or not is_instance_valid(node):
		return null
	if reduce_motion_enabled(host) or amp_px <= 0.0:
		return null
	var base: Vector2 = node.position
	var tw := process_tween(host)
	var steps: int = maxi(3, int(duration_s / 0.03))
	var step_s: float = duration_s / float(steps)
	for i in steps:
		var t: float = 1.0 - float(i) / float(steps)
		var ox: float = amp_px * t * (1.0 if i % 2 == 0 else -1.0)
		var oy: float = amp_px * 0.45 * t * (-1.0 if i % 2 == 0 else 1.0)
		tw.tween_property(node, "position", base + Vector2(ox, oy), step_s)
	tw.tween_property(node, "position", base, step_s)
	return tw


## Camera punch: nudge a layer's offset then return. Overlay only — never the wheel.
static func camera_punch(
	host: Node,
	layer: Node2D,
	amp_px: float = 10.0,
	duration_s: float = 0.12
) -> Tween:
	if host == null or layer == null or not is_instance_valid(layer):
		return null
	if reduce_motion_enabled(host) or not COMFORT.screen_shake_on(host):
		return null
	var base: Vector2 = layer.position
	var tw := process_tween(host)
	tw.tween_property(layer, "position", base + Vector2(0, -amp_px), duration_s * 0.35)
	tw.tween_property(layer, "position", base + Vector2(amp_px * 0.35, amp_px * 0.2), duration_s * 0.35)
	tw.tween_property(layer, "position", base, duration_s * 0.30)
	return tw


## Gold flash ColorRect alpha 1→0.
static func gold_flash(
	host: Node,
	flash: CanvasItem,
	peak_a: float = 0.18,
	fade_s: float = 0.18
) -> Tween:
	if host == null or flash == null or not is_instance_valid(flash):
		return null
	if reduce_motion_enabled(host):
		flash.modulate.a = 0.0
		return null
	flash.modulate.a = peak_a
	var tw := process_tween(host)
	tw.tween_property(flash, "modulate:a", 0.0, fade_s)
	return tw


## True when a Control's parent owns its position (VBox/HBox/Grid/…). Writing
## `position` on those children fights the next sort pass and can pile every
## sibling on the same slot — that is what collapsed the defeat buttons.
static func _parent_owns_layout(n: Node) -> bool:
	if n == null or not is_instance_valid(n):
		return false
	var p: Node = n.get_parent()
	return p is Container


## Stagger children fade+rise. delay_each between starts.
## Container children only fade: their parent owns `position`, so a rise tween
## would break the layout. Free Controls (title menu rows) still rise.
static func stagger_rise(
	host: Node,
	nodes: Array,
	rise_px: float = 16.0,
	each_s: float = 0.18,
	delay_each: float = 0.08,
	use_back: bool = true
) -> Tween:
	if host == null or nodes.is_empty():
		return null
	if reduce_motion_enabled(host):
		for n in nodes:
			if n is CanvasItem and is_instance_valid(n):
				(n as CanvasItem).modulate.a = 1.0
				if n is Control:
					pass
		return null
	var tw := process_tween(host)
	tw.set_parallel(true)
	for i in nodes.size():
		var n = nodes[i]
		if n == null or not is_instance_valid(n) or not (n is CanvasItem):
			continue
		var ci := n as CanvasItem
		ci.modulate.a = 0.0
		var delay: float = delay_each * float(i)
		var prop := tw.tween_property(ci, "modulate:a", 1.0, each_s).set_delay(delay)
		prop.set_trans(Tween.TRANS_BACK if use_back else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		if n is Control and not _parent_owns_layout(n):
			var ctl := n as Control
			var dest_y: float = ctl.position.y
			ctl.position.y = dest_y + rise_px
			tw.tween_property(ctl, "position:y", dest_y, each_s).set_delay(delay) \
				.set_trans(Tween.TRANS_BACK if use_back else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return tw


## Fade + slide (open: from_offset → 0; close: reverse).
static func fade_slide(
	host: Node,
	node: Control,
	from_offset: Vector2,
	fade_s: float = 0.18,
	opening: bool = true,
	use_back: bool = true
) -> Tween:
	if host == null or node == null or not is_instance_valid(node):
		return null
	var tw := process_tween(host)
	var trans := Tween.TRANS_BACK if use_back else Tween.TRANS_QUAD
	if opening:
		node.modulate.a = 0.0
		var dest: Vector2 = node.position
		node.position = dest + from_offset
		tw.set_parallel(true)
		tw.tween_property(node, "modulate:a", 1.0, fade_s).set_trans(trans).set_ease(Tween.EASE_OUT)
		tw.tween_property(node, "position", dest, fade_s).set_trans(trans).set_ease(Tween.EASE_OUT)
	else:
		tw.set_parallel(true)
		tw.tween_property(node, "modulate:a", 0.0, fade_s).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(node, "position", node.position + from_offset, fade_s) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	return tw


## Scale open with BACK ease (0.96→1.0) + optional slide.
static func scale_open_back(
	host: Node,
	node: Control,
	from_scale: float = 0.96,
	slide_px: float = 6.0,
	dur_s: float = 0.18
) -> Tween:
	if host == null or node == null or not is_instance_valid(node):
		return null
	if reduce_motion_enabled(host):
		node.modulate.a = 1.0
		node.scale = Vector2.ONE
		return null
	_ensure_pivot(node)
	node.modulate.a = 0.0
	node.scale = Vector2.ONE * from_scale
	var dest: Vector2 = node.global_position
	node.global_position = dest + Vector2(0, slide_px)
	var tw := process_tween(host)
	tw.set_parallel(true)
	tw.tween_property(node, "modulate:a", 1.0, dur_s).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "scale", Vector2.ONE, dur_s).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "global_position", dest, dur_s).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return tw


## Smooth sine alpha pulse (teach halo). Replaces hard 2-key ping-pong.
static func sine_alpha_pulses(
	host: Node,
	node: CanvasItem,
	pulses: int = 3,
	pulse_s: float = 0.35
) -> Tween:
	if host == null or node == null or not is_instance_valid(node):
		return null
	if reduce_motion_enabled(host):
		node.modulate.a = 0.0
		return null
	var tw := process_tween(host)
	## Approximate sine with multi-step keys.
	for _i in pulses:
		tw.tween_method(
			func(a: float) -> void:
				if is_instance_valid(node):
					node.modulate.a = a,
			0.0,
			1.0,
			pulse_s * 0.5
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_method(
			func(a: float) -> void:
				if is_instance_valid(node):
					node.modulate.a = a,
			1.0,
			0.0,
			pulse_s * 0.5
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tw


## Confirm pulse before a hub navigation leaves the screen.
static func confirm_pulse(host: Node, node: CanvasItem, peak: float = 1.06, s: float = 0.10) -> Tween:
	return punch_scale(host, node, peak, s * 0.45, s * 0.55, 1.0)


## Exit: scale 1→0.97 + fade over dur_s.
static func pulse_out(host: Node, node: CanvasItem, dur_s: float = 0.10) -> Tween:
	if host == null or node == null or not is_instance_valid(node):
		return null
	if reduce_motion_enabled(host):
		node.modulate.a = 0.0
		return null
	var tw := process_tween(host)
	tw.set_parallel(true)
	tw.tween_property(node, "scale", Vector2.ONE * 0.97, dur_s).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(node, "modulate:a", 0.0, dur_s).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	return tw


## Self-test helpers — return true when the convention holds.
static func tween_is_process_pause(tw: Tween) -> bool:
	if tw == null or not is_instance_valid(tw):
		return false
	return tw.get_pause_mode() == Tween.TWEEN_PAUSE_PROCESS


static func forbidden_pr_a_paths() -> PackedStringArray:
	return PackedStringArray([
		"scripts/main.gd",
		"scripts/boss_wheel.gd",
		"scripts/dungeon_art.gd",
	])
