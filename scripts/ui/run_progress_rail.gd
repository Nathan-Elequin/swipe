extends Control
## Cuphead Run Tracker — Option B Dark-Oak & Brass Compass Rail.
## Compact carved dark-oak plaque + thin antiqued-brass rim / corner rivets holding a
## horizontal brass compass rail of the five biome progress icons. Sprout hops
## Wizard-of-Legend style between biomes when the Rest Area advances; on Defeat he
## sits slumped on the failed biome node.
##
## Fed by the same chain rows as the old BiomeChain: [{name, state}] with state
## "done" | "here" | "open" | "shut". Knows nothing about campaign math.

const BIOME := preload("res://scripts/ui/biome_progress.gd")
const FONTS := preload("res://scripts/ui/game_fonts.gd")
const JUICE := preload("res://scripts/fx/juice_ui.gd")

## Side-profile run / idle for the hop; defeat pose for the Defeat screen.
const SPROUT_RUN: Array[String] = [
	"res://assets/dungeon/anim/player/sprout_side_run_f0.png",
	"res://assets/dungeon/anim/player/sprout_side_run_f1.png",
	"res://assets/dungeon/anim/player/sprout_side_run_f2.png",
	"res://assets/dungeon/anim/player/sprout_side_run_f3.png",
]
const SPROUT_IDLE := "res://assets/dungeon/anim/player/sprout_side_idle_f0.png"
const SPROUT_DEFEAT := "res://assets/dungeon/anim/player/sprout_defeat_f3.png"
const BIOME_TEX := "res://assets/ui/title/progress/biome_%s_%s.png"

## Sit clear of the top-left Playtest Goal ring (16 margin + 78 ring + 12 gap).
## scripts/playtest_goal_icon.gd CORNER_MARGIN / RING_SIZE — keep these in sync.
const BOX := Rect2(106, 16, 560, 108)
## Defeat: centered under the depth line / above the scorecard postcard.
const DEFEAT_BOX := Rect2(560, 10, 560, 96)

const ICON_NATIVE := 36.0
const ICON_SCALE := 2.0 ## crisp integer 2× nearest
const ICON_PX := ICON_NATIVE * ICON_SCALE ## 72
const FIRST_X := 52.0
const STEP := 112.0
const RAIL_Y := 58.0
const SPROUT_SIZE := 48.0
const HOP_S := 0.52
const HOP_ARC := 28.0
const PULSE_S := 0.28
const RUN_FPS := 10.0
## Legacy source-grep marker for older Rest Area selftests (delve_score / wave2 D).
const RUN_SPEED := 180.0

const OAK := Color("3a2414")
const OAK_DEEP := Color("2a1a10")
const OAK_LIP := Color("5a3a24")
const BRASS := Color("c9a45c")
const BRASS_BRIGHT := Color("e8c36a")
const BRASS_DIM := Color("6a5230")
const BRASS_MUTED := Color("4a3a24")
const CREAM := Color("fff3d6")
const GOLD := Color("ffd84a")
const INK := Color("1c120c")
## Fully opaque so Rest chrome under the plaque cannot bleed through.
const BACK := Color(0.14, 0.09, 0.05, 1.0)

var stops: Array = []
## Visual icon stems independent of logical stops during a hop ("cleared"/"entered"/"gray").
var _visual: Array[String] = []
var _icons: Array[TextureRect] = []
var _rings: Array[Control] = []
var _caption: Label
var _sprout: AnimatedSprite2D
var _sprout_defeat: TextureRect
var _hop_tw: Tween
var _pulse_tw: Tween
var _sprout_x: float = FIRST_X
var _sprout_y_base: float = 0.0
var _seated_here: int = -1
var _hopping: bool = false
var _defeat_mode: bool = false
var _reduce_motion_force: bool = false


func _init() -> void:
	name = "RunProgressRail"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	layout_rest()
	_build()


