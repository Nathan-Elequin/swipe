extends Control
## Fighting portrait: seat-matched idle, lunge on attack, hit flash, cartoon blood, impact stars.

signal edit_wanted(card_id: String)
signal defeat_fx_done

const AwaitUtil := preload("res://scripts/await_util.gd")
const RANK_COLORS := preload("res://scripts/ui/rank_colors.gd")
const OUTLINE_SHADER := preload("res://shaders/tier_outline.gdshader")
const PLAYTEST_FLAG := preload("res://scripts/playtest_flag.gd")
const FX_BUDGET := preload("res://scripts/combat_fx_budget.gd")
const FRAME_METRICS := preload("res://scripts/frame_metrics.gd")
const DUNGEON_ART := preload("res://scripts/dungeon_art.gd")
const FX_ONESHOT := preload("res://scripts/fx_oneshot.gd")
const JUICE := preload("res://scripts/fx/juice_combat.gd")
const BEGGAR_HOLD := preload("res://scripts/fx/beggar_hold.gd")

var art
var card_id: String = ""
var _look_id: String = ""
var _as_shadow: bool = false
var _idle: Array = []
var _run: Array = []
var _fi: float = 0.0
var _mode: String = "idle"
var _flash: float = 0.0
var _blood: Array = []
var _bursts: Array = []
var _bob: float = 0.0
## Optional: returns the wheel seat frame index (>=0) while this stage shows that seat.
var frame_source: Callable
var _strip_region: Rect2 = Rect2()
var _strip_scale: float = 1.0
var _strip_fit_size: Vector2 = Vector2.ZERO
var _lunge_x: float = 0.0:
	set(v):
		if is_equal_approx(_lunge_x, v):
			return
		_lunge_x = v
		# Lunge tween used to rebuild the full atlas crop every process tick.
		# Nudge the already-placed sprite instead; frame changes still go through
		# `_place_sprite` from `_process` when `_portrait_dirty`.
		if _sprite != null and _sprite.texture != null:
			_sprite.position.x = size.x * 0.5 - _sprite.size.x * 0.5 + _lunge_x
			queue_redraw()
			if _fx:
				_fx.queue_redraw()
		else:
			_place_sprite()
			queue_redraw()
var flip_h: bool = false
var face_want := "L"
var lunge_dir := -1.0
var log_glow: bool = false
var _watch_tex: Texture2D
var _watch_t: float = 0.0
var _rage: bool = false
var _rage_cd: float = 0.0
var _fled: bool = false
var busy: bool = false
var _tier: int = 1
var _sprite: TextureRect
var _outline: ShaderMaterial
var _crop: AtlasTexture
var _opaque: Dictionary = {}
var _fx: Control
var _body_center: Vector2 = Vector2.ZERO
var _plinth_foot: Vector2 = Vector2.ZERO
var _plinth_w: float = 0.0
var _shown_fi: int = -1
var _shown_bob: int = -1
var _placed_sig: String = ""
var _decor_wait: float = 0.0
var _decor_pending: bool = false
var _squash := Vector2.ONE
var _shadow_bloom: float = 0.0
var _rage_rim_t: float = 0.0
var _hit_stop_hold: bool = false
var _afterimages: Array = [] ## {x, a}
## Item the monster holds (Beggar's stolen item), drawn at his hand anchor.
var _held_tex: Texture2D
## Top-left of the idle strip's crop in the source 48x48 canvas; INF = not known.
var _idle_origin: Vector2 = Vector2.INF
## True while an action strip (handoff/exit) replaces the idle body on-screen.
var _idle_body_hidden: bool = false


func setup(p_art) -> void:
	art = p_art
	custom_minimum_size = Vector2(192, 160)
	size = Vector2(192, 160)
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_gui)
	texture_filter = TEXTURE_FILTER_NEAREST
	clip_contents = false
	clip_children = CanvasItem.CLIP_CHILDREN_DISABLED
	z_index = 15
	top_level = true
	visible = false
	_outline = ShaderMaterial.new()
	_outline.shader = OUTLINE_SHADER
	_sprite = TextureRect.new()
	_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sprite.texture_filter = TEXTURE_FILTER_NEAREST
	_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprite.stretch_mode = TextureRect.STRETCH_KEEP
	_sprite.material = _outline
	add_child(_sprite)
	var fx := FxLayer.new()
	fx.name = "Fx"
	fx.host = self
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.z_index = 0
	fx.z_as_relative = true
	fx.set_meta("fx", true)
	fx.clip_contents = true
	_fx = fx
	add_child(_fx)
	set_process(true)


func show_monster(id: String, p_tier: int = 1, look_id: String = "") -> void:
	## A new monster lands while the last one's defeat poof (or escape fade) is still
	## winding down: that fade and its delayed hide belong to the old monster. Cut them
	## off, or they fade / hide the new one and its callout until a Move + Undo.
	_stage_gen += 1
	for tw in _stage_fades:
		if tw != null and tw.is_valid():
			tw.kill()
	_stage_fades.clear()
	if _defeat_fx_running:
		_defeat_fx_running = false
		_hit_stop_hold = false
		defeat_fx_done.emit()
	modulate.a = 1.0
	card_id = id
	_look_id = look_id if look_id != "" else id
	_as_shadow = id == "shadow_puppet"
	_tier = p_tier
	_held_tex = null
	_load_idle()
	_run = art.monster_run(_look_id) if art else []
	_mode = "idle"
	_fi = 0.0
	_shown_fi = -1
	_shown_bob = -1
	_placed_sig = ""
	_flash = 0.0
	_blood.clear()
	_bursts.clear()
	_lunge_x = 0.0
	_watch_tex = null
	_watch_t = 0.0
	_rage = false
	_rage_cd = 0.0
	_rage_rim_t = 0.0
	_fled = false
	_squash = Vector2.ONE
	_shadow_bloom = 0.0
	_afterimages.clear()
	_idle_body_hidden = false
	modulate = Color.WHITE
	visible = true
	if _sprite != null:
		_sprite.visible = true
	pivot_offset = size * 0.5
	_recompute_strip_fit()
	_place_sprite()
	_play_entrance_by_rarity()


