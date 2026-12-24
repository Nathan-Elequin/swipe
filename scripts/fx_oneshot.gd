extends RefCounted
## One-shot AnimatedSprite2D FX with a small recycle pool (SPI-4 PR2 / web lag).
## Prefer FxOneShot.play(...) over duplicating setup.
## Looping plays skip the pool (same as the old always-allocate path).
## If the pool is empty, allocates a fresh node (safe fallback).

const ANIM := &"fx"
## Cap idle recycled sprites so a long fight cannot hold unbounded nodes.
const POOL_MAX := 24

static var _pool: Array = [] ## idle AnimatedSprite2D
static var _frames_cache: Dictionary = {} ## key -> SpriteFrames


static func play(
	parent: Node,
	frames: Array,
	global_pos: Vector2,
	draw_scale: float = 4.0,
	fps: float = 14.0,
	loop: bool = false,
	z: int = 40,
	centered: bool = true,
	flip_h: bool = false
) -> AnimatedSprite2D:
	if parent == null or frames.is_empty():
		return null
	var sf: SpriteFrames = _sprite_frames_for(frames, loop, fps)
	if sf == null:
		return null
	## Looping FX (cabin loops, rare projectiles) keep the old allocate path —
	## they never animation_finished, so they must not borrow from the pool.
	var spr: AnimatedSprite2D
	if loop:
		spr = _alloc_fresh(false)
	else:
		spr = _acquire()
	if spr == null:
		spr = _alloc_fresh(true)
	_configure(spr, sf, draw_scale, z, centered, flip_h)
	## Parent first so global_position is in the parent's space. Setting it before
	## add_child treats the position as root-local, which offsets wheel-parented FX.
	if spr.get_parent() != parent:
		if spr.get_parent() != null:
			spr.get_parent().remove_child(spr)
		parent.add_child(spr)
	spr.global_position = global_pos
	spr.visible = true
	spr.modulate = Color(1, 1, 1, 1)
	spr.play(ANIM)
	return spr


static func await_play(
	tree: SceneTree,
	parent: Node,
	frames: Array,
	global_pos: Vector2,
	draw_scale: float = 4.0,
	fps: float = 14.0,
	z: int = 40,
	centered: bool = true,
	flip_h: bool = false
) -> void:
	var spr: AnimatedSprite2D = play(parent, frames, global_pos, draw_scale, fps, false, z, centered, flip_h)
	if spr == null:
		return
	if not is_instance_valid(spr):
		return
	if not spr.is_playing():
		return
	## Never bare-await `animation_finished`: recycle `_release` can strip the
	## signal / stop the sprite before this waiter resumes (nested Wealth Tax →
	## Goblin Riot hung forever with Oligarch still on the hotbar).
	var done := {"v": false}
	spr.animation_finished.connect(func() -> void: done["v"] = true, CONNECT_ONE_SHOT)
	var guard := 0
	var max_frames: int = 180
	while is_instance_valid(spr) and not bool(done["v"]) and guard < max_frames:
		var st: SceneTree = tree
		if st == null and parent != null and is_instance_valid(parent):
			st = parent.get_tree()
		if st == null:
			break
		await st.process_frame
		guard += 1
		## Released / stopped without emitting finished — do not hang.
		if is_instance_valid(spr) and not spr.is_playing() and not bool(done["v"]):
			break


## Manual return (warm-up may stop a play early before animation_finished).
static func release(spr: AnimatedSprite2D) -> void:
	_release(spr)


static func pool_idle_count() -> int:
	_scrub_pool()
	return _pool.size()


static func frames_cache_size() -> int:
	return _frames_cache.size()


## Tests only — frees idle nodes and clears SpriteFrames cache.
static func clear_pool_for_tests() -> void:
	for raw in _pool:
		var dead: AnimatedSprite2D = _as_live_sprite(raw)
		if dead != null:
			dead.free()
	_pool.clear()
	_frames_cache.clear()


static func _acquire() -> AnimatedSprite2D:
	_scrub_pool()
	while not _pool.is_empty():
		var spr: AnimatedSprite2D = _as_live_sprite(_pool.pop_back())
		if spr != null:
			return spr
	## Pool empty — allocate (fallback identical to pre-pool path).
	return _alloc_fresh(true)


