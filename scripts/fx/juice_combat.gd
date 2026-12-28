extends RefCounted
class_name JuiceCombat
## Shared combat juice for Art Director Animation Overhaul PR-A.
## Local hit-stop only — never touches Engine.time_scale.
## New VFX stems fall back to procedural FX when PR-S art is not merged yet.

const AwaitUtil := preload("res://scripts/await_util.gd")
const DUNGEON_ART := preload("res://scripts/dungeon_art.gd")
const FX_ONESHOT := preload("res://scripts/fx_oneshot.gd")

const ICE_BLUE := Color("6ec8e8")
const POISON_GREEN := Color("7ecf6a")
const FIRE_ORANGE := Color("ff7a28")
const STEEL_WHITE := Color("f0e6d8")
const HURT_RED := Color("e07a7a")
const GOLD := Color("e8c36a")


## Free a node by instance id. SceneTree timers and Tweens must not capture the
## Node itself — Godot 4.4 prints "Lambda capture at index 0 was freed" if the
## object is already gone when the callable runs.
static func queue_free_id(id: int) -> void:
	var n := instance_from_id(id)
	if n is Node:
		(n as Node).queue_free()


## Walk ancestors / current scene for settings.reduce_motion.
## Safe on detached nodes (no tree): never touch get_tree() when null.
static func reduce_motion_on(from: Node) -> bool:
	if from == null or not is_instance_valid(from):
		return false
	var n: Node = from
	var guard := 0
	while n != null and is_instance_valid(n) and guard < 24:
		guard += 1
		if "reduce_motion" in n and _truthy(n.get("reduce_motion")):
			return true
		if "_reduce_motion" in n and _truthy(n.get("_reduce_motion")):
			return true
		var settings: Variant = n.get("settings_ui") if "settings_ui" in n else null
		if settings != null and typeof(settings) == TYPE_OBJECT and "reduce_motion" in settings:
			if _truthy(settings.get("reduce_motion")):
				return true
		## Review reel / cabin: home_cabin.reduce_motion is not always an ancestor.
		var cabin: Variant = n.get("home_cabin") if "home_cabin" in n else null
		if cabin != null and typeof(cabin) == TYPE_OBJECT and "reduce_motion" in cabin:
			if _truthy(cabin.get("reduce_motion")):
				return true
		n = n.get_parent()
	## Godot 4.7.2 logs ERROR if get_tree() is called while detached — gate first.
	if not from.is_inside_tree():
		return false
	var tree := from.get_tree()
	if tree == null:
		return false
	var scene: Node = tree.current_scene
	if scene != null and scene != from:
		if "reduce_motion" in scene and _truthy(scene.get("reduce_motion")):
			return true
		var su: Variant = scene.get("settings_ui") if "settings_ui" in scene else null
		if su != null and typeof(su) == TYPE_OBJECT and "reduce_motion" in su:
			return _truthy(su.get("reduce_motion"))
		var cab: Variant = scene.get("home_cabin") if "home_cabin" in scene else null
		if cab != null and typeof(cab) == TYPE_OBJECT and "reduce_motion" in cab:
			return _truthy(cab.get("reduce_motion"))
	return false


static func _truthy(v: Variant) -> bool:
	## Avoid `bool(...)` as a constructor — Godot 4.7.2 SCRIPT ERRORs on some Variant shapes.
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


## Hold a float flash property at 1 for `frames` process frames (local hit-stop).
static func local_hit_stop(host: Node, set_flash: Callable, frames: int = 2) -> void:
	if host == null or not is_instance_valid(host):
		return
	if set_flash.is_valid():
		set_flash.call(1.0)
	var tree := host.get_tree()
	if tree == null:
		return
	for _i in maxi(1, frames):
		if not is_instance_valid(host):
			return
		await tree.process_frame
		if set_flash.is_valid():
			set_flash.call(1.0)


## Resolve fx frames for a stem; empty when missing (caller uses procedural fallback).
static func fx_frames(art, stem: String) -> Array:
	var id: String = str(stem).strip_edges()
	if id == "":
		return []
	var frames: Array = []
	if art != null and art.has_method("fx_frames"):
		frames = art.fx_frames(id)
	if frames.is_empty():
		frames = DUNGEON_ART.new().fx_frames(id)
	return frames


## Active Block-ring VFX instance ids (block_forge / block_clang / JuiceIceRing).
## Cleared on Spin / Undo / Block→0 so a killed tween cannot leave a frozen ring.
static var _block_ring_ids: Array = []


