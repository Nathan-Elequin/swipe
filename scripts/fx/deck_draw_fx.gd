extends Control
## Dungeon-deck draw: card flip, pick-two, THEN the monster drops into the hole.
## Hang is forced-perspective over the empty seat (1.5×, ~45px up, hole shadow).
## On-enter waits until after that land. Tokens with no loot still drop in the beat.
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
const RANK_METAL := preload("res://scripts/ui/rank_colors.gd").METALS
const EMPTY_FILL := Color("1c1914")
const OUTLINE := Color("100e0c")
const BACK_FILL := Color("1a1410")
## Overhead hang: 1.5× seated size, 45px above the seat portrait anchor.
const HANG_SCALE_MUL := 1.5
const HANG_SCALE_MIN_MUL := 1.15
const HANG_LIFT_PX := 45.0

signal hang_hover_changed(on: bool)
signal hang_right_clicked

var _busy: bool = false
var _halted: bool = false
## True after loot cards are face-up: monster hangs until finish_drop().
var _awaiting_drop: bool = false
var _drop_seat := Vector2(840, 76)
var _drop_on_seat: Callable = Callable()
var _drop_metal: Color = RANK_METAL[0]
var _drop_tier: int = 1
var _drop_punch: Callable = Callable()
var _avoid_rect := Rect2()
var _wheel_center := Vector2.ZERO
## Live tweens. Concurrent steps share the list; halt kills them all.
## Sequential steps await the previous tween — they must NOT kill siblings.
var _tweens: Array = []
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
var _shadow: Control
var _played_slash: bool = false
var _used_reduce: bool = false
var _last_wheel_rect := Rect2()
## Wall-clock beat start (msec). Timings match the approved SPEC.
var _beat0_ms: int = 0
## Scratch for tween_method arcs (avoids multiline lambdas / trailing commas).
var _arc_from := Vector2.ZERO
var _arc_ctrl := Vector2.ZERO
var _arc_to := Vector2.ZERO
var _fly_from := Vector2.ZERO
var _fly_p1 := Vector2.ZERO
var _fly_p2 := Vector2.ZERO
## Monster display scale matched to the seated wheel sprite (96 Weak/Tough, 128 Deadly).
var _mon_sc_mid: float = 1.0
var _mon_sc_land: float = 1.0
var _mon_sc_squash := Vector2.ONE
## Clamped hang scale (normally land × 1.5; may shrink to clear the draft panel).
var _hang_sc: float = 1.0
var _hang_center := Vector2(840, 31)
## 0 = wide/faint hang shadow on the hole; 1 = tight/dark land shadow.
var _shadow_t: float = 0.0
var _hang_hover_on: bool = false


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
	return _busy or _awaiting_drop


func is_awaiting_drop() -> bool:
	return _awaiting_drop


func hang_center_global() -> Vector2:
	return _hang_center


func hang_scale() -> float:
	return _hang_sc


func drop_seat_global() -> Vector2:
	return _drop_seat


func has_hang_shadow() -> bool:
	return _shadow != null and is_instance_valid(_shadow) and _shadow.visible


func did_skip_portrait_callout() -> bool:
	## True after a successful ON play that replaced ability_slash on this path.
	return _played_slash == false and _busy == false


func last_used_reduce_motion() -> bool:
	return _used_reduce


func last_wheel_rect() -> Rect2:
	return _last_wheel_rect


