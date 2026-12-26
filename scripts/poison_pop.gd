extends Node2D
## Poison wait drip + tick burst + apply travel + spread mist + clear puff + lethal burst.
## Slice/hub badges draw in boss_wheel; this owns burst, fly number, heart drips,
## traveling apply globs, stack +N bumps, spread waves, clear puffs, and lethal flashes.
## Never moves or resizes the wheel. Reuses existing poison_* / heart_drip frames only.

const AwaitUtil := preload("res://scripts/await_util.gd")
const JUICE := preload("res://scripts/fx/juice_combat.gd")
const BURST_PATHS := [
	"res://assets/ui/anim/poison_burst_f0.png",
	"res://assets/ui/anim/poison_burst_f1.png",
	"res://assets/ui/anim/poison_burst_f2.png",
	"res://assets/ui/anim/poison_burst_f3.png",
]
const HEART_DRIP_PATHS := [
	"res://assets/ui/anim/heart_drip_f0.png",
	"res://assets/ui/anim/heart_drip_f1.png",
	"res://assets/ui/anim/heart_drip_f2.png",
	"res://assets/ui/anim/heart_drip_f3.png",
]
const DRIP_PATHS := [
	"res://assets/ui/anim/poison_badge_drip_f0.png",
	"res://assets/ui/anim/poison_badge_drip_f1.png",
	"res://assets/ui/anim/poison_badge_drip_f2.png",
	"res://assets/ui/anim/poison_badge_drip_f3.png",
]
const SPLASH_PATH := "res://assets/dungeon/fx/barkeep_poison_splash_f0.png"
const POISON_GREEN := Color("7ecf6a")
const POISON_DEEP := Color("2e4a32")

var _main: Node = null
var _burst: AnimatedSprite2D
var _num: Label
var _drip_pool: Array = []
var _burst_frames: Array = []
var _heart_frames: Array = []
var _drip_frames: Array = []
var _splash_tex: Texture2D = null
var _travel_pool: Array = []
var _mist_pool: Array = []



func _await_bound_tween(tw: Tween) -> void:
	await AwaitUtil.bound_tween(self, tw)


func setup(main: Node) -> void:
	_main = main
	name = "PoisonPop"
	top_level = true
	z_index = 14
	texture_filter = TEXTURE_FILTER_NEAREST
	_burst_frames = _load_frames(BURST_PATHS)
	_heart_frames = _load_frames(HEART_DRIP_PATHS)
	_drip_frames = _load_frames(DRIP_PATHS)
	if ResourceLoader.exists(SPLASH_PATH):
		_splash_tex = load(SPLASH_PATH) as Texture2D
	_burst = AnimatedSprite2D.new()
	_burst.name = "Burst"
	_burst.texture_filter = TEXTURE_FILTER_NEAREST
	_burst.centered = true
	_burst.visible = false
	_burst.scale = Vector2(2, 2)
	var frames := SpriteFrames.new()
	frames.add_animation("burst")
	frames.set_animation_speed("burst", 20.0)
	frames.set_animation_loop("burst", false)
	for tex in _burst_frames:
		if tex != null:
			frames.add_frame("burst", tex)
	_burst.sprite_frames = frames
	add_child(_burst)
	_num = Label.new()
	_num.name = "Num"
	_num.visible = false
	_num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_num.add_theme_font_size_override("font_size", 28)
	_num.add_theme_color_override("font_color", Color("e07a7a"))
	_num.add_theme_color_override("font_outline_color", Color("100e0c"))
	_num.add_theme_constant_override("outline_size", 3)
	_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_num.custom_minimum_size = Vector2(64, 40)
	_num.size = Vector2(64, 40)
	add_child(_num)
	# One drip sprite per heart. The cap is the player's heart count, not the wheel seat count.
	for i in 6:
		var drip := AnimatedSprite2D.new()
		drip.name = "Drip%s" % i
		drip.texture_filter = TEXTURE_FILTER_NEAREST
		drip.centered = true
		drip.visible = false
		drip.scale = Vector2(2, 2)
		var df := SpriteFrames.new()
		df.add_animation("drip")
		df.set_animation_speed("drip", 12.5)
		df.set_animation_loop("drip", false)
		for tex2 in _heart_frames:
			if tex2 != null:
				df.add_frame("drip", tex2)
		drip.sprite_frames = df
		add_child(drip)
		_drip_pool.append(drip)
	for i in 8:
		var glob := Sprite2D.new()
		glob.name = "Travel%s" % i
		glob.texture_filter = TEXTURE_FILTER_NEAREST
		glob.centered = true
		glob.visible = false
		glob.z_index = 2
		if not _drip_frames.is_empty():
			glob.texture = _drip_frames[0]
		add_child(glob)
		_travel_pool.append(glob)
	for i in 10:
		var mist := Sprite2D.new()
		mist.name = "Mist%s" % i
		mist.texture_filter = TEXTURE_FILTER_NEAREST
		mist.centered = true
		mist.visible = false
		mist.z_index = 1
		mist.modulate = Color(POISON_GREEN.r, POISON_GREEN.g, POISON_GREEN.b, 0.55)
		if _splash_tex != null:
			mist.texture = _splash_tex
		elif not _burst_frames.is_empty() and _burst_frames[0] != null:
			mist.texture = _burst_frames[0]
		add_child(mist)
		_mist_pool.append(mist)