## Play stem via FxOneShot, or call procedural fallback when frames are empty.
static func play_fx_or_fallback(
	parent: Node,
	art,
	stem: String,
	at: Vector2,
	fallback: Callable,
	draw_scale: float = 4.0,
	fps: float = 14.0,
	z: int = 42
) -> AnimatedSprite2D:
	var frames: Array = fx_frames(art, stem)
	if frames.is_empty():
		if fallback.is_valid():
			fallback.call()
		return null
	var spr: AnimatedSprite2D = FX_ONESHOT.play(parent, frames, at, draw_scale, fps, false, z)
	if spr != null and (stem == "block_forge" or stem == "block_clang"):
		_track_block_ring(spr, parent, 1.2)
	return spr


## Quadratic bezier (start → control → end) at t in [0,1].
static func bezier2(a: Vector2, b: Vector2, c: Vector2, t: float) -> Vector2:
	var u: float = 1.0 - t
	return u * u * a + 2.0 * u * t * b + t * t * c


## Track a Block-ring node; safety-free if animation_finished / particle finished never fires.
static func _track_block_ring(node: Node, parent: Node, safety_s: float = 0.8) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node is AnimatedSprite2D:
		(node as AnimatedSprite2D).name = "JuiceBlockForge"
	var nid: int = node.get_instance_id()
	_scrub_block_ring_ids()
	if not _block_ring_ids.has(nid):
		_block_ring_ids.append(nid)
	var tree: SceneTree = parent.get_tree() if parent != null and is_instance_valid(parent) else null
	if tree == null and node.is_inside_tree():
		tree = node.get_tree()
	if tree == null:
		return
	tree.create_timer(maxf(0.2, safety_s), true).timeout.connect(func() -> void:
		_release_block_ring_id(nid)
	, CONNECT_ONE_SHOT)


static func _scrub_block_ring_ids() -> void:
	var kept: Array = []
	for raw in _block_ring_ids:
		var n := instance_from_id(int(raw))
		if n is Node and is_instance_valid(n):
			kept.append(int(raw))
	_block_ring_ids = kept


static func _release_block_ring_id(nid: int) -> void:
	var n := instance_from_id(nid)
	_block_ring_ids.erase(nid)
	if n is AnimatedSprite2D and is_instance_valid(n):
		## Prefer pool release so we do not leak / leave a visible last frame.
		FX_ONESHOT.release(n as AnimatedSprite2D)
		return
	queue_free_id(nid)


## Hide/free every active Block ring (forge / clang / ice particles). Call on
## Spin, Undo, fight reset, and whenever Block drops to 0.
static func clear_block_ring_fx(host: Node = null) -> void:
	_scrub_block_ring_ids()
	var ids: Array = _block_ring_ids.duplicate()
	_block_ring_ids.clear()
	for raw in ids:
		_release_block_ring_id(int(raw))
	## Also sweep named leftovers under host (and its scene) in case tracking missed one.
	var roots: Array = []
	if host != null and is_instance_valid(host):
		roots.append(host)
		if host.get_tree() != null and host.get_tree().current_scene != null:
			var scene: Node = host.get_tree().current_scene
			if scene != host:
				roots.append(scene)
	for root in roots:
		_sweep_block_ring_names(root as Node)


static func _sweep_block_ring_names(root: Node) -> void:
	if root == null or not is_instance_valid(root):
		return
	for child in root.get_children():
		if child == null or not is_instance_valid(child):
			continue
		var nm: String = str(child.name)
		if nm == "JuiceIceRing" or nm == "JuiceBlockForge":
			if child is AnimatedSprite2D:
				FX_ONESHOT.release(child as AnimatedSprite2D)
			else:
				child.queue_free()
			continue
		## FxOneShot mid-block_forge can keep the default name when not tracked.
		if child is AnimatedSprite2D and nm == "FxOneShot":
			var spr := child as AnimatedSprite2D
			if spr.visible and _sprite_looks_like_block_ring(spr):
				FX_ONESHOT.release(spr)
				continue
		_sweep_block_ring_names(child)


static func _sprite_looks_like_block_ring(spr: AnimatedSprite2D) -> bool:
	if spr == null or spr.sprite_frames == null:
		return false
	var sf: SpriteFrames = spr.sprite_frames
	if not sf.has_animation(&"fx"):
		return false
	var n: int = sf.get_frame_count(&"fx")
	for i in mini(n, 3):
		var tex: Texture2D = sf.get_frame_texture(&"fx", i)
		if tex == null:
			continue
		var path: String = tex.resource_path
		if path.find("block_forge") >= 0 or path.find("block_clang") >= 0:
			return true
	return false


