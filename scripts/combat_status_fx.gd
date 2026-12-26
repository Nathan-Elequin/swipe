extends Node2D
## Pass-2 combat status VFX: Silence seal, Thorns burst, Lifelink drain pulse,
## Infinite copy shimmer flash. Never moves or resizes the wheel.

const AwaitUtil := preload("res://scripts/await_util.gd")
const JUICE := preload("res://scripts/fx/juice_combat.gd")
const ABILITY_LINK := preload("res://scripts/fx/ability_link.gd")

const SILENCE_BADGE_PATH := "res://assets/ui/anim/silence_badge.png"
const LIFELINK_BADGE_PATH := "res://assets/ui/anim/lifelink_badge.png"
const THORNS_BURST_PATH := "res://assets/ui/anim/thorns_burst.png"

const SILENCE_VIOLET := Color("5a2a7a")
const LIFELINK_CRIMSON := Color("a81828")
const THORNS_GREEN := Color("6a9a4a")
const INFINITE_GOLD := Color("e8c36a")

var _main: Node = null
var _silence_tex: Texture2D = null
var _lifelink_tex: Texture2D = null
var _thorns_tex: Texture2D = null
var _burst: Sprite2D
var _seal: Sprite2D
var _flash: ColorRect


func _await_bound_tween(tw: Tween) -> void:
	await AwaitUtil.bound_tween(self, tw)


func setup(main: Node) -> void:
	_main = main
	name = "CombatStatusFx"
	top_level = true
	z_index = 15
	texture_filter = TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists(SILENCE_BADGE_PATH):
		_silence_tex = load(SILENCE_BADGE_PATH) as Texture2D
	if ResourceLoader.exists(LIFELINK_BADGE_PATH):
		_lifelink_tex = load(LIFELINK_BADGE_PATH) as Texture2D
	if ResourceLoader.exists(THORNS_BURST_PATH):
		_thorns_tex = load(THORNS_BURST_PATH) as Texture2D
	_burst = Sprite2D.new()
	_burst.name = "ThornsBurst"
	_burst.texture_filter = TEXTURE_FILTER_NEAREST
	_burst.centered = true
	_burst.visible = false
	_burst.z_index = 3
	if _thorns_tex != null:
		_burst.texture = _thorns_tex
	add_child(_burst)
	_seal = Sprite2D.new()
	_seal.name = "SilenceSeal"
	_seal.texture_filter = TEXTURE_FILTER_NEAREST
	_seal.centered = true
	_seal.visible = false
	_seal.z_index = 2
	if _silence_tex != null:
		_seal.texture = _silence_tex
	add_child(_seal)
	_flash = ColorRect.new()
	_flash.name = "RecoilFlash"
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.visible = false
	_flash.z_index = 1
	_flash.size = Vector2(48, 48)
	add_child(_flash)


## Dark-violet silence seal / ripple on a wheel seat (Quiet Bell / Nebula / Bola).
func silence_seal(index: int) -> void:
	if _main == null:
		return
	var at: Vector2 = _slice_center(index)
	if at == Vector2.ZERO:
		return
	if JUICE.reduce_motion_on(self):
		_pop_wheel_silence(index)
		return
	_run_silence_seal(at, index)


func silence_seal_await(index: int) -> void:
	if _main == null:
		return
	var at: Vector2 = _slice_center(index)
	if at == Vector2.ZERO:
		return
	if JUICE.reduce_motion_on(self):
		_pop_wheel_silence(index)
		return
	await _run_silence_seal(at, index)


## Spike burst + recoil flash when Needleback Thorns pokes the player (hub) or a seat.
func thorns_burst_hub() -> void:
	if _main == null:
		return
	var at: Vector2 = _hub_hearts()
	if JUICE.reduce_motion_on(self):
		return
	_run_thorns_burst(at, true)


func thorns_burst_hub_await() -> void:
	if _main == null:
		return
	var at: Vector2 = _hub_hearts()
	if JUICE.reduce_motion_on(self):
		return
	await _run_thorns_burst(at, true)


func thorns_burst_slice(index: int) -> void:
	if _main == null:
		return
	var at: Vector2 = _slice_center(index)
	if at == Vector2.ZERO:
		return
	if JUICE.reduce_motion_on(self):
		return
	_run_thorns_burst(at, false)


func thorns_burst_slice_await(index: int) -> void:
	if _main == null:
		return
	var at: Vector2 = _slice_center(index)
	if at == Vector2.ZERO:
		return
	if JUICE.reduce_motion_on(self):
		return
	await _run_thorns_burst(at, false)


## Crimson drain/pulse along the Lifelink tether (seat → hub HP).
func lifelink_drain(index: int) -> void:
	if _main == null:
		return
	var from: Vector2 = _slice_center(index)
	var to: Vector2 = _hub_hearts()
	if from == Vector2.ZERO:
		return
	if JUICE.reduce_motion_on(self):
		_pop_wheel_lifelink(index)
		return
	_run_lifelink_drain(from, to, index)


