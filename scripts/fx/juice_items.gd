extends RefCounted
class_name JuiceItems
## Round 2 Lane B item-specific juice. Additive helper — never writes Engine.time_scale.
## Coin flip, grief-jar mote, death-bell shockwaves, plus new-8 Phase 2
## (Cleaver / Crowbar / Fan Knives / Abacus / Exhaustion). RM early-outs inside.

const AwaitUtil := preload("res://scripts/await_util.gd")
const DUNGEON_ART := preload("res://scripts/dungeon_art.gd")
const FX_ONESHOT := preload("res://scripts/fx_oneshot.gd")
const JUICE := preload("res://scripts/fx/juice_combat.gd")

const COIN_COPPER := Color("c27a3a")
const COIN_GOLD := Color("ffd84a")
const COIN_SILVER := Color("c8d0dc")
const ICE_TEAR := Color("9fd3ff")
const BELL_PURPLE := Color("9a5cff")
const GRAWLIX_INK := Color("100e0c")
const GRAWLIX_BLOOD := Color("b01a2a")
const BOULDER_INK := Color("100e0c")
const BOULDER_ROCK := Color("5a5348")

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
## Kept for anim_r2 / older callers; Swear Jar grow now uses swear_jar_grow_fx.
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
	var mote_id: int = mote.get_instance_id()
	tw.tween_method(
		func(t: float) -> void:
			var n := instance_from_id(mote_id)
			if not (n is ColorRect):
				return
			var m := n as ColorRect
			var p: Vector2 = JUICE.bezier2(from, ctrl, to, t)
			m.global_position = p - m.size * 0.5,
		0.0,
		1.0,
		0.3
	)
	tw.tween_callback(JUICE.queue_free_id.bind(mote_id))


## Swear Jar (id grief_jar): two-beat grow FX on the hotbar card.
## Beat 1 — jar swears (angry jiggle + grawlix + comic bleep).
## Beat 2 — silver coin drops into the jar + metallic clink.
## Fire-and-forget; never blocks combat. Headless / Reduce Motion: SFX only.
static func swear_jar_grow_fx(host: Node, card: Control, card_at: Vector2) -> void:
	if host == null or not is_instance_valid(host):
		return
	if card == null or not is_instance_valid(card):
		return
	_pass3_sfx(host, &"item.fx.swear_jar_swear")
	if _pass3_headless(host):
		## Still play the clink so audio contracts stay audible in RM / headless.
		_pass3_sfx(host, &"item.fx.swear_jar_clink")
		return
	var at: Vector2 = card_at
	if at == Vector2.ZERO:
		at = card.global_position + card.size * 0.5
	await _swear_jar_swear_beat(host, card, at)
	if host == null or not is_instance_valid(host):
		return
	if card == null or not is_instance_valid(card):
		return
	_pass3_sfx(host, &"item.fx.swear_jar_clink")
	await _swear_jar_coin_beat(host, card, at)


static func _swear_jar_swear_beat(host: Node, card: Control, at: Vector2) -> void:
	if host == null or not is_instance_valid(host) or card == null or not is_instance_valid(card):
		return
	var base_rot: float = card.rotation_degrees
	var base_scale: Vector2 = card.scale
	_swear_jar_spawn_grawlix(host, at)
	var tw: Tween = host.create_tween()
	tw.set_parallel(true)
	tw.tween_property(card, "scale", base_scale * Vector2(1.1, 0.92), 0.07)
	tw.tween_property(card, "rotation_degrees", base_rot + 8.0, 0.05)
	tw.set_parallel(false)
	tw.tween_property(card, "rotation_degrees", base_rot - 9.0, 0.05)
	tw.tween_property(card, "rotation_degrees", base_rot + 5.0, 0.045)
	tw.tween_property(card, "rotation_degrees", base_rot - 3.0, 0.04)
	tw.tween_property(card, "rotation_degrees", base_rot, 0.04)
	tw.parallel().tween_property(card, "scale", base_scale, 0.1)
	await AwaitUtil.bound_tween(host, tw)
	if is_instance_valid(card):
		card.rotation_degrees = base_rot
		card.scale = base_scale


static func _swear_jar_spawn_grawlix(host: Node, at: Vector2) -> void:
	if host == null or not is_instance_valid(host) or at == Vector2.ZERO:
		return
	var wrap := Control.new()
	wrap.name = "JuiceSwearGrawlix"
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.z_index = 60
	wrap.top_level = true
	wrap.size = Vector2(72, 28)
	host.add_child(wrap)
	wrap.global_position = at + Vector2(-36.0, -54.0)
	var border := ColorRect.new()
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	border.color = GRAWLIX_BLOOD
	border.set_anchors_preset(Control.PRESET_FULL_RECT)
	border.offset_left = -2.0
	border.offset_top = -2.0
	border.offset_right = 2.0
	border.offset_bottom = 2.0
	wrap.add_child(border)
	var fill := ColorRect.new()
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.color = Color("f4efe4")
	fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	wrap.add_child(fill)
	var lab := Label.new()
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lab.text = "#!@$"
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.add_theme_color_override("font_color", GRAWLIX_INK)
	lab.add_theme_font_size_override("font_size", 18)
	lab.set_anchors_preset(Control.PRESET_FULL_RECT)
	wrap.add_child(lab)
	wrap.pivot_offset = wrap.size * 0.5
	wrap.scale = Vector2(0.35, 0.35)
	wrap.modulate.a = 0.0
	var wrap_id: int = wrap.get_instance_id()
	var tw: Tween = host.create_tween()
	tw.tween_property(wrap, "scale", Vector2(1.15, 1.15), 0.08)
	tw.parallel().tween_property(wrap, "modulate:a", 1.0, 0.06)
	tw.tween_property(wrap, "scale", Vector2(1.0, 1.0), 0.06)
	tw.tween_interval(0.12)
	tw.tween_property(wrap, "modulate:a", 0.0, 0.1)
	tw.tween_callback(JUICE.queue_free_id.bind(wrap_id))


static func _swear_jar_coin_beat(host: Node, card: Control, at: Vector2) -> void:
	if host == null or not is_instance_valid(host) or at == Vector2.ZERO:
		return
	var coin: Sprite2D = _make_silver_coin_disk(host, at + Vector2(0.0, -72.0))
	if coin == null:
		return
	var coin_id: int = coin.get_instance_id()
	var land: Vector2 = at + Vector2(0.0, -6.0)
	var tw: Tween = host.create_tween()
	tw.set_trans(Tween.TRANS_QUAD)
	tw.set_ease(Tween.EASE_IN)
	tw.tween_property(coin, "global_position", land, 0.22)
	tw.parallel().tween_property(coin, "rotation_degrees", 340.0, 0.22)
	await AwaitUtil.bound_tween(host, tw)
	if not is_instance_valid(host):
		return
	var live := instance_from_id(coin_id)
	if live != null and is_instance_valid(live):
		live.queue_free()
	_spawn_ring(host, land, COIN_SILVER, 0.16)
	if card != null and is_instance_valid(card):
		var base_scale: Vector2 = card.scale
		var settle: Tween = host.create_tween()
		settle.tween_property(card, "scale", base_scale * Vector2(1.1, 0.9), 0.06)
		settle.tween_property(card, "scale", base_scale, 0.1)
		await AwaitUtil.bound_tween(host, settle)
		if is_instance_valid(card):
			card.scale = base_scale


## Procedural silver quarter disk (no PNG). Used by Swear Jar coin-drop beat.
static func _make_silver_coin_disk(host: Node, at: Vector2) -> Sprite2D:
	if host == null or not is_instance_valid(host):
		return null
	var spr := Sprite2D.new()
	spr.name = "JuiceSwearCoin"
	spr.centered = true
	spr.z_index = 55
	spr.top_level = true
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in 16:
		for x in 16:
			var d: float = Vector2(x - 7.5, y - 7.5).length()
			if d <= 7.0:
				var edge: float = clampf((7.0 - d) / 2.0, 0.0, 1.0)
				var col: Color = COIN_SILVER.lerp(Color("8a93a2"), 1.0 - edge)
				if d <= 4.2:
					col = Color("e8eef6")
				img.set_pixel(x, y, col)
			elif d <= 7.6:
				img.set_pixel(x, y, Color("100e0c"))
	spr.texture = ImageTexture.create_from_image(img)
	spr.scale = Vector2(2.6, 2.6)
	host.add_child(spr)
	spr.global_position = at
	return spr


## Death Bell / Toll: 3 expanding purple shockwave rings at body center.
static func bell_shockwaves(host: Node, at: Vector2, dur_scale: float = 1.0) -> void:
	if host == null or not is_instance_valid(host):
		return
	if JUICE.reduce_motion_on(host):
		return
	if at == Vector2.ZERO:
		return
	var tex: Texture2D = null
	if ResourceLoader.exists(CIRCLE_05):
		tex = load(CIRCLE_05) as Texture2D
	var stagger: float = maxf(0.02, 0.08 * maxf(0.125, dur_scale))
	for i in 3:
		_spawn_shock_ring(host, at, tex, float(i) * stagger)