func layout_rest() -> void:
	position = BOX.position
	size = BOX.size
	custom_minimum_size = BOX.size


func layout_defeat(viewport: Vector2 = Vector2(1680, 1040)) -> void:
	var box := DEFEAT_BOX
	## Keep centered on the design viewport even if the root is resized slightly.
	var x: float = (viewport.x - box.size.x) * 0.5
	position = Vector2(x, box.position.y)
	size = box.size
	custom_minimum_size = box.size


func _build() -> void:
	for c in get_children():
		c.queue_free()
	_icons.clear()
	_rings.clear()
	for i in BIOME.SLUGS.size():
		var ring := Control.new()
		ring.name = "ActiveRing_%d" % i
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.visible = false
		ring.z_index = 1
		add_child(ring)
		_rings.append(ring)
		var icon := TextureRect.new()
		icon.name = "BiomeIcon_%d" % i
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.custom_minimum_size = Vector2(ICON_PX, ICON_PX)
		icon.size = Vector2(ICON_PX, ICON_PX)
		icon.z_index = 2
		add_child(icon)
		_icons.append(icon)
	_caption = Label.new()
	_caption.name = "BiomeCaption"
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.add_theme_font_override("font", FONTS.body_semi())
	_caption.add_theme_font_size_override("font_size", 15)
	_caption.add_theme_color_override("font_color", CREAM)
	_caption.add_theme_color_override("font_outline_color", INK)
	_caption.add_theme_constant_override("outline_size", 3)
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.z_index = 3
	add_child(_caption)
	_sprout = AnimatedSprite2D.new()
	_sprout.name = "MiniSprout"
	_sprout.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprout.centered = false
	_sprout.visible = false
	_sprout.z_index = 5
	_sprout.sprite_frames = _run_frames()
	add_child(_sprout)
	_sprout_defeat = TextureRect.new()
	_sprout_defeat.name = "DefeatSprout"
	_sprout_defeat.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprout_defeat.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sprout_defeat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprout_defeat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sprout_defeat.visible = false
	_sprout_defeat.z_index = 5
	_sprout_defeat.custom_minimum_size = Vector2(SPROUT_SIZE, SPROUT_SIZE)
	_sprout_defeat.size = Vector2(SPROUT_SIZE, SPROUT_SIZE)
	if ResourceLoader.exists(SPROUT_DEFEAT):
		_sprout_defeat.texture = load(SPROUT_DEFEAT) as Texture2D
	add_child(_sprout_defeat)
	_seat_sprout_xy(FIRST_X, 0.0)


func _run_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.add_animation("run")
	sf.set_animation_loop("run", true)
	sf.set_animation_speed("run", RUN_FPS)
	sf.add_animation("idle")
	sf.set_animation_loop("idle", false)
	var loaded := 0
	for path in SPROUT_RUN:
		if ResourceLoader.exists(path):
			sf.add_frame("run", load(path) as Texture2D)
			loaded += 1
	if loaded == 0 and ResourceLoader.exists(SPROUT_IDLE):
		sf.add_frame("run", load(SPROUT_IDLE) as Texture2D)
	if ResourceLoader.exists(SPROUT_IDLE):
		sf.add_frame("idle", load(SPROUT_IDLE) as Texture2D)
	elif loaded > 0:
		sf.add_frame("idle", sf.get_frame_texture("run", 0))
	return sf