func lifelink_drain_await(index: int) -> void:
	if _main == null:
		return
	var from: Vector2 = _slice_center(index)
	var to: Vector2 = _hub_hearts()
	if from == Vector2.ZERO:
		return
	if JUICE.reduce_motion_on(self):
		_pop_wheel_lifelink(index)
		return
	await _run_lifelink_drain(from, to, index)


## Subtle gold shimmer flash on a hotbar card (Infinite mint).
func infinite_shimmer(card: Control) -> void:
	if card == null or not is_instance_valid(card):
		return
	if JUICE.reduce_motion_on(self):
		if card.has_method("play_update_pulse"):
			card.play_update_pulse("gold")
		return
	_run_infinite_shimmer(card)


func infinite_shimmer_await(card: Control) -> void:
	if card == null or not is_instance_valid(card):
		return
	if JUICE.reduce_motion_on(self):
		if card.has_method("play_update_pulse"):
			card.play_update_pulse("gold")
		return
	await _run_infinite_shimmer(card)


func _run_silence_seal(at: Vector2, index: int) -> void:
	_seal.global_position = at
	_seal.scale = Vector2(0.6, 0.6)
	_seal.modulate = Color(SILENCE_VIOLET.r, SILENCE_VIOLET.g, SILENCE_VIOLET.b, 0.0)
	_seal.rotation = 0.0
	_seal.visible = true
	if _silence_tex != null:
		_seal.texture = _silence_tex
	# Expanding violet rings.
	for r in 3:
		var ring := Sprite2D.new()
		ring.texture_filter = TEXTURE_FILTER_NEAREST
		ring.centered = true
		ring.texture = _silence_tex if _silence_tex != null else _thorns_tex
		ring.modulate = Color(SILENCE_VIOLET.r, SILENCE_VIOLET.g, SILENCE_VIOLET.b, 0.55)
		ring.scale = Vector2(0.4, 0.4)
		ring.z_index = 1
		add_child(ring)
		ring.global_position = at
		var delay: float = 0.04 * float(r)
		var rt := create_tween()
		rt.tween_interval(delay)
		rt.tween_property(ring, "scale", Vector2(2.4 + float(r) * 0.35, 2.4 + float(r) * 0.35), 0.28)
		rt.parallel().tween_property(ring, "modulate:a", 0.0, 0.28)
		rt.tween_callback(ring.queue_free)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_seal, "scale", Vector2(2.2, 2.2), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_seal, "modulate:a", 1.0, 0.08)
	tw.tween_property(_seal, "rotation", 0.35, 0.18)
	tw.chain().tween_property(_seal, "scale", Vector2(1.6, 1.6), 0.14)
	tw.parallel().tween_property(_seal, "modulate:a", 0.0, 0.16)
	tw.tween_callback(func() -> void:
		_seal.visible = false
		_seal.rotation = 0.0
	)
	_pop_wheel_silence(index)
	if _main != null:
		_pulse_edge(SILENCE_VIOLET, 0.14)
	await _await_bound_tween(tw)


