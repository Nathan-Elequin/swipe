extends Control
## Dungeon-deck draw: card flip that seats the monster and deals the pick-two.
## Master switch: DECK_DRAW_FX_ENABLED (or ProjectSettings deck_draw_fx/enabled).
## See docs/deck-draw-undo.md. Pause-safe. Does not move or resize the wheel.

const AwaitUtil := preload("res://scripts/await_util.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const PLAYER_COPY := preload("res://scripts/player_copy.gd")

## Flip false (or ProjectSettings deck_draw_fx/enabled=false) to restore the old draw + portrait callout.
const DECK_DRAW_FX_ENABLED := true
const LAYER_NAME := "DeckDrawFx"

const BEAT_S := 1.35
const REDUCE_BEAT_S := 0.50
const CARD_NATIVE := Vector2(32, 44)
const CARD_3X := Vector2(96, 132)
const STAGE_OFF := Vector2(120, 187)
const RANK_METAL := [Color("c08050"), Color("c5cdd8"), Color("e8c36a")]
const EMPTY_FILL := Color("1c1914")
const OUTLINE := Color("100e0c")
const BACK_FILL := Color("1a1410")

var _busy: bool = false
var _halted: bool = false
var _motion: Tween
var _sfx
var _deck
var _host: Node
var _stale: Callable = Callable()
var _vignette: ColorRect
var _drawn: Control
var _monster: TextureRect
var _flyers: Array = []
var _tethers: Array = []
var _burst: AnimatedSprite2D
var _dust: AnimatedSprite2D
var _ring: Node2D
var _played_slash: bool = false
var _used_reduce: bool = false
var _last_wheel_rect := Rect2()
## Scratch for tween_method arcs (avoids multiline lambdas / trailing commas).
var _arc_from := Vector2.ZERO
var _arc_ctrl := Vector2.ZERO
var _arc_to := Vector2.ZERO
var _fly_from := Vector2.ZERO
var _fly_p1 := Vector2.ZERO
var _fly_p2 := Vector2.ZERO


static func is_enabled() -> bool:
	if ProjectSettings.has_setting("deck_draw_fx/enabled"):
		return bool(ProjectSettings.get_setting("deck_draw_fx/enabled"))
	return DECK_DRAW_FX_ENABLED


static func attach(slash_layer: Node) -> Control:
	if slash_layer == null:
		return null
	var existing: Node = slash_layer.get_node_or_null(LAYER_NAME)
	if existing is Control:
		return existing as Control
	var fx := new()
	fx.name = LAYER_NAME
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx.z_index = 40
	fx.process_mode = Node.PROCESS_MODE_ALWAYS
	slash_layer.add_child(fx)
	return fx


func is_busy() -> bool:
	return _busy


func did_skip_portrait_callout() -> bool:
	## True after a successful ON play that replaced ability_slash on this path.
	return _played_slash == false and _busy == false


func last_used_reduce_motion() -> bool:
	return _used_reduce


func last_wheel_rect() -> Rect2:
	return _last_wheel_rect


func halt() -> void:
	_halted = true
	_kill_motion()
	_clear_actors()
	_busy = false
	visible = false


func play(opts: Dictionary) -> Dictionary:
	## Returns {ok, seated, draft_presented, reduce_motion, wheel_rect}.
	var out := {
		"ok": false,
		"seated": false,
		"draft_presented": false,
		"reduce_motion": false,
		"wheel_rect": Rect2(),
		"skipped_slash": true,
	}
	if not is_enabled():
		out["skipped_slash"] = false
		return out
	if _busy:
		return out
	_busy = true
	_halted = false
	_played_slash = false
	_sfx = opts.get("sfx", null)
	_deck = opts.get("deck", null)
	_host = opts.get("host", null) as Node
	_stale = opts.get("stale", Callable()) as Callable
	var wheel: Control = opts.get("wheel", null) as Control
	var seat_global: Vector2 = opts.get("seat_global", Vector2(840, 76))
	var tier: int = clampi(int(opts.get("tier", 1)), 1, 3)
	var hidden: bool = bool(opts.get("hidden", false))
	var monster_tex: Texture2D = opts.get("monster_tex", null) as Texture2D
	var monster_name: String = str(opts.get("monster_name", ""))
	var item_dests: Array = opts.get("item_dests", [])
	var on_present: Callable = opts.get("on_present_draft", Callable()) as Callable
	var on_seat: Callable = opts.get("on_seat", Callable()) as Callable
	var on_input_ready: Callable = opts.get("on_input_ready", Callable()) as Callable
	var reduce: bool = JuiceUi.reduce_motion_enabled(_host if _host != null else self)
	_used_reduce = reduce
	out["reduce_motion"] = reduce
	if wheel != null and is_instance_valid(wheel):
		_last_wheel_rect = wheel.get_global_rect()
		out["wheel_rect"] = _last_wheel_rect
	visible = true
	if reduce:
		await _play_reduce(opts, seat_global, tier, monster_tex, monster_name, item_dests, on_present, on_seat, on_input_ready, out)
	else:
		await _play_full(opts, seat_global, tier, hidden, monster_tex, monster_name, item_dests, on_present, on_seat, on_input_ready, out)
	if wheel != null and is_instance_valid(wheel):
		var after: Rect2 = wheel.get_global_rect()
		_last_wheel_rect = after
		out["wheel_rect"] = after
	_clear_actors()
	_busy = false
	visible = false
	out["ok"] = not _halted and not _is_stale()
	return out


func _play_full(
	opts: Dictionary,
	seat_global: Vector2,
	tier: int,
	hidden: bool,
	monster_tex: Texture2D,
	monster_name: String,
	item_dests: Array,
	on_present: Callable,
	on_seat: Callable,
	on_input_ready: Callable,
	out: Dictionary
) -> void:
	var deck_center: Vector2 = _deck_top_center()
	var stage: Vector2 = _stage_point(deck_center, opts.get("wheel_rect", Rect2()) as Rect2)
	var metal: Color = RANK_METAL[tier - 1]
	_ensure_vignette()
	_drawn = _make_drawn_card(monster_tex, monster_name, tier, not hidden)
	_drawn.global_position = deck_center - CARD_3X * 0.5
	_drawn.scale = Vector2(1, 1)
	_drawn.rotation_degrees = 0.0
	_drawn.pivot_offset = CARD_3X * 0.5
	add_child(_drawn)
	## Deck count is already consumed by the host via fx_begin_draw before play().
	_sfx_at(0, "draw", 14.0, "")
	## 0-70 lift
	await _tween_card(_drawn, deck_center + Vector2(0, -18), Vector2(4.0 / 3.0, 4.0 / 3.0), -4.0, 0.070, Tween.TRANS_BACK, Tween.EASE_OUT)
	if _bail(out):
		return
	_sfx_at(70, "card_slide", -6.0, "bucket.card_hover")
	## 70-260 glide
	var glide := _begin()
	if glide != null:
		glide.tween_property(_drawn, "global_position", stage - CARD_3X * 0.5 * (5.0 / 3.0), 0.190).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		glide.parallel().tween_property(_drawn, "scale", Vector2(5.0 / 3.0, 5.0 / 3.0), 0.190).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		glide.parallel().tween_property(_drawn, "rotation_degrees", 0.0, 0.190)
		if _vignette != null:
			glide.parallel().tween_property(_vignette, "modulate:a", 0.22, 0.190)
	## Next deck card flip starts at 100ms (30ms into glide)
	var next_tw := _begin()
	if next_tw != null and _deck != null and _deck.has_method("fx_flip_next"):
		next_tw.tween_interval(0.030)
		next_tw.tween_callback(func() -> void:
			_sfx_at(110, "cab_page_flip_2", -18.0, "cabin.page_flip")
			if _deck != null and _deck.has_method("fx_flip_next"):
				_deck.fx_flip_next()
		)
	await AwaitUtil.bound_tween(self, glide, 120)
	if _bail(out):
		return
	## 260-420 read + anticipation
	var read_tw := _begin()
	if read_tw != null:
		var float_amp := Vector2(0, -3)
		read_tw.tween_property(_drawn, "global_position", _drawn.global_position + float_amp, 0.080).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		read_tw.tween_property(_drawn, "global_position", _drawn.global_position, 0.080).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		read_tw.tween_property(_drawn, "scale", Vector2(5.4 / 3.0, 4.7 / 3.0), 0.060).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if _drawn.has_method("set_rim"):
		_drawn.call("set_rim", metal, true)
	await AwaitUtil.bound_tween(self, read_tw, 120)
	if _bail(out):
		return
	_sfx_at(420, "cab_page_flip_1", -4.0, "cabin.page_flip")
	## 420-530 flip to zero width
	var flip_tw := _begin()
	if flip_tw != null:
		flip_tw.tween_property(_drawn, "scale:x", 0.0, 0.110).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		flip_tw.parallel().tween_property(_drawn, "scale:y", 5.0 / 3.0, 0.110)
		flip_tw.parallel().tween_property(_drawn, "global_position:y", _drawn.global_position.y - 8.0, 0.110)
	await AwaitUtil.bound_tween(self, flip_tw, 90)
	if _bail(out):
		return
	## 530 split
	var card_pt: Vector2 = _drawn.global_position + _drawn.pivot_offset * _drawn.scale
	if hidden and _drawn.has_method("set_face"):
		_drawn.call("set_face", true)
	_spawn_burst(card_pt, tier)
	_sfx_rank_whoosh(tier)
	_sfx_at(540, "whoosh", -9.0, "")
	## Card back flash then fade
	if _drawn.has_method("set_face"):
		_drawn.call("set_face", false)
	var back_tw := _begin()
	if back_tw != null:
		back_tw.tween_property(_drawn, "scale", Vector2(5.0 / 3.0, 5.0 / 3.0), 0.040).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		back_tw.tween_property(_drawn, "scale", Vector2(2.0 / 3.0, 2.0 / 3.0), 0.060).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		back_tw.parallel().tween_property(_drawn, "modulate:a", 0.0, 0.060)
	## Monster arc + item flyers
	_monster = _make_monster_sprite(monster_tex)
	_monster.global_position = card_pt
	_monster.pivot_offset = _monster.size * Vector2(0.5, 1.0)
	_monster.scale = Vector2(2.36, 2.36)
	add_child(_monster)
	var p1: Vector2 = item_dests[0] if item_dests.size() > 0 else card_pt + Vector2(-80, 120)
	var p2: Vector2 = item_dests[1] if item_dests.size() > 1 else card_pt + Vector2(80, 120)
	var has_items: bool = item_dests.size() >= 1
	if has_items:
		_flyers = [_make_item_flyer(tier), _make_item_flyer(tier)]
		for f in _flyers:
			f.global_position = card_pt - f.size * 0.5
			f.scale = Vector2(0.22, 0.22)
			f.pivot_offset = f.size * 0.5
			add_child(f)
		_tethers = [_make_tether(metal), _make_tether(metal), _make_tether(metal)]
		for t in _tethers:
			add_child(t)
	var ctrl: Vector2 = (card_pt + seat_global) * 0.5 + Vector2(0, -160)
	_arc_from = card_pt
	_arc_ctrl = ctrl
	_arc_to = seat_global
	_fly_from = card_pt
	_fly_p1 = p1
	_fly_p2 = p2
	var arc_tw := _begin()
	if arc_tw != null:
		arc_tw.tween_method(_tick_monster_arc, 0.0, 1.0, 0.330).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if has_items and _flyers.size() >= 2:
		var fly_tw := _begin()
		if fly_tw != null:
			fly_tw.tween_method(_tick_item_fly, 0.0, 1.0, 0.250).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	## Present draft at 740 (210ms after split)
	var present_tw := _begin()
	if present_tw != null:
		present_tw.tween_interval(0.210)
		present_tw.tween_callback(func() -> void:
			if on_present.is_valid():
				on_present.call()
			out["draft_presented"] = true
			_fade_tethers()
		)
	await AwaitUtil.bound_tween(self, arc_tw, 240)
	await AwaitUtil.bound_tween(self, back_tw, 40)
	if _bail(out):
		return
	## 860 land
	_sfx_at(800, "drop", -7.0, "")
	_sfx_rank_land(tier)
	_sfx_at(860, "land", -8.0, "")
	_spawn_dust(seat_global + Vector2(0, 54))
	_spawn_ring(seat_global, metal)
	if _monster != null:
		_monster.modulate = Color(1, 1, 1, 1).lerp(metal, 0.45)
		var land_tw := _begin()
		if land_tw != null:
			land_tw.tween_property(_monster, "scale", Vector2(3.75, 2.4), 0.060).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			land_tw.tween_property(_monster, "scale", Vector2(3.0, 3.0), 0.120).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			land_tw.parallel().tween_property(_monster, "modulate", Color.WHITE, 0.060)
		await AwaitUtil.bound_tween(self, land_tw, 120)
	if on_seat.is_valid():
		await on_seat.call()
	out["seated"] = true
	if _bail(out):
		return
	## Item flips 780-1000 (already past 860; flip remaining faces)
	if has_items:
		_sfx_at(860, "card_place_2", -9.0, "hand.gain")
		if on_input_ready.is_valid():
			## Reveal left then right via host draft helpers if provided.
			pass
		var flip_host: Callable = opts.get("on_flip_items", Callable()) as Callable
		if flip_host.is_valid():
			await flip_host.call()
		_sfx_at(920, "card_place_1", -10.0, "hand.gain")
		_sfx_at(960, "board_light_chime_1", -10.0, "board.light_chime_1")
		for f in _flyers:
			if f != null and is_instance_valid(f):
				f.visible = false
	## Settle to 1350
	var settle := _begin()
	if settle != null:
		settle.tween_interval(0.350)
		if _vignette != null:
			settle.parallel().tween_property(_vignette, "modulate:a", 0.0, 0.250)
	await AwaitUtil.bound_tween(self, settle, 240)
	if on_input_ready.is_valid():
		on_input_ready.call()
	out["ok"] = not _halted and not _is_stale()


func _play_reduce(
	opts: Dictionary,
	seat_global: Vector2,
	tier: int,
	monster_tex: Texture2D,
	monster_name: String,
	item_dests: Array,
	on_present: Callable,
	on_seat: Callable,
	on_input_ready: Callable,
	out: Dictionary
) -> void:
	var deck_center: Vector2 = _deck_top_center()
	var stage: Vector2 = _stage_point(deck_center, opts.get("wheel_rect", Rect2()) as Rect2)
	var metal: Color = RANK_METAL[tier - 1]
	_drawn = _make_drawn_card(monster_tex, monster_name, tier, true)
	_drawn.global_position = deck_center - CARD_3X * 0.5
	_drawn.scale = Vector2(4.0 / 3.0, 4.0 / 3.0)
	_drawn.pivot_offset = CARD_3X * 0.5
	add_child(_drawn)
	## Deck count is already consumed by the host via fx_begin_draw before play().
	_sfx_at(0, "draw", 14.0, "")
	var slide := _begin()
	if slide != null:
		slide.tween_property(_drawn, "global_position", stage - CARD_3X * 0.5 * (4.0 / 3.0), 0.180).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await AwaitUtil.bound_tween(self, slide, 90)
	if _bail(out):
		return
	if _drawn.has_method("set_rim"):
		_drawn.call("set_rim", metal, true)
	var hold := _begin()
	if hold != null:
		hold.tween_interval(0.100)
	await AwaitUtil.bound_tween(self, hold, 60)
	if _bail(out):
		return
	_sfx_rank_land(tier)
	_monster = _make_monster_sprite(monster_tex)
	_monster.global_position = seat_global
	_monster.modulate.a = 0.0
	_monster.scale = Vector2(3, 3)
	_monster.pivot_offset = _monster.size * Vector2(0.5, 1.0)
	add_child(_monster)
	if on_present.is_valid():
		on_present.call()
		out["draft_presented"] = true
	var fade := _begin()
	if fade != null:
		fade.tween_property(_monster, "modulate:a", 1.0, 0.200)
		fade.parallel().tween_property(_drawn, "modulate:a", 0.0, 0.200)
	await AwaitUtil.bound_tween(self, fade, 90)
	_sfx_at(320, "card_place_1", -10.0, "hand.gain")
	if on_seat.is_valid():
		await on_seat.call()
	out["seated"] = true
	var flip_host: Callable = opts.get("on_flip_items", Callable()) as Callable
	if flip_host.is_valid():
		await flip_host.call()
	if on_input_ready.is_valid():
		on_input_ready.call()
	var end := _begin()
	if end != null:
		end.tween_interval(0.020)
	await AwaitUtil.bound_tween(self, end, 30)
	out["ok"] = not _halted and not _is_stale()


func _bail(out: Dictionary) -> bool:
	if _halted or _is_stale():
		out["ok"] = false
		return true
	return false


func _is_stale() -> bool:
	if _stale.is_valid():
		return bool(_stale.call())
	return false


func _deck_top_center() -> Vector2:
	if _deck != null and _deck.has_method("face_global_rect"):
		var r: Rect2 = _deck.face_global_rect()
		return r.position + r.size * 0.5
	return Vector2(1200, 93)


func _stage_point(deck_center: Vector2, wheel_rect: Rect2) -> Vector2:
	var f: Vector2 = deck_center + STAGE_OFF
	## Keep 160x220 card clear of the wheel rect and inside the play field.
	var half := Vector2(80, 110)
	if wheel_rect.size.x > 8.0:
		var wr: Rect2 = wheel_rect.grow(8.0)
		if f.x - half.x < wr.end.x and f.x + half.x > wr.position.x:
			f.x = wr.end.x + half.x + 8.0
	f.x = clampf(f.x, half.x + 8.0, 1680.0 - half.x - 8.0)
	f.y = clampf(f.y, half.y + 8.0, 1040.0 - half.y - 8.0)
	return f


func _bezier(a: Vector2, b: Vector2, c: Vector2, t: float) -> Vector2:
	var u: float = 1.0 - t
	return u * u * a + 2.0 * u * t * b + t * t * c


func _tick_monster_arc(t: float) -> void:
	if _monster == null or not is_instance_valid(_monster):
		return
	var p: Vector2 = _bezier(_arc_from, _arc_ctrl, _arc_to, t)
	_monster.global_position = p
	var stretch: float = 1.0 + sin(t * PI) * 0.2
	_monster.scale = Vector2(2.36 * (0.85 + 0.15 * (1.0 - sin(t * PI))), 2.36 * stretch)
	if _tethers.size() >= 1:
		_update_tether(_tethers[0], _arc_from, p)


func _tick_item_fly(t: float) -> void:
	if _flyers.size() < 2:
		return
	var a: Control = _flyers[0]
	var b: Control = _flyers[1]
	if a != null:
		a.global_position = _fly_from.lerp(_fly_p1, t) - a.size * 0.5 * a.scale
		a.scale = Vector2.ONE * lerpf(0.22, 1.0, t * t)
	if b != null:
		b.global_position = _fly_from.lerp(_fly_p2, t) - b.size * 0.5 * b.scale
		b.scale = Vector2.ONE * lerpf(0.22, 1.0, t * t)
	if _tethers.size() >= 3:
		if a != null:
			_update_tether(_tethers[1], _fly_from, a.global_position + a.size * 0.5 * a.scale)
		if b != null:
			_update_tether(_tethers[2], _fly_from, b.global_position + b.size * 0.5 * b.scale)


func _begin() -> Tween:
	_kill_motion()
	_motion = JuiceUi.process_tween(self)
	return _motion


func _kill_motion() -> void:
	if _motion != null and is_instance_valid(_motion):
		_motion.kill()
	_motion = null


func _tween_card(card: Control, center: Vector2, sc: Vector2, rot_deg: float, dur: float, trans: Tween.TransitionType, ease_type: Tween.EaseType) -> void:
	var tw := _begin()
	if tw == null or card == null:
		return
	tw.tween_property(card, "global_position", center - card.pivot_offset * sc, dur).set_trans(trans).set_ease(ease_type)
	tw.parallel().tween_property(card, "scale", sc, dur).set_trans(trans).set_ease(ease_type)
	tw.parallel().tween_property(card, "rotation_degrees", rot_deg, dur).set_trans(trans).set_ease(ease_type)
	await AwaitUtil.bound_tween(self, tw, maxi(30, int(dur * 60.0) + 20))


func _make_drawn_card(tex: Texture2D, who: String, tier: int, face_up: bool) -> Control:
	var c := DrawnCard.new()
	c.setup(tex, who, tier, face_up, _deck)
	c.custom_minimum_size = CARD_3X
	c.size = CARD_3X
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return c


func _make_monster_sprite(tex: Texture2D) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(64, 64)
	tr.size = Vector2(64, 64)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return tr


func _make_item_flyer(tier: int) -> Control:
	var c := ItemFlyer.new()
	c.setup(tier)
	c.custom_minimum_size = Vector2(59 * 4, 85 * 4)
	c.size = c.custom_minimum_size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return c


func _make_tether(metal: Color) -> Line2D:
	var line := Line2D.new()
	line.width = 4.0
	line.default_color = Color(metal.r, metal.g, metal.b, 0.85)
	line.antialiased = false
	line.joint_mode = Line2D.LINE_JOINT_SHARP
	line.begin_cap_mode = Line2D.LINE_CAP_NONE
	line.end_cap_mode = Line2D.LINE_CAP_NONE
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0.25))
	line.width_curve = curve
	return line