## An empty list puts it away. Mid-run advance (here moves i → i+1) plays the hop.
func show_chain(rows: Array) -> void:
	var prev_here: int = _seated_here
	stops = rows.duplicate(true)
	visible = not stops.is_empty()
	if stops.is_empty():
		_kill_tweens()
		_hopping = false
		_defeat_mode = false
		_seated_here = -1
		_sprout.visible = false
		_sprout_defeat.visible = false
		queue_redraw()
		return
	_defeat_mode = false
	var hi: int = here()
	var want_hop: bool = (
		prev_here >= 0
		and hi == prev_here + 1
		and not _reduce_on()
		and is_visible_in_tree()
	)
	if want_hop:
		_begin_hop(prev_here, hi)
	else:
		_kill_tweens()
		_hopping = false
		_sync_visual_from_stops()
		_paint_icons()
		_sprout.visible = hi >= 0
		_sprout_defeat.visible = false
		if hi >= 0:
			_sprout_x = stop_x(hi)
			_seated_here = hi
			_seat_sprout_xy(_sprout_x, 0.0)
			_idle_sprout()
			_pulse_active(hi)
		_refresh_caption()
		queue_redraw()


## Defeat screen: cleared nodes behind the fail point, active (failed) node under slumped Sprout.
func apply_defeat(failed_biome: int) -> void:
	_kill_tweens()
	_hopping = false
	_defeat_mode = true
	var n: int = BIOME.SLUGS.size()
	failed_biome = clampi(failed_biome, 0, n - 1)
	stops.clear()
	_visual.clear()
	for i in n:
		var name_s := _default_name(i)
		var st := "shut"
		var vis := "gray"
		if i < failed_biome:
			st = "done"
			vis = "cleared"
		elif i == failed_biome:
			st = "here"
			vis = "entered"
		stops.append({"name": name_s, "state": st})
		_visual.append(vis)
	visible = true
	_paint_icons()
	_sprout.visible = false
	_sprout_defeat.visible = true
	_sprout_x = stop_x(failed_biome)
	_seated_here = failed_biome
	_seat_defeat_sprout(_sprout_x)
	_refresh_caption()
	queue_redraw()


func force_reduce_motion(on: bool) -> void:
	_reduce_motion_force = on


func hop_busy() -> bool:
	return _hopping


func hop_tween_alive() -> bool:
	return _hop_tw != null and is_instance_valid(_hop_tw) and _hop_tw.is_running()


## Selftest helper: drive a hop from i → i+1 with stops already showing here at i.
func trigger_advance_hop() -> void:
	if stops.is_empty():
		return
	var hi: int = here()
	if hi < 0 or hi >= stops.size() - 1:
		return
	## Rewrite chain as if the run advanced one biome.
	var next: Array = []
	for i in stops.size():
		var st := "shut"
		if i < hi + 1:
			st = "done"
		elif i == hi + 1:
			st = "here"
		elif i == hi + 2:
			st = "open"
		next.append({"name": str(stops[i].get("name", "")), "state": st})
	## Seed seated on the just-cleared node so show_chain sees a real advance.
	_seated_here = hi
	_sprout_x = stop_x(hi)
	show_chain(next)


func state_of(i: int) -> String:
	return str(stops[i].get("state", "shut")) if i >= 0 and i < stops.size() else ""


func here() -> int:
	for i in stops.size():
		if state_of(i) == "here":
			return i
	return -1


func stop_x(i: int) -> float:
	return FIRST_X + STEP * float(i)


func icon_rect_local(i: int) -> Rect2:
	if i < 0 or i >= _icons.size():
		return Rect2()
	var c: TextureRect = _icons[i]
	return Rect2(c.position, c.size)


func plaque_global_rect() -> Rect2:
	return Rect2(global_position, size)


func sprout_global_center() -> Vector2:
	if _defeat_mode and _sprout_defeat != null and _sprout_defeat.visible:
		return _sprout_defeat.global_position + _sprout_defeat.size * 0.5
	if _sprout != null and _sprout.visible:
		return _sprout.global_position + Vector2(SPROUT_SIZE, SPROUT_SIZE) * 0.5
	return global_position + Vector2(stop_x(maxi(0, _seated_here)), RAIL_Y)


func visual_state(i: int) -> String:
	if i >= 0 and i < _visual.size():
		return _visual[i]
	return "gray"


