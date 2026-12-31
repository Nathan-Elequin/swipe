extends Control
## Speed Demon Nitrous Toxide — poison droplet under the Moves badge.
## Presentation only. Number mirrors Moves that will convert to Poison on the next Spin.
## Reuses poison_badge_drip frames. Never moves or resizes the wheel.

const AwaitUtil := preload("res://scripts/await_util.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const JUICE := preload("res://scripts/fx/juice_combat.gd")

const DRIP_PATHS := [
	"res://assets/ui/anim/poison_badge_drip_f0.png",
	"res://assets/ui/anim/poison_badge_drip_f1.png",
	"res://assets/ui/anim/poison_badge_drip_f2.png",
	"res://assets/ui/anim/poison_badge_drip_f3.png",
]
const ICON_PX := 32.0
const DROP_GAP := 6.0
const IDLE_LOOP_S := 1.7

signal hovered()
signal unhovered()

var _main: Node = null
var _icon: TextureRect
var _num: Label
var _frames: Array = []
var _frame_i: int = 0
var _amount: int = 0
var _active: bool = false
var _resolving: bool = false
var _idle_t: float = 0.0
var _base_pos: Vector2 = Vector2.ZERO
var _bob: float = 0.0
var _reduce_motion: bool = false


func setup(main: Node) -> void:
	_main = main
	name = "NitrousDrop"
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	z_as_relative = false
	z_index = 28
	visible = false
	modulate.a = 0.0
	custom_minimum_size = Vector2(ICON_PX + 28.0, ICON_PX + 8.0)
	size = custom_minimum_size
	texture_filter = TEXTURE_FILTER_NEAREST
	_frames = _load_frames()
	_icon = TextureRect.new()
	_icon.name = "Icon"
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.texture_filter = TEXTURE_FILTER_NEAREST
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.custom_minimum_size = Vector2(ICON_PX, ICON_PX)
	_icon.size = Vector2(ICON_PX, ICON_PX)
	_icon.position = Vector2(0, 4)
	if not _frames.is_empty():
		_icon.texture = _frames[0]
	add_child(_icon)
	_num = Label.new()
	_num.name = "Num"
	_num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_num.add_theme_font_size_override("font_size", 18)
	_num.add_theme_color_override("font_color", Color("d8f0d0"))
	_num.add_theme_color_override("font_outline_color", Color("100e0c"))
	_num.add_theme_constant_override("outline_size", 3)
	_num.position = Vector2(ICON_PX - 2.0, 6.0)
	_num.custom_minimum_size = Vector2(28, 28)
	_num.size = Vector2(28, 28)
	add_child(_num)
	mouse_entered.connect(_on_hover_in)
	mouse_exited.connect(_on_hover_out)
	set_process(true)


func is_active() -> bool:
	return _active and visible and _amount > 0


func pending_amount() -> int:
	return _amount if _active else 0


func global_icon_rect() -> Rect2:
	if _icon == null:
		return get_global_rect()
	return Rect2(_icon.global_position, _icon.size)


func appear_below_moves(badge_center: Vector2, amount: int, reduce_motion: bool = false) -> void:
	## Drip out of the bottom of the Moves badge and settle just below it.
	if amount <= 0 or badge_center == Vector2.ZERO:
		await clear_fade()
		return
	_reduce_motion = reduce_motion or JUICE.reduce_motion_on(self)
	_resolving = false
	_amount = maxi(0, amount)
	_num.text = str(_amount)
	_active = true
	visible = true
	var settle: Vector2 = _settle_pos(badge_center)
	_base_pos = settle
	var start: Vector2 = badge_center - size * 0.5 + Vector2(0, 8.0)
	global_position = start
	modulate.a = 0.0
	scale = Vector2(0.72, 0.55)
	_bob = 0.0
	_idle_t = 0.0
	_frame_i = 0
	if not _frames.is_empty():
		_icon.texture = _frames[0]
	if _reduce_motion:
		global_position = settle
		modulate.a = 1.0
		scale = Vector2.ONE
		return
	var tw: Tween = JuiceUi.process_tween(self)
	if tw == null:
		global_position = settle
		modulate.a = 1.0
		scale = Vector2.ONE
		return
	tw.set_trans(Tween.TRANS_QUAD)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "global_position", settle, 0.22)
	tw.parallel().tween_property(self, "modulate:a", 1.0, 0.16)
	tw.parallel().tween_property(self, "scale", Vector2(1.08, 1.08), 0.14)
	tw.tween_property(self, "scale", Vector2.ONE, 0.10)
	await AwaitUtil.bound_tween(self, tw)