func _update_tether(line: Line2D, a: Vector2, b: Vector2) -> void:
	if line == null:
		return
	line.points = PackedVector2Array([a, b])


func _fade_tethers() -> void:
	for t in _tethers:
		if t == null or not is_instance_valid(t):
			continue
		var tw := JuiceUi.process_tween(self)
		if tw != null:
			tw.tween_property(t, "modulate:a", 0.0, 0.060)


func _spawn_burst(at: Vector2, tier: int) -> void:
	var frames := _load_burst_frames(tier)
	if frames.is_empty():
		return
	_burst = AnimatedSprite2D.new()
	var sf := SpriteFrames.new()
	sf.add_animation(&"fx")
	sf.set_animation_speed(&"fx", 30.0)
	sf.set_animation_loop(&"fx", false)
	for tex in frames:
		sf.add_frame(&"fx", tex)
	_burst.sprite_frames = sf
	_burst.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_burst.scale = Vector2(4, 4)
	_burst.global_position = at
	_burst.z_index = -1
	add_child(_burst)
	_burst.play(&"fx")


func _spawn_dust(at: Vector2) -> void:
	var frames: Array = []
	for i in range(5):
		var p := "res://assets/ui/deck/fx/land_dust_f%d.png" % i
		if ResourceLoader.exists(p):
			frames.append(load(p))
	if frames.is_empty():
		return
	_dust = AnimatedSprite2D.new()
	var sf := SpriteFrames.new()
	sf.add_animation(&"fx")
	sf.set_animation_speed(&"fx", 60.0)
	sf.set_animation_loop(&"fx", false)
	for tex in frames:
		sf.add_frame(&"fx", tex)
	_dust.sprite_frames = sf
	_dust.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_dust.scale = Vector2(3, 3)
	_dust.global_position = at
	_dust.z_index = -1
	add_child(_dust)
	_dust.play(&"fx")