## One-shot ice-blue ring particles for block clang.
static func spawn_ice_ring(parent: Node, at: Vector2, count: int = 8) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	if reduce_motion_on(parent):
		return
	var parts := CPUParticles2D.new()
	parts.name = "JuiceIceRing"
	parts.emitting = false
	parts.one_shot = true
	parts.explosiveness = 1.0
	parts.amount = maxi(4, count)
	parts.lifetime = 0.28
	parts.direction = Vector2(0, -1)
	parts.spread = 180.0
	parts.initial_velocity_min = 40.0
	parts.initial_velocity_max = 90.0
	parts.gravity = Vector2(0, 120)
	parts.scale_amount_min = 1.5
	parts.scale_amount_max = 2.5
	parts.color = ICE_BLUE
	parent.add_child(parts)
	parts.global_position = at
	parts.emitting = true
	_track_block_ring(parts, parent, 0.7)
	var pid: int = parts.get_instance_id()
	parts.finished.connect(func() -> void:
		_block_ring_ids.erase(pid)
		queue_free_id(pid)
	, CONNECT_ONE_SHOT)


## Tiny dust puff via land_burst / card_land frames, or a soft circle burst.
static func spawn_dust_puff(parent: Node, art, at: Vector2, stem: String = "card_land") -> void:
	if parent == null or not is_instance_valid(parent):
		return
	if reduce_motion_on(parent):
		return
	var frames: Array = fx_frames(art, stem)
	if frames.is_empty():
		frames = fx_frames(art, "land_burst")
	if not frames.is_empty():
		FX_ONESHOT.play(parent, frames, at, 3.0, 14.0, false, 40)
		return
	# Procedural: short-lived soft disk.
	var spr := Sprite2D.new()
	spr.name = "JuiceDust"
	spr.centered = true
	spr.modulate = Color(0.85, 0.78, 0.65, 0.55)
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 1))
	spr.texture = ImageTexture.create_from_image(img)
	parent.add_child(spr)
	spr.global_position = at
	spr.scale = Vector2(2, 2)
	var tw := spr.create_tween()
	tw.tween_property(spr, "scale", Vector2(8, 5), 0.22)
	tw.parallel().tween_property(spr, "modulate:a", 0.0, 0.22)
	tw.tween_callback(spr.queue_free)


## Damped shake offsets: amplitude decays across `steps`.
static func damped_offsets(start_px: float, steps: int) -> Array:
	var out: Array = []
	var n: int = maxi(1, steps)
	for i in n:
		var t: float = 1.0 - float(i) / float(n)
		var amp: float = start_px * t
		out.append(Vector2(randf_range(-amp, amp), randf_range(-amp, amp)))
	out.append(Vector2.ZERO)
	return out


## Red edge vignette ColorRect pulse on host (full-rect child).
static func pulse_hurt_vignette(host: CanvasItem, seconds: float = 0.25) -> void:
	if host == null or not is_instance_valid(host):
		return
	if reduce_motion_on(host):
		return
	var rect := ColorRect.new()
	rect.name = "JuiceHurtVignette"
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color(0.55, 0.08, 0.08, 0.0)
	rect.z_index = 70
	if host is Control:
		(host as Control).add_child(rect)
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	else:
		host.add_child(rect)
		rect.size = Vector2(1680, 1040)
	var tw := rect.create_tween()
	tw.tween_property(rect, "color:a", 0.35, seconds * 0.35)
	tw.tween_property(rect, "color:a", 0.0, seconds * 0.65)
	tw.tween_callback(rect.queue_free)


## Subtle green screen-edge tint (poison pop).
static func pulse_poison_edge(host: CanvasItem, seconds: float = 0.12) -> void:
	if host == null or not is_instance_valid(host):
		return
	if reduce_motion_on(host):
		return
	var rect := ColorRect.new()
	rect.name = "JuicePoisonEdge"
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color(0.15, 0.45, 0.18, 0.0)
	rect.z_index = 68
	if host is Control:
		(host as Control).add_child(rect)
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	else:
		host.add_child(rect)
	var tw := rect.create_tween()
	tw.tween_property(rect, "color:a", 0.22, seconds * 0.4)
	tw.tween_property(rect, "color:a", 0.0, seconds * 0.6)
	tw.tween_callback(rect.queue_free)


## Pillar 1 causal beat timing (readable cause → line → effect). Main owns the
## await chain; these constants stay shared so selftests / FX helpers agree.
const CAUSAL_LINE_TRAVEL_S := 0.22
const CAUSAL_LINE_HOLD_S := 0.16
const CAUSAL_INTER_SOURCE_S := 0.20


## True when a causal beam should skip motion but still let callers update state.
static func skip_causal_motion(host: Node) -> bool:
	return reduce_motion_on(host)


## Family impact colour for ability slash.
static func family_impact_color(family: String) -> Color:
	match family:
		"poison":
			return POISON_GREEN
		"fire", "damage":
			return FIRE_ORANGE if family == "fire" else Color("8b1e1e")
		"stone", "steel":
			return STEEL_WHITE
		"heal":
			return Color("8dcb8d")
		"flee":
			return Color("a8c8e8")
		"loot":
			return GOLD
		_:
			return Color("8b1e1e")


