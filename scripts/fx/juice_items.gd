extends RefCounted
class_name JuiceItems
## Round 2 Lane B item-specific juice. Additive helper — never writes Engine.time_scale.
## Coin flip, grief-jar mote, death-bell shockwaves. Callers own Reduce Motion early-outs.

const AwaitUtil := preload("res://scripts/await_util.gd")
const DUNGEON_ART := preload("res://scripts/dungeon_art.gd")
const FX_ONESHOT := preload("res://scripts/fx_oneshot.gd")
const JUICE := preload("res://scripts/fx/juice_combat.gd")

const COIN_COPPER := Color("c27a3a")
const COIN_GOLD := Color("ffd84a")
const ICE_TEAR := Color("9fd3ff")
const BELL_PURPLE := Color("9a5cff")

const COIN_PATHS := [
	"res://assets/dungeon/home/fx/coin_f0.png",
	"res://assets/dungeon/home/fx/coin_f1.png",
	"res://assets/dungeon/home/fx/coin_f2.png",
	"res://assets/dungeon/home/fx/coin_f3.png",
]
const CIRCLE_05 := "res://assets/dungeon/vfx/circle_05.png"


## Lucky Nickel: toss coin_f* up from card, land copper ring (0) or gold burst (1).
## Non-blocking-friendly; awaits ≤0.36s when host has a tree. Odds untouched by caller.
static func coin_flip(host: Node, card_pos: Vector2, coin: int, art = null) -> void:
	if host == null or not is_instance_valid(host):
		return
	if JUICE.reduce_motion_on(host):
		_coin_glint(host, card_pos, coin)
		return
	var frames: Array = _coin_frames(art)
	var spr: Node2D = null
	if not frames.is_empty():
		spr = FX_ONESHOT.play(host, frames, card_pos, 3.0, 16.0, true, 48)
	if spr == null:
		spr = _make_coin_disk(host, card_pos)
	if spr == null:
		return
	spr.global_position = card_pos
	var peak: Vector2 = card_pos + Vector2(0.0, -64.0)
	var tw: Tween = host.create_tween()
	tw.set_trans(Tween.TRANS_CUBIC)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(spr, "global_position", peak, 0.18)
	tw.set_ease(Tween.EASE_IN)
	tw.tween_property(spr, "global_position", card_pos, 0.18)
	await AwaitUtil.bound_tween(host, tw)
	if not is_instance_valid(host):
		return
	if is_instance_valid(spr):
		spr.queue_free()
	if coin == 0:
		_spawn_ring(host, card_pos, COIN_COPPER, 0.22)
	else:
		_spawn_burst(host, card_pos, COIN_GOLD, 0.22)
		_crimson_tick(host, card_pos)


## Ice-blue 4×6 teardrop mote from hub HP into the grief-jar card (bezier 0.3s).
static func grief_tear_mote(host: Node, from: Vector2, to: Vector2) -> void:
	if host == null or not is_instance_valid(host):
		return
	if JUICE.reduce_motion_on(host):
		return
	if from == Vector2.ZERO or to == Vector2.ZERO:
		return
	var mote := ColorRect.new()
	mote.name = "JuiceGriefTear"
	mote.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mote.color = ICE_TEAR
	mote.size = Vector2(4, 6)
	mote.z_index = 50
	mote.top_level = true
	host.add_child(mote)
	mote.global_position = from - mote.size * 0.5
	var ctrl: Vector2 = (from + to) * 0.5 + Vector2(0.0, 36.0)
	var tw: Tween = host.create_tween()
	tw.tween_method(
		func(t: float) -> void:
			if not is_instance_valid(mote):
				return
			var p: Vector2 = JUICE.bezier2(from, ctrl, to, t)
			mote.global_position = p - mote.size * 0.5,
		0.0,
		1.0,
		0.3
	)
	tw.tween_callback(func() -> void:
		if is_instance_valid(mote):
			mote.queue_free()
	)


## Death Bell / Toll: 3 expanding purple shockwave rings at body center.
static func bell_shockwaves(host: Node, at: Vector2) -> void:
	if host == null or not is_instance_valid(host):
		return
	if JUICE.reduce_motion_on(host):
		return
	if at == Vector2.ZERO:
		return
	var tex: Texture2D = null
	if ResourceLoader.exists(CIRCLE_05):
		tex = load(CIRCLE_05) as Texture2D
	for i in 3:
		_spawn_shock_ring(host, at, tex, float(i) * 0.08)