func _spawn_ring(at: Vector2, metal: Color) -> void:
	_ring = RankRing.new()
	(_ring as RankRing).setup(metal)
	_ring.global_position = at
	add_child(_ring)
	var tw := JuiceUi.process_tween(self)
	if tw != null:
		tw.tween_property(_ring, "scale", Vector2(3.0, 3.0), 0.140)
		tw.parallel().tween_property(_ring, "modulate:a", 0.0, 0.140)


func _load_burst_frames(tier: int) -> Array:
	var stem := "gold"
	if tier <= 1:
		stem = "copper"
	elif tier == 2:
		stem = "silver"
	var frames: Array = []
	for i in range(7):
		var p := "res://assets/ui/deck/fx/rank_burst_%s_f%d.png" % [stem, i]
		if ResourceLoader.exists(p):
			frames.append(load(p))
	return frames


func _ensure_vignette() -> void:
	if _vignette != null and is_instance_valid(_vignette):
		_vignette.modulate.a = 0.0
		return
	_vignette = ColorRect.new()
	_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vignette.color = Color(0.05, 0.04, 0.03, 1.0)
	_vignette.modulate.a = 0.0
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette.z_index = -2
	add_child(_vignette)


func _clear_actors() -> void:
	for n in [_drawn, _monster, _burst, _dust, _ring, _vignette]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_drawn = null
	_monster = null
	_burst = null
	_dust = null
	_ring = null
	_vignette = null
	for f in _flyers:
		if f != null and is_instance_valid(f):
			f.queue_free()
	_flyers.clear()
	for t in _tethers:
		if t != null and is_instance_valid(t):
			t.queue_free()
	_tethers.clear()