static func _alloc_fresh(recycle_on_finish: bool) -> AnimatedSprite2D:
	var spr := AnimatedSprite2D.new()
	spr.name = "FxOneShot"
	if recycle_on_finish:
		## Capture instance id, not the Node — queue_free during play must not
		## trip "Lambda capture at index 0 was freed".
		var sid: int = spr.get_instance_id()
		spr.animation_finished.connect(func() -> void:
			var n := instance_from_id(sid)
			if is_instance_valid(n) and n is AnimatedSprite2D:
				_release(n as AnimatedSprite2D)
		)
	return spr


static func _configure(
	spr: AnimatedSprite2D,
	sf: SpriteFrames,
	draw_scale: float,
	z: int,
	centered: bool,
	flip_h: bool = false
) -> void:
	spr.name = "FxOneShot"
	spr.centered = centered
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.z_index = z
	spr.sprite_frames = sf
	spr.scale = Vector2(draw_scale, draw_scale)
	spr.flip_h = flip_h
	spr.flip_v = false
	spr.rotation = 0.0
	spr.modulate = Color(1, 1, 1, 1)
	spr.visible = true


static func _release(spr: AnimatedSprite2D) -> void:
	if spr == null or not is_instance_valid(spr):
		return
	if spr.is_playing():
		spr.stop()
	spr.visible = false
	spr.sprite_frames = null
	_strip_borrower_signals(spr)
	var parent := spr.get_parent()
	if is_instance_valid(parent):
		parent.remove_child(spr)
	_scrub_pool()
	if _pool.size() >= POOL_MAX:
		spr.queue_free()
		return
	## Avoid double-insert if finish + manual release race.
	if _pool.has(spr):
		return
	_pool.append(spr)


## Drop caller hooks (defeat poof, sledgehammer impact) so a recycled sprite
## does not error with "already connected" on the next play.
static func _strip_borrower_signals(spr: AnimatedSprite2D) -> void:
	if spr == null or not is_instance_valid(spr):
		return
	for c in spr.frame_changed.get_connections():
		spr.frame_changed.disconnect(c.callable)
	for c in spr.animation_finished.get_connections():
		var cb: Callable = c.callable
		# Keep the recycle lambda from _alloc_fresh; drop Node callables.
		var owner: Object = cb.get_object()
		if is_instance_valid(owner) and owner is Node:
			spr.animation_finished.disconnect(cb)


## `x is T` errors if x is a previously freed instance. Validity first.
static func _as_live_sprite(raw: Variant) -> AnimatedSprite2D:
	if raw == null or typeof(raw) != TYPE_OBJECT:
		return null
	if not is_instance_valid(raw):
		return null
	if raw is AnimatedSprite2D:
		return raw as AnimatedSprite2D
	return null


static func _scrub_pool() -> void:
	var kept: Array = []
	for raw in _pool:
		if _as_live_sprite(raw) != null:
			kept.append(raw)
	_pool = kept


static func _sprite_frames_for(frames: Array, loop: bool, fps: float) -> SpriteFrames:
	var key := _frames_key(frames, loop, fps)
	if _frames_cache.has(key):
		var cached: Variant = _frames_cache[key]
		if typeof(cached) == TYPE_OBJECT and is_instance_valid(cached) and cached is SpriteFrames:
			return cached as SpriteFrames
	var sf := SpriteFrames.new()
	sf.add_animation(ANIM)
	sf.set_animation_loop(ANIM, loop)
	sf.set_animation_speed(ANIM, maxf(1.0, fps))
	var added := 0
	for t in frames:
		if t is Texture2D and t != null:
			sf.add_frame(ANIM, t as Texture2D)
			added += 1
	if added < 1:
		return null
	_frames_cache[key] = sf
	return sf


static func _frames_key(frames: Array, loop: bool, fps: float) -> String:
	var parts: PackedStringArray = []
	for t in frames:
		if t is Texture2D and t != null:
			var tex := t as Texture2D
			var path := tex.resource_path
			if path != "":
				parts.append(path)
			else:
				parts.append("id:%s" % str(tex.get_instance_id()))
	return "%s|loop=%s|fps=%s" % ["|".join(parts), str(loop), str(fps)]