func burst_slice(index: int, n: int) -> void:
	if n <= 0 or _main == null:
		return
	var wheel = _main.get("wheel_view")
	if wheel == null:
		return
	var slices: Variant = wheel.get("slices")
	if typeof(slices) != TYPE_ARRAY or index < 0 or index >= (slices as Array).size():
		return
	var from: Vector2 = _slice_badge_global(wheel, index)
	var to: Vector2 = wheel.hp_global(index) if wheel.has_method("hp_global") else from
	await _play_burst(from, to, n, false)


func mark_slice(index: int, n: int) -> void:
	## Louder Poison *apply* (Kiss of Death): burst + "+N" rises off the badge.
	## Not the tick path (which flies "−N" into HP).
	if n <= 0 or _main == null:
		return
	var wheel = _main.get("wheel_view")
	if wheel == null:
		return
	var slices: Variant = wheel.get("slices")
	if typeof(slices) != TYPE_ARRAY or index < 0 or index >= (slices as Array).size():
		return
	var from: Vector2 = _slice_badge_global(wheel, index)
	await _play_mark_gain(from, n)


func burst_hub(n: int) -> void:
	if n <= 0 or _main == null:
		return
	var wheel = _main.get("wheel_view")
	var from: Vector2 = Vector2(232, 27)
	if wheel != null and wheel.has_method("hub_hearts_global"):
		from = wheel.hub_hearts_global() + Vector2(54, 0)
	var to: Vector2 = from + Vector2(-40, 0)
	if wheel != null and wheel.has_method("hub_hearts_global"):
		to = wheel.hub_hearts_global()
	await _play_burst(from, to, n, true)


## Fire-and-forget travel glob from `from` into a seat badge, then splat + optional stack +N.
## Does not await — safe from sync `_add_monster_poison` callers.
func apply_to_slice(from: Vector2, index: int, n: int, stacked: bool = false) -> void:
	if n <= 0 or _main == null:
		return
	if JUICE.reduce_motion_on(self):
		_splat_at_slice(index, stacked, n, stacked)
		return
	_run_apply_to_slice(from, index, n, stacked)


## Awaitable twin of apply_to_slice (Kiss / awaited apply sites).
func apply_to_slice_await(from: Vector2, index: int, n: int, stacked: bool = false) -> void:
	if n <= 0 or _main == null:
		return
	if JUICE.reduce_motion_on(self):
		_splat_at_slice(index, stacked, n, stacked)
		return
	await _run_apply_to_slice(from, index, n, stacked)