func halt() -> void:
	_halted = true
	_awaiting_drop = false
	_drop_on_seat = Callable()
	_drop_punch = Callable()
	_set_hang_hit(false)
	_kill_all_tweens()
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
	if _busy or _awaiting_drop:
		return out
	_busy = true
	_halted = false
	_awaiting_drop = false
	_played_slash = false
	_hang_hover_on = false
	_shadow_t = 0.0
	if has_meta("_flipping_0"):
		remove_meta("_flipping_0")
	if has_meta("_flipping_1"):
		remove_meta("_flipping_1")
	_kill_all_tweens()
	_sfx = opts.get("sfx", null)
	_deck = opts.get("deck", null)
	_host = opts.get("host", null) as Node
	_stale = opts.get("stale", Callable()) as Callable
	_avoid_rect = opts.get("avoid_rect", Rect2()) as Rect2
	_wheel_center = opts.get("wheel_center", Vector2.ZERO) as Vector2
	_drop_punch = opts.get("on_punch", Callable()) as Callable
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
		if _wheel_center == Vector2.ZERO:
			_wheel_center = _last_wheel_rect.get_center()
	visible = true
	if reduce:
		await _play_reduce(opts, seat_global, tier, monster_tex, monster_name, item_dests, on_present, on_seat, on_input_ready, out)
	else:
		await _play_full(opts, seat_global, tier, hidden, monster_tex, monster_name, item_dests, on_present, on_seat, on_input_ready, out)
	if wheel != null and is_instance_valid(wheel):
		var after: Rect2 = wheel.get_global_rect()
		_last_wheel_rect = after
		out["wheel_rect"] = after
	if _awaiting_drop and not _halted and not _is_stale():
		_kill_all_tweens()
		_clear_flyers()
		_place_hang_pose(true)
		_start_hang_idle()
		_busy = false
		out["hanging"] = true
		out["seated"] = false
		out["ok"] = true
		return out
	_kill_all_tweens()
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
	## Approved beat driven by wall-clock ms since lift (Time.get_ticks_msec).
	## Do NOT chain await-tween completions — at ~11 fps each await adds a frame.
	## 0 lift → 70 glide → 260 read → 420 flip → 530 split →
	## 530–630 card-back fade · 530–780 item fly · hang (loot) ·
	## 740 present · 780–860 left flip · 860–1020 right flip ·
	## 1000 input. Monster arcs to the hole only in finish_drop() after the pick.
	## Tokens (no item_dests): 530–860 arc · 860 seat · same as before.
	_beat0_ms = Time.get_ticks_msec()
	var deck_center: Vector2 = _deck_top_center()
	var stage: Vector2 = _stage_point(deck_center, opts.get("wheel_rect", Rect2()) as Rect2)
	var metal: Color = RANK_METAL[tier - 1]
	_ensure_vignette()
	_drawn = _make_drawn_card(monster_tex, monster_name, tier, not hidden)
	_drawn.scale = Vector2(1, 1)
	_drawn.rotation_degrees = 0.0
	_drawn.pivot_offset = CARD_3X * 0.5
	_set_card_center(_drawn, deck_center)
	add_child(_drawn)
	## Deck count is already consumed by the host via fx_begin_draw before play().
	_sfx_at(0, "draw", 14.0, "")
	## 0→70 lift (duration = remaining wall time to the mark)
	_start_card_to(_drawn, deck_center + Vector2(0, -18), Vector2(4.0 / 3.0, 4.0 / 3.0), -4.0, 70, Tween.TRANS_BACK, Tween.EASE_OUT)
	if await _await_beat_ms(70, out):
		return
	_sfx_at(70, "card_slide", -6.0, "bucket.card_hover")
	## 70→260 glide + next-card flip cue
	_start_card_to(_drawn, stage, Vector2(5.0 / 3.0, 5.0 / 3.0), 0.0, 260, Tween.TRANS_CUBIC, Tween.EASE_OUT)
	if _vignette != null:
		var vig_in := _spawn_tween()
		if vig_in != null:
			vig_in.tween_property(_vignette, "modulate:a", 0.22, _remaining_s(260))
	_cue_at_ms(100, Callable(self, "_cue_deck_flip_next"))
	if await _await_beat_ms(260, out):
		return
	## 260→420 read float + squash in last 60 ms
	var read_center: Vector2 = _card_center(_drawn)
	var float_tw := _spawn_tween()
	if float_tw != null:
		var up_dur: float = _remaining_s(340)
		var down_dur: float = maxf(0.001, _remaining_s(420) - up_dur)
		float_tw.tween_property(_drawn, "global_position", (read_center + Vector2(0, -3)) - _drawn.pivot_offset, up_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		float_tw.tween_property(_drawn, "global_position", read_center - _drawn.pivot_offset, down_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_cue_at_ms(360, Callable(self, "_cue_read_squash"))
	if _drawn.has_method("set_rim"):
		_drawn.call("set_rim", metal, true)
	if await _await_beat_ms(420, out):
		return
	_sfx_at(420, "cab_page_flip_1", -4.0, "cabin.page_flip")
	## 420→530 front-half flip
	var flip_tw := _spawn_tween()
	if flip_tw != null:
		var fd: float = _remaining_s(530)
		flip_tw.tween_property(_drawn, "scale:x", 0.0, fd).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		flip_tw.parallel().tween_property(_drawn, "scale:y", 5.0 / 3.0, fd)
		flip_tw.parallel().tween_property(_drawn, "global_position:y", _drawn.global_position.y - 8.0, fd)
	if await _await_beat_ms(530, out):
		return
	## 530 split — spawn actors; motions and cues use absolute wall-clock marks
	var card_pt: Vector2 = _card_center(_drawn)
	if hidden and _drawn.has_method("set_face"):
		_drawn.call("set_face", true)
	_spawn_burst(card_pt, tier)
	_sfx_rank_whoosh(tier)
	_sfx_at(540, "whoosh", -9.0, "")
	if _drawn.has_method("set_face"):
		_drawn.call("set_face", false)
	_drawn.scale = Vector2(5.0 / 3.0, 5.0 / 3.0)
	_set_card_center(_drawn, card_pt)
	var back_tw := _spawn_tween()
	if back_tw != null:
		## 530–570 expand hold, 570–630 shrink+fade (use remaining to 630)
		var to_fade: float = maxf(0.001, _remaining_s(570))
		var fade_dur: float = maxf(0.001, _remaining_s(630) - to_fade)
		back_tw.tween_property(_drawn, "scale", Vector2(5.0 / 3.0, 5.0 / 3.0), to_fade).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		back_tw.tween_property(_drawn, "scale", Vector2(2.0 / 3.0, 2.0 / 3.0), fade_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		back_tw.parallel().tween_property(_drawn, "modulate:a", 0.0, fade_dur)
	_monster = _make_monster_sprite(monster_tex, tier)
	_monster.pivot_offset = _monster.size * Vector2(0.5, 1.0)
	_monster.scale = Vector2(_mon_sc_mid, _mon_sc_mid)
	_set_monster_at(card_pt)
	add_child(_monster)
	var p1: Vector2 = item_dests[0] if item_dests.size() > 0 else card_pt + Vector2(-80, 120)
	var p2: Vector2 = item_dests[1] if item_dests.size() > 1 else card_pt + Vector2(80, 120)
	var has_items: bool = item_dests.size() >= 1
	if has_items:
		_flyers = [_make_item_flyer(tier), _make_item_flyer(tier)]
		for f in _flyers:
			f.z_index = 50
			f.pivot_offset = f.size * 0.5
			f.scale = Vector2(0.22, 0.22)
			f.global_position = card_pt - f.pivot_offset
			add_child(f)
		_tethers = [_make_tether(metal), _make_tether(metal), _make_tether(metal)]
		for t in _tethers:
			add_child(t)
	_arc_from = card_pt
	_arc_ctrl = (card_pt + seat_global) * 0.5 + Vector2(0, -160)
	_arc_to = seat_global
	_fly_from = card_pt
	_fly_p1 = p1
	_fly_p2 = p2
	_arm_drop(seat_global, on_seat, metal, tier)
	if has_items:
		## Travel to overhead hang over the empty seat while loot flyers go to the panel.
		_compute_hang_pose(seat_global)
		_ensure_shadow()
		_set_shadow_progress(0.0)
		var hang_tw := _spawn_tween()
		if hang_tw != null:
			hang_tw.tween_method(_tick_monster_to_hang, 0.0, 1.0, _remaining_s(860)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	elif not has_items:
		## Tokens / no loot: drop on the old beat so the hole does not sit empty.
		var arc_tw := _spawn_tween()
		if arc_tw != null:
			arc_tw.tween_method(_tick_monster_arc, 0.0, 1.0, _remaining_s(860)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if has_items and _flyers.size() >= 2:
		var fly_tw := _spawn_tween()
		if fly_tw != null:
			fly_tw.tween_method(_tick_item_fly, 0.0, 1.0, _remaining_s(780)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_cue_at_ms(740, Callable(self, "_cue_present").bind(on_present, out))
	if has_items:
		## Left flip 780–860; right starts at 860 so the right sack is still full.
		_cue_at_ms(780, Callable(self, "_cue_flip_left").bind(opts))
		_cue_at_ms(860, Callable(self, "_cue_flip_right").bind(opts))
	if has_items:
		if await _await_beat_ms(1000, out):
			return
		if has_items:
			_sfx_at(960, "board_light_chime_1", -10.0, "board.light_chime_1")
		if on_input_ready.is_valid():
			on_input_ready.call()
		if _vignette != null:
			var vig := _spawn_tween()
			if vig != null:
				vig.tween_property(_vignette, "modulate:a", 0.0, 0.280)
		_place_hang_pose(true)
		_awaiting_drop = true
		out["hanging"] = true
		out["seated"] = false
		out["ok"] = not _halted and not _is_stale()
		return
	if await _await_beat_ms(860, out):
		return
	await _land_and_seat(out)
	if _bail(out):
		return
	if await _await_beat_ms(1000, out):
		return
	if on_input_ready.is_valid():
		on_input_ready.call()
	if _vignette != null:
		var vig2 := _spawn_tween()
		if vig2 != null:
			vig2.tween_property(_vignette, "modulate:a", 0.0, _remaining_s(1350))
	if await _await_beat_ms(1350, out):
		return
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
	_drawn.scale = Vector2(4.0 / 3.0, 4.0 / 3.0)
	_drawn.pivot_offset = CARD_3X * 0.5
	_set_card_center(_drawn, deck_center)
	add_child(_drawn)
	## Deck count is already consumed by the host via fx_begin_draw before play().
	_sfx_at(0, "draw", 14.0, "")
	var slide := _spawn_tween()
	if slide != null:
		slide.tween_property(_drawn, "global_position", stage - _drawn.pivot_offset, 0.180).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await AwaitUtil.bound_tween(self, slide, 90)
	if _bail(out):
		return
	if _drawn.has_method("set_rim"):
		_drawn.call("set_rim", metal, true)
	var hold := _spawn_tween()
	if hold != null:
		hold.tween_interval(0.100)
	await AwaitUtil.bound_tween(self, hold, 60)
	if _bail(out):
		return
	_sfx_rank_land(tier)
	_monster = _make_monster_sprite(monster_tex, tier)
	_monster.modulate.a = 0.0
	_monster.pivot_offset = _monster.size * Vector2(0.5, 1.0)
	var has_items: bool = item_dests.size() >= 1
	_arm_drop(seat_global, on_seat, metal, tier)
	add_child(_monster)
	if has_items:
		_place_hang_pose(false)
	else:
		_monster.scale = Vector2(_mon_sc_land, _mon_sc_land)
		_set_monster_at(seat_global)
	if on_present.is_valid():
		on_present.call()
		out["draft_presented"] = true
	var fade := _spawn_tween()
	if fade != null:
		fade.tween_property(_monster, "modulate:a", 1.0, 0.200)
		fade.parallel().tween_property(_drawn, "modulate:a", 0.0, 0.200)
	await AwaitUtil.bound_tween(self, fade, 90)
	_sfx_at(320, "card_place_1", -10.0, "hand.gain")
	_fire_flip_item(opts, 0)
	_fire_flip_item(opts, 1)
	var flip_host: Callable = opts.get("on_flip_items", Callable()) as Callable
	if flip_host.is_valid() and not (opts.get("on_flip_item", Callable()) as Callable).is_valid():
		await flip_host.call()
	if on_input_ready.is_valid():
		on_input_ready.call()
	if has_items:
		_place_hang_pose(true)
		_awaiting_drop = true
		out["hanging"] = true
		out["seated"] = false
		out["ok"] = not _halted and not _is_stale()
		return
	if on_seat.is_valid():
		on_seat.call()
	out["seated"] = true
	_hand_off_monster()
	var end := _spawn_tween()
	if end != null:
		end.tween_interval(0.020)
	await AwaitUtil.bound_tween(self, end, 30)
	out["ok"] = not _halted and not _is_stale()


func _arm_drop(seat_global: Vector2, on_seat: Callable, metal: Color, tier: int) -> void:
	_drop_seat = seat_global
	_drop_on_seat = on_seat
	_drop_metal = metal
	_drop_tier = clampi(tier, 1, 3)


func _start_hang_idle() -> void:
	if _monster == null or not is_instance_valid(_monster):
		return
	_place_hang_pose(true)
	var bob_from: Vector2 = _hang_center
	var bob := _spawn_tween()
	if bob == null:
		return
	bob.set_loops()
	bob.tween_method(
		func(y: float) -> void:
			_set_monster_at(bob_from + Vector2(0.0, y))
			_hang_center = bob_from + Vector2(0.0, y),
		0.0,
		-8.0,
		0.55
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.tween_method(
		func(y: float) -> void:
			_set_monster_at(bob_from + Vector2(0.0, y))
			_hang_center = bob_from + Vector2(0.0, y),
		-8.0,
		4.0,
		0.55
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## After the loot click: fall straight down from the overhead hang into the seat.
func finish_drop() -> Dictionary:
	var out := {
		"ok": false,
		"seated": false,
	}
	if not _awaiting_drop:
		return out
	if _halted or _is_stale():
		halt()
		return out
	_awaiting_drop = false
	_busy = true
	_set_hang_hit(false)
	_kill_all_tweens()
	if _monster != null and is_instance_valid(_monster):
		var half_h: float = _monster.size.y * 0.5 * absf(_monster.scale.y)
		_arc_from = _monster.global_position + _monster.pivot_offset - Vector2(0.0, half_h)
		_hang_sc = absf(_monster.scale.y)
	else:
		_arc_from = _hang_center
	_arc_to = _drop_seat
	_beat0_ms = Time.get_ticks_msec()
	var fall_s: float = 0.080 if _used_reduce else 0.280
	var fall := _spawn_tween()
	if fall != null:
		fall.tween_method(_tick_monster_fall, 0.0, 1.0, fall_s).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if await _await_beat_ms(int(fall_s * 1000.0), out):
		_busy = false
		return out
	await _land_and_seat(out)
	var settle := _spawn_tween()
	if settle != null:
		settle.tween_interval(0.080 if not _used_reduce else 0.020)
	await AwaitUtil.bound_tween(self, settle, 30)
	_kill_all_tweens()
	_clear_actors()
	_busy = false
	visible = false
	out["ok"] = not _halted and not _is_stale() and bool(out.get("seated", false))
	return out


func _land_and_seat(out: Dictionary) -> void:
	var feet_land: Vector2 = _drop_seat + Vector2(0, 54)
	_sfx_at(0, "drop", -7.0, "")
	_sfx_rank_land(_drop_tier)
	_sfx_at(0, "land", -8.0, "")
	_set_shadow_progress(1.0)
	_spawn_dust(feet_land)
	_spawn_ring(_drop_seat, _drop_metal)
	if not _used_reduce and _drop_punch.is_valid():
		_drop_punch.call()
	if _monster != null and is_instance_valid(_monster):
		_monster.pivot_offset = _monster.size * Vector2(0.5, 1.0)
		_monster.scale = Vector2(_mon_sc_land, _mon_sc_land)
		_set_monster_at(_drop_seat)
		_monster.modulate = Color(1, 1, 1, 1).lerp(_drop_metal, 0.45)
		var land_tw := _spawn_tween()
		if land_tw != null:
			land_tw.tween_method(_tick_monster_land_squash, 0.0, 1.0, 0.180 if not _used_reduce else 0.060)
			land_tw.parallel().tween_property(_monster, "modulate", Color.WHITE, 0.060)
		await AwaitUtil.bound_tween(self, land_tw, 90)
	if _drop_on_seat.is_valid():
		_drop_on_seat.call()
	out["seated"] = true
	_hand_off_monster()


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
	var mid: float = lerpf(_mon_sc_mid, _mon_sc_land, t)
	var stretch: float = 1.0 + sin(t * PI) * 0.2
	_monster.scale = Vector2(mid * (0.85 + 0.15 * (1.0 - sin(t * PI))), mid * stretch)
	## p is the seat/center anchor; feet pivot keeps squash planted on land.
	_set_monster_at(p)
	if _tethers.size() >= 1:
		_update_tether(_tethers[0], _arc_from, p)


func _tick_monster_to_hang(t: float) -> void:
	if _monster == null or not is_instance_valid(_monster):
		return
	var p: Vector2 = _arc_from.lerp(_hang_center, t)
	var sc: float = lerpf(_mon_sc_mid, _hang_sc, t)
	_monster.scale = Vector2(sc, sc)
	_set_monster_at(p)
	_set_shadow_progress(0.0)
	if _tethers.size() >= 1:
		_update_tether(_tethers[0], _arc_from, p)


func _tick_monster_fall(t: float) -> void:
	if _monster == null or not is_instance_valid(_monster):
		return
	var p: Vector2 = _arc_from.lerp(_arc_to, t)
	var sc: float = lerpf(_hang_sc, _mon_sc_land, t)
	var stretch: float = 1.0 + sin(t * PI) * 0.14
	_monster.scale = Vector2(sc * (0.90 + 0.10 * (1.0 - sin(t * PI))), sc * stretch)
	_set_monster_at(p)
	_set_shadow_progress(t)


func _tick_monster_land_squash(t: float) -> void:
	## 0–0.33: squash; 0.33–1: settle to seat scale. Re-anchor each tick.
	if _monster == null or not is_instance_valid(_monster):
		return
	var sc: Vector2
	var land := Vector2(_mon_sc_land, _mon_sc_land)
	if t < 0.33:
		var u: float = t / 0.33
		sc = land.lerp(_mon_sc_squash, u)
	else:
		var u2: float = (t - 0.33) / 0.67
		sc = _mon_sc_squash.lerp(land, u2)
	_monster.scale = sc
	_set_monster_at(_drop_seat)
	_set_shadow_progress(1.0)


func _tick_item_fly(t: float) -> void:
	if _flyers.size() < 2:
		return
	## Once a side has started flipping, do not overwrite that flyer's scale/pos.
	var a: Control = _flyers[0]
	var b: Control = _flyers[1]
	var sc: float = lerpf(0.22, 1.0, t * t)
	if a != null and not bool(get_meta("_flipping_0", false)):
		a.scale = Vector2(sc, sc)
		a.global_position = _fly_from.lerp(_fly_p1, t) - a.pivot_offset
	if b != null and not bool(get_meta("_flipping_1", false)):
		b.scale = Vector2(sc, sc)
		b.global_position = _fly_from.lerp(_fly_p2, t) - b.pivot_offset
	if _tethers.size() >= 3:
		if a != null:
			_update_tether(_tethers[1], _fly_from, a.global_position + a.pivot_offset)
		if b != null:
			_update_tether(_tethers[2], _fly_from, b.global_position + b.pivot_offset)


## Spawn a pause-safe wall-clock tween without killing siblings.
## set_ignore_time_scale(true): Engine.time_scale (0.675) must not stretch SPEC ms.
func _spawn_tween() -> Tween:
	var tw: Tween = JuiceUi.process_tween(self, true)
	if tw == null:
		return null
	_tweens.append(tw)
	return tw


func _elapsed_ms() -> int:
	return Time.get_ticks_msec() - _beat0_ms


func _remaining_s(target_ms: int) -> float:
	## Wall-clock seconds left until an absolute beat mark. Never zero for tweens.
	return maxf(0.001, float(target_ms - _elapsed_ms()) / 1000.0)


## Wait until wall-clock beat mark. Does not wait on tween finished (avoids +1 frame pile-up at low FPS).
func _await_beat_ms(target_ms: int, out: Dictionary) -> bool:
	while _elapsed_ms() < target_ms:
		if _bail(out):
			return true
		var tree := get_tree()
		if tree == null:
			return true
		await tree.process_frame
	return _bail(out)


## Fire cb at an absolute wall-clock mark since lift.
func _cue_at_ms(target_ms: int, cb: Callable) -> void:
	var tw := _spawn_tween()
	if tw == null:
		return
	var delay: float = maxf(0.0, float(target_ms - _elapsed_ms()) / 1000.0)
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_callback(cb)


func _start_card_to(
	card: Control,
	center: Vector2,
	sc: Vector2,
	rot_deg: float,
	target_ms: int,
	trans: Tween.TransitionType,
	ease_type: Tween.EaseType
) -> void:
	if card == null:
		return
	var dur: float = _remaining_s(target_ms)
	var tw := _spawn_tween()
	if tw == null:
		_set_card_center(card, center)
		card.scale = sc
		card.rotation_degrees = rot_deg
		return
	tw.tween_property(card, "global_position", center - card.pivot_offset, dur).set_trans(trans).set_ease(ease_type)
	tw.parallel().tween_property(card, "scale", sc, dur).set_trans(trans).set_ease(ease_type)
	tw.parallel().tween_property(card, "rotation_degrees", rot_deg, dur).set_trans(trans).set_ease(ease_type)


func _cue_read_squash() -> void:
	if _drawn == null or not is_instance_valid(_drawn):
		return
	var tw := _spawn_tween()
	if tw == null:
		return
	tw.tween_property(_drawn, "scale", Vector2(5.4 / 3.0, 4.7 / 3.0), _remaining_s(420)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## Fade FX monster after seat commit so the wheel sprite is the only copy.
func _hand_off_monster() -> void:
	if _monster == null or not is_instance_valid(_monster):
		return
	var mon: TextureRect = _monster
	var tw := _spawn_tween()
	if tw == null:
		mon.visible = false
		return
	tw.tween_property(mon, "modulate:a", 0.0, 0.080).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if is_instance_valid(mon):
			mon.visible = false
	)


func _kill_all_tweens() -> void:
	for tw in _tweens:
		if tw != null and is_instance_valid(tw):
			tw.kill()
	_tweens.clear()


func _card_center(card: Control) -> Vector2:
	if card == null:
		return Vector2.ZERO
	return card.global_position + card.pivot_offset


func _set_card_center(card: Control, center: Vector2) -> void:
	if card == null:
		return
	card.global_position = center - card.pivot_offset


func _set_monster_at(center: Vector2) -> void:
	if _monster == null or not is_instance_valid(_monster):
		return
	## Pivot stays at the feet for squash, but `center` is the seat/art anchor.
	## Feet sit below the center by half the scaled height so the sprite reads on-seat.
	var half_h: float = _monster.size.y * 0.5 * absf(_monster.scale.y)
	var feet: Vector2 = center + Vector2(0.0, half_h)
	_monster.global_position = feet - _monster.pivot_offset


func _cue_at(delay_s: float, cb: Callable) -> void:
	## Fire cb after delay_s of tween time without killing sibling tweens.
	var tw := _spawn_tween()
	if tw == null:
		return
	if delay_s > 0.0:
		tw.tween_interval(delay_s)
	tw.tween_callback(cb)


func _cue_deck_flip_next() -> void:
	_sfx_at(110, "cab_page_flip_2", -18.0, "cabin.page_flip")
	if _deck != null and _deck.has_method("fx_flip_next"):
		_deck.fx_flip_next()


func _cue_present(on_present: Callable, out: Dictionary) -> void:
	if _halted or _is_stale():
		return
	if on_present.is_valid():
		on_present.call()
	out["draft_presented"] = true
	_fade_tethers()


func _cue_flip_left(opts: Dictionary) -> void:
	if _halted or _is_stale():
		return
	## Guard: only once per beat.
	if bool(opts.get("_flipped_left", false)):
		return
	opts["_flipped_left"] = true
	_sfx_at(780, "card_place_2", -9.0, "hand.gain")
	## Pin right flyer full on its slot for the whole left flip (storyboard right sack).
	if _flyers.size() > 1 and _flyers[1] != null and is_instance_valid(_flyers[1]):
		var rf: Control = _flyers[1] as Control
		rf.visible = true
		rf.z_index = 50
		rf.modulate.a = 1.0
		rf.pivot_offset = rf.size * 0.5
		rf.scale = Vector2.ONE
		rf.global_position = _fly_p2 - rf.pivot_offset
	## Fire-and-forget: flyer narrows (back stays visible), then draft face opens.
	_run_side_flip(0, opts)


func _cue_flip_right(opts: Dictionary) -> void:
	if _halted or _is_stale():
		return
	if bool(opts.get("_flipped_right", false)):
		return
	opts["_flipped_right"] = true
	_sfx_at(860, "card_place_1", -10.0, "hand.gain")
	_run_side_flip(1, opts)


## Back half on the item flyer (sack stays visible while narrowing). Then open the draft face.
## Do not hide a full-size flyer first — that reads as an empty slot.
func _run_side_flip(side: int, opts: Dictionary) -> void:
	if _halted or _is_stale():
		return
	set_meta("_flipping_%d" % side, true)
	var dest: Vector2 = _fly_p1 if side == 0 else _fly_p2
	var flyer: Control = null
	if side >= 0 and side < _flyers.size() and _flyers[side] != null and is_instance_valid(_flyers[side]):
		flyer = _flyers[side] as Control
	if flyer != null:
		flyer.visible = true
		flyer.z_index = 50
		flyer.modulate.a = 1.0
		flyer.pivot_offset = flyer.size * 0.5
		flyer.scale = Vector2.ONE
		flyer.global_position = dest - flyer.pivot_offset
		var back_tw := _spawn_tween()
		if back_tw != null:
			## 40ms back half so left finishes face-up by land (860); right starts at 860.
			back_tw.tween_property(flyer, "scale:x", 0.0, 0.040).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			await AwaitUtil.bound_tween(self, back_tw, 60)
		if _halted or _is_stale():
			return
		if is_instance_valid(flyer):
			flyer.visible = false
			flyer.scale = Vector2.ONE
	_fire_flip_item(opts, side)


func _fire_flip_item(opts: Dictionary, side: int) -> void:
	## Face-open on the draft card. Back half already ran on the flyer when present.
	var one: Callable = opts.get("on_flip_item", Callable()) as Callable
	if one.is_valid():
		one.call(side)
		return
	## Fallback: only the left cue runs the old batch flip once.
	if side != 0:
		return
	var batch: Callable = opts.get("on_flip_items", Callable()) as Callable
	if batch.is_valid():
		batch.call()


func _tween_card(card: Control, center: Vector2, sc: Vector2, rot_deg: float, dur: float, trans: Tween.TransitionType, ease_type: Tween.EaseType) -> void:
	var tw := _spawn_tween()
	if tw == null or card == null:
		return
	## Pivot stays at the visual center regardless of scale.
	tw.tween_property(card, "global_position", center - card.pivot_offset, dur).set_trans(trans).set_ease(ease_type)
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


func _make_monster_sprite(tex: Texture2D, tier: int = 1) -> TextureRect:
	## Match seated wheel size: Weak/Tough 48n×2=96px, Deadly 64n×2=128px.
	var seat_px: float = (64.0 if tier >= 3 else 48.0) * 2.0
	var native := Vector2(48, 48)
	if tex != null:
		native = Vector2(float(tex.get_width()), float(tex.get_height()))
	var nh: float = maxf(native.y, 1.0)
	_mon_sc_land = seat_px / nh
	_mon_sc_mid = _mon_sc_land * (2.36 / 3.0)
	_mon_sc_squash = Vector2(_mon_sc_land * (3.75 / 3.0), _mon_sc_land * (2.4 / 3.0))
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = native
	tr.size = native
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	## Drop shadow: a dark copy of the sprite just below and behind it, so the incoming
	## monster reads as floating over its seat rather than pasted on the board.
	var sh := TextureRect.new()
	sh.name = "DropShadow"
	sh.texture = tex
	sh.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sh.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sh.size = native
	sh.position = Vector2(native.x * 0.04, native.y * 0.07)
	sh.modulate = Color(0, 0, 0, 0.42)
	sh.show_behind_parent = true
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sh.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.add_child(sh)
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
		var tw := JuiceUi.process_tween(self, true)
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
	var tw := JuiceUi.process_tween(self, true)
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


func _clear_flyers() -> void:
	for f in _flyers:
		if f != null and is_instance_valid(f):
			f.queue_free()
	_flyers.clear()
	for t in _tethers:
		if t != null and is_instance_valid(t):
			t.queue_free()
	_tethers.clear()
	if _drawn != null and is_instance_valid(_drawn):
		_drawn.queue_free()
	_drawn = null
	if _burst != null and is_instance_valid(_burst):
		_burst.queue_free()
	_burst = null


func _clear_actors() -> void:
	_set_hang_hit(false)
	_clear_flyers()
	for n in [_monster, _dust, _ring, _vignette, _shadow]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_monster = null
	_dust = null
	_ring = null
	_vignette = null
	_shadow = null


func _compute_hang_pose(seat_global: Vector2) -> void:
	_hang_sc = _mon_sc_land * HANG_SCALE_MUL
	_hang_center = seat_global + Vector2(0.0, -HANG_LIFT_PX)
	if _monster == null or not is_instance_valid(_monster):
		return
	if _avoid_rect.size.x <= 1.0:
		return
	## Wave 1: the incoming monster stays centred over its own seat. To keep clear of the
	## draft panel it first shrinks a little, then only slides straight down toward the
	## seat; it never drifts sideways off its slot.
	var guard: int = 0
	while guard < 10 and _hang_sc > _mon_sc_land * HANG_SCALE_MIN_MUL:
		guard += 1
		var sw2: float = _monster.size.x * _hang_sc
		var sh2: float = _monster.size.y * _hang_sc
		var rect2 := Rect2(_hang_center - Vector2(sw2, sh2) * 0.5, Vector2(sw2, sh2))
		if not rect2.intersects(_avoid_rect):
			return
		_hang_sc *= 0.92
	for _i in 8:
		var sw: float = _monster.size.x * _hang_sc
		var sh: float = _monster.size.y * _hang_sc
		var rect := Rect2(_hang_center - Vector2(sw, sh) * 0.5, Vector2(sw, sh))
		if not rect.intersects(_avoid_rect) or _hang_center.y >= seat_global.y:
			return
		_hang_center.y = minf(seat_global.y, _hang_center.y + 6.0)


func _place_hang_pose(enable_hit: bool) -> void:
	if _monster == null or not is_instance_valid(_monster):
		return
	_compute_hang_pose(_drop_seat)
	_monster.pivot_offset = _monster.size * Vector2(0.5, 1.0)
	_monster.scale = Vector2(_hang_sc, _hang_sc)
	_set_monster_at(_hang_center)
	_ensure_shadow()
	_set_shadow_progress(0.0)
	_set_hang_hit(enable_hit)


func _ensure_shadow() -> void:
	if _shadow != null and is_instance_valid(_shadow):
		return
	_shadow = FloorShadow.new()
	_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shadow.z_index = -1
	add_child(_shadow)
	_shadow.visible = true


func _set_shadow_progress(t: float) -> void:
	_shadow_t = clampf(t, 0.0, 1.0)
	_ensure_shadow()
	if _shadow == null or not is_instance_valid(_shadow):
		return
	var seat_w: float = (64.0 if _drop_tier >= 3 else 48.0) * 2.0
	## Hang: wide + faint. Land: tighter + darker. Same look as UxStyle.draw_floor_shadow.
	var width_mul: float = lerpf(1.85, 1.0, _shadow_t)
	var alpha: float = lerpf(0.20, 0.48, _shadow_t)
	var ry: float = lerpf(7.0, 5.0, _shadow_t)
	var feet: Vector2 = _drop_seat + Vector2(0.0, seat_w * 0.42)
	(_shadow as FloorShadow).configure(seat_w, width_mul, alpha, ry)
	_shadow.size = Vector2(seat_w * width_mul * 1.2, ry * 4.0)
	_shadow.pivot_offset = _shadow.size * 0.5
	_shadow.global_position = feet - _shadow.pivot_offset
	_shadow.queue_redraw()
	_shadow.visible = true


func _set_hang_hit(on: bool) -> void:
	if _monster == null or not is_instance_valid(_monster):
		return
	if on:
		_monster.mouse_filter = Control.MOUSE_FILTER_STOP
		if not _monster.mouse_entered.is_connected(_on_hang_mouse_entered):
			_monster.mouse_entered.connect(_on_hang_mouse_entered)
		if not _monster.mouse_exited.is_connected(_on_hang_mouse_exited):
			_monster.mouse_exited.connect(_on_hang_mouse_exited)
		if not _monster.gui_input.is_connected(_on_hang_gui_input):
			_monster.gui_input.connect(_on_hang_gui_input)
	else:
		_monster.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _monster.mouse_entered.is_connected(_on_hang_mouse_entered):
			_monster.mouse_entered.disconnect(_on_hang_mouse_entered)
		if _monster.mouse_exited.is_connected(_on_hang_mouse_exited):
			_monster.mouse_exited.disconnect(_on_hang_mouse_exited)
		if _monster.gui_input.is_connected(_on_hang_gui_input):
			_monster.gui_input.disconnect(_on_hang_gui_input)
		if _hang_hover_on:
			_hang_hover_on = false
			hang_hover_changed.emit(false)


func _on_hang_mouse_entered() -> void:
	if not _awaiting_drop:
		return
	_hang_hover_on = true
	hang_hover_changed.emit(true)


func _on_hang_mouse_exited() -> void:
	if not _hang_hover_on:
		return
	_hang_hover_on = false
	hang_hover_changed.emit(false)


func _on_hang_gui_input(event: InputEvent) -> void:
	if not _awaiting_drop:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
			hang_right_clicked.emit()
			accept_event()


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
	const _METAL := preload("res://scripts/ui/rank_colors.gd").METALS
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
	const _METAL := preload("res://scripts/ui/rank_colors.gd").METALS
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


## Soft ellipse on the empty hole under the overhead hang / fall.
## Same shape language as UxStyle.draw_floor_shadow (code-drawn, no new art).
class FloorShadow extends Control:
	var _sprite_w: float = 96.0
	var _width_mul: float = 1.85
	var _alpha: float = 0.22
	var _ry: float = 7.0

	func configure(sprite_w: float, width_mul: float, alpha: float, ry: float) -> void:
		_sprite_w = maxf(8.0, sprite_w)
		_width_mul = maxf(0.5, width_mul)
		_alpha = clampf(alpha, 0.0, 1.0)
		_ry = maxf(3.0, ry)
		queue_redraw()

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var rx: float = maxf(6.0, _sprite_w * 0.35 * _width_mul)
		var col := Color(0, 0, 0, _alpha)
		draw_colored_polygon(UxStyle._ellipse_pts(c, rx, _ry, 20), col)