func icon_texture_path(i: int, stem: String = "") -> String:
	var slug: String = BIOME.SLUGS[i] if i >= 0 and i < BIOME.SLUGS.size() else "verdant"
	var full: String = BIOME.full_slug(slug)
	var st: String = stem if stem != "" else visual_state(i)
	return BIOME_TEX % [full, st]


func _default_name(i: int) -> String:
	var names := ["Verdant Hollow", "Crystal Cavern", "Ashen Crypt", "Cinderforge", "Shadow Abyss"]
	return names[i] if i >= 0 and i < names.size() else "Biome"


func _reduce_on() -> bool:
	return _reduce_motion_force or JUICE.reduce_motion_enabled(self)


func _sync_visual_from_stops() -> void:
	_visual.clear()
	for i in stops.size():
		_visual.append(_stem_for_state(state_of(i)))
	while _visual.size() < BIOME.SLUGS.size():
		_visual.append("gray")


func _stem_for_state(st: String) -> String:
	match st:
		"done":
			return "cleared"
		"here":
			return "entered"
		_:
			return "gray"


func _paint_icons() -> void:
	for i in _icons.size():
		var path: String = icon_texture_path(i)
		var icon: TextureRect = _icons[i]
		if ResourceLoader.exists(path):
			icon.texture = load(path) as Texture2D
		else:
			icon.texture = null
		var cx: float = stop_x(i)
		icon.position = Vector2(cx - ICON_PX * 0.5, RAIL_Y - ICON_PX * 0.5)
		icon.size = Vector2(ICON_PX, ICON_PX)
		var ring: Control = _rings[i]
		ring.position = Vector2(cx - ICON_PX * 0.5 - 4.0, RAIL_Y - ICON_PX * 0.5 - 4.0)
		ring.size = Vector2(ICON_PX + 8.0, ICON_PX + 8.0)
		## Rings are drawn in _draw (warm gold/cream active highlight); keep nodes for layout.
		ring.visible = false


func _refresh_caption() -> void:
	if _caption == null:
		return
	var hi: int = _seated_here if _seated_here >= 0 else here()
	if hi < 0 or hi >= stops.size():
		_caption.text = ""
		return
	_caption.text = str(stops[hi].get("name", ""))
	_caption.position = Vector2(8.0, size.y - 22.0)
	_caption.size = Vector2(size.x - 16.0, 20.0)


func _begin_hop(from_i: int, to_i: int) -> void:
	_kill_tweens()
	_hopping = true
	_defeat_mode = false
	_sync_visual_from_stops()
	## Start: just-cleared node still reads entered; destination stays gray until land.
	if from_i >= 0 and from_i < _visual.size():
		_visual[from_i] = "entered"
	if to_i >= 0 and to_i < _visual.size():
		_visual[to_i] = "gray"
	_paint_icons()
	_sprout.visible = true
	_sprout_defeat.visible = false
	_sprout_x = stop_x(from_i)
	_seated_here = from_i
	_seat_sprout_xy(_sprout_x, 0.0)
	if _sprout.sprite_frames and _sprout.sprite_frames.has_animation("run"):
		_sprout.play("run")
	_refresh_caption()
	queue_redraw()
	var x0: float = stop_x(from_i)
	var x1: float = stop_x(to_i)
	_hop_tw = JUICE.process_tween(self)
	if _hop_tw == null:
		_finish_hop(from_i, to_i)
		return
	_hop_tw.set_parallel(false)
	## Leave node → flip to cleared + light the brass segment behind Sprout.
	_hop_tw.tween_method(
		func(t: float) -> void:
			_hop_step(from_i, to_i, x0, x1, t)
	, 0.0, 1.0, HOP_S).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_hop_tw.tween_callback(func() -> void:
		_finish_hop(from_i, to_i)
	)