## Fire-and-forget travel into the hub Poison badge.
func apply_to_hub(from: Vector2, n: int) -> void:
	if n <= 0 or _main == null:
		return
	if JUICE.reduce_motion_on(self):
		_splat_at_hub(n)
		return
	_run_apply_to_hub(from, n)


func apply_to_hub_await(from: Vector2, n: int) -> void:
	if n <= 0 or _main == null:
		return
	if JUICE.reduce_motion_on(self):
		_splat_at_hub(n)
		return
	await _run_apply_to_hub(from, n)


## Green toxic mist sweeping across seats (Miasma / Plague Doctor / Fungal Colony).
func spread_wave(indices: Array, origin: Vector2 = Vector2.ZERO) -> void:
	if indices.is_empty() or _main == null:
		return
	if JUICE.reduce_motion_on(self):
		return
	_run_spread_wave(indices, origin)


func spread_wave_await(indices: Array, origin: Vector2 = Vector2.ZERO) -> void:
	if indices.is_empty() or _main == null:
		return
	if JUICE.reduce_motion_on(self):
		return
	await _run_spread_wave(indices, origin)


## Vibrant green venomous death burst right before Defeat poof.
func lethal_slice(index: int) -> void:
	if _main == null:
		return
	var wheel = _main.get("wheel_view")
	if wheel == null:
		return
	var at: Vector2 = _slice_badge_global(wheel, index)
	if wheel.has_method("hp_global"):
		at = wheel.hp_global(index)
	await _play_lethal(at, true)


func lethal_hub() -> void:
	if _main == null:
		return
	var wheel = _main.get("wheel_view")
	var at: Vector2 = Vector2(232, 27)
	if wheel != null and wheel.has_method("hub_hearts_global"):
		at = wheel.hub_hearts_global()
	await _play_lethal(at, false)


## Soft green dissipate puff when Poison clears (replaces bare shrink feel).
func clear_puff_slice(index: int) -> void:
	if _main == null:
		return
	var wheel = _main.get("wheel_view")
	if wheel == null:
		return
	var at: Vector2 = _slice_badge_global(wheel, index)
	_spawn_clear_puff(at)


func clear_puff_hub() -> void:
	if _main == null:
		return
	var wheel = _main.get("wheel_view")
	var at: Vector2 = Vector2(232, 27)
	if wheel != null and wheel.has_method("hub_poison_badge_global"):
		at = wheel.hub_poison_badge_global()
	elif wheel != null and wheel.has_method("hub_hearts_global"):
		at = wheel.hub_hearts_global() + Vector2(54, 0)
	_spawn_clear_puff(at)


func _run_apply_to_slice(from: Vector2, index: int, n: int, stacked: bool) -> void:
	var wheel = _main.get("wheel_view")
	if wheel == null:
		return
	var to: Vector2 = _slice_badge_global(wheel, index)
	if from == Vector2.ZERO or not from.is_finite():
		from = to + Vector2(0, -48)
	var glob: Sprite2D = _take_travel()
	if glob == null:
		_splat_at_slice(index, stacked, n, stacked)
		return
	glob.global_position = from
	glob.scale = Vector2(2.2, 2.2)
	glob.modulate = Color(1, 1, 1, 1)
	glob.visible = true
	if not _drip_frames.is_empty():
		glob.texture = _drip_frames[mini(1, _drip_frames.size() - 1)]
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_QUAD)
	tw.set_ease(Tween.EASE_IN)
	tw.tween_method(
		func(t: float) -> void:
			var ctrl := (from + to) * 0.5 + Vector2(0, -36)
			glob.global_position = JUICE.bezier2(from, ctrl, to, t)
			glob.scale = Vector2(2.2, 2.2).lerp(Vector2(3.0, 3.0), t)
			if not _drip_frames.is_empty():
				var fi: int = clampi(int(floor(t * float(_drip_frames.size()))), 0, _drip_frames.size() - 1)
				glob.texture = _drip_frames[fi],
		0.0, 1.0, 0.26
	)
	await _await_bound_tween(tw)
	glob.visible = false
	_splat_at_slice(index, stacked, n, false)
	if stacked:
		await _rise_plus(to, n, true)