static func await_tween(host: Node, tw: Tween) -> void:
	await AwaitUtil.bound_tween(host, tw)


## Repeat-stack duration scale for multi-hit / combo sequences.
## rep 0 → 1.0x, rep 1 → 0.5x, rep 2 → 0.25x, then floor at `floor_scale` (default 0.125x).
static func repeat_dur_scale(rep_index: int, floor_scale: float = 0.125) -> float:
	if rep_index <= 0:
		return 1.0
	return maxf(floor_scale, pow(0.5, float(rep_index)))


## Wrecking Ball: each swing is 50% faster than the previous (AnimatedSprite2D
## speed_scale = 1.5^rep). Duration scale is the inverse (× 2/3 per swing).
## Nathan: no minimum frame-time floor — late swings may blur.
static func wrecking_speed_scale(rep_index: int) -> float:
	return pow(1.5, float(maxi(0, rep_index)))


## Duration multiplier for timers between swings: 1 / speed_scale. No floor.
static func wrecking_dur_scale(rep_index: int, _floor_scale: float = 0.0) -> float:
	if rep_index <= 0:
		return 1.0
	return 1.0 / wrecking_speed_scale(rep_index)


## Goblin Queen Riot vs Goblin Evasive: first Goblin in this Riot is 1.0x,
## then each later Goblin is 150% faster than the previous (speed × 2.5).
static func goblin_riot_evasive_speed_scale(rep_index: int) -> float:
	return pow(2.5, float(maxi(0, rep_index)))


static func goblin_riot_evasive_dur_scale(rep_index: int) -> float:
	if rep_index <= 0:
		return 1.0
	return 1.0 / goblin_riot_evasive_speed_scale(rep_index)


## Scale a base beat by `repeat_dur_scale`, never below `min_s`.
static func scaled_beat(base_s: float, rep_index: int, min_s: float = 0.04) -> float:
	return maxf(min_s, base_s * repeat_dur_scale(rep_index))


## Scale a base beat by `wrecking_dur_scale`. No minimum floor (Nathan).
static func wrecking_beat(base_s: float, rep_index: int, _min_s: float = 0.0) -> float:
	return base_s * wrecking_dur_scale(rep_index)


## Per-monster presentation: slash portrait once at chain start, then hit beats only.
## Combat logic / outcomes stay the same — this only gates `_announce_multi_swing`.
## Wave 2 Batch C-2: Hornet Swarm plays one slash, then both attacks.
const PORTRAIT_ONCE_PER_CHAIN := {
	"shambling_mound": true,
	"hornet_swarm": true,
}

## If the same follow-up animation would play more than this many times in one
## resolution, play the slash portrait once, then skip it for the rest.
const SLASH_FULL_REPEAT_MAX := 3


static func portrait_once_per_chain(card_id: String) -> bool:
	return _truthy(PORTRAIT_ONCE_PER_CHAIN.get(card_id, false))


## True when a repeating follow-up (Wrecking Ball cap 10, Shambling chain, …)
## is long enough that later slash portraits should stay off after the first.
static func slash_once_when_long_repeat(expected_repeats: int) -> bool:
	return expected_repeats > SLASH_FULL_REPEAT_MAX


## Whether a multi-hit loop should play the slash portrait for this swing index.
## hits <= 1 → never (single swings use their own announce path).
## hits > 3, or a portrait_once_per_chain monster: slash on hit 0 only.
## Hydra ×3 still slash every swing; Hornet Swarm is portrait-once.
static func should_announce_multi_swing(card_id: String, hit_i: int, hits: int) -> bool:
	if hits <= 1:
		return false
	if hit_i > 0 and (portrait_once_per_chain(card_id) or slash_once_when_long_repeat(hits)):
		return false
	return true


## Headless multi-hit chain sim: portrait announces vs hit beats + accel scales.
## Used by selftests; mirrors `_apply_resolve_hits` presentation sequencing.
static func sim_multi_hit_chain(card_id: String, hits: int) -> Dictionary:
	var portraits: int = 0
	var attacks: int = 0
	var hit_scales: Array = []
	var gap_scales: Array = []
	for h in range(maxi(0, hits)):
		if should_announce_multi_swing(card_id, h, hits):
			portraits += 1
		attacks += 1
		hit_scales.append(repeat_dur_scale(h))
		if hits > 1 and h < hits - 1:
			gap_scales.append(scaled_beat(0.04, h + 1))
	return {
		"portraits": portraits,
		"attacks": attacks,
		"hit_scales": hit_scales,
		"gap_scales": gap_scales,
	}


## R2-B Lane B item FX lives in juice_items.gd (coin flip / grief tear / bell rings).
## Keep this file additive-only for shared combat primitives.