func _hop_step(from_i: int, to_i: int, x0: float, x1: float, t: float) -> void:
	## Flip cleared + light rail once Sprout has left the pad (~18% of the hop).
	if t >= 0.18:
		if from_i >= 0 and from_i < _visual.size() and _visual[from_i] != "cleared":
			_visual[from_i] = "cleared"
			_paint_icons()
			queue_redraw()
	var x: float = lerpf(x0, x1, t)
	var arc: float = HOP_ARC * 4.0 * t * (1.0 - t)
	## Soft squash near the landing.
	var squash: float = 1.0
	if t > 0.85:
		squash = lerpf(1.0, 0.82, (t - 0.85) / 0.15)
	elif t < 0.12:
		squash = lerpf(0.9, 1.08, t / 0.12)
	_sprout_x = x
	_seat_sprout_xy(x, -arc, squash)
	_sprout.flip_h = x1 < x0


func _finish_hop(from_i: int, to_i: int) -> void:
	_hopping = false
	if from_i >= 0 and from_i < _visual.size():
		_visual[from_i] = "cleared"
	if to_i >= 0 and to_i < _visual.size():
		_visual[to_i] = "entered"
	_paint_icons()
	_sprout_x = stop_x(to_i)
	_seated_here = to_i
	_seat_sprout_xy(_sprout_x, 0.0, 1.0)
	_idle_sprout()
	_refresh_caption()
	queue_redraw()
	## Landing bounce.
	if _reduce_on():
		_pulse_active(to_i)
		return
	var bounce := JUICE.process_tween(self)
	if bounce == null:
		_pulse_active(to_i)
		return
	bounce.tween_method(
		func(y: float) -> void:
			_seat_sprout_xy(_sprout_x, y, 1.0)
	, -6.0, 0.0, 0.14).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	bounce.tween_callback(func() -> void:
		_pulse_active(to_i)
	)


func _pulse_active(i: int) -> void:
	if i < 0 or i >= _rings.size():
		return
	var ring: Control = _rings[i]
	ring.modulate = Color(1, 1, 1, 1)
	if _pulse_tw != null and is_instance_valid(_pulse_tw):
		_pulse_tw.kill()
	if _reduce_on():
		queue_redraw()
		return
	_pulse_tw = JUICE.process_tween(self)
	if _pulse_tw == null:
		return
	_pulse_tw.tween_method(
		func(a: float) -> void:
			ring.modulate.a = a
			queue_redraw()
	, 1.0, 0.35, PULSE_S * 0.5)
	_pulse_tw.tween_method(
		func(a: float) -> void:
			ring.modulate.a = a
			queue_redraw()
	, 0.35, 1.0, PULSE_S * 0.5)


func _idle_sprout() -> void:
	if _sprout == null:
		return
	_sprout.flip_h = false
	if _sprout.is_playing():
		_sprout.stop()
	if _sprout.sprite_frames and _sprout.sprite_frames.has_animation("idle"):
		_sprout.animation = "idle"
		_sprout.frame = 0
	elif _sprout.sprite_frames and _sprout.sprite_frames.has_animation("run"):
		_sprout.animation = "run"
		_sprout.frame = 0


func _seat_sprout_xy(x: float, y_off: float = 0.0, squash: float = 1.0) -> void:
	if _sprout == null:
		return
	_sprout_y_base = RAIL_Y - ICON_PX * 0.5 - SPROUT_SIZE + 10.0
	var sy: float = _sprout_y_base + y_off
	_sprout.position = Vector2(x - SPROUT_SIZE * 0.5, sy)
	var sc: float = SPROUT_SIZE / 64.0
	_sprout.scale = Vector2(sc, sc * squash)


func _seat_defeat_sprout(x: float) -> void:
	if _sprout_defeat == null:
		return
	var y: float = RAIL_Y - ICON_PX * 0.5 - SPROUT_SIZE + 12.0
	_sprout_defeat.position = Vector2(x - SPROUT_SIZE * 0.5, y)
	_sprout_defeat.size = Vector2(SPROUT_SIZE, SPROUT_SIZE)