func _run_apply_to_hub(from: Vector2, n: int) -> void:
	var wheel = _main.get("wheel_view")
	var to: Vector2 = Vector2(232, 27)
	if wheel != null and wheel.has_method("hub_poison_badge_global"):
		to = wheel.hub_poison_badge_global()
	elif wheel != null and wheel.has_method("hub_hearts_global"):
		to = wheel.hub_hearts_global() + Vector2(54, 0)
	if from == Vector2.ZERO or not from.is_finite():
		from = to + Vector2(0, 56)
	var glob: Sprite2D = _take_travel()
	if glob == null:
		_splat_at_hub(n)
		return
	glob.global_position = from
	glob.scale = Vector2(2.4, 2.4)
	glob.modulate = Color(1, 1, 1, 1)
	glob.visible = true
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_QUAD)
	tw.set_ease(Tween.EASE_IN)
	tw.tween_method(
		func(t: float) -> void:
			var ctrl := (from + to) * 0.5 + Vector2(18, -20)
			glob.global_position = JUICE.bezier2(from, ctrl, to, t)
			glob.scale = Vector2(2.4, 2.4).lerp(Vector2(3.2, 3.2), t),
		0.0, 1.0, 0.28
	)
	await _await_bound_tween(tw)
	glob.visible = false
	_splat_at_hub(n)


func _splat_at_slice(index: int, stacked: bool, n: int, show_plus: bool = false) -> void:
	var wheel = _main.get("wheel_view")
	if wheel == null:
		return
	var at: Vector2 = _slice_badge_global(wheel, index)
	_play_splat_burst(at, 2.6 if stacked else 2.2)
	if wheel.has_method("poison_badge_gain"):
		wheel.poison_badge_gain(index, stacked)
	if show_plus and stacked and n > 0:
		_rise_plus(at, n, false)


func _splat_at_hub(n: int) -> void:
	var wheel = _main.get("wheel_view")
	var at: Vector2 = Vector2(232, 27)
	if wheel != null and wheel.has_method("hub_poison_badge_global"):
		at = wheel.hub_poison_badge_global()
	_play_splat_burst(at, 2.4)
	if wheel != null and wheel.has_method("hub_poison_badge_gain"):
		wheel.hub_poison_badge_gain(maxi(1, n))
	elif wheel != null and wheel.has_method("hub_delta"):
		wheel.hub_delta("poison", maxi(1, n))


func _play_splat_burst(at: Vector2, scale_peak: float) -> void:
	_burst.global_position = at
	_burst.scale = Vector2(1.6, 1.6)
	_burst.visible = true
	_burst.modulate = Color(1, 1, 1, 1)
	var swell := create_tween()
	swell.tween_property(_burst, "scale", Vector2(scale_peak, scale_peak), 0.10)
	if _burst.sprite_frames != null and _burst.sprite_frames.get_frame_count("burst") > 0:
		_burst.play("burst")
	swell.tween_callback(func() -> void:
		_burst.visible = false
	)
	if _main != null:
		JUICE.pulse_poison_edge(_main as CanvasItem, 0.10)