func _sfx_at(_ms: int, legacy_id: String, db: float, event_id: String) -> void:
	if _sfx == null:
		return
	if legacy_id != "" and _sfx.has_method("play"):
		## Prefer legacy pool when the id is bound (draw/whoosh/drop/land).
		if legacy_id in ["draw", "whoosh", "drop", "land"]:
			_sfx.play(legacy_id, db)
			return
	if event_id != "" and _sfx.has_method("play_event"):
		var cue_db := 0.0
		## Approximate SPEC gains via db_offset against cue defaults.
		if event_id == "bucket.card_hover":
			cue_db = db - (-16.0)
		elif event_id == "cabin.page_flip":
			cue_db = db - (-9.0)
		elif event_id == "hand.gain":
			cue_db = db - (-10.0)
		elif event_id == "board.light_chime_1":
			cue_db = db - 0.0
		_sfx.play_event(StringName(event_id), {"db_offset": cue_db})
		return
	if legacy_id != "" and _sfx.has_method("play"):
		_sfx.play(legacy_id, db)


func _sfx_rank_whoosh(tier: int) -> void:
	if _sfx == null or not _sfx.has_method("play_event"):
		return
	var id := "board.whoosh.bronze"
	if tier >= 3:
		id = "board.whoosh.gold"
	elif tier == 2:
		id = "board.whoosh.silver"
	_sfx.play_event(StringName(id), {"db_offset": 6.0})