func set_amount(amount: int) -> void:
	if not _active or _resolving:
		return
	var n: int = maxi(0, amount)
	if n <= 0:
		await clear_fade()
		return
	_amount = n
	_num.text = str(_amount)


func sync_layout(badge_center: Vector2) -> void:
	if not _active or _resolving or badge_center == Vector2.ZERO:
		return
	_base_pos = _settle_pos(badge_center)
	if absf(_bob) < 0.01:
		global_position = _base_pos


func resolve_to(target: Vector2) -> void:
	## Fly to hub poison / HP and pop, then clear.
	if not _active or _resolving:
		return
	_resolving = true
	_active = false
	var from: Vector2 = global_position
	var to: Vector2 = target - size * 0.5
	if _reduce_motion or JUICE.reduce_motion_on(self) or target == Vector2.ZERO:
		await clear_immediate()
		return
	var tw: Tween = JuiceUi.process_tween(self)
	if tw == null:
		await clear_immediate()
		return
	tw.set_trans(Tween.TRANS_QUAD)
	tw.set_ease(Tween.EASE_IN)
	tw.tween_method(
		func(t: float) -> void:
			var ctrl := (from + to) * 0.5 + Vector2(0, 40)
			global_position = _bezier2(from, ctrl, to, t)
			scale = Vector2.ONE.lerp(Vector2(1.25, 1.25), t),
		0.0, 1.0, 0.28
	)
	await AwaitUtil.bound_tween(self, tw)
	var pop: Tween = JuiceUi.process_tween(self)
	if pop != null:
		pop.tween_property(self, "scale", Vector2(1.55, 1.55), 0.08)
		pop.parallel().tween_property(self, "modulate:a", 0.0, 0.10)
		await AwaitUtil.bound_tween(self, pop)
	await clear_immediate()


func clear_fade() -> void:
	if not visible and not _active:
		return
	_active = false
	_resolving = false
	if _reduce_motion or JUICE.reduce_motion_on(self):
		await clear_immediate()
		return
	var tw: Tween = JuiceUi.process_tween(self)
	if tw == null:
		await clear_immediate()
		return
	tw.tween_property(self, "modulate:a", 0.0, 0.14)
	await AwaitUtil.bound_tween(self, tw)
	await clear_immediate()


func clear_immediate() -> void:
	_active = false
	_resolving = false
	_amount = 0
	_bob = 0.0
	_idle_t = 0.0
	visible = false
	modulate.a = 0.0
	scale = Vector2.ONE
	_num.text = ""


func _process(delta: float) -> void:
	if not _active or _resolving or not visible:
		return
	if _reduce_motion or JUICE.reduce_motion_on(self):
		_bob = 0.0
		if _base_pos != Vector2.ZERO:
			global_position = _base_pos
		return
	_idle_t += delta
	## Slow bob + occasional drip-frame shine (~1.7s loop).
	var phase: float = fmod(_idle_t, IDLE_LOOP_S) / IDLE_LOOP_S
	_bob = sin(phase * TAU) * 2.2
	if _base_pos != Vector2.ZERO:
		global_position = _base_pos + Vector2(0, _bob)
	if not _frames.is_empty():
		var shine: bool = phase > 0.72 and phase < 0.88
		var fi: int = 0
		if shine:
			fi = 1 + int(floor((phase - 0.72) / 0.04)) % maxi(1, _frames.size() - 1)
		if fi != _frame_i:
			_frame_i = fi
			_icon.texture = _frames[_frame_i]


func _settle_pos(badge_center: Vector2) -> Vector2:
	## Sit just under the Moves round badge; do not cover the number.
	## Badge radius is 48 (move_arrow._count_badge_r); 36 overlapped the number.
	var badge_r := 48.0
	var top: float = badge_center.y + badge_r + DROP_GAP
	return Vector2(badge_center.x - size.x * 0.5, top)


func _on_hover_in() -> void:
	if _active and not _resolving:
		hovered.emit()


func _on_hover_out() -> void:
	unhovered.emit()


func _bezier2(a: Vector2, b: Vector2, c: Vector2, t: float) -> Vector2:
	var u: float = 1.0 - t
	return u * u * a + 2.0 * u * t * b + t * t * c


func _load_frames() -> Array:
	var out: Array = []
	for p in DRIP_PATHS:
		if ResourceLoader.exists(str(p)):
			out.append(load(str(p)) as Texture2D)
	return out