func _rise_plus(at: Vector2, n: int, await_done: bool) -> void:
	if n <= 0:
		return
	var lab := Label.new()
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lab.text = "+%s" % n
	lab.add_theme_font_size_override("font_size", 30)
	lab.add_theme_color_override("font_color", POISON_GREEN)
	lab.add_theme_color_override("font_outline_color", Color("100e0c"))
	lab.add_theme_constant_override("outline_size", 3)
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.custom_minimum_size = Vector2(56, 36)
	lab.size = Vector2(56, 36)
	lab.z_index = 5
	add_child(lab)
	lab.global_position = at - lab.size * 0.5
	lab.modulate.a = 1.0
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_QUAD)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(lab, "global_position", at - lab.size * 0.5 + Vector2(0, -40), 0.34)
	tw.parallel().tween_property(lab, "modulate:a", 0.0, 0.34)
	tw.tween_callback(lab.queue_free)
	if await_done:
		await _await_bound_tween(tw)


func _run_spread_wave(indices: Array, origin: Vector2) -> void:
	var wheel = _main.get("wheel_view")
	if wheel == null:
		return
	var seats: Array = []
	for idx_v in indices:
		var i: int = int(idx_v)
		if i < 0:
			continue
		var slices: Variant = wheel.get("slices")
		if typeof(slices) == TYPE_ARRAY and i >= (slices as Array).size():
			continue
		seats.append(i)
	if seats.is_empty():
		return
	var start: Vector2 = origin
	if start == Vector2.ZERO or not start.is_finite():
		start = _slice_badge_global(wheel, int(seats[0]))
	# Expanding mist rings + staggered seat splashes.
	var ring_count: int = mini(seats.size() + 2, _mist_pool.size())
	for r in ring_count:
		var mist: Sprite2D = _mist_pool[r]
		mist.global_position = start
		mist.scale = Vector2(0.4, 0.4)
		mist.modulate = Color(POISON_GREEN.r, POISON_GREEN.g, POISON_GREEN.b, 0.55)
		mist.visible = true
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(mist, "scale", Vector2(2.8 + float(r) * 0.35, 2.8 + float(r) * 0.35), 0.32 + float(r) * 0.04)
		tw.tween_property(mist, "modulate:a", 0.0, 0.32 + float(r) * 0.04)
		tw.chain().tween_callback(func() -> void:
			mist.visible = false
			mist.modulate.a = 0.55
		)
	if _main != null:
		JUICE.pulse_poison_edge(_main as CanvasItem, 0.18)
	for s_i in seats.size():
		var seat: int = int(seats[s_i])
		var at: Vector2 = _slice_badge_global(wheel, seat)
		var delay: float = 0.04 * float(s_i)
		var mist2: Sprite2D = _mist_pool[s_i % _mist_pool.size()] if not _mist_pool.is_empty() else null
		if mist2 != null and s_i < _mist_pool.size():
			# Seat splash uses a free mist after ring pass — staggered timer.
			var splash := Sprite2D.new()
			splash.texture_filter = TEXTURE_FILTER_NEAREST
			splash.centered = true
			splash.texture = mist2.texture
			splash.modulate = Color(POISON_GREEN.r, POISON_GREEN.g, POISON_GREEN.b, 0.0)
			splash.scale = Vector2(0.6, 0.6)
			splash.z_index = 2
			add_child(splash)
			splash.global_position = at
			var st := create_tween()
			st.tween_interval(delay)
			st.tween_callback(func() -> void:
				splash.modulate.a = 0.7
			)
			st.tween_property(splash, "scale", Vector2(2.2, 2.2), 0.18)
			st.parallel().tween_property(splash, "modulate:a", 0.0, 0.22)
			st.tween_callback(splash.queue_free)
		if wheel.has_method("poison_badge_gain"):
			var idx_capture: int = seat
			var tmr := get_tree().create_timer(delay) if get_tree() else null
			if tmr != null:
				tmr.timeout.connect(func() -> void:
					if is_instance_valid(wheel) and wheel.has_method("poison_badge_gain"):
						wheel.poison_badge_gain(idx_capture)
				, CONNECT_ONE_SHOT)
	if get_tree():
		await get_tree().create_timer(0.36 + 0.04 * float(seats.size())).timeout