func _sfx_rank_land(tier: int) -> void:
	if _sfx == null or not _sfx.has_method("play_event"):
		return
	var id := "board.land.bronze"
	if tier >= 3:
		id = "board.land.gold"
	elif tier == 2:
		id = "board.land.silver"
	_sfx.play_event(StringName(id), {"db_offset": 4.0})


## --- nested helpers ---------------------------------------------------------

class DrawnCard extends Control:
	const _OUTLINE := Color("100e0c")
	const _BACK_FILL := Color("1a1410")
	const _METAL := [Color("c08050"), Color("c5cdd8"), Color("e8c36a")]
	var _face: bool = true
	var _tex: Texture2D
	var _who: String = ""
	var _tier: int = 1
	var _rim: Color = Color(0, 0, 0, 0)
	var _rim_on: bool = false
	var _back: Texture2D
	var _front: Texture2D
	var _deck_ref

	func setup(tex: Texture2D, who: String, tier: int, face_up: bool, deck) -> void:
		_tex = tex
		_who = who
		_tier = tier
		_face = face_up
		_deck_ref = deck
		if ResourceLoader.exists("res://assets/ui/deck/playing_card.png"):
			_back = load("res://assets/ui/deck/playing_card.png")
		if ResourceLoader.exists("res://assets/ui/deck/card_front.png"):
			_front = load("res://assets/ui/deck/card_front.png")
		queue_redraw()

	func set_face(on: bool) -> void:
		_face = on
		queue_redraw()

	func set_rim(col: Color, on: bool) -> void:
		_rim = col
		_rim_on = on
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		if not _face:
			if _back != null:
				draw_texture_rect(_back, r, false)
			else:
				draw_rect(r, _BACK_FILL, true)
				draw_rect(r, Color("c4a574"), false, 2.0)
		else:
			if _front != null:
				draw_texture_rect(_front, r, false)
			else:
				draw_rect(r, Color("3a2e22"), true)
			if _tex != null:
				var win := Rect2(Vector2(21, 21), Vector2(54, 51))
				var ts: Vector2 = _tex.get_size()
				var k: float = minf(win.size.x / maxf(ts.x, 1.0), win.size.y / maxf(ts.y, 1.0))
				var ds: Vector2 = (ts * k).floor()
				draw_texture_rect(_tex, Rect2((win.position + (win.size - ds) * 0.5).round(), ds), false)
			if _who != "":
				var font: Font = ThemeDB.fallback_font
				var fs := 13
				var wsz: Vector2 = font.get_string_size(_who, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
				var wp := Vector2((size.x - wsz.x) * 0.5, size.y - 36.0)
				draw_string(font, wp + Vector2(1, 1), _who, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, _OUTLINE)
				draw_string(font, wp, _who, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("f0e6d8"))
			if _tier > 0:
				var word: String = "Minion"
				if _tier >= 3:
					word = "Boss"
				elif _tier == 2:
					word = "Elite"
				var font2: Font = ThemeDB.fallback_font
				var pfs := 10
				var psz: Vector2 = font2.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, pfs)
				var plate := Rect2(Vector2((size.x - psz.x - 10.0) * 0.5, size.y - 20.0), Vector2(psz.x + 10.0, 15.0))
				var ti: int = clampi(_tier, 1, 3) - 1
				draw_rect(plate, _OUTLINE, true)
				draw_rect(plate.grow(-1.0), _METAL[ti], true)
				draw_rect(plate.grow(-2.0), Color("2a1c08"), true)
				draw_string(font2, Vector2(plate.position.x + 5.0, plate.position.y + 12.0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, pfs, Color("f0e6d8"))
		if _rim_on:
			draw_rect(r.grow(3.0), Color(_rim.r, _rim.g, _rim.b, 0.95), false, 3.0)


class ItemFlyer extends Control:
	const _OUTLINE := Color("100e0c")
	const _BACK_FILL := Color("1a1410")
	const _METAL := [Color("c08050"), Color("c5cdd8"), Color("e8c36a")]
	var _tier: int = 1
	var _sack: Texture2D

	func setup(tier: int) -> void:
		_tier = clampi(tier, 1, 3)
		if ResourceLoader.exists("res://assets/dungeon/home/loot_sack_dropped.png"):
			_sack = load("res://assets/dungeon/home/loot_sack_dropped.png")
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, _BACK_FILL, true)
		draw_rect(r, _OUTLINE, false, 2.0)
		var metal: Color = _METAL[_tier - 1]
		draw_rect(r.grow(-2.0), metal, false, 4.0)
		if _sack != null:
			var icon := Vector2(64, 64)
			draw_texture_rect(_sack, Rect2((size - icon) * 0.5, icon), false)


class RankRing extends Node2D:
	var _metal: Color = Color("e8c36a")

	func setup(metal: Color) -> void:
		_metal = metal
		scale = Vector2(1, 1)
		queue_redraw()

	func _draw() -> void:
		draw_arc(Vector2.ZERO, 18.0, 0.0, TAU, 24, _metal, 1.0, false)