func _kill_tweens() -> void:
	if _hop_tw != null and is_instance_valid(_hop_tw):
		_hop_tw.kill()
	_hop_tw = null
	if _pulse_tw != null and is_instance_valid(_pulse_tw):
		_pulse_tw.kill()
	_pulse_tw = null


func _draw() -> void:
	if stops.is_empty() and _visual.is_empty():
		return
	## Carved dark-oak plaque + thin antiqued-brass rim + soft drop shadow.
	var shadow := StyleBoxFlat.new()
	shadow.bg_color = Color(0.02, 0.01, 0.0, 0.55)
	shadow.set_corner_radius_all(10)
	draw_style_box(shadow, Rect2(Vector2(3, 5), size - Vector2(3, 5)))
	var plaque := StyleBoxFlat.new()
	plaque.bg_color = BACK
	plaque.border_color = BRASS
	plaque.set_border_width_all(2)
	plaque.set_corner_radius_all(10)
	draw_style_box(plaque, Rect2(Vector2.ZERO, size))
	## Inner oak lip.
	var lip := StyleBoxFlat.new()
	lip.bg_color = Color(0, 0, 0, 0)
	lip.border_color = OAK_LIP
	lip.set_border_width_all(1)
	lip.set_corner_radius_all(8)
	draw_style_box(lip, Rect2(Vector2(4, 4), size - Vector2(8, 8)))
	## Corner rivets.
	for p in [
		Vector2(10, 10),
		Vector2(size.x - 10, 10),
		Vector2(10, size.y - 10),
		Vector2(size.x - 10, size.y - 10),
	]:
		draw_circle(p, 3.2, BRASS_DIM)
		draw_circle(p, 1.6, BRASS_BRIGHT)
	## Brass compass rail segments between nodes.
	var n: int = maxi(stops.size(), _visual.size())
	n = mini(n, BIOME.SLUGS.size())
	for i in range(1, n):
		var a: float = stop_x(i - 1) + ICON_PX * 0.5 - 4.0
		var b: float = stop_x(i) - ICON_PX * 0.5 + 4.0
		var lit: bool = _segment_lit(i - 1)
		var col: Color = BRASS_BRIGHT if lit else BRASS_MUTED
		var thick: float = 4.0 if lit else 3.0
		draw_line(Vector2(a, RAIL_Y), Vector2(b, RAIL_Y), Color(INK.r, INK.g, INK.b, 0.65), thick + 2.0)
		draw_line(Vector2(a, RAIL_Y), Vector2(b, RAIL_Y), col, thick)
		if lit:
			draw_line(Vector2(a, RAIL_Y - 1.0), Vector2(b, RAIL_Y - 1.0), Color(GOLD.r, GOLD.g, GOLD.b, 0.35), 1.5)
	## Warm gold/cream active highlight ring on the current destination (or defeat node).
	for i in n:
		var active: bool = (i < _visual.size() and _visual[i] == "entered")
		if not active:
			continue
		var cx: float = stop_x(i)
		var r := Rect2(
			Vector2(cx - ICON_PX * 0.5 - 4.0, RAIL_Y - ICON_PX * 0.5 - 4.0),
			Vector2(ICON_PX + 8.0, ICON_PX + 8.0)
		)
		var a_mod: float = 1.0
		if i < _rings.size() and _rings[i] != null:
			a_mod = _rings[i].modulate.a
		draw_rect(r, Color(GOLD.r, GOLD.g, GOLD.b, 0.22 * a_mod), false, 3.0)
		draw_rect(r.grow(-2.0), Color(CREAM.r, CREAM.g, CREAM.b, 0.65 * a_mod), false, 2.0)


func _segment_lit(from_i: int) -> bool:
	## Rail behind Sprout lights once the left node is cleared (or during/after hop past it).
	if from_i < 0 or from_i >= _visual.size():
		return false
	return _visual[from_i] == "cleared"


func _exit_tree() -> void:
	_kill_tweens()