static func _spawn_shock_ring(host: Node, at: Vector2, tex: Texture2D, delay: float) -> void:
	var spr := Sprite2D.new()
	spr.name = "JuiceBellRing"
	spr.centered = true
	spr.modulate = Color(BELL_PURPLE.r, BELL_PURPLE.g, BELL_PURPLE.b, 0.8)
	spr.z_index = 46
	spr.top_level = true
	var end_scale := Vector2(3.0, 3.0)
	if tex != null:
		var add_mat := CanvasItemMaterial.new()
		add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		spr.texture = tex
		spr.material = add_mat
		spr.scale = Vector2(0.08, 0.08)
		end_scale = Vector2(0.32, 0.32)
	else:
		spr.scale = Vector2(0.5, 0.5)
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
	tw.tween_property(spr, "scale", end_scale, 0.36)
	tw.parallel().tween_property(spr, "modulate:a", 0.0, 0.36)
	tw.tween_callback(JUICE.queue_free_id.bind(spr.get_instance_id()))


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
	tw.tween_callback(JUICE.queue_free_id.bind(spr.get_instance_id()))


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
	var pid: int = parts.get_instance_id()
	parts.finished.connect(func() -> void:
		JUICE.queue_free_id(pid)
	, CONNECT_ONE_SHOT)
	var tree := host.get_tree()
	if tree != null:
		tree.create_timer(seconds + 0.4, true).timeout.connect(func() -> void:
			JUICE.queue_free_id(pid)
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
	tw.tween_callback(JUICE.queue_free_id.bind(tip.get_instance_id()))


const CLEAVER_STEEL := Color("c5cdd8")
const CROWBAR_GOLD := Color("ffd84a")
const FAN_STEEL := Color("e07040")
const ABACUS_ICE := Color("9fd3ff")
const EXHAUST_VIOLET := Color("6a5a78")
const EXHAUST_CRIMSON := Color("c42828")


## Cleaver: heavy chop at the enemy (reuses sledgehammer_swing / hit_heavy).
## Never writes Engine.time_scale. Reduce Motion → single flash.
static func cleaver_chop(host: Node, at: Vector2, art = null) -> void:
	if host == null or not is_instance_valid(host) or at == Vector2.ZERO:
		return
	if JUICE.reduce_motion_on(host):
		JUICE.play_fx_or_fallback(host, art, "hit_flash", at, func() -> void:
			_spawn_burst(host, at, CLEAVER_STEEL, 0.12)
		, 3.5, 16.0, 47)
		return
	var frames: Array = JUICE.fx_frames(art, "sledgehammer_swing")
	if frames.is_empty():
		frames = JUICE.fx_frames(art, "hit_heavy")
	if frames.is_empty():
		frames = JUICE.fx_frames(art, "hit_flash")
	if not frames.is_empty():
		FX_ONESHOT.play(host, frames, at, 4.0, 14.0, false, 46)
	else:
		_spawn_burst(host, at, CLEAVER_STEEL, 0.18)
	await JUICE.local_hit_stop(host, Callable(), 2)


## Cleaver HP-mirror: energy arc from enemy HP pip → player HP hub + settle pop.
static func cleaver_hp_mirror(host: Node, from: Vector2, to: Vector2, art = null) -> void:
	if host == null or not is_instance_valid(host):
		return
	if from == Vector2.ZERO or to == Vector2.ZERO:
		return
	if JUICE.reduce_motion_on(host):
		JUICE.play_fx_or_fallback(host, art, "hit_flash", to, func() -> void:
			_spawn_ring(host, to, CLEAVER_STEEL, 0.12)
		, 3.0, 16.0, 48)
		return
	var mote := ColorRect.new()
	mote.name = "JuiceCleaverMirror"
	mote.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mote.color = CLEAVER_STEEL
	mote.size = Vector2(10, 10)
	mote.z_index = 50
	mote.top_level = true
	host.add_child(mote)
	mote.global_position = from - mote.size * 0.5
	var ctrl: Vector2 = (from + to) * 0.5 + Vector2(0.0, -56.0)
	var tw: Tween = host.create_tween()
	var mote_id: int = mote.get_instance_id()
	tw.tween_method(
		func(t: float) -> void:
			var n := instance_from_id(mote_id)
			if not (n is ColorRect):
				return
			var m := n as ColorRect
			var p: Vector2 = JUICE.bezier2(from, ctrl, to, t)
			m.global_position = p - m.size * 0.5
			m.rotation = t * TAU * 0.35,
		0.0,
		1.0,
		0.28
	)
	await AwaitUtil.bound_tween(host, tw)
	if is_instance_valid(mote):
		mote.queue_free()
	if not is_instance_valid(host):
		return
	JUICE.play_fx_or_fallback(host, art, "hit_flash", to, func() -> void:
		_spawn_burst(host, to, CLEAVER_STEEL, 0.18)
	, 3.5, 16.0, 48)
	_spawn_ring(host, to, CLEAVER_STEEL, 0.16)


## Crowbar: snappy pry/crack strike (hit_light + steel spark).
static func crowbar_pry(host: Node, at: Vector2, art = null) -> void:
	if host == null or not is_instance_valid(host) or at == Vector2.ZERO:
		return
	if JUICE.reduce_motion_on(host):
		JUICE.play_fx_or_fallback(host, art, "hit_flash", at, func() -> void:
			_spawn_ring(host, at, CLEAVER_STEEL, 0.1)
		, 3.0, 16.0, 47)
		return
	JUICE.play_fx_or_fallback(host, art, "hit_light", at, func() -> void:
		_spawn_burst(host, at, CLEAVER_STEEL, 0.14)
	, 4.0, 16.0, 46)
	_spawn_ring(host, at, CLEAVER_STEEL, 0.14)
	await JUICE.local_hit_stop(host, Callable(), 1)


## Crowbar Defeat bonus: gold pry-spark at the fallen enemy.
static func crowbar_defeat_spark(host: Node, at: Vector2, art = null) -> void:
	if host == null or not is_instance_valid(host) or at == Vector2.ZERO:
		return
	if JUICE.reduce_motion_on(host):
		_spawn_ring(host, at, CROWBAR_GOLD, 0.1)
		return
	JUICE.play_fx_or_fallback(host, art, "hit_flash", at, func() -> void:
		_spawn_burst(host, at, CROWBAR_GOLD, 0.2)
	, 3.5, 16.0, 48)
	_spawn_burst(host, at, CROWBAR_GOLD, 0.22)
	_spawn_ring(host, at, CROWBAR_GOLD, 0.18)


const STEEL_SHARD_BLUE := Color("6ec8ff")


## Steel Drum: mallet swings onto the Block pip, plays item.use.steel_drum, then blue
## Block shards fly to each Neighbor with item.hit.steel_drum on arrival (staggered).
## Headless / reduce-motion safe — never hangs; skips tweens when DisplayServer is headless.
static func steel_drum_mallet_shatter(host: Node, block_pos: Vector2, neighbor_positions: Array, art = null) -> void:
	if host == null or not is_instance_valid(host):
		return
	var headless: bool = DisplayServer.get_name() == "headless"
	var at: Vector2 = block_pos
	if at == Vector2.ZERO:
		at = Vector2(840, 780)
	var targets: Array[Vector2] = []
	for raw in neighbor_positions:
		if typeof(raw) == TYPE_VECTOR2 and (raw as Vector2) != Vector2.ZERO:
			targets.append(raw as Vector2)
	if headless or JUICE.reduce_motion_on(host) or host.get_tree() == null:
		_steel_drum_play_use(host)
		for i in targets.size():
			_steel_drum_play_hit(host)
			_spawn_burst(host, targets[i], STEEL_SHARD_BLUE, 0.10)
		_spawn_burst(host, at, STEEL_SHARD_BLUE, 0.12)
		return
	## 1) Mallet swings down onto the Block pip.
	var mallet: Sprite2D = _make_steel_mallet(host, at + Vector2(-18.0, -96.0))
	var swing: float = 0.22
	var tw: Tween = host.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(mallet, "global_position", at + Vector2(0.0, -8.0), swing).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(mallet, "rotation", 0.55, swing).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await AwaitUtil.bound_tween(host, tw)
	if not is_instance_valid(host):
		if is_instance_valid(mallet):
			mallet.queue_free()
		return
	_steel_drum_play_use(host)
	_spawn_burst(host, at, STEEL_SHARD_BLUE, 0.16)
	_spawn_ring(host, at, STEEL_SHARD_BLUE, 0.14)
	if is_instance_valid(mallet):
		mallet.queue_free()
	## 2) Blue shield shards arc to each Neighbor (Great Axe / Ofuda flight feel), slightly staggered.
	for i in targets.size():
		if not is_instance_valid(host):
			return
		if i > 0 and host.get_tree() != null:
			await host.get_tree().create_timer(0.06, true).timeout
		await _steel_drum_shard_flight(host, at, targets[i], art)


static func _steel_drum_play_use(host: Node) -> void:
	if host == null or not is_instance_valid(host):
		return
	var sfx = host.get("sfx")
	if sfx != null and sfx.has_method("play_event"):
		sfx.play_event(&"item.use.steel_drum")


static func _steel_drum_play_hit(host: Node) -> void:
	if host == null or not is_instance_valid(host):
		return
	var sfx = host.get("sfx")
	if sfx != null and sfx.has_method("play_event"):
		sfx.play_event(&"item.hit.steel_drum")


static func _steel_drum_shard_flight(host: Node, from: Vector2, to: Vector2, art = null) -> void:
	if host == null or not is_instance_valid(host):
		return
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 64
	host.add_child(layer)
	var shard: Sprite2D = _make_steel_shard(layer, from)
	var mid: Vector2 = (from + to) * 0.5 + Vector2(0.0, -56.0)
	var flight: float = 0.30
	var tw: Tween = host.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	var layer_id: int = layer.get_instance_id()
	var shard_id: int = shard.get_instance_id()
	tw.tween_method(
		func(t: float) -> void:
			var lay := instance_from_id(layer_id)
			if lay == null:
				return
			var u := 1.0 - t
			var p: Vector2 = u * u * from + 2.0 * u * t * mid + t * t * to
			var sh := instance_from_id(shard_id)
			if sh is Node2D:
				(sh as Node2D).global_position = p
				(sh as Node2D).rotation = t * TAU * 0.85
				(sh as Node2D).scale = Vector2(1.1, 1.1).lerp(Vector2(0.65, 0.65), t),
		0.0,
		1.0,
		flight
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await AwaitUtil.bound_tween(host, tw)
	if is_instance_valid(layer):
		layer.queue_free()
	if not is_instance_valid(host):
		return
	_steel_drum_play_hit(host)
	JUICE.play_fx_or_fallback(host, art, "hit_flash", to, func() -> void:
		_spawn_burst(host, to, STEEL_SHARD_BLUE, 0.12)
	, 3.2, 16.0, 47)


static func _make_steel_mallet(host: Node, at: Vector2) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.centered = true
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.z_index = 70
	var img := Image.create(28, 40, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	## Handle
	for y in range(10, 40):
		for x in range(12, 16):
			img.set_pixel(x, y, Color("6b4a2a"))
	## Head
	for y in range(4, 14):
		for x in range(4, 24):
			img.set_pixel(x, y, Color("c9d2dc"))
	## Outline
	for y in 40:
		for x in 28:
			var c: Color = img.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			for oy in [-1, 0, 1]:
				for ox in [-1, 0, 1]:
					var nx: int = x + ox
					var ny: int = y + oy
					if nx < 0 or ny < 0 or nx >= 28 or ny >= 40:
						continue
					if img.get_pixel(nx, ny).a <= 0.0:
						img.set_pixel(nx, ny, Color("100e0c"))
	spr.texture = ImageTexture.create_from_image(img)
	spr.scale = Vector2(2.5, 2.5)
	spr.rotation = -0.85
	spr.global_position = at
	host.add_child(spr)
	return spr


static func _make_steel_shard(parent: Node, at: Vector2) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.centered = true
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var shield_path := "res://assets/ui/icons/pips/pip_block_s24_2x.png"
	if ResourceLoader.exists(shield_path):
		spr.texture = load(shield_path) as Texture2D
	else:
		var img := Image.create(12, 12, false, Image.FORMAT_RGBA8)
		img.fill(STEEL_SHARD_BLUE)
		spr.texture = ImageTexture.create_from_image(img)
	spr.modulate = STEEL_SHARD_BLUE
	spr.scale = Vector2(0.85, 0.85)
	spr.global_position = at
	parent.add_child(spr)
	return spr


## Ofuda: two talismans fan out (ofuda_fan_f*), 0.32s QUAD ease-in flight to Neighbor,
## then mystic seal radiate (ofuda_seal_f*) + item.hit.ofuda. Geometric fallback if frames missing.
static func ofuda_fan_snap(host: Node, from: Vector2, to: Vector2, art = null, dur_scale: float = 1.0) -> void:
	if host == null or not is_instance_valid(host):
		return
	if from == Vector2.ZERO or to == Vector2.ZERO:
		return
	if JUICE.reduce_motion_on(host):
		JUICE.play_fx_or_fallback(host, art, "ofuda_seal", to, func() -> void:
			_spawn_ring(host, to, COIN_GOLD, 0.1)
		, 4.0, 12.0, 47)
		_ofuda_play_seal_hit(host)
		return
	var ds: float = maxf(0.125, dur_scale)
	var flight: float = maxf(0.04, 0.32 * ds)
	var fan_frames: Array = JUICE.fx_frames(art, "ofuda_fan")
	var seal_frames: Array = JUICE.fx_frames(art, "ofuda_seal")
	if not fan_frames.is_empty():
		## Match double_axe: 12 fps, scale 4, QUAD / EASE_IN flight to the chosen Neighbor.
		var spr: AnimatedSprite2D = FX_ONESHOT.play(host, fan_frames, from, 4.0, 12.0, false, 46)
		if spr != null:
			var ang: float = (to - from).angle()
			spr.rotation = ang
			var tw: Tween = host.create_tween()
			tw.set_parallel(true)
			tw.tween_property(spr, "global_position", to, flight).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			await AwaitUtil.bound_tween(host, tw)
			if is_instance_valid(spr):
				spr.queue_free()
		else:
			await _ofuda_geometric_fan(host, from, to, ds)
	else:
		await _ofuda_geometric_fan(host, from, to, ds)
	if not is_instance_valid(host):
		return
	_ofuda_play_seal_hit(host)
	if not seal_frames.is_empty():
		FX_ONESHOT.play(host, seal_frames, to, 4.0, 12.0, false, 47)
		var tree := host.get_tree()
		if tree != null:
			## 5 frames @ 12 fps ≈ 0.42s seal burst.
			await tree.create_timer(0.42 * ds, true).timeout
	else:
		JUICE.play_fx_or_fallback(host, art, "hit_flash", to, func() -> void:
			_spawn_burst(host, to, COIN_GOLD, 0.14)
			_spawn_ring(host, to, COIN_GOLD, 0.12)
		, 3.5, 16.0, 47)


static func _ofuda_play_seal_hit(host: Node) -> void:
	if host == null or not is_instance_valid(host):
		return
	var sfx = host.get("sfx")
	if sfx != null and sfx.has_method("play_event"):
		sfx.play_event(&"item.hit.ofuda")


## Procedural two-talisman fan when Pixel frames are missing.
static func _ofuda_geometric_fan(host: Node, from: Vector2, to: Vector2, ds: float) -> void:
	var fan_dur: float = maxf(0.04, 0.12 * ds)
	var snap_dur: float = maxf(0.04, 0.14 * ds)
	var miss: Sprite2D = _make_ofuda_talisman(host, from)
	var hit: Sprite2D = _make_ofuda_talisman(host, from)
	if miss == null or hit == null:
		return
	var mid: Vector2 = from.lerp(to, 0.45)
	var side: Vector2 = (to - from).orthogonal().normalized() * 36.0
	var miss_end: Vector2 = mid + side
	var hit_mid: Vector2 = mid - side * 0.55
	var tw_fan: Tween = host.create_tween()
	tw_fan.set_parallel(true)
	tw_fan.tween_property(miss, "global_position", miss_end, fan_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw_fan.tween_property(miss, "rotation", -0.55, fan_dur)
	tw_fan.tween_property(hit, "global_position", hit_mid, fan_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw_fan.tween_property(hit, "rotation", 0.35, fan_dur)
	await AwaitUtil.bound_tween(host, tw_fan)
	if not is_instance_valid(host):
		return
	if is_instance_valid(miss):
		var tw_fade: Tween = host.create_tween()
		tw_fade.tween_property(miss, "modulate:a", 0.0, snap_dur * 0.85)
		tw_fade.tween_callback(func() -> void:
			if is_instance_valid(miss):
				miss.queue_free()
		)
	if is_instance_valid(hit):
		var tw_snap: Tween = host.create_tween()
		tw_snap.set_parallel(true)
		tw_snap.tween_property(hit, "global_position", to, snap_dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw_snap.tween_property(hit, "rotation", 0.0, snap_dur)
		tw_snap.tween_property(hit, "scale", Vector2(3.6, 3.6), snap_dur * 0.55)
		await AwaitUtil.bound_tween(host, tw_snap)
		if is_instance_valid(hit):
			hit.queue_free()


## Fan Knives: one spinning knife streak from card → target + hit spark on arrival.
static func fan_knife_shot(host: Node, from: Vector2, to: Vector2, art = null, dur_scale: float = 1.0) -> void:
	if host == null or not is_instance_valid(host):
		return
	if from == Vector2.ZERO or to == Vector2.ZERO:
		return
	if JUICE.reduce_motion_on(host):
		JUICE.play_fx_or_fallback(host, art, "hit_flash", to, func() -> void:
			_spawn_ring(host, to, FAN_STEEL, 0.1)
		, 3.0, 16.0, 47)
		return
	var flight: float = maxf(0.04, 0.18 * maxf(0.125, dur_scale))
	var frames: Array = JUICE.fx_frames(art, "throwing_knife_spin")
	var spr: Node2D = null
	if not frames.is_empty():
		spr = FX_ONESHOT.play(host, frames, from, 3.5, 18.0 / maxf(0.125, dur_scale), true, 46)
	if spr == null:
		spr = _make_knife_streak(host, from)
	if spr == null:
		return
	spr.global_position = from
	var ang: float = (to - from).angle()
	spr.rotation = ang
	var tw: Tween = host.create_tween()
	tw.set_parallel(true)
	tw.tween_property(spr, "global_position", to, flight).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(spr, "rotation", ang + TAU * 1.5, flight)
	await AwaitUtil.bound_tween(host, tw)
	if is_instance_valid(spr):
		spr.queue_free()
	if not is_instance_valid(host):
		return
	JUICE.play_fx_or_fallback(host, art, "hit_flash", to, func() -> void:
		_spawn_burst(host, to, FAN_STEEL, 0.12)
	, 3.5, 16.0, 47)


## Wastebasket confirm: discarded card arcs into Take-arc Block shield with a floating +N.
## Awaits flight (~0.28s) unless reduce-motion / no tree. Caller times _gain_blk on arrival.
static func waste_discard_to_block(host: Node, from: Vector2, to: Vector2, amount: int) -> void:
	if host == null or not is_instance_valid(host):
		return
	if from == Vector2.ZERO or to == Vector2.ZERO:
		return
	var gain: int = maxi(1, amount)
	if JUICE.reduce_motion_on(host) or host.get_tree() == null:
		_spawn_burst(host, to, Color("5FD3A0"), 0.10)
		return
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "WasteDiscardToBlockFx"
	layer.layer = 64
	layer.set_meta("waste_discard_fx", true)
	host.add_child(layer)
	var trail := Line2D.new()
	trail.width = 4.0
	trail.default_color = Color("d45a3a", 0.85)
	trail.joint_mode = Line2D.LINE_JOINT_ROUND
	trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
	trail.end_cap_mode = Line2D.LINE_CAP_ROUND
	trail.antialiased = false
	layer.add_child(trail)
	var shard := Sprite2D.new()
	shard.centered = true
	shard.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var shield_path := "res://assets/ui/icons/pips/pip_block_s24_2x.png"
	if ResourceLoader.exists(shield_path):
		shard.texture = load(shield_path) as Texture2D
	else:
		var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		img.fill(Color("5FD3A0"))
		shard.texture = ImageTexture.create_from_image(img)
	shard.modulate = Color("ffd89a")
	shard.scale = Vector2(1.15, 1.15)
	shard.global_position = from
	layer.add_child(shard)
	var pip := Label.new()
	pip.text = "+%d" % gain
	pip.add_theme_font_size_override("font_size", 22)
	pip.add_theme_color_override("font_color", Color("5FD3A0"))
	pip.add_theme_color_override("font_outline_color", Color("100e0c"))
	pip.add_theme_constant_override("outline_size", 4)
	pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pip.global_position = from + Vector2(-14, -28)
	layer.add_child(pip)
	var mid: Vector2 = (from + to) * 0.5 + Vector2(0.0, -72.0)
	var flight := 0.28
	var tw := host.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	var layer_id: int = layer.get_instance_id()
	var shard_id: int = shard.get_instance_id()
	var pip_id: int = pip.get_instance_id()
	var trail_id: int = trail.get_instance_id()
	tw.tween_method(
		func(t: float) -> void:
			var lay := instance_from_id(layer_id)
			if lay == null:
				return
			var u := 1.0 - t
			var p: Vector2 = u * u * from + 2.0 * u * t * mid + t * t * to
			var sh := instance_from_id(shard_id)
			if sh is Node2D:
				(sh as Node2D).global_position = p
				(sh as Node2D).rotation = (to - from).angle() + t * 0.6
			var pl := instance_from_id(pip_id)
			if pl is Control:
				(pl as Control).global_position = p + Vector2(-14, -28 - 10.0 * t)
			var tr := instance_from_id(trail_id)
			if tr is Line2D:
				var line := tr as Line2D
				line.clear_points()
				## Short directional trail pointing into the Block shield.
				var back: Vector2 = p.lerp(from, 0.35)
				line.add_point(back)
				line.add_point(p),
		0.0,
		1.0,
		flight
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(shard, "scale", Vector2(0.7, 0.7), flight)
	await AwaitUtil.bound_tween(host, tw)
	if is_instance_valid(layer):
		layer.queue_free()
	if is_instance_valid(host):
		_spawn_burst(host, to, Color("5FD3A0"), 0.12)
		JUICE.play_fx_or_fallback(host, null, "block_forge", to, func() -> void:
			JUICE.spawn_ice_ring(host, to, 6)
		, 2.4, 12.0, 48)


## Abacus use: ice-blue block_forge burst scaled by Block gained (1–5).
static func abacus_block_forge(host: Node, at: Vector2, n: int, art = null) -> void:
	if host == null or not is_instance_valid(host) or at == Vector2.ZERO:
		return
	var amount: int = clampi(n, 1, 5)
	if JUICE.reduce_motion_on(host):
		JUICE.spawn_ice_ring(host, at, 4 + amount)
		return
	var sc: float = 2.6 + 0.35 * float(amount)
	JUICE.play_fx_or_fallback(host, art, "block_forge", at, func() -> void:
		JUICE.spawn_ice_ring(host, at, 4 + amount * 2)
	, sc, 14.0, 48)
	_spawn_burst(host, at, ABACUS_ICE, 0.12 + 0.02 * float(amount))


## Exhaustion gain: heavy violet-ash drop at the new hand seat.
static func exhaustion_drop_ash(host: Node, at: Vector2) -> void:
	if host == null or not is_instance_valid(host) or at == Vector2.ZERO:
		return
	if JUICE.reduce_motion_on(host):
		_spawn_ring(host, at, EXHAUST_VIOLET, 0.1)
		return
	var parts := CPUParticles2D.new()
	parts.name = "JuiceExhaustDrop"
	parts.emitting = false
	parts.one_shot = true
	parts.explosiveness = 0.85
	parts.amount = 14
	parts.lifetime = 0.32
	parts.direction = Vector2(0, 1)
	parts.spread = 40.0
	parts.initial_velocity_min = 30.0
	parts.initial_velocity_max = 70.0
	parts.gravity = Vector2(0, 220)
	parts.scale_amount_min = 1.4
	parts.scale_amount_max = 2.6
	parts.color = EXHAUST_VIOLET
	host.add_child(parts)
	parts.global_position = at + Vector2(0, -28)
	parts.emitting = true
	_spawn_ring(host, at, EXHAUST_VIOLET, 0.16)
	var tree := host.get_tree()
	if tree != null:
		var pid: int = parts.get_instance_id()
		tree.create_timer(0.5, true).timeout.connect(func() -> void:
			JUICE.queue_free_id(pid)
		)


## Exhaustion click: crimson HP-drain flash + Moves pip spark.
static func exhaustion_use_flash(host: Node, hp_at: Vector2, moves_at: Vector2) -> void:
	if host == null or not is_instance_valid(host):
		return
	if JUICE.reduce_motion_on(host):
		if hp_at != Vector2.ZERO:
			_spawn_ring(host, hp_at, EXHAUST_CRIMSON, 0.1)
		if moves_at != Vector2.ZERO:
			_spawn_ring(host, moves_at, CROWBAR_GOLD, 0.1)
		return
	if hp_at != Vector2.ZERO:
		_spawn_burst(host, hp_at, EXHAUST_CRIMSON, 0.18)
		_crimson_tick(host, hp_at)
	if moves_at != Vector2.ZERO:
		_spawn_burst(host, moves_at, CROWBAR_GOLD, 0.16)
		_spawn_ring(host, moves_at, CROWBAR_GOLD, 0.14)


static func _make_knife_streak(host: Node, at: Vector2) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.name = "JuiceFanKnife"
	spr.centered = true
	spr.z_index = 46
	spr.top_level = true
	var img := Image.create(20, 6, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for x in 20:
		for y in 6:
			if y >= 1 and y <= 4:
				img.set_pixel(x, y, FAN_STEEL)
	spr.texture = ImageTexture.create_from_image(img)
	spr.scale = Vector2(3, 3)
	host.add_child(spr)
	spr.global_position = at
	return spr


## Procedural paper talisman fallback when ofuda_fan frames are missing.
static func _make_ofuda_talisman(host: Node, at: Vector2) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.name = "JuiceOfudaTalisman"
	spr.centered = true
	spr.z_index = 46
	spr.top_level = true
	var img := Image.create(10, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var paper := Color("f4e6c0")
	var ink := Color("100e0c")
	var seal := Color("c23a3a")
	for x in 10:
		for y in 16:
			var edge: bool = x == 0 or x == 9 or y == 0 or y == 15
			if edge:
				img.set_pixel(x, y, ink)
			else:
				img.set_pixel(x, y, paper)
	## Vertical ink stroke + red seal square — reads as a charm, not a knife.
	for y in range(3, 12):
		img.set_pixel(4, y, ink)
		img.set_pixel(5, y, ink)
	for x in range(3, 7):
		for y in range(11, 14):
			img.set_pixel(x, y, seal)
	spr.texture = ImageTexture.create_from_image(img)
	spr.scale = Vector2(3, 3)
	host.add_child(spr)
	spr.global_position = at
	return spr


## The Boulder sky-drop: Pixel blot-out shadow → fall strip from board center
## (not the hotbar) → seismic impact burst. Timing from art MANIFEST.
## Returns true when the impact callback ran.
static func big_boulder_sky_drop(
	host: Node,
	dest: Vector2,
	board_center: Vector2,
	boulder_tex: Texture2D = null,
	art = null,
	on_impact: Callable = Callable()
) -> bool:
	if host == null or not is_instance_valid(host) or dest == Vector2.ZERO:
		return false
	if JUICE.reduce_motion_on(host):
		JUICE.play_fx_or_fallback(host, art, "big_boulder_impact", dest, func() -> void:
			JUICE.spawn_dust_puff(host, art, dest, "land_burst")
		, 3.0, 12.0, 48)
		if on_impact.is_valid():
			on_impact.call()
		return true
	var shadow_frames: Array = JUICE.fx_frames(art, "big_boulder_shadow")
	var fall_frames: Array = JUICE.fx_frames(art, "big_boulder_fall")
	var impact_frames: Array = JUICE.fx_frames(art, "big_boulder_impact")
	var shadow_pos: Vector2 = dest + Vector2(0.0, 10.0)
	## 1) Blotting-out shadow: grow 1.0 → 1.9 while stepping f0→f3 (~480 ms).
	var shadow: CanvasItem = null
	if not shadow_frames.is_empty():
		shadow = _play_boulder_strip(host, shadow_frames, shadow_pos, 3.0, 8.0, 38, true)
		if shadow != null:
			shadow.modulate.a = 0.8
			shadow.scale = Vector2(1.0, 1.0)
			var sh_tw := host.create_tween()
			sh_tw.tween_property(shadow, "scale", Vector2(1.9, 1.9), 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			await AwaitUtil.bound_tween(host, sh_tw, 90)
	else:
		shadow = _make_boulder_shadow(host, dest)
		var sh_tw2 := host.create_tween()
		sh_tw2.tween_method(
			func(t: float) -> void:
				if not is_instance_valid(shadow):
					return
				shadow.scale = Vector2(lerpf(1.0, 1.9, t), lerpf(1.0, 1.9, t))
				shadow.modulate.a = lerpf(0.35, 0.8, t),
			0.0,
			1.0,
			0.48
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await AwaitUtil.bound_tween(host, sh_tw2, 90)
	## 2) Falling boulder with speed-streak frames (~320 ms, accelerating).
	var start: Vector2 = board_center + Vector2(0.0, -220.0)
	if start == Vector2.ZERO:
		start = dest + Vector2(0.0, -280.0)
	var rock: Node2D = null
	if not fall_frames.is_empty():
		rock = _play_boulder_strip(host, fall_frames, start, 3.0, 12.5, 46, true)
	else:
		var spr := Sprite2D.new()
		spr.name = "JuiceBoulderRock"
		spr.centered = true
		spr.z_as_relative = false
		spr.z_index = 46
		spr.top_level = true
		spr.texture = boulder_tex if boulder_tex != null else _procedural_boulder_tex()
		spr.scale = Vector2(3.0, 3.0)
		spr.global_position = start
		host.add_child(spr)
		rock = spr
	if rock != null:
		var fall_tw := host.create_tween()
		fall_tw.tween_property(rock, "global_position", dest, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall_tw.parallel().tween_property(rock, "scale", Vector2(3.4, 2.8), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await AwaitUtil.bound_tween(host, fall_tw, 90)
		if is_instance_valid(rock):
			rock.global_position = dest
	## 3) Impact burst + callback (punch / shake / hit SFX live in the caller).
	var did := false
	if not impact_frames.is_empty():
		FX_ONESHOT.play(host, impact_frames, dest, 3.0, 12.0, false, 48)
		did = true
	else:
		JUICE.play_fx_or_fallback(host, art, "land_burst", dest, func() -> void:
			JUICE.spawn_dust_puff(host, art, dest, "land_burst")
			_spawn_ring(host, dest, BOULDER_INK, 0.18)
		, 4.0, 14.0, 48)
		did = true
	if on_impact.is_valid():
		on_impact.call()
	## Fade the falling sprite + shadow while impact plays.
	var settle := host.create_tween()
	if rock != null and is_instance_valid(rock):
		settle.tween_property(rock, "modulate:a", 0.0, 0.18)
	if shadow != null and is_instance_valid(shadow):
		settle.parallel().tween_property(shadow, "modulate:a", 0.0, 0.22)
	await AwaitUtil.bound_tween(host, settle, 60)
	if rock != null and is_instance_valid(rock):
		if rock is AnimatedSprite2D:
			FX_ONESHOT.release(rock as AnimatedSprite2D)
		else:
			rock.queue_free()
	if shadow != null and is_instance_valid(shadow):
		if shadow is AnimatedSprite2D:
			FX_ONESHOT.release(shadow as AnimatedSprite2D)
		else:
			shadow.queue_free()
	return did


## Hold an AnimatedSprite strip at a board point (looping) so Tween can move it.
static func _play_boulder_strip(
	host: Node,
	frames: Array,
	at: Vector2,
	draw_scale: float,
	fps: float,
	z: int,
	loop: bool
) -> AnimatedSprite2D:
	var spr: AnimatedSprite2D = FX_ONESHOT.play(host, frames, at, draw_scale, fps, loop, z)
	if spr == null:
		return null
	spr.z_as_relative = false
	spr.top_level = true
	spr.global_position = at
	return spr


static func _make_boulder_shadow(host: Node, dest: Vector2) -> Sprite2D:
	## Fallback ellipse when Pixel shadow frames are missing.
	var spr := Sprite2D.new()
	spr.name = "JuiceBoulderShadow"
	spr.centered = true
	spr.z_as_relative = false
	spr.z_index = 38
	spr.top_level = true
	var img := Image.create(64, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(32, 12)
	for y in 24:
		for x in 64:
			var nx: float = (float(x) - c.x) / 30.0
			var ny: float = (float(y) - c.y) / 10.0
			var d2: float = nx * nx + ny * ny
			if d2 <= 1.0:
				img.set_pixel(x, y, Color(0, 0, 0, clampf(0.55 * (1.0 - d2), 0.0, 0.55)))
	spr.texture = ImageTexture.create_from_image(img)
	spr.scale = Vector2(1.0, 1.0)
	spr.modulate.a = 0.35
	spr.global_position = dest + Vector2(0, 10)
	host.add_child(spr)
	return spr


static func _procedural_boulder_tex() -> Texture2D:
	## Fallback silhouette when icon + fall frames are both missing.
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(16, 17)
	for y in 32:
		for x in 32:
			var d: float = Vector2(x, y).distance_to(c)
			if d <= 12.5:
				var edge: float = clampf((12.5 - d) / 3.0, 0.0, 1.0)
				var col: Color = BOULDER_ROCK.lerp(BOULDER_INK, 1.0 - edge * 0.55)
				if d > 11.0:
					col = BOULDER_INK
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


## Homunculus: discarded donor arcs into the fuse target, then a snappy impact burst.
static func homunculus_fuse_jump(host: Node, from: Vector2, to: Vector2) -> void:
	if host == null or not is_instance_valid(host):
		return
	if from == Vector2.ZERO or to == Vector2.ZERO:
		return
	if JUICE.reduce_motion_on(host) or host.get_tree() == null:
		_spawn_burst(host, to, Color("FFD84A"), 0.10)
		return
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "HomunculusFuseFx"
	layer.layer = 64
	host.add_child(layer)
	var shard := Sprite2D.new()
	shard.centered = true
	shard.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var img := Image.create(12, 12, false, Image.FORMAT_RGBA8)
	img.fill(Color("FFD84A"))
	for i in range(12):
		img.set_pixel(i, 0, Color("100e0c"))
		img.set_pixel(i, 11, Color("100e0c"))
		img.set_pixel(0, i, Color("100e0c"))
		img.set_pixel(11, i, Color("100e0c"))
	shard.texture = ImageTexture.create_from_image(img)
	shard.modulate = Color("ffe2a0")
	shard.scale = Vector2(1.4, 1.4)
	shard.global_position = from
	layer.add_child(shard)
	var mid: Vector2 = (from + to) * 0.5 + Vector2(0.0, -88.0)
	var flight := 0.22
	var tw := host.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	var layer_id: int = layer.get_instance_id()
	var shard_id: int = shard.get_instance_id()
	tw.tween_method(
		func(t: float) -> void:
			var lay := instance_from_id(layer_id)
			if lay == null:
				return
			var u := 1.0 - t
			var p: Vector2 = u * u * from + 2.0 * u * t * mid + t * t * to
			var sh := instance_from_id(shard_id)
			if sh is Node2D:
				(sh as Node2D).global_position = p
				(sh as Node2D).rotation = t * 6.0
				(sh as Node2D).scale = Vector2(1.4, 1.4).lerp(Vector2(0.7, 0.7), t),
		0.0,
		1.0,
		flight
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await AwaitUtil.bound_tween(host, tw)
	if is_instance_valid(layer):
		layer.queue_free()
	if is_instance_valid(host):
		_spawn_burst(host, to, Color("FFD84A"), 0.14)
		_spawn_ring(host, to, Color("100e0c"), 0.12)


# =============================================================================
# Pass 3 — enemy-targeting item animations (melee / arrow+glass / finishers /
# buff-trick-arcane). Procedural VFX + existing helpers only — never hand-coded
# pixel-grid sprites. Headless / Reduce Motion safe.
# =============================================================================

const PASS3_STEEL := Color("c5cdd8")
const PASS3_BLOOD := Color("c42828")
const PASS3_GOLD := Color("ffd84a")
const PASS3_GLASS := Color("9fd3ff")
const PASS3_SCRAP := Color("a8b0b8")
const PASS3_WARM := Color("ffb454")
const PASS3_ARCANE := Color("d4a84a")
const PASS3_ALE := Color("c27a3a")
const PASS3_RUBBER := Color("e07a6a")

## Card ids covered by Pass 3 (selftest + dispatch).
const PASS3_IDS := [
	"sai", "iron_chain", "bloody_gauntlets", "spiked_shield", "crowbar", "fangs",
	"arrow_head", "shrapnel_crossbow", "shrapnel_longbow", "glass_cannon",
	"big_shard", "medium_shard", "small_shard",
	"tithe_lantern", "padlock",
	"warhorn", "rubber_vest", "blood_pact", "ale_flagon", "grimoire",
]


static func pass3_ids() -> Array:
	return PASS3_IDS.duplicate()


static func _pass3_sfx(host: Node, cue: StringName) -> void:
	if host == null or not is_instance_valid(host):
		return
	var sfx = host.get("sfx")
	if sfx != null and sfx.has_method("play_event"):
		sfx.play_event(cue)


static func _pass3_headless(host: Node) -> bool:
	return host == null or not is_instance_valid(host) \
		or DisplayServer.get_name() == "headless" \
		or JUICE.reduce_motion_on(host) \
		or host.get_tree() == null


static func _pass3_hit_flash(host: Node, at: Vector2, art = null, heavy: bool = false) -> void:
	var stem: String = "hit_heavy" if heavy else "hit_light"
	JUICE.play_fx_or_fallback(host, art, stem, at, func() -> void:
		_spawn_burst(host, at, PASS3_STEEL if not heavy else PASS3_BLOOD, 0.14)
	, 3.5 if heavy else 3.0, 16.0, 47)
	_spawn_ring(host, at, PASS3_STEEL, 0.12)


static func _pass3_icon_spr(host: Node, at: Vector2, art, card_id: String, scale_mul: float = 3.0) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.name = "JuicePass3Icon"
	spr.centered = true
	spr.z_index = 50
	spr.top_level = true
	var tex: Texture2D = null
	if art != null and art.has_method("item_tex"):
		tex = art.item_tex(card_id)
	if tex == null:
		var img := Image.create(12, 12, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.85, 0.85, 0.9, 1))
		tex = ImageTexture.create_from_image(img)
	spr.texture = tex
	spr.scale = Vector2(scale_mul, scale_mul)
	host.add_child(spr)
	spr.global_position = at
	return spr


## ---- Melee Strike family ----------------------------------------------------

## Sai: two quick stabs; heavier when Attack is 4 (or opts.heavy).
static func sai_double_stab(host: Node, at: Vector2, art = null, heavy: bool = false) -> void:
	if host == null or not is_instance_valid(host) or at == Vector2.ZERO:
		return
	_pass3_sfx(host, &"item.hit.sai_stab_heavy" if heavy else &"item.hit.sai_stab")
	if _pass3_headless(host):
		_pass3_hit_flash(host, at, art, heavy)
		return
	var start: Vector2 = at + Vector2(-72.0 if not heavy else -96.0, 18.0)
	var spr: Sprite2D = _pass3_icon_spr(host, start, art, "sai", 3.6 if heavy else 3.0)
	spr.rotation = -0.55
	for i in 2:
		if not is_instance_valid(host) or not is_instance_valid(spr):
			break
		var tw: Tween = host.create_tween()
		tw.set_trans(Tween.TRANS_QUAD)
		tw.set_ease(Tween.EASE_IN)
		tw.tween_property(spr, "global_position", at + Vector2(8.0, -4.0), 0.08 if heavy else 0.07)
		tw.parallel().tween_property(spr, "rotation", 0.15, 0.08 if heavy else 0.07)
		await AwaitUtil.bound_tween(host, tw)
		_pass3_hit_flash(host, at, art, heavy and i == 1)
		await JUICE.local_hit_stop(host, Callable(), 1 if not heavy else 2)
		if not is_instance_valid(spr):
			break
		var back: Tween = host.create_tween()
		back.tween_property(spr, "global_position", start + Vector2(float(i) * 10.0, -6.0), 0.05)
		await AwaitUtil.bound_tween(host, back)
	if is_instance_valid(spr):
		spr.queue_free()


## Iron Chain: whip across the enemy; optional latch clink on exact Keep.
static func iron_chain_whip(host: Node, at: Vector2, art = null, latch: bool = false) -> void:
	if host == null or not is_instance_valid(host) or at == Vector2.ZERO:
		return
	_pass3_sfx(host, &"item.hit.iron_chain")
	if _pass3_headless(host):
		_pass3_hit_flash(host, at, art, false)
		if latch:
			_pass3_sfx(host, &"item.fx.iron_chain_latch")
			_spawn_ring(host, at, PASS3_STEEL, 0.1)
		return
	var from: Vector2 = at + Vector2(-110.0, -10.0)
	var spr: Sprite2D = _pass3_icon_spr(host, from, art, "iron_chain", 3.2)
	var mid: Vector2 = (from + at) * 0.5 + Vector2(0.0, -36.0)
	var tw: Tween = host.create_tween()
	var sid: int = spr.get_instance_id()
	tw.tween_method(
		func(t: float) -> void:
			var n := instance_from_id(sid)
			if not (n is Sprite2D):
				return
			var s := n as Sprite2D
			var u := 1.0 - t
			s.global_position = u * u * from + 2.0 * u * t * mid + t * t * at
			s.rotation = t * 2.4,
		0.0, 1.0, 0.26
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await AwaitUtil.bound_tween(host, tw)
	if is_instance_valid(spr):
		spr.queue_free()
	_pass3_hit_flash(host, at, art, false)
	_spawn_burst(host, at, PASS3_STEEL, 0.16)
	if latch:
		_pass3_sfx(host, &"item.fx.iron_chain_latch")
		_spawn_ring(host, at, PASS3_GOLD, 0.18)
		await JUICE.local_hit_stop(host, Callable(), 1)


## Blightblade: flourish → lunge → plain slash_fx. Venom flare + venom SFX only when
## Poison bonus > 0 (read-only — never fire Poison apply, tick, or clear cues).
## Scales: 1–2 small 2.5×/3 drops, 3–4 medium 3.5×/6, 5+ large 4.5×/10.
static func blightblade_strike(
	host: Node,
	at: Vector2,
	art = null,
	poison_bonus: int = 0,
	from: Vector2 = Vector2.ZERO
) -> void:
	if host == null or not is_instance_valid(host) or at == Vector2.ZERO:
		return
	var bonus: int = maxi(0, poison_bonus)
	var start: Vector2 = from if from != Vector2.ZERO else at + Vector2(-110.0, 36.0)
	if _pass3_headless(host) or JUICE.reduce_motion_on(host):
		## Reduce Motion: single slash_fx f2 flash; venom f2 only when bonus > 0.
		var slash_rm: Array = JUICE.fx_frames(art, "blightblade_slash_fx")
		if not slash_rm.is_empty():
			var flash_i: int = mini(2, slash_rm.size() - 1)
			FX_ONESHOT.play(host, [slash_rm[flash_i]], at, 4.0, 16.0, false, 46)
		if bonus > 0:
			_pass3_sfx(host, &"item.hit.blightblade_venom")
			var flare_rm: Array = JUICE.fx_frames(art, "blightblade_venom_flare")
			if not flare_rm.is_empty():
				var fi: int = mini(2, flare_rm.size() - 1)
				var sc_rm: float = _blightblade_venom_scale(bonus)
				FX_ONESHOT.play(host, [flare_rm[fi]], at + Vector2(0.0, -18.0), sc_rm, 15.0, false, 47)
			_blightblade_venom_droplets(host, at, bonus)
		else:
			_pass3_hit_flash(host, at, art, false)
		return
	var flourish: Array = JUICE.fx_frames(art, "blightblade_flourish")
	var blade: AnimatedSprite2D = null
	if not flourish.is_empty():
		blade = FX_ONESHOT.play(host, flourish, start, 3.0, 16.0, false, 48)
	if blade != null:
		blade.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		blade.rotation_degrees = -25.0
		var hop: Tween = host.create_tween()
		hop.set_parallel(true)
		hop.tween_property(blade, "rotation_degrees", 10.0, 0.30).set_trans(Tween.TRANS_SINE)
		hop.tween_property(blade, "global_position:y", start.y - 6.0, 0.15).set_trans(Tween.TRANS_SINE)
		hop.chain().tween_property(blade, "global_position:y", start.y, 0.15).set_trans(Tween.TRANS_SINE)
		await AwaitUtil.bound_tween(host, hop)
		## Hold f4 while lunging to the Monster.
		if is_instance_valid(blade):
			blade.stop()
			if blade.sprite_frames != null and blade.sprite_frames.get_frame_count(&"fx") > 0:
				blade.frame = mini(4, blade.sprite_frames.get_frame_count(&"fx") - 1)
			var lunge_to: Vector2 = at + Vector2(-60.0, 0.0)
			var lunge: Tween = host.create_tween()
			lunge.set_parallel(true)
			lunge.tween_property(blade, "global_position", lunge_to, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			lunge.tween_property(blade, "rotation_degrees", 35.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			await AwaitUtil.bound_tween(host, lunge)
			if is_instance_valid(blade):
				var fade: Tween = host.create_tween()
				fade.tween_property(blade, "modulate:a", 0.0, 0.12)
				fade.tween_callback(func() -> void:
					if is_instance_valid(blade):
						blade.queue_free()
				)
	## Strike crescent on the Monster.
	var slash: Array = JUICE.fx_frames(art, "blightblade_slash_fx")
	if not slash.is_empty():
		var spr: AnimatedSprite2D = FX_ONESHOT.play(host, slash, at, 4.0, 16.0, false, 46)
		if spr != null:
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			spr.rotation_degrees = -20.0
	_pass3_hit_flash(host, at, art, bonus >= 3)
	## Venom layer only when Poison adds damage.
	if bonus > 0:
		_pass3_sfx(host, &"item.hit.blightblade_venom")
		var flare: Array = JUICE.fx_frames(art, "blightblade_venom_flare")
		if not flare.is_empty():
			var sc: float = _blightblade_venom_scale(bonus)
			var flare_spr: AnimatedSprite2D = FX_ONESHOT.play(
				host, flare, at + Vector2(0.0, -18.0), sc, 15.0, false, 47
			)
			if flare_spr != null:
				flare_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_blightblade_venom_droplets(host, at, bonus)
	await JUICE.local_hit_stop(host, Callable(), 2 if bonus >= 5 else 1)


static func _blightblade_venom_scale(bonus: int) -> float:
	if bonus >= 5:
		return 4.5
	if bonus >= 3:
		return 3.5
	return 2.5


static func _blightblade_venom_droplets(host: Node, at: Vector2, bonus: int) -> void:
	if host == null or not is_instance_valid(host):
		return
	var n: int = 3
	if bonus >= 5:
		n = 10
	elif bonus >= 3:
		n = 6
	var parts := CPUParticles2D.new()
	parts.name = "BlightbladeVenomDrops"
	parts.emitting = false
	parts.one_shot = true
	parts.explosiveness = 0.9
	parts.amount = n
	parts.lifetime = 0.35
	parts.direction = Vector2(0, 1)
	parts.spread = 55.0
	parts.initial_velocity_min = 40.0
	parts.initial_velocity_max = 90.0
	parts.gravity = Vector2(0, 220)
	parts.scale_amount_min = 1.4
	parts.scale_amount_max = 2.4
	parts.color = Color("6ab83a")
	host.add_child(parts)
	parts.global_position = at + Vector2(0.0, -10.0)
	parts.emitting = true
	var pid: int = parts.get_instance_id()
	parts.finished.connect(func() -> void:
		JUICE.queue_free_id(pid)
	, CONNECT_ONE_SHOT)
	var tree := host.get_tree()
	if tree != null:
		tree.create_timer(0.8, true).timeout.connect(func() -> void:
			JUICE.queue_free_id(pid)
		)


## Bloody Wraps: red-wrapped punch; intensity scales with missing_hp (0..1+).
static func bloody_wraps_punch(host: Node, at: Vector2, art = null, missing_frac: float = 0.5) -> void:
	if host == null or not is_instance_valid(host) or at == Vector2.ZERO:
		return
	_pass3_sfx(host, &"item.hit.bloody_wraps")
	var heavy: bool = missing_frac >= 0.45
	var blood_a: float = clampf(0.35 + missing_frac * 0.7, 0.35, 1.0)
	if _pass3_headless(host):
		_spawn_burst(host, at, Color(PASS3_BLOOD.r, PASS3_BLOOD.g, PASS3_BLOOD.b, blood_a), 0.14)
		return
	var start: Vector2 = at + Vector2(-80.0, 28.0)
	var spr: Sprite2D = _pass3_icon_spr(host, start, art, "bloody_gauntlets", 3.2 + missing_frac)
	spr.modulate = Color(1.0, 1.0 - missing_frac * 0.35, 1.0 - missing_frac * 0.35, 1.0)
	var tw: Tween = host.create_tween()
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(spr, "global_position", at, 0.14)
	tw.parallel().tween_property(spr, "rotation", 0.35, 0.14)
	await AwaitUtil.bound_tween(host, tw)
	if is_instance_valid(spr):
		spr.queue_free()
	_pass3_hit_flash(host, at, art, heavy)
	_spawn_burst(host, at, Color(PASS3_BLOOD.r, PASS3_BLOOD.g, PASS3_BLOOD.b, blood_a), 0.2)
	await JUICE.local_hit_stop(host, Callable(), 2 if heavy else 1)


## Spiked Shield bash (Attack face).
static func spiked_shield_bash(host: Node, at: Vector2, art = null) -> void:
	if host == null or not is_instance_valid(host) or at == Vector2.ZERO:
		return
	_pass3_sfx(host, &"item.hit.spiked_shield")
	if _pass3_headless(host):
		_pass3_hit_flash(host, at, art, true)
		return
	var start: Vector2 = at + Vector2(-64.0, 0.0)
	var spr: Sprite2D = _pass3_icon_spr(host, start, art, "spiked_shield", 3.4)
	var tw: Tween = host.create_tween()
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(spr, "global_position", at, 0.12)
	tw.parallel().tween_property(spr, "scale", Vector2(4.2, 4.2), 0.12)
	await AwaitUtil.bound_tween(host, tw)
	if is_instance_valid(spr):
		spr.queue_free()
	_pass3_hit_flash(host, at, art, true)
	_spawn_burst(host, at, PASS3_STEEL, 0.18)
	_spawn_ring(host, at, PASS3_STEEL, 0.16)
	await JUICE.local_hit_stop(host, Callable(), 2)


## Crowbar: upgraded pry (larger than the old tiny ring) + optional gold Defeat spark.
static func crowbar_pry_pass3(host: Node, at: Vector2, art = null, defeat: bool = false) -> void:
	if host == null or not is_instance_valid(host) or at == Vector2.ZERO:
		return
	_pass3_sfx(host, &"item.hit.crowbar_pry")
	if _pass3_headless(host):
		_pass3_hit_flash(host, at, art, false)
		if defeat:
			await crowbar_defeat_spark(host, at, art)
		return
	var start: Vector2 = at + Vector2(-70.0, 40.0)
	var spr: Sprite2D = _pass3_icon_spr(host, start, art, "crowbar", 3.5)
	spr.rotation = -0.9
	var tw: Tween = host.create_tween()
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(spr, "global_position", at + Vector2(6.0, -8.0), 0.16)
	tw.parallel().tween_property(spr, "rotation", 0.25, 0.16)
	await AwaitUtil.bound_tween(host, tw)
	if is_instance_valid(spr):
		spr.queue_free()
	_pass3_hit_flash(host, at, art, false)
	_spawn_burst(host, at, PASS3_STEEL, 0.16)
	_spawn_ring(host, at, PASS3_STEEL, 0.18)
	await JUICE.local_hit_stop(host, Callable(), 1)
	if defeat:
		await crowbar_defeat_spark(host, at, art)


## Fangs: hit flash, then big bite + red drops flying to hub hearts.
static func fangs_bite_drain(host: Node, at: Vector2, hub: Vector2, art = null) -> void:
	if host == null or not is_instance_valid(host) or at == Vector2.ZERO:
		return
	_pass3_sfx(host, &"item.hit.fangs_bite")
	if _pass3_headless(host):
		_pass3_hit_flash(host, at, art, true)
		_pass3_sfx(host, &"item.fx.fangs_drain")
		return
	_pass3_hit_flash(host, at, art, true)
	await JUICE.local_hit_stop(host, Callable(), 1)
	var bite: Sprite2D = _pass3_icon_spr(host, at + Vector2(0.0, -50.0), art, "fangs", 4.2)
	bite.modulate = Color(1.0, 0.55, 0.55, 1.0)
	var tw: Tween = host.create_tween()
	tw.tween_property(bite, "global_position", at, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(bite, "scale", Vector2(5.0, 5.0), 0.12)
	await AwaitUtil.bound_tween(host, tw)
	if is_instance_valid(bite):
		bite.queue_free()
	_spawn_burst(host, at, PASS3_BLOOD, 0.22)
	_pass3_sfx(host, &"item.fx.fangs_drain")
	var dest: Vector2 = hub if hub != Vector2.ZERO else at + Vector2(0.0, 120.0)
	for i in 4:
		var drop := ColorRect.new()
		drop.name = "JuiceFangsDrop"
		drop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		drop.color = PASS3_BLOOD
		drop.size = Vector2(7, 9)
		drop.z_index = 51
		drop.top_level = true
		host.add_child(drop)
		var from: Vector2 = at + Vector2(float(i - 1.5) * 10.0, float(i % 2) * 6.0)
		drop.global_position = from
		var ctrl: Vector2 = (from + dest) * 0.5 + Vector2(float(i - 1) * 20.0, -48.0)
		var dtw: Tween = host.create_tween()
		var did: int = drop.get_instance_id()
		dtw.tween_method(
			func(t: float) -> void:
				var n := instance_from_id(did)
				if not (n is ColorRect):
					return
				var m := n as ColorRect
				m.global_position = JUICE.bezier2(from, ctrl, dest, t) - m.size * 0.5
				m.modulate.a = 1.0 - t * 0.35,
			0.0, 1.0, 0.32 + float(i) * 0.03
		)
		dtw.tween_callback(JUICE.queue_free_id.bind(did))
	await host.get_tree().create_timer(0.28).timeout


## ---- Arrow & Glass Shot family ---------------------------------------------

static func _pass3_projectile_flight(
	host: Node,
	from: Vector2,
	to: Vector2,
	art,
	card_id: String,
	trail_col: Color,
	scale_mul: float,
	hit_cue: StringName,
	shatter: bool = false
) -> void:
	if host == null or not is_instance_valid(host):
		return
	_pass3_sfx(host, hit_cue)
	if _pass3_headless(host) or from == Vector2.ZERO or to == Vector2.ZERO:
		_pass3_hit_flash(host, to if to != Vector2.ZERO else from, art, shatter)
		if shatter:
			_spawn_burst(host, to if to != Vector2.ZERO else from, PASS3_GLASS, 0.16)
		return
	var frames: Array = JUICE.fx_frames(art, "arrow_flight")
	var spr: Node2D = null
	if not frames.is_empty():
		spr = FX_ONESHOT.play(host, frames, from, scale_mul, 14.0, true, 46)
	if spr == null:
		spr = _pass3_icon_spr(host, from, art, card_id, scale_mul)
	if spr == null:
		return
	spr.rotation = (to - from).angle()
	## Scrap / glass trail motes.
	for i in 5:
		var mote := ColorRect.new()
		mote.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mote.color = Color(trail_col.r, trail_col.g, trail_col.b, 0.75)
		mote.size = Vector2(4, 4)
		mote.z_index = 45
		mote.top_level = true
		host.add_child(mote)
		mote.global_position = from + Vector2(float(i) * -6.0, float((i % 3) - 1) * 4.0)
		var mtw: Tween = host.create_tween()
		var mid: int = mote.get_instance_id()
		mtw.tween_property(mote, "global_position", to + Vector2(float(i - 2) * 8.0, float(i % 2) * 10.0), 0.30)
		mtw.parallel().tween_property(mote, "modulate:a", 0.0, 0.30)
		mtw.tween_callback(JUICE.queue_free_id.bind(mid))
	var tw: Tween = host.create_tween()
	tw.tween_property(spr, "global_position", to, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await AwaitUtil.bound_tween(host, tw)
	if is_instance_valid(spr):
		spr.queue_free()
	_pass3_hit_flash(host, to, art, shatter)
	if shatter:
		_spawn_burst(host, to, PASS3_GLASS, 0.22)
		_spawn_ring(host, to, PASS3_GLASS, 0.16)
	else:
		_spawn_burst(host, to, trail_col, 0.14)


static func arrow_head_shot(host: Node, from: Vector2, to: Vector2, hub: Vector2, art = null) -> void:
	await _pass3_projectile_flight(host, from, to, art, "arrow_head", PASS3_BLOOD, 4.0, &"item.hit.arrow_head", false)
	_pass3_sfx(host, &"item.fx.arrow_head_self")
	if _pass3_headless(host):
		return
	var drip_at: Vector2 = hub if hub != Vector2.ZERO else from
	_spawn_burst(host, drip_at, PASS3_BLOOD, 0.12)
	_crimson_tick(host, drip_at)


static func shrapnel_bow_shot(host: Node, from: Vector2, to: Vector2, art = null, card_id: String = "shrapnel_crossbow") -> void:
	await _pass3_projectile_flight(host, from, to, art, card_id, PASS3_SCRAP, 3.6, &"item.hit.shrapnel_bow", false)


static func glass_shard_shot(host: Node, from: Vector2, to: Vector2, art = null, size: String = "big") -> void:
	var card_id: String = "glass_cannon"
	var cue: StringName = &"item.hit.glass_big"
	var sc: float = 4.4
	match size:
		"med", "medium":
			card_id = "medium_shard"
			cue = &"item.hit.glass_med"
			sc = 3.4
		"small":
			card_id = "small_shard"
			cue = &"item.hit.glass_small"
			sc = 2.6
		"big_shard":
			card_id = "big_shard"
			cue = &"item.hit.glass_big"
			sc = 3.8
		_:
			pass
	await _pass3_projectile_flight(host, from, to, art, card_id, PASS3_GLASS, sc, cue, true)


## ---- Defeat Finishers -------------------------------------------------------

## Grandpa's Lantern: warm glow sweep, then snuff each picked seat.
static func tithe_lantern_sweep(host: Node, targets: Array, art = null) -> void:
	if host == null or not is_instance_valid(host):
		return
	_pass3_sfx(host, &"item.fx.tithe_lantern_sweep")
	var pts: Array[Vector2] = []
	for raw in targets:
		if typeof(raw) == TYPE_VECTOR2 and (raw as Vector2) != Vector2.ZERO:
			pts.append(raw as Vector2)
	if pts.is_empty():
		return
	if _pass3_headless(host):
		for p in pts:
			_pass3_sfx(host, &"item.fx.tithe_lantern_snuff")
			_spawn_ring(host, p, PASS3_WARM, 0.1)
		return
	## Sweep glow across all targets first.
	for p in pts:
		_spawn_ring(host, p, PASS3_WARM, 0.22)
		var glow: Sprite2D = _pass3_icon_spr(host, p, art, "tithe_lantern", 3.0)
		glow.modulate = Color(1.0, 0.85, 0.45, 0.9)
		var tw: Tween = host.create_tween()
		tw.tween_property(glow, "scale", Vector2(4.5, 4.5), 0.18)
		tw.parallel().tween_property(glow, "modulate:a", 0.0, 0.22)
		tw.tween_callback(JUICE.queue_free_id.bind(glow.get_instance_id()))
	await host.get_tree().create_timer(0.2).timeout
	for p in pts:
		if not is_instance_valid(host):
			return
		_pass3_sfx(host, &"item.fx.tithe_lantern_snuff")
		_spawn_burst(host, p, PASS3_WARM, 0.16)
		await JUICE.local_hit_stop(host, Callable(), 1)
		if host.get_tree() != null:
			await host.get_tree().create_timer(0.08).timeout


## Padlock: drop onto dungeon deck center, snap shut.
static func padlock_deck_snap(host: Node, deck_at: Vector2, art = null) -> void:
	if host == null or not is_instance_valid(host):
		return
	var at: Vector2 = deck_at if deck_at != Vector2.ZERO else Vector2(840, 200)
	_pass3_sfx(host, &"item.fx.padlock_drop")
	if _pass3_headless(host):
		_pass3_sfx(host, &"item.fx.padlock_snap")
		_spawn_ring(host, at, PASS3_STEEL, 0.12)
		return
	var start: Vector2 = at + Vector2(0.0, -120.0)
	var spr: Sprite2D = _pass3_icon_spr(host, start, art, "padlock", 3.8)
	var tw: Tween = host.create_tween()
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(spr, "global_position", at, 0.22)
	tw.parallel().tween_property(spr, "rotation", 0.35, 0.22)
	await AwaitUtil.bound_tween(host, tw)
	_pass3_sfx(host, &"item.fx.padlock_snap")
	_spawn_burst(host, at, PASS3_STEEL, 0.18)
	_spawn_ring(host, at, PASS3_STEEL, 0.16)
	var snap: Tween = host.create_tween()
	snap.tween_property(spr, "scale", Vector2(4.4, 4.4), 0.06)
	snap.tween_property(spr, "scale", Vector2(3.2, 3.2), 0.08)
	snap.tween_property(spr, "modulate:a", 0.0, 0.12)
	await AwaitUtil.bound_tween(host, snap)
	if is_instance_valid(spr):
		spr.queue_free()


## ---- Buff / Trick / Arcane --------------------------------------------------

## Warhorn: blast wave + floating +3 Attack label.
static func warhorn_blast(host: Node, at: Vector2, art = null) -> void:
	if host == null or not is_instance_valid(host) or at == Vector2.ZERO:
		return
	_pass3_sfx(host, &"item.fx.warhorn_blast")
	if _pass3_headless(host):
		_spawn_ring(host, at, PASS3_BLOOD, 0.12)
		return
	var spr: Sprite2D = _pass3_icon_spr(host, at + Vector2(-80.0, 0.0), art, "warhorn", 3.4)
	var tw: Tween = host.create_tween()
	tw.tween_property(spr, "global_position", at, 0.16)
	await AwaitUtil.bound_tween(host, tw)
	if is_instance_valid(spr):
		spr.queue_free()
	_spawn_ring(host, at, PASS3_BLOOD, 0.28)
	_spawn_ring(host, at, PASS3_WARM, 0.22)
	var label := Label.new()
	label.name = "JuiceWarhornPlus"
	label.text = "+3 Attack"
	label.z_index = 55
	label.top_level = true
	label.modulate = PASS3_BLOOD
	label.add_theme_font_size_override("font_size", 22)
	host.add_child(label)
	label.global_position = at + Vector2(-36.0, -24.0)
	var ltw: Tween = host.create_tween()
	ltw.tween_property(label, "global_position", at + Vector2(-36.0, -64.0), 0.4)
	ltw.parallel().tween_property(label, "modulate:a", 0.0, 0.4)
	ltw.tween_callback(JUICE.queue_free_id.bind(label.get_instance_id()))
	await host.get_tree().create_timer(0.2).timeout


## Rubber Vest bounce ring (pairs with existing bounce SFX in main).
static func rubber_vest_ring(host: Node, at: Vector2, art = null) -> void:
	if host == null or not is_instance_valid(host) or at == Vector2.ZERO:
		return
	## Bounce cue is played by caller (item.bounce.rubber_vest); keep visual here.
	if _pass3_headless(host):
		_spawn_ring(host, at, PASS3_RUBBER, 0.12)
		return
	_spawn_ring(host, at, PASS3_RUBBER, 0.28)
	var spr: Sprite2D = _pass3_icon_spr(host, at, art, "rubber_vest", 3.0)
	spr.modulate = Color(1.0, 0.75, 0.7, 0.95)
	var tw: Tween = host.create_tween()
	tw.tween_property(spr, "scale", Vector2(4.8, 4.8), 0.18).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(spr, "modulate:a", 0.0, 0.28)
	tw.tween_callback(JUICE.queue_free_id.bind(spr.get_instance_id()))
	await host.get_tree().create_timer(0.18).timeout


## Flying Saucer's delayed Block landing: the saucer drops onto the Block shield, a blue
## ring opens and "+N" rises off it.
static func saucer_block_arrive(host: Node, at: Vector2, n: int, art = null) -> void:
	if host == null or not is_instance_valid(host) or at == Vector2.ZERO:
		return
	if _pass3_headless(host):
		return
	var blue := Color("7fc8ff")
	if JUICE.reduce_motion_on(host):
		_spawn_ring(host, at, blue, 0.2)
		return
	var layer := CanvasLayer.new()
	layer.name = "SaucerBlockArriveFx"
	layer.layer = 64
	host.add_child(layer)
	var spr := Sprite2D.new()
	spr.centered = true
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if art != null and art.has_method("item_tex"):
		spr.texture = art.item_tex("flying_saucer")
	## About the size of the shield it lands on, whatever size the picture is drawn at.
	var k: float = 1.0
	if spr.texture != null and spr.texture.get_width() > 0:
		k = 60.0 / float(spr.texture.get_width())
	spr.scale = Vector2(k, k)
	spr.position = at + Vector2(0.0, -130.0)
	spr.modulate = Color(1, 1, 1, 0.0)
	layer.add_child(spr)
	var label := Label.new()
	label.text = "+%d" % maxi(0, n)
	label.add_theme_font_size_override("font_size", 34)
	label.add_theme_color_override("font_color", Color("d8f0ff"))
	label.add_theme_color_override("font_outline_color", Color("100e0c"))
	label.add_theme_constant_override("outline_size", 8)
	label.size = Vector2(120.0, 44.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = at + Vector2(-60.0, -96.0)
	label.modulate = Color(1, 1, 1, 0.0)
	layer.add_child(label)
	var tw: Tween = host.create_tween()
	tw.tween_property(spr, "modulate:a", 1.0, 0.08)
	tw.parallel().tween_property(spr, "position", at + Vector2(0.0, -40.0), 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if is_instance_valid(host):
			_spawn_ring(host, at, blue, 0.34)
			_spawn_burst(host, at, blue, 0.16)
	)
	tw.tween_property(label, "modulate:a", 1.0, 0.06)
	tw.parallel().tween_property(spr, "scale", Vector2(k * 1.18, k * 1.18), 0.10)
	tw.tween_property(label, "position", at + Vector2(-60.0, -132.0), 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(spr, "modulate:a", 0.0, 0.40)
	tw.tween_property(label, "modulate:a", 0.0, 0.16)
	tw.tween_callback(JUICE.queue_free_id.bind(layer.get_instance_id()))
	## Hand back once the saucer has touched down; the "+N" keeps rising over the gain.
	await host.get_tree().create_timer(0.36).timeout


## Blood Pact: crimson tether between hub and enemy, both chip.
static func blood_pact_tether(host: Node, from: Vector2, to: Vector2, art = null) -> void:
	if host == null or not is_instance_valid(host):
		return
	_pass3_sfx(host, &"item.fx.blood_pact")
	if _pass3_headless(host) or from == Vector2.ZERO or to == Vector2.ZERO:
		_spawn_burst(host, from, PASS3_BLOOD, 0.1)
		_spawn_burst(host, to, PASS3_BLOOD, 0.1)
		return
	var line := Line2D.new()
	line.name = "JuiceBloodPact"
	line.width = 4.0
	line.default_color = Color(PASS3_BLOOD.r, PASS3_BLOOD.g, PASS3_BLOOD.b, 0.9)
	line.z_index = 48
	line.top_level = true
	line.points = PackedVector2Array([from, to])
	host.add_child(line)
	_spawn_burst(host, from, PASS3_BLOOD, 0.14)
	_spawn_burst(host, to, PASS3_BLOOD, 0.14)
	var tw: Tween = host.create_tween()
	tw.tween_property(line, "modulate:a", 0.0, 0.36)
	tw.tween_callback(JUICE.queue_free_id.bind(line.get_instance_id()))
	await host.get_tree().create_timer(0.2).timeout


## Ale Flagon: mug tip + splash heal on both.
static func ale_flagon_splash(host: Node, from: Vector2, to: Vector2, art = null) -> void:
	if host == null or not is_instance_valid(host):
		return
	_pass3_sfx(host, &"item.fx.ale_flagon")
	if _pass3_headless(host):
		_spawn_burst(host, from if from != Vector2.ZERO else to, PASS3_ALE, 0.1)
		return
	var at: Vector2 = from if from != Vector2.ZERO else to
	var spr: Sprite2D = _pass3_icon_spr(host, at, art, "ale_flagon", 3.2)
	var tw: Tween = host.create_tween()
	tw.tween_property(spr, "rotation", 0.9, 0.16)
	tw.parallel().tween_property(spr, "global_position", at + Vector2(12.0, 8.0), 0.16)
	await AwaitUtil.bound_tween(host, tw)
	if is_instance_valid(spr):
		spr.queue_free()
	_spawn_burst(host, at, PASS3_ALE, 0.18)
	if to != Vector2.ZERO and to != at:
		_spawn_burst(host, to, PASS3_ALE, 0.16)
	_spawn_ring(host, at, PASS3_GOLD, 0.14)


## Grimoire: tome snaps open, then arcane echo blast of their Attack.
static func grimoire_echo_blast(host: Node, at: Vector2, art = null) -> void:
	if host == null or not is_instance_valid(host) or at == Vector2.ZERO:
		return
	_pass3_sfx(host, &"item.fx.grimoire_snap")
	if _pass3_headless(host):
		_pass3_sfx(host, &"item.fx.grimoire_echo")
		_spawn_burst(host, at, PASS3_ARCANE, 0.14)
		return
	var spr: Sprite2D = _pass3_icon_spr(host, at + Vector2(0.0, -40.0), art, "grimoire", 3.6)
	spr.modulate = Color(1.0, 0.9, 0.55, 1.0)
	var tw: Tween = host.create_tween()
	tw.tween_property(spr, "global_position", at, 0.12)
	tw.parallel().tween_property(spr, "scale", Vector2(4.4, 4.4), 0.12)
	await AwaitUtil.bound_tween(host, tw)
	_pass3_sfx(host, &"item.fx.grimoire_echo")
	_spawn_burst(host, at, PASS3_ARCANE, 0.24)
	_spawn_ring(host, at, PASS3_ARCANE, 0.2)
	_pass3_hit_flash(host, at, art, true)
	var fade: Tween = host.create_tween()
	fade.tween_property(spr, "modulate:a", 0.0, 0.18)
	fade.tween_callback(JUICE.queue_free_id.bind(spr.get_instance_id()))
	await JUICE.local_hit_stop(host, Callable(), 2)


## Dispatch helper used by selftests / callers that only have a card id.
static func pass3_play(
	host: Node,
	card_id: String,
	at: Vector2,
	art = null,
	opts: Dictionary = {}
) -> void:
	var cid: String = str(card_id).strip_edges()
	var from: Vector2 = opts.get("from", at + Vector2(-120.0, 20.0)) as Vector2
	var hub: Vector2 = opts.get("hub", Vector2.ZERO) as Vector2
	match cid:
		"sai":
			await sai_double_stab(host, at, art, bool(opts.get("heavy", false)))
		"iron_chain":
			await iron_chain_whip(host, at, art, bool(opts.get("latch", false)))
		"bloody_gauntlets":
			await bloody_wraps_punch(host, at, art, float(opts.get("missing_frac", 0.5)))
		"spiked_shield":
			await spiked_shield_bash(host, at, art)
		"crowbar":
			await crowbar_pry_pass3(host, at, art, bool(opts.get("defeat", false)))
		"fangs":
			await fangs_bite_drain(host, at, hub, art)
		"arrow_head":
			await arrow_head_shot(host, from, at, hub, art)
		"shrapnel_crossbow", "shrapnel_longbow":
			await shrapnel_bow_shot(host, from, at, art, cid)
		"glass_cannon":
			await glass_shard_shot(host, from, at, art, "big")
		"big_shard":
			await glass_shard_shot(host, from, at, art, "big_shard")
		"medium_shard":
			await glass_shard_shot(host, from, at, art, "med")
		"small_shard":
			await glass_shard_shot(host, from, at, art, "small")
		"tithe_lantern":
			var targets: Array = opts.get("targets", [at])
			await tithe_lantern_sweep(host, targets, art)
		"padlock":
			await padlock_deck_snap(host, at, art)
		"warhorn":
			await warhorn_blast(host, at, art)
		"rubber_vest":
			await rubber_vest_ring(host, at, art)
		"blood_pact":
			await blood_pact_tether(host, hub if hub != Vector2.ZERO else from, at, art)
		"ale_flagon":
			await ale_flagon_splash(host, hub if hub != Vector2.ZERO else from, at, art)
		"grimoire":
			await grimoire_echo_blast(host, at, art)
		_:
			pass