## Idle strip for the monster on show: the held-item pose while it holds something
## (when that art exists), else the usual portrait strip.
func _load_idle() -> void:
	_idle = []
	_idle_origin = Vector2.INF
	if art == null:
		return
	if _held_tex != null and art.has_method("monster_portrait_origin"):
		## Own copy: `hide_stage` empties `_idle`, and this strip must survive that.
		_idle = (art.monster_portrait_frames(_look_id, true) as Array).duplicate()
		if not _idle.is_empty():
			_idle_origin = art.monster_portrait_origin(_look_id, true)
	elif art.has_method("monster_portrait_frames"):
		_idle = art.monster_portrait_frames(_look_id)
	if _idle.is_empty() and art.has_method("monster_facing_idle"):
		_idle = art.monster_facing_idle(_look_id)
	if _idle.is_empty():
		_idle = art.monster_idle(_look_id)


## Beggar's stolen item (or null). Swaps to the held-item pose and back.
func set_held_item(tex: Texture2D) -> void:
	if tex == _held_tex:
		return
	var pose_changed: bool = (tex != null) != (_held_tex != null)
	_held_tex = tex
	if pose_changed:
		_load_idle()
		_shown_fi = -1
		_placed_sig = ""
		_recompute_strip_fit()
	_place_sprite()
	queue_redraw()
	if _fx:
		_fx.queue_redraw()


func held_item() -> Texture2D:
	return _held_tex


## Where the held item is drawn, in this control's space. Empty when nothing is
## held or the idle strip cannot be mapped back to the 48x48 canvas.
func held_item_rect() -> Rect2:
	if _held_tex == null or _sprite == null or _crop == null or _idle.is_empty():
		return Rect2()
	if _mode != "idle" or not _idle_origin.is_finite():
		return Rect2()
	var region: Rect2 = _crop.region
	if region.size.x < 1.0 or region.size.y < 1.0:
		return Rect2()
	var k: float = _sprite.size.x / region.size.x
	var at: Vector2 = BEGGAR_HOLD.anchor_px(int(_fi) % _idle.size()) - _idle_origin - region.position
	if _sprite.flip_h:
		at.x = region.size.x - at.x
	var side: float = BEGGAR_HOLD.HELD_PX * k
	return Rect2(_sprite.position + at * k - Vector2(side, side) * 0.5, Vector2(side, side))