func _run_thorns_burst(at: Vector2, hub: bool) -> void:
	_burst.global_position = at
	_burst.scale = Vector2(0.8, 0.8)
	_burst.modulate = Color(1, 1, 1, 1)
	_burst.rotation = 0.0
	_burst.visible = true
	if _thorns_tex != null:
		_burst.texture = _thorns_tex
	# Recoil flash behind the burst.
	_flash.visible = true
	_flash.color = Color(THORNS_GREEN.r, THORNS_GREEN.g, THORNS_GREEN.b, 0.55)
	_flash.size = Vector2(56, 56) if hub else Vector2(44, 44)
	_flash.global_position = at - _flash.size * 0.5
	var peak: float = 3.4 if hub else 2.8
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_burst, "scale", Vector2(peak, peak), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_burst, "rotation", 0.45, 0.12)
	tw.tween_property(_flash, "color:a", 0.0, 0.18)
	tw.chain().tween_property(_burst, "modulate:a", 0.0, 0.14)
	tw.tween_callback(func() -> void:
		_burst.visible = false
		_burst.modulate.a = 1.0
		_burst.rotation = 0.0
		_flash.visible = false
	)
	# Extra spike flecks.
	for k in 4:
		var fleck := Sprite2D.new()
		fleck.texture_filter = TEXTURE_FILTER_NEAREST
		fleck.centered = true
		fleck.texture = _thorns_tex
		fleck.modulate = Color(1, 1, 1, 0.85)
		fleck.scale = Vector2(0.7, 0.7)
		fleck.z_index = 4
		add_child(fleck)
		fleck.global_position = at
		var ang: float = TAU * float(k) / 4.0 + 0.3
		var dest: Vector2 = at + Vector2(cos(ang), sin(ang)) * (28.0 if hub else 22.0)
		var ft := create_tween()
		ft.tween_property(fleck, "global_position", dest, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		ft.parallel().tween_property(fleck, "modulate:a", 0.0, 0.16)
		ft.parallel().tween_property(fleck, "scale", Vector2(1.4, 1.4), 0.16)
		ft.tween_callback(fleck.queue_free)
	if _main != null:
		JUICE.pulse_hurt_vignette(_main as CanvasItem, 0.12)
	await _await_bound_tween(tw)


func _run_lifelink_drain(from: Vector2, to: Vector2, index: int) -> void:
	_pop_wheel_lifelink(index)
	# Crimson tether pulse using the shared ability-link beam.
	var link: Node2D = ABILITY_LINK.new()
	add_child(link)
	await link.play(from, to, LIFELINK_CRIMSON, 0.26)
	if is_instance_valid(link):
		link.queue_free()
	# Heartbeat pulse at hub + seat.
	for pos in [from, to]:
		var pulse := Sprite2D.new()
		pulse.texture_filter = TEXTURE_FILTER_NEAREST
		pulse.centered = true
		pulse.texture = _lifelink_tex if _lifelink_tex != null else _silence_tex
		pulse.modulate = Color(LIFELINK_CRIMSON.r, LIFELINK_CRIMSON.g, LIFELINK_CRIMSON.b, 0.9)
		pulse.scale = Vector2(0.8, 0.8)
		pulse.z_index = 5
		add_child(pulse)
		pulse.global_position = pos
		var pt := create_tween()
		pt.tween_property(pulse, "scale", Vector2(2.2, 2.2), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pt.parallel().tween_property(pulse, "modulate:a", 0.0, 0.18)
		pt.tween_callback(pulse.queue_free)
	if _main != null:
		JUICE.pulse_hurt_vignette(_main as CanvasItem, 0.14)
	if get_tree():
		await get_tree().create_timer(0.20).timeout


func _run_infinite_shimmer(card: Control) -> void:
	if card.has_method("play_update_pulse"):
		card.play_update_pulse("gold")
	var flash := ColorRect.new()
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.color = Color(INFINITE_GOLD.r, INFINITE_GOLD.g, INFINITE_GOLD.b, 0.0)
	flash.z_index = 40
	card.add_child(flash)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	var tw := flash.create_tween()
	tw.tween_property(flash, "color:a", 0.45, 0.08)
	tw.tween_property(flash, "color:a", 0.0, 0.22)
	tw.tween_callback(flash.queue_free)
	if not JUICE.reduce_motion_on(card):
		var st := card.create_tween()
		st.tween_property(card, "scale", Vector2(1.12, 1.12), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		st.tween_property(card, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await st.finished
	elif get_tree():
		await get_tree().create_timer(0.18).timeout


func _pop_wheel_silence(index: int) -> void:
	var wheel = _main.get("wheel_view") if _main != null else null
	if wheel != null and wheel.has_method("silence_badge_gain"):
		wheel.silence_badge_gain(index)


func _pop_wheel_lifelink(index: int) -> void:
	var wheel = _main.get("wheel_view") if _main != null else null
	if wheel != null and wheel.has_method("lifelink_badge_gain"):
		wheel.lifelink_badge_gain(index)


func _slice_center(index: int) -> Vector2:
	var wheel = _main.get("wheel_view") if _main != null else null
	if wheel == null:
		return Vector2.ZERO
	if wheel.has_method("hp_global"):
		return wheel.hp_global(index)
	var slices: Variant = wheel.get("slices")
	if typeof(slices) == TYPE_ARRAY and index >= 0 and index < (slices as Array).size():
		var s: Variant = (slices as Array)[index]
		if typeof(s) == TYPE_DICTIONARY and (s as Dictionary).has("port"):
			return (s as Dictionary).get("port", Vector2.ZERO)
	return Vector2.ZERO


func _hub_hearts() -> Vector2:
	var wheel = _main.get("wheel_view") if _main != null else null
	if wheel != null and wheel.has_method("hub_hearts_global"):
		return wheel.hub_hearts_global()
	return Vector2(232, 27)


func _pulse_edge(col: Color, seconds: float) -> void:
	if _main == null or not is_instance_valid(_main):
		return
	if JUICE.reduce_motion_on(self):
		return
	var rect := ColorRect.new()
	rect.name = "StatusEdgePulse"
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color(col.r, col.g, col.b, 0.0)
	rect.z_index = 68
	if _main is Control:
		(_main as Control).add_child(rect)
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	else:
		_main.add_child(rect)
	var tw := rect.create_tween()
	tw.tween_property(rect, "color:a", 0.20, seconds * 0.4)
	tw.tween_property(rect, "color:a", 0.0, seconds * 0.6)
	tw.tween_callback(rect.queue_free)
