extends "res://scripts/main.gd"
## Runtime wrapper: dungeon-start telescope fan intro (concept A).
## Leaves scripts/main.gd untouched for the parallel agent. Nest no longer falls;
## seats fan in via scripts/wheel/wheel_intro.gd. Spin (1.56s) is unchanged.

const WHEEL_INTRO := preload("res://scripts/wheel/wheel_intro.gd")
const JUICE_INTRO := preload("res://scripts/fx/juice_combat.gd")

## Dev/capture: wedge launches from the last telescope intro.
var _telescope_fan_launch_log: Array = []
var _telescope_intro_node: Node = null


func _nest_wheel() -> void:
	## Telescope fan: wheel is already at the gameplay rect. No fall, no stone crunch.
	if wheel_view == null:
		return
	_unlock_wheel_layout()
	_wheel_nest_offset = 0.0
	if wheel_view.has_method("reset_nest_visual"):
		wheel_view.reset_nest_visual()
	## Blank until release fans the live slices in. Sprout arrives as the keystone.
	if "intro_blank" in wheel_view:
		wheel_view.intro_blank = true
	if wheel_view.has_method("set_nest_outline_only"):
		wheel_view.set_nest_outline_only(false)
	wheel_view.hub_sprout_on = false
	wheel_view.hub_parade_hide = false
	_layout_play_field()
	_capture_wheel_lock()
	## Keep a brief input lock so early clicks cannot Spin mid-setup.
	var lock := Control.new()
	lock.name = "NestInputLock"
	lock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lock.mouse_filter = Control.MOUSE_FILTER_STOP
	lock.z_index = 80
	add_child(lock)
	await get_tree().process_frame
	if is_instance_valid(lock):
		lock.queue_free()


func _phantom_release_enters() -> void:
	## Telescope fan reveal: live wedges swing in clockwise, then brass rim + hub keystone.
	var pending: Array[int] = []
	for i in range(wheel.size()):
		if typeof(wheel[i]) != TYPE_DICTIONARY:
			continue
		if bool(wheel[i].get("enter_pending", false)):
			pending.append(i)
	if pending.is_empty():
		if wheel_view != null:
			if "intro_blank" in wheel_view:
				wheel_view.intro_blank = false
			if wheel_view.has_method("set_nest_outline_only"):
				wheel_view.set_nest_outline_only(false)
			wheel_view.hub_sprout_on = true
			wheel_view.queue_redraw()
		return
	if wheel_view != null and wheel_view.has_method("_order_seats_clockwise_from_top"):
		pending = wheel_view._order_seats_clockwise_from_top(pending)
	_stamp_atk_variants()
	for gi in pending.size():
		var gsi: int = pending[gi]
		if gsi < 0 or gsi >= wheel.size():
			continue
		if typeof(wheel[gsi]) != TYPE_DICTIONARY:
			continue
		await _maybe_enter_gains(gsi)
	_stamp_atk_variants()
	if wheel_view == null:
		for si0 in pending:
			if si0 >= 0 and si0 < wheel.size() and typeof(wheel[si0]) == TYPE_DICTIONARY:
				wheel[si0].erase("enter_pending")
		return
	wheel_view.seat_pop.clear()
	if wheel_view.has_method("clear_seat_slam_state"):
		wheel_view.clear_seat_slam_state()
	## Keep pending seats invisible on the live wheel until the overlay finishes.
	wheel_view.set_slices(_slices_for_wheel_view(), -1, "none")
	wheel_view.queue_redraw()
	await get_tree().process_frame

	_telescope_fan_launch_log.clear()
	var intro = WHEEL_INTRO.new()
	intro.name = "TelescopeFanIntro"
	_telescope_intro_node = intro
	## Alias for older capture tooling that still reads the slam log name.
	_stone_slam_launch_log = _telescope_fan_launch_log
	await intro.play(self, wheel_view, pending)
	_telescope_fan_launch_log = intro.launch_log.duplicate(true)
	_stone_slam_launch_log = _telescope_fan_launch_log
	if is_instance_valid(intro):
		intro.queue_free()
	_telescope_intro_node = null
	if wheel_view != null:
		wheel_view.seat_pop.clear()
		if wheel_view.has_method("clear_seat_slam_state"):
			wheel_view.clear_seat_slam_state()
		if "intro_blank" in wheel_view:
			wheel_view.intro_blank = false
		wheel_view.hub_sprout_on = true
		wheel_view.set_slices(_slices_for_wheel_view(), -1, "none")
		wheel_view.queue_redraw()
	## Silence unused reduce-motion import when the intro node already gated.
	if JUICE_INTRO.reduce_motion_on(self):
		pass