func _play_lethal(at: Vector2, big: bool) -> void:
	if JUICE.reduce_motion_on(self):
		if _main != null:
			JUICE.pulse_poison_edge(_main as CanvasItem, 0.16)
		return
	_burst.global_position = at
	_burst.scale = Vector2(1.2, 1.2)
	_burst.modulate = Color(0.55, 1.0, 0.45, 1.0)
	_burst.visible = true
	if _burst.sprite_frames != null and _burst.sprite_frames.get_frame_count("burst") > 0:
		_burst.play("burst")
	var peak: float = 4.2 if big else 3.4
	var tw := create_tween()
	tw.tween_property(_burst, "scale", Vector2(peak, peak), 0.14)
	tw.parallel().tween_property(_burst, "modulate", Color(0.3, 1.0, 0.35, 1.0), 0.08)
	tw.tween_property(_burst, "modulate:a", 0.0, 0.16)
	# Extra splash rings for "toxic death".
	for k in 3:
		var mist: Sprite2D = _mist_pool[k] if k < _mist_pool.size() else null
		if mist == null:
			continue
		mist.global_position = at
		mist.scale = Vector2(0.5, 0.5)
		mist.modulate = Color(0.4, 1.0, 0.35, 0.75)
		mist.visible = true
		var mt := create_tween()
		mt.tween_property(mist, "scale", Vector2(3.0 + float(k), 3.0 + float(k)), 0.22 + float(k) * 0.04)
		mt.parallel().tween_property(mist, "modulate:a", 0.0, 0.22 + float(k) * 0.04)
		mt.tween_callback(func() -> void:
			mist.visible = false
		)
	if _main != null:
		JUICE.pulse_poison_edge(_main as CanvasItem, 0.22)
	await _await_bound_tween(tw)
	_burst.visible = false
	_burst.modulate = Color(1, 1, 1, 1)


func _spawn_clear_puff(at: Vector2) -> void:
	if JUICE.reduce_motion_on(self):
		return
	var mist: Sprite2D = null
	for m in _mist_pool:
		if m is Sprite2D and not (m as Sprite2D).visible:
			mist = m
			break
	if mist == null and not _mist_pool.is_empty():
		mist = _mist_pool[0]
	if mist == null:
		return
	mist.global_position = at
	mist.scale = Vector2(0.8, 0.8)
	mist.modulate = Color(POISON_GREEN.r, POISON_GREEN.g, POISON_GREEN.b, 0.7)
	mist.visible = true
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(mist, "scale", Vector2(2.4, 2.4), 0.22)
	tw.tween_property(mist, "modulate:a", 0.0, 0.22)
	tw.tween_property(mist, "global_position", at + Vector2(0, -18), 0.22)
	tw.chain().tween_callback(func() -> void:
		mist.visible = false
		mist.modulate.a = 0.55
	)


func _play_burst(from: Vector2, to: Vector2, n: int, heart_drips: bool) -> void:
	# PR-A #30: flask shake 0.08s → pop; droplets arc with gravity; green edge tint.
	global_position = Vector2.ZERO
	_burst.global_position = from
	_burst.scale = Vector2(2, 2)
	_burst.visible = true
	if not JUICE.reduce_motion_on(self):
		var shake := create_tween()
		shake.tween_property(_burst, "global_position", from + Vector2(3, 0), 0.02)
		shake.tween_property(_burst, "global_position", from + Vector2(-3, 0), 0.02)
		shake.tween_property(_burst, "global_position", from + Vector2(2, 0), 0.02)
		shake.tween_property(_burst, "global_position", from, 0.02)
		await _await_bound_tween(shake)
	var swell := create_tween()
	swell.tween_property(_burst, "scale", Vector2(2.8, 2.8), 0.10)
	await _await_bound_tween(swell)
	if _burst.sprite_frames != null and _burst.sprite_frames.get_frame_count("burst") > 0:
		_burst.play("burst")
		await get_tree().create_timer(0.20).timeout
	else:
		await get_tree().create_timer(0.20).timeout
	_burst.visible = false
	if _main != null:
		JUICE.pulse_poison_edge(_main as CanvasItem, 0.12)
	_num.text = "−%s" % n
	_num.visible = true
	_num.global_position = from - _num.size * 0.5
	_num.modulate.a = 1.0
	var fly := create_tween()
	fly.set_trans(Tween.TRANS_QUAD)
	fly.set_ease(Tween.EASE_IN)
	# Gravity-ease arc toward the slice/hub.
	fly.tween_method(
		func(t: float) -> void:
			var ctrl := (from + to) * 0.5 + Vector2(0, 36)
			_num.global_position = JUICE.bezier2(from, ctrl, to, t) - _num.size * 0.5
			_num.modulate.a = 1.0 - t,
		0.0, 1.0, 0.24
	)
	await _await_bound_tween(fly)
	_num.visible = false
	_num.modulate.a = 1.0
	if heart_drips:
		await _run_heart_drips(to, n)