static func _spawn_shock_ring(host: Node, at: Vector2, tex: Texture2D, delay: float) -> void:
	var spr := Sprite2D.new()
	spr.name = "JuiceBellRing"
	spr.centered = true
	spr.modulate = Color(BELL_PURPLE.r, BELL_PURPLE.g, BELL_PURPLE.b, 0.8)
	spr.z_index = 46
	spr.top_level = true
	spr.scale = Vector2(0.5, 0.5)
	if tex != null:
		spr.texture = tex
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	else:
		var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		img.fill(Color(1, 1, 1, 0))
		for y in 32:
			for x in 32:
				var d: float = Vector2(x - 15.5, y - 15.5).length()
				if absf(d - 14.0) < 1.2:
					img.set_pixel(x, y, Color(1, 1, 1, 1))
		spr.texture = ImageTexture.create_from_image(img)
	host.add_child(spr)
	spr.global_position = at
	var tw: Tween = host.create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_property(spr, "scale", Vector2(3.0, 3.0), 0.36)
	tw.parallel().tween_property(spr, "modulate:a", 0.0, 0.36)
	tw.tween_callback(spr.queue_free)


static func _coin_frames(art) -> Array:
	var frames: Array = []
	if art != null and art.has_method("fx_frames"):
		frames = art.fx_frames("coin")
	if frames.is_empty():
		frames = DUNGEON_ART.new().fx_frames("coin")
	if not frames.is_empty():
		return frames
	for p in COIN_PATHS:
		if ResourceLoader.exists(p):
			var tex: Texture2D = load(p) as Texture2D
			if tex != null:
				frames.append(tex)
	return frames


static func _make_coin_disk(host: Node, at: Vector2) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.name = "JuiceCoinDisk"
	spr.centered = true
	spr.z_index = 48
	spr.top_level = true
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in 16:
		for x in 16:
			if Vector2(x - 7.5, y - 7.5).length() <= 7.0:
				img.set_pixel(x, y, COIN_GOLD)
	spr.texture = ImageTexture.create_from_image(img)
	spr.scale = Vector2(3, 3)
	host.add_child(spr)
	spr.global_position = at
	return spr


static func _coin_glint(host: Node, at: Vector2, coin: int) -> void:
	var col: Color = COIN_COPPER if coin == 0 else COIN_GOLD
	_spawn_ring(host, at, col, 0.12)


static func _spawn_ring(host: Node, at: Vector2, col: Color, seconds: float) -> void:
	var spr := Sprite2D.new()
	spr.name = "JuiceCoinRing"
	spr.centered = true
	spr.modulate = Color(col.r, col.g, col.b, 0.85)
	spr.z_index = 47
	spr.top_level = true
	var img := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in 24:
		for x in 24:
			var d: float = Vector2(x - 11.5, y - 11.5).length()
			if absf(d - 10.0) < 1.4:
				img.set_pixel(x, y, Color(1, 1, 1, 1))
	spr.texture = ImageTexture.create_from_image(img)
	host.add_child(spr)
	spr.global_position = at
	spr.scale = Vector2(1.2, 1.2)
	var tw: Tween = host.create_tween()
	tw.tween_property(spr, "scale", Vector2(3.2, 3.2), seconds)
	tw.parallel().tween_property(spr, "modulate:a", 0.0, seconds)
	tw.tween_callback(spr.queue_free)


static func _spawn_burst(host: Node, at: Vector2, col: Color, seconds: float) -> void:
	var parts := CPUParticles2D.new()
	parts.name = "JuiceCoinBurst"
	parts.emitting = false
	parts.one_shot = true
	parts.explosiveness = 1.0
	parts.amount = 10
	parts.lifetime = seconds
	parts.direction = Vector2(0, -1)
	parts.spread = 180.0
	parts.initial_velocity_min = 50.0
	parts.initial_velocity_max = 110.0
	parts.gravity = Vector2(0, 180)
	parts.scale_amount_min = 1.5
	parts.scale_amount_max = 2.8
	parts.color = col
	host.add_child(parts)
	parts.global_position = at
	parts.emitting = true
	parts.finished.connect(func() -> void:
		if is_instance_valid(parts):
			parts.queue_free()
	, CONNECT_ONE_SHOT)
	var tree := host.get_tree()
	if tree != null:
		tree.create_timer(seconds + 0.4, true).timeout.connect(func() -> void:
			if is_instance_valid(parts):
				parts.queue_free()
		)


static func _crimson_tick(host: Node, from: Vector2) -> void:
	## One-frame crimson tick toward the hub (bleed already plays separately).
	var tip := ColorRect.new()
	tip.name = "JuiceCoinCrimson"
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip.color = Color("c42828")
	tip.size = Vector2(10, 3)
	tip.z_index = 49
	tip.top_level = true
	host.add_child(tip)
	tip.global_position = from + Vector2(-5.0, -18.0)
	var tw: Tween = host.create_tween()
	tw.tween_property(tip, "global_position", from + Vector2(-5.0, -40.0), 0.08)
	tw.parallel().tween_property(tip, "modulate:a", 0.0, 0.08)
	tw.tween_callback(tip.queue_free)