## PR-A #14: Minion drop+squash; Elite overshoot + dust; Boss rise+shake+shadow.
## Uses _lunge_x / scale / modulate so layout-owned `position` stays put.
func _play_entrance_by_rarity() -> void:
	if JUICE.reduce_motion_on(self):
		return
	pivot_offset = size * 0.5
	var rarity: int = clampi(_tier, 1, 3)
	if rarity <= 1:
		# Minion: drop 16px on the sprite + squash land (layout position untouched).
		_squash = Vector2(0.92, 1.08)
		var tw := create_tween()
		tw.tween_method(func(v: float) -> void:
			_squash = Vector2(
				lerpf(0.92, 1.12, clampf((v + 16.0) / 16.0, 0.0, 1.0)),
				lerpf(1.08, 0.88, clampf((v + 16.0) / 16.0, 0.0, 1.0))
			)
			if _sprite != null and _sprite.texture != null:
				var rest_y: float = size.y - 6.0 - _sprite.size.y
				_sprite.position.y = rest_y + v
			queue_redraw()
		, -16.0, 0.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(self, "_squash", Vector2.ONE, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	if rarity == 2:
		# Elite: 1.06 overshoot + card_land dust.
		scale = Vector2(0.88, 0.88)
		var tw2 := create_tween()
		tw2.tween_property(self, "scale", Vector2(1.06, 1.06), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw2.tween_property(self, "scale", Vector2.ONE, 0.10)
		var host: Node = get_tree().current_scene if get_tree() != null else self
		JUICE.spawn_dust_puff(host, art, body_center_global() + Vector2(0, 40), "card_land")
		return
	# Boss: 0.35s rise (via modulate + squash), 6px shake via _lunge_x, shadow bloom.
	modulate.a = 0.0
	_shadow_bloom = 0.0
	_squash = Vector2(0.95, 1.08)
	var tw3 := create_tween()
	tw3.tween_property(self, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw3.parallel().tween_property(self, "_squash", Vector2.ONE, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw3.parallel().tween_property(self, "_shadow_bloom", 1.0, 0.35)
	tw3.tween_callback(func() -> void:
		if JUICE.reduce_motion_on(self):
			return
		var sh := create_tween()
		sh.tween_property(self, "_lunge_x", 6.0, 0.03)
		sh.tween_property(self, "_lunge_x", -5.0, 0.03)
		sh.tween_property(self, "_lunge_x", 3.0, 0.03)
		sh.tween_property(self, "_lunge_x", 0.0, 0.04)
	)


func _recompute_strip_fit() -> void:
	_strip_region = Rect2()
	_strip_scale = 1.0
	_strip_fit_size = size
	if _idle.is_empty():
		return
	var union := Rect2()
	var have := false
	for t in _idle:
		if t == null:
			continue
		var used: Rect2 = _opaque_rect(t)
		if used.size.x < 1.0 or used.size.y < 1.0:
			continue
		union = used if not have else union.merge(used)
		have = true
	if not have:
		return
	_strip_region = union
	var uw: float = maxf(1.0, union.size.x)
	var uh: float = maxf(1.0, union.size.y)
	var fit_w: float = maxf(1.0, size.x - 8.0)
	var fit_h: float = maxf(1.0, size.y - 12.0)
	var scale_n: float = minf(fit_h / uh, fit_w / uw)
	scale_n = floor(scale_n / 0.25) * 0.25
	_strip_scale = clampf(scale_n, 0.25, 4.0)


func _on_gui(event: InputEvent) -> void:
	if card_id == "":
		return
	if not OS.has_feature("editor") and not PLAYTEST_FLAG.on():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		edit_wanted.emit(card_id)
		accept_event()


func set_log_glow(on: bool) -> void:
	log_glow = on
	queue_redraw()


func mouth_global() -> Vector2:
	var r: Rect2 = get_global_rect()
	var flipped := _sprite != null and _sprite.flip_h
	var mouth_x: float = 0.48 if flipped else 0.52
	return r.position + Vector2(r.size.x * mouth_x, r.size.y * 0.50)


func hide_stage() -> void:
	visible = false
	card_id = ""
	_idle_body_hidden = false
	if _sprite:
		_sprite.texture = null
		_sprite.visible = true
	_idle.clear()
	_run.clear()
	_watch_tex = null
	_watch_t = 0.0
	_shown_fi = -1
	_shown_bob = -1
	_placed_sig = ""
	_strip_region = Rect2()
	_strip_scale = 1.0
	_strip_fit_size = Vector2.ZERO


## Hide/show the idle portrait while an action strip plays in its place.
## Does not hide the stage Control (callouts / plinth layout stay).
func set_idle_body_hidden(hidden: bool) -> void:
	_idle_body_hidden = hidden
	if _sprite != null and is_instance_valid(_sprite):
		_sprite.visible = not hidden
	queue_redraw()
	if _fx != null and is_instance_valid(_fx):
		_fx.queue_redraw()


func is_idle_body_hidden() -> bool:
	return _idle_body_hidden


## Scale an action strip (native_px square) so it matches the idle body's drawn height.
## Call before set_idle_body_hidden(true) so size.y is still the live idle plate.
func idle_body_draw_scale(native_px: float = 48.0) -> float:
	if native_px <= 0.01:
		return 4.0
	if _sprite != null and is_instance_valid(_sprite) and _sprite.size.y > 0.5:
		return _sprite.size.y / native_px
	if _strip_scale > 0.01:
		return _strip_scale
	return 4.0


func idle_body_flip_h() -> bool:
	return _sprite != null and is_instance_valid(_sprite) and _sprite.flip_h


func take_hit(heavy: bool = false) -> void:
	# PR-A #15: 2-frame local hit-stop (hold _flash=1), hit_flash, knockback, squash.
	_flash = 1.0
	_hit_stop_hold = true
	_spawn_hit_fx(heavy)
	pivot_offset = size * 0.5
	_run_take_hit_motion(heavy)


## Rubber Vest: brief elastic rebound on the faced foe (attack bounced back at them).
## Fire-and-forget; safe under reduce-motion / headless (no awaits).
func play_bounce_deflect() -> void:
	if not is_instance_valid(self) or not visible:
		return
	pivot_offset = size * 0.5
	_flash = 0.85
	if JUICE.reduce_motion_on(self):
		var fade := create_tween()
		fade.tween_property(self, "_flash", 0.0, 0.12)
		return
	var tw := create_tween()
	## Compress toward the player, then spring back (self-hit tease).
	tw.tween_property(self, "_lunge_x", -14.0 * lunge_dir, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "_squash", Vector2(1.22, 0.78), 0.06)
	tw.parallel().tween_property(self, "_flash", 0.0, 0.18)
	tw.tween_property(self, "_lunge_x", 10.0 * lunge_dir, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "_squash", Vector2(0.88, 1.16), 0.09)
	tw.tween_property(self, "_lunge_x", 0.0, 0.12).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "_squash", Vector2.ONE, 0.12)


func _run_take_hit_motion(heavy: bool) -> void:
	# Fire-and-forget async so callers keep the old sync contract.
	_take_hit_async(heavy)


func _take_hit_async(heavy: bool) -> void:
	var mul: float = 1.6 if heavy else 1.0
	await JUICE.local_hit_stop(self, func(v: float) -> void: _flash = v, 2)
	_hit_stop_hold = false
	if not is_instance_valid(self):
		return
	var knock: float = -10.0 * mul * lunge_dir
	var tw := create_tween()
	tw.tween_property(self, "_lunge_x", knock, 0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "_squash", Vector2(1.08 * mul, 0.92 / maxf(mul * 0.5, 0.5)), 0.05)
	tw.parallel().tween_property(self, "rotation", 0.08 * mul, 0.04)
	tw.tween_property(self, "_lunge_x", 0.0, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "_squash", Vector2.ONE, 0.14)
	tw.parallel().tween_property(self, "rotation", 0.0, 0.12)


func _spawn_hit_fx(heavy: bool) -> void:
	var host: Node = get_tree().current_scene if get_tree() != null else self
	if host == null:
		host = self
	var center: Vector2 = body_center_global()
	var jitter := Vector2(randf_range(-12.0, 12.0), randf_range(-8.0, 8.0))
	var hit_stem: String = "hit_flash"
	var hit_fps: float = 14.0 if heavy else 16.0
	var hit_frames: Array = JUICE.fx_frames(art, hit_stem)
	if hit_frames.is_empty():
		hit_stem = "hit_heavy" if heavy else "hit_light"
		hit_frames = JUICE.fx_frames(art, hit_stem)
	var blood_frames: Array = JUICE.fx_frames(art, "blood_splat")
	if not hit_frames.is_empty():
		FX_ONESHOT.play(host, hit_frames, center + jitter, 4.0, hit_fps, false, 42)
	else:
		_burst("star", Color("f0e6d8"), 1.0)
		_burst("spark", Color("e07a7a"), 0.85)
	if not blood_frames.is_empty():
		var bj := Vector2(randf_range(-12.0, 12.0), randf_range(-8.0, 8.0))
		FX_ONESHOT.play(host, blood_frames, center + bj, 4.0, 14.0, false, 41)
	else:
		_splatter(Color("8a1818"))


func _await_bound_tween(tw: Tween) -> void:
	await AwaitUtil.bound_tween(self, tw)


func lunge(fast: bool = false, dur_scale: float = 1.0) -> void:
	if OS.has_feature("editor"):
		print("[resolve] stage.lunge id=", card_id, " frames=", _idle.size(), "/", _run.size())
	FX_BUDGET.begin_heavy()
	busy = true
	_mode = "run"
	# PR-A #16: wind-up lean → BACK lunge 30px + rot → recoil; faint afterimages.
	var scale_m: float = maxf(0.125, dur_scale) if dur_scale > 0.0 else 1.0
	var wind: float = maxf(0.025, (0.04 if fast else 0.06) * scale_m)
	var go: float = maxf(0.025, (0.05 if fast else 0.10) * scale_m)
	var back: float = maxf(0.025, (0.10 if fast else 0.18) * scale_m)
	_afterimages.clear()
	var tw := create_tween()
	tw.tween_property(self, "_lunge_x", -8.0 * lunge_dir, wind).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "rotation", -0.04 * lunge_dir, wind)
	tw.tween_property(self, "_lunge_x", 30.0 * lunge_dir, go).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "rotation", 0.04 * lunge_dir, go)
	tw.tween_callback(func() -> void:
		if JUICE.reduce_motion_on(self):
			return
		_afterimages = [
			{"x": _lunge_x * 0.55, "a": 0.28},
			{"x": _lunge_x * 0.30, "a": 0.16},
		]
	)
	tw.tween_property(self, "_lunge_x", 0.0, back).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(self, "rotation", 0.0, back)
	await _await_bound_tween(tw)
	_afterimages.clear()
	_mode = "idle"
	busy = false
	FX_BUDGET.end_heavy()


func play_hypnotize(watch: Texture2D) -> void:
	_watch_tex = watch
	_watch_t = 1.0
	_burst("magic", Color("e8c36a"), 1.15)
	_burst("twirl", Color("c4a574"), 1.0)
	pivot_offset = size * 0.5
	# PR-A #22: spiral overlay ease-in (skip motion if reduce_motion).
	if JUICE.reduce_motion_on(self):
		if get_tree():
			await get_tree().create_timer(0.18).timeout
		return
	var tw := create_tween()
	tw.tween_property(self, "rotation", 0.12, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "rotation", -0.10, 0.12)
	tw.tween_property(self, "rotation", 0.0, 0.12)
	await _await_bound_tween(tw)
	if get_tree():
		await get_tree().create_timer(0.18).timeout


func set_rage_fire(on: bool) -> void:
	_rage = on
	_rage_rim_t = 0.0
	if on:
		modulate = Color(1.15, 0.85, 0.7)
		if not JUICE.reduce_motion_on(self):
			# PR-A #22: scale 1.06 snap on enable.
			pivot_offset = size * 0.5
			var tw := create_tween()
			tw.tween_property(self, "scale", Vector2(1.06, 1.06), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(self, "scale", Vector2.ONE, 0.12)
	elif not _fled:
		modulate = Color.WHITE


func set_fled_mark(on: bool) -> void:
	_fled = on
	if on:
		modulate = Color(0.72, 0.70, 0.66)
	elif not _rage:
		modulate = Color.WHITE


func play_rage_up() -> void:
	_burst("flame", Color("ff7a28"), 1.35)
	_burst("fire", Color("ffc04a"), 1.1)
	_burst("spark", Color("ffe08a"), 0.95)
	_flash = 0.9
	set_rage_fire(true)


func play_rage_down() -> void:
	_burst("smoke", Color("9aa0a8"), 1.2)
	_burst("twirl", Color("6a7280"), 0.9)
	_flash = 0.35
	set_rage_fire(false)


func play_transform() -> void:
	_burst("twirl", Color("c77dff"), 1.25)
	_burst("magic", Color("8ec8f0"), 1.05)
	_burst("spark", Color("ffe08a"), 0.95)
	_flash = 0.7
	# PR-A #22: white-silhouette crossfade 0.25s with squash.
	if JUICE.reduce_motion_on(self):
		return
	pivot_offset = size * 0.5
	var was: Color = modulate
	var tw := create_tween()
	tw.tween_property(self, "modulate", Color(1.8, 1.8, 1.9, 1.0), 0.08)
	tw.parallel().tween_property(self, "_squash", Vector2(1.15, 0.85), 0.12)
	tw.tween_property(self, "modulate", was, 0.17)
	tw.parallel().tween_property(self, "_squash", Vector2.ONE, 0.13)


func play_block() -> void:
	_flash = 0.85
	var host: Node = get_tree().current_scene if get_tree() != null else self
	if host == null:
		host = self
	var clang: Array = JUICE.fx_frames(art, "block_clang")
	if not clang.is_empty():
		FX_ONESHOT.play(host, clang, body_center_global(), 4.0, 16.0, false, 42)
	else:
		_burst("twirl", Color("5aa8e8"), 1.15)
		_burst("magic", Color("8ec8f0"), 1.0)
		_burst("star", Color("d8eefc"), 0.9)
	# PR-A #18: 6px recoil toward attacker + ice-blue ring particles.
	if not JUICE.reduce_motion_on(self):
		var recoil: float = -6.0 * lunge_dir
		var tw := create_tween()
		tw.tween_property(self, "_lunge_x", recoil, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "_lunge_x", 0.0, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		JUICE.spawn_ice_ring(host, body_center_global(), 8)


var _defeat_fx_running := false
## Bumped every time a monster is shown. Delayed fades and hides check it, so they only
## ever touch the monster they were started for.
var _stage_gen: int = 0
var _stage_fades: Array[Tween] = []


func _stage_fade(to_a: float, dur: float) -> Tween:
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", to_a, dur)
	_stage_fades.append(tw)
	return tw
var _defeat_fx_faded := false
var _defeat_fx_wisp_spawned := false
var _defeat_fx_wisp: Array = []
var _defeat_fx_center: Vector2 = Vector2.ZERO

## Defeat poof + rising soul wisp; starts the body fade at poof f2.
## Stays a normal function so Godot 4.7 can start it beside slay without `await`.
## PR-A #17: local hit-stop + white silhouette → squash-pop → poof; Boss extras.
func play_defeat_fx() -> void:
	if _defeat_fx_running:
		return
	_defeat_fx_running = true
	_defeat_fx_faded = false
	_defeat_fx_wisp_spawned = false
	_start_defeat_fx_async()


func _start_defeat_fx_async() -> void:
	var host: Node = get_tree().current_scene if get_tree() != null else self
	if host == null:
		host = self
	var is_boss: bool = _tier >= 3
	# Local hit-stop + 1-frame white silhouette (never Engine.time_scale).
	_flash = 1.0
	_hit_stop_hold = true
	modulate = Color(1.9, 1.9, 2.0, 1.0)
	await JUICE.local_hit_stop(self, func(v: float) -> void: _flash = v, 2)
	_hit_stop_hold = false
	if not is_instance_valid(self) or not _defeat_fx_running:
		return
	pivot_offset = size * 0.5
	_squash = Vector2(1.2, 0.75)
	var pop := create_tween()
	pop.tween_property(self, "_squash", Vector2(0.7, 1.25), 0.08)
	pop.tween_property(self, "_squash", Vector2(1.1, 0.9), 0.06)
	if is_boss and not JUICE.reduce_motion_on(self):
		pop.parallel().tween_property(self, "_lunge_x", 8.0, 0.04)
		pop.tween_property(self, "_lunge_x", -7.0, 0.04)
		pop.tween_property(self, "_lunge_x", 0.0, 0.05)
	await AwaitUtil.bound_tween(self, pop)
	if not is_instance_valid(self) or not _defeat_fx_running:
		return
	var poof: Array = []
	_defeat_fx_wisp = []
	poof = JUICE.fx_frames(art, "defeat_poof")
	_defeat_fx_wisp = JUICE.fx_frames(art, "soul_wisp")
	_defeat_fx_center = body_center_global()
	var tree := get_tree()
	if tree != null:
		tree.create_timer(1.8, true).timeout.connect(_hide_then_finish.bind(_stage_gen))
	if poof.is_empty():
		_vanish_then_finish()
		return
	var poof_scale: float = 8.0 if is_boss else 4.0
	var spr: AnimatedSprite2D = FX_ONESHOT.play(host, poof, _defeat_fx_center, poof_scale, 14.0, false, 44)
	if spr == null:
		_vanish_then_finish()
		return
	if is_boss:
		spr.modulate = Color(1.15, 0.95, 0.55, 1.0) # gold wisp tint (internal rarity only)
	_connect_defeat_poof(spr)


func wait_defeat_fx() -> void:
	if _defeat_fx_running:
		await defeat_fx_done


func _finish_defeat_fx() -> void:
	if not _defeat_fx_running:
		return
	_defeat_fx_running = false
	defeat_fx_done.emit()


func _vanish_then_finish() -> void:
	var tw := _stage_fade(0.0, 0.2)
	tw.finished.connect(_hide_then_finish.bind(_stage_gen), CONNECT_ONE_SHOT)


func _hide_then_finish(gen: int = -1) -> void:
	if gen >= 0 and gen != _stage_gen:
		return
	hide_stage()
	modulate.a = 1.0
	_finish_defeat_fx()


func _connect_defeat_poof(spr: AnimatedSprite2D) -> void:
	_disconnect_defeat_poof(spr)
	spr.frame_changed.connect(_on_defeat_poof_frame_from.bind(spr))
	spr.animation_finished.connect(_on_defeat_poof_finished, CONNECT_ONE_SHOT)


func _disconnect_defeat_poof(spr: AnimatedSprite2D) -> void:
	if spr == null or not is_instance_valid(spr):
		return
	for c in spr.frame_changed.get_connections():
		var cb: Callable = c.callable
		if cb.get_object() == self:
			spr.frame_changed.disconnect(cb)
	for c in spr.animation_finished.get_connections():
		var cb: Callable = c.callable
		if cb.get_object() == self:
			spr.animation_finished.disconnect(cb)


func _on_defeat_poof_frame_from(spr: AnimatedSprite2D) -> void:
	if not is_instance_valid(spr):
		return
	var fi: int = spr.frame
	if fi >= 2 and not _defeat_fx_faded and _defeat_fx_running:
		_defeat_fx_faded = true
		_stage_fade(0.0, 0.2)
	if fi >= 3 and not _defeat_fx_wisp_spawned and not _defeat_fx_wisp.is_empty():
		_defeat_fx_wisp_spawned = true
		var host: Node = get_tree().current_scene if get_tree() != null else self
		var wspr: AnimatedSprite2D = FX_ONESHOT.play(host, _defeat_fx_wisp, _defeat_fx_center, 3.0, 12.0, false, 45)
		if wspr != null:
			var wtw := wspr.create_tween()
			wtw.tween_property(wspr, "global_position:y", _defeat_fx_center.y - 70.0, 0.5)
			wtw.parallel().tween_property(wspr, "modulate:a", 0.0, 0.5)


func _on_defeat_poof_finished() -> void:
	## The poof outlived its monster (a new one was shown): leave the new one alone.
	if not _defeat_fx_running:
		return
	if not _defeat_fx_faded:
		_vanish_then_finish()
		return
	if modulate.a > 0.01:
		var tw2 := _stage_fade(0.0, 0.12)
		tw2.finished.connect(_hide_then_finish.bind(_stage_gen), CONNECT_ONE_SHOT)
	else:
		_hide_then_finish()


func play_bleed() -> void:
	# PR-A #19: three staggered drip drops; purple tint pulse; damage nudge.
	_flash = 0.95
	_splatter(Color("5c1a6a"))
	_burst("magic", Color("9b4dca"), 1.25)
	_burst("spark", Color("c77dff"), 1.0)
	_burst("twirl", Color("4a1870"), 0.85)
	_bleed_async()


func _bleed_async() -> void:
	var was: Color = modulate
	var tw := create_tween()
	tw.tween_property(self, "modulate", Color(0.72, 0.35, 0.85, 1.0), 0.08)
	tw.tween_property(self, "modulate", was if not _rage else Color(1.15, 0.85, 0.7), 0.12)
	# Damage number nudge via brief upward _lunge-free squash (layout position untouched).
	tw.parallel().tween_property(self, "_squash", Vector2(1.0, 1.06), 0.08)
	tw.tween_property(self, "_squash", Vector2.ONE, 0.10)
	for i in 3:
		_blood.append({
			"p": Vector2(size.x * 0.5 + randf_range(-18.0, 18.0), 10.0 + float(i) * 6.0),
			"r": randf_range(3.5, 7.0),
			"s": Vector2(randf_range(0.4, 0.7), randf_range(1.4, 2.2)),
			"rot": randf_range(-0.15, 0.15),
			"col": Color("7b2d9b") if randf() > 0.4 else Color("3a1048"),
			"t": -0.12 * float(i),
			"life": randf_range(0.32, 0.48),
		})
		if get_tree():
			await get_tree().create_timer(0.12).timeout
			if not is_instance_valid(self):
				return


func vanish() -> void:
	var gen: int = _stage_gen
	var tw := _stage_fade(0.0, 0.2)
	await _await_bound_tween(tw)
	if gen != _stage_gen:
		return
	hide_stage()
	modulate.a = 1.0


func _process(delta: float) -> void:
	if not visible:
		return
	var hold_idle: bool = FX_BUDGET.hold_low_priority_idles() and _mode == "idle"
	if _mode == "idle":
		var synced := -1
		if frame_source.is_valid():
			var got: Variant = frame_source.call()
			if typeof(got) == TYPE_INT:
				synced = int(got)
		if synced >= 0:
			_fi = float(synced)
		elif not hold_idle:
			_fi += delta / DUNGEON_ART.IDLE_FRAME_SEC
			_bob += delta
	elif not hold_idle:
		if _mode == "run":
			_fi += delta * 10.0
		_bob += delta
	if _flash > 0.0 and not _hit_stop_hold:
		_flash = maxf(0.0, _flash - delta * 4.2)
	if _watch_t > 0.0:
		_watch_t = maxf(0.0, _watch_t - delta * 0.85)
	if _rage and not JUICE.reduce_motion_on(self):
		# PR-A #22: red rim pulse 0.8s loop.
		_rage_rim_t += delta
		_decor_pending = true
	var keep: Array = []
	for b in _blood:
		b["t"] = float(b["t"]) + delta
		if float(b["t"]) < float(b["life"]):
			keep.append(b)
	_blood = keep
	var keep2: Array = []
	for u in _bursts:
		u["t"] = float(u["t"]) + delta
		if float(u["t"]) < float(u["life"]):
			keep2.append(u)
	_bursts = keep2
	if _rage and not hold_idle:
		_rage_cd -= delta
		if _rage_cd <= 0.0:
			_rage_cd = 0.18
			_burst("flame", Color("ff6a20"), 0.85)
			_burst("spark", Color("ffd070"), 0.55)
	if _portrait_dirty():
		_decor_pending = true
	if not _decor_pending:
		return
	# Idle bob / frame paints share the decorative FPS cap. Hit flash, watch,
	# and lunge stay immediate so attack reads don't hitch late. Residual
	# blood/bursts throttle under heavy (see `_decor_is_immediate`).
	if _decor_is_immediate():
		_decor_wait = 0.0
	else:
		var step: float = FX_BUDGET.decor_step()
		if step > 0.0:
			_decor_wait -= delta
			if _decor_wait > 0.0:
				return
			_decor_wait = step
	_decor_pending = false
	_place_sprite()
	queue_redraw()
	FRAME_METRICS.note_stage()
	if _fx:
		_fx.queue_redraw()


func _decor_is_immediate() -> bool:
	if _mode != "idle":
		return true
	# Hit flash, watch tell, and lunge always paint now — attack read.
	if _flash > 0.0 or _watch_t > 0.0:
		return true
	if _lunge_x != 0.0:
		return true
	# Residual blood / burst splatters during heavy (slash banner overlap)
	# share the decorative FPS cap instead of fighting the attack frame.
	if FX_BUDGET.hold_low_priority_idles():
		return false
	if not _blood.is_empty() or not _bursts.is_empty():
		return true
	return false


func _portrait_dirty() -> bool:
	var frames: Array = _run if _mode == "run" and not _run.is_empty() else _idle
	var fi: int = 0
	if not frames.is_empty():
		fi = int(_fi) % frames.size()
	if fi != _shown_fi:
		_shown_fi = fi
		return true
	if _flash > 0.0 or _watch_t > 0.0 or not _blood.is_empty() or not _bursts.is_empty():
		return true
	if _lunge_x != 0.0:
		return true
	if size != _strip_fit_size:
		return true
	return false


func _splatter(col: Color) -> void:
	for _i in 9:
		_blood.append({
			"p": size * 0.5 + Vector2(randf_range(-48.0, 48.0), randf_range(-28.0, 52.0)),
			"r": randf_range(6.0, 18.0),
			"s": Vector2(randf_range(0.7, 1.6), randf_range(0.5, 1.2)),
			"rot": randf_range(0.0, TAU),
			"col": col,
			"t": 0.0,
			# Shorter hold so hit feedback does not linger past the HP tell (feel C).
			"life": randf_range(0.22, 0.42),
		})


func _burst(kind: String, col: Color, sc: float) -> void:
	_bursts.append({
		"kind": kind,
		"col": col,
		"t": 0.0,
		"life": 0.28,
		"sc": sc,
		"p": size * 0.5 + Vector2(randf_range(-12.0, 12.0), randf_range(-8.0, 8.0)),
	})


func _opaque_rect(tex: Texture2D) -> Rect2:
	var path: String = str(tex.resource_path)
	if path == "":
		path = str(tex.get_instance_id())
	var key: String = "%s:%s" % [path, tex.get_size()]
	if _opaque.has(key):
		return _opaque[key]
	var region := Rect2(Vector2.ZERO, tex.get_size())
	## SPI-4 PR4: web Sample/GL path — `get_image()` is a CPU decode hitch per strip.
	## Full-frame rect is framing-only; desktop keeps the tight crop.
	if not OS.has_feature("web"):
		var img: Image = tex.get_image()
		if img != null:
			var used: Rect2 = img.get_used_rect()
			if used.size.x >= 1.0 and used.size.y >= 1.0:
				region = used
	_opaque[key] = region
	return region


func _tier_col() -> Color:
	return RANK_COLORS.metal(_tier)


func _place_sprite() -> void:
	if _sprite == null:
		return
	var frames: Array = _run if _mode == "run" and not _run.is_empty() else _idle
	if frames.is_empty():
		_sprite.texture = null
		_sprite.material = null
		_placed_sig = ""
		return
	if size != _strip_fit_size or _strip_region.size.x < 1.0:
		_recompute_strip_fit()
	var tex: Texture2D = frames[int(_fi) % frames.size()]
	if tex == null or not is_instance_valid(tex):
		_sprite.texture = null
		_sprite.material = null
		return
	# Strip-level framing: one region + scale for every idle frame (and lunge
	# frames from the same strip). Matches the wheel's fixed canvas / foot line.
	var used: Rect2 = _strip_region
	var same_strip := false
	for t in _idle:
		if t == tex:
			same_strip = true
			break
	if not same_strip and _mode == "run":
		# Different strip (facing run vs seat idle): keep scale, crop this frame.
		used = _opaque_rect(tex)
	var uw: float = maxf(1.0, used.size.x)
	var uh: float = maxf(1.0, used.size.y)
	var scale_n: float = _strip_scale
	if scale_n < 0.25:
		var fit_w: float = maxf(1.0, size.x - 8.0)
		var fit_h: float = maxf(1.0, size.y - 12.0)
		scale_n = minf(fit_h / uh, fit_w / uw)
		scale_n = floor(scale_n / 0.25) * 0.25
		scale_n = clampf(scale_n, 0.25, 4.0)
	var dw: float = uw * scale_n
	var dh: float = uh * scale_n
	if _crop == null:
		_crop = AtlasTexture.new()
	_crop.atlas = tex
	var atlas_r: Rect2 = used
	var tw: float = float(tex.get_width())
	var th: float = float(tex.get_height())
	atlas_r = atlas_r.intersection(Rect2(0, 0, tw, th))
	if atlas_r.size.x < 1.0 or atlas_r.size.y < 1.0:
		atlas_r = Rect2(0, 0, tw, th)
	_crop.region = atlas_r
	_sprite.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_sprite.texture = _crop
	_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprite.stretch_mode = TextureRect.STRETCH_SCALE
	_sprite.size = Vector2(dw, dh)
	_sprite.pivot_offset = Vector2(dw * 0.5, dh)
	var rest_y: float = size.y - 6.0 - dh
	var y: float = clampf(rest_y, 0.0, maxf(0.0, rest_y))
	_sprite.position = Vector2(size.x * 0.5 - dw * 0.5 + _lunge_x, y)
	_sprite.scale = _squash
	_body_center = Vector2(size.x * 0.5, rest_y + dh * 0.5)
	_plinth_foot = Vector2(size.x * 0.5, rest_y + dh)
	_plinth_w = clampf(dw * 0.55, 56.0, 112.0)
	# Seat parity: callout faces "L" like the wheel (hypno_stage keeps face_want "R").
	if art != null and art.has_method("monster_flip_h"):
		_sprite.flip_h = art.monster_flip_h(_look_id if _look_id != "" else card_id, face_want)
	else:
		_sprite.flip_h = flip_h
	var mod := Color.WHITE
	if _as_shadow:
		mod = Color(0, 0, 0, 1)
	if _flash > 0.45:
		mod = Color(1.6, 1.6, 1.8)
	elif _flash > 0.0:
		mod = Color(1.0, 0.55, 0.5).lerp(Color.WHITE if not _as_shadow else Color(0, 0, 0, 1), 1.0 - _flash)
	_sprite.modulate = mod
	if _outline != null:
		_sprite.material = _outline
		_outline.set_shader_parameter("outline_color", _tier_col())
		_outline.set_shader_parameter("outline_size", 0.0)


func body_center_global() -> Vector2:
	if _plinth_w <= 0.0:
		return global_position + size * 0.5
	return global_position + _body_center


func sprite_height() -> float:
	if _sprite == null:
		return 0.0
	return _sprite.size.y


func foot_local() -> Vector2:
	if _plinth_w <= 0.0:
		return Vector2(size.x * 0.5, size.y)
	return _plinth_foot


func _draw() -> void:
	if _idle_body_hidden:
		return
	if _plinth_w <= 0.0 or _sprite == null:
		return
	var shadow_w: float = _sprite.size.x * (1.0 + _shadow_bloom * 0.55)
	UxStyle.draw_floor_shadow(self, _plinth_foot, shadow_w)
	# Faint afterimages during lunge.
	for img in _afterimages:
		var a: float = float(img.get("a", 0.0))
		if a <= 0.01 or _sprite.texture == null:
			continue
		var c := Color(1, 1, 1, a)
		var r := Rect2(
			Vector2(size.x * 0.5 - _sprite.size.x * 0.5 + float(img.get("x", 0.0)), _sprite.position.y),
			_sprite.size
		)
		draw_texture_rect(_sprite.texture, r, false, c)
	## Wave 1: no red box around a raging Berserker's face any more (the warm tint stays).


func _paint_fx(ci: Control) -> void:
	var held_at: Rect2 = held_item_rect()
	if held_at.size.x >= 1.0:
		var ink := Color(0.06, 0.05, 0.05, _sprite.modulate.a)
		for k in 4:
			ci.draw_texture_rect(_held_tex, Rect2(held_at.position + Vector2.from_angle(float(k) * TAU / 4.0) * 2.0, held_at.size), false, ink)
		ci.draw_texture_rect(_held_tex, held_at, false, _sprite.modulate)
	if _watch_tex != null and _watch_t > 0.0:
		var pulse: float = 0.85 + sin(_bob * 10.0) * 0.08
		var wz := Vector2(48, 48) * pulse
		var wp := Vector2(size.x * 0.5 - wz.x * 0.5 + _lunge_x, size.y * 0.42)
		var wc := Color.WHITE
		wc.a = clampf(_watch_t, 0.35, 1.0)
		ci.draw_texture_rect(_watch_tex, Rect2(wp, wz), false, wc)
	for b in _blood:
		var a: float = 1.0 - float(b["t"]) / float(b["life"])
		var c: Color = b["col"]
		c.a = a
		ci.draw_set_transform(b["p"], float(b["rot"]), b["s"])
		ci.draw_circle(Vector2.ZERO, float(b["r"]), c)
		ci.draw_circle(Vector2(float(b["r"]) * 0.55, -2.0), float(b["r"]) * 0.45, c)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for u in _bursts:
		if art == null:
			continue
		var tex2: Texture2D = art.vfx.get(str(u["kind"]), null)
		if tex2 == null:
			continue
		var k: float = float(u["t"]) / float(u["life"])
		var a2: float = 1.0 - k
		var sc: float = lerpf(0.35, float(u["sc"]) * 1.35, k)
		var c2: Color = u["col"]
		c2.a = a2
		var sz: Vector2 = Vector2(110, 110) * sc
		ci.draw_texture_rect(tex2, Rect2(u["p"] - sz * 0.5, sz), false, c2)


class FxLayer extends Control:
	var host

	func _draw() -> void:
		if host != null:
			host._paint_fx(self)


func _frame() -> void:
	var metal: Color = _tier_col()
	if log_glow:
		metal = Color("fff0c0")
		draw_rect(Rect2(Vector2(0, 0), size), Color(1.0, 0.94, 0.75, 0.22 + 0.18 * absf(sin(_bob * 8.0))), false, 6.0)
	var c: Vector2 = size * 0.5
	var rad: float = minf(size.x, size.y) * 0.48
	UxStyle.draw_squircle(self, c, rad, _tier, Color("1a120e"), metal, 3.4, true)
	if art.tile("wall_mid") != null:
		draw_texture_rect(art.tile("wall_mid"), Rect2(Vector2(0, 0), Vector2(size.x, 18)), false)


func _corner(p: Vector2, sx: float, sy: float) -> void:
	draw_line(p, p + Vector2(18.0 * sx, 0.0), Color("e8c36a"), 3.0, true)
	draw_line(p, p + Vector2(0.0, 18.0 * sy), Color("e8c36a"), 3.0, true)