func _play_mark_gain(from: Vector2, n: int) -> void:
	global_position = Vector2.ZERO
	_burst.global_position = from
	_burst.scale = Vector2(2.4, 2.4)
	_burst.visible = true
	var swell := create_tween()
	swell.tween_property(_burst, "scale", Vector2(3.6, 3.6), 0.14)
	await _await_bound_tween(swell)
	if _burst.sprite_frames != null and _burst.sprite_frames.get_frame_count("burst") > 0:
		_burst.play("burst")
		await get_tree().create_timer(0.26).timeout
	else:
		await get_tree().create_timer(0.26).timeout
	_burst.visible = false
	_num.text = "+%s" % n
	_num.add_theme_color_override("font_color", Color("7ecf6a"))
	_num.add_theme_font_size_override("font_size", 34)
	_num.visible = true
	_num.global_position = from - _num.size * 0.5
	_num.modulate.a = 1.0
	var fly := create_tween()
	fly.set_trans(Tween.TRANS_QUAD)
	fly.set_ease(Tween.EASE_OUT)
	fly.tween_property(_num, "global_position", from - _num.size * 0.5 + Vector2(0, -42), 0.36)
	fly.parallel().tween_property(_num, "modulate:a", 0.0, 0.36)
	await _await_bound_tween(fly)
	_num.visible = false
	_num.modulate.a = 1.0
	_num.add_theme_color_override("font_color", Color("e07a7a"))
	_num.add_theme_font_size_override("font_size", 28)


func _run_heart_drips(at: Vector2, n: int) -> void:
	var count: int = mini(n, _drip_pool.size())
	for i in count:
		var drip: AnimatedSprite2D = _drip_pool[i]
		drip.global_position = at + Vector2(float(i) * 14.0 - float(count) * 7.0, 0.0)
		drip.visible = true
		drip.modulate.a = 1.0
		if drip.sprite_frames != null and drip.sprite_frames.get_frame_count("drip") > 0:
			drip.play("drip")
		var tw := create_tween()
		tw.tween_property(drip, "global_position", drip.global_position + Vector2(0, 18), 0.08)
		tw.parallel().tween_property(drip, "modulate:a", 0.0, 0.08)
		await _await_bound_tween(tw)
		drip.visible = false
		drip.modulate.a = 1.0


func _slice_badge_global(wheel: Node, index: int) -> Vector2:
	if wheel.has_method("hp_global"):
		return wheel.hp_global(index) + Vector2(22, -12)
	return Vector2.ZERO


func _take_travel() -> Sprite2D:
	for g in _travel_pool:
		if g is Sprite2D and not (g as Sprite2D).visible:
			return g
	if not _travel_pool.is_empty():
		return _travel_pool[0]
	return null


func _load_frames(paths: Array) -> Array:
	var out: Array = []
	for p in paths:
		if ResourceLoader.exists(str(p)):
			out.append(load(str(p)) as Texture2D)
		else:
			out.append(null)
	return out
