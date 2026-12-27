extends "res://scripts/cabin/cabin_room.gd"
## Loft: bed (quit), trunk, cat, telescope.

var cat_sleep: AnimatedSprite2D
var new_tag: TextureRect

const CAT_SLEEP := Vector2(176, 196)
const CAT_RUB := Vector2(180, 196)

var _cat_bob: float = 0.0
## Cabin slice 3: the cat's chest rises and falls about one art pixel, slowly.
const CAT_BREATH_S := 3.4
const CAT_BREATH_RISE := 0.1
## The floor hatch back down to the Workshop, in room px (the dark opening in the art).
const HATCH_HOLE := Rect2(56, 804, 196, 64)
var hatch_cue: Control


func _build_special() -> void:
	var flames: Array = extra.get("anchors", {}).get("loft", {}).get("flame", [])
	for f in flames:
		if f is Array and f.size() >= 2:
			_candle(Vector2(float(f[0]), float(f[1])))
	cat_sleep = KIT.anim_sprite(
		["props/cat_sleep_f0.png", "props/cat_sleep_f1.png"],
		"z", 1000.0 / 900.0, true, CAT_SLEEP
	)
	cat_sleep.z_index = 3
	add_child(cat_sleep)
	if cat_sleep.sprite_frames:
		cat_sleep.play("z")
		var sf: SpriteFrames = cat_sleep.sprite_frames
		if not sf.has_animation("rub"):
			sf.add_animation("rub")
			sf.set_animation_loop("rub", false)
			sf.set_animation_speed("rub", 1000.0 / 180.0)
			for i in 4:
				var tex: Texture2D = KIT.load_tex("props/cat_rub_f%d.png" % i)
				if tex:
					sf.add_frame("rub", tex)
		if not cat_sleep.animation_finished.is_connected(_on_cat_anim_finished):
			cat_sleep.animation_finished.connect(_on_cat_anim_finished)
	new_tag = KIT.tex_rect("fx/new_tag.png", Vector2(126, 182), Vector2(16, 10), 5)
	new_tag.visible = false
	add_child(new_tag)
	_build_cozy()


## Cabin slice 3: motes in the moonlight, and a hatch that reads as the way down.
func _build_cozy() -> void:
	## Pale specks falling slowly through the beam from the round window to its pool.
	_motes("MoonMotes", {
		"spawn": Rect2(640, 190, 440, 620),
		"count": 12,
		"vel": Vector2(-2, 6),
		"vel_jitter": Vector2(3, 3),
		"sway_px": 8.0,
		"sway_hz": 0.1,
		"life": Vector2(7.0, 12.0),
		"color_from": Color(0.78, 0.86, 1.0),
		"color_to": Color(0.62, 0.72, 1.0),
		"alpha": Vector2(0.3, 0.56),
		"twinkle_hz": 0.2,
	}, 6)
	_build_hatch_cue()


## The hatch: Workshop lamplight glowing up through the opening, a brass rim around it,
## and a plaque on the lid with the room's name and an arrow down.
func _build_hatch_cue() -> void:
	hatch_cue = Control.new()
	hatch_cue.name = "HatchCue"
	hatch_cue.position = HATCH_HOLE.position
	hatch_cue.size = HATCH_HOLE.size
	hatch_cue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hatch_cue.z_index = 2
	hatch_cue.draw.connect(_draw_hatch_rim)
	add_child(hatch_cue)
	cozy["HatchCue"] = hatch_cue
	var glow: Control = _glow("HatchGlow", HATCH_HOLE, {
		"color": Color(1.0, 0.72, 0.32),
		"band_alpha": 0.085,
		"bands": 4,
		"breath": 0.3,
		"period": 2.8,
		"shape": "rise",
	}, 2)
	_tie_sign("Hatch", glow)
	var p: Control = _add_plaque("Hatch", "cabin.hot.hatch", HATCH_HOLE.get_center().x, 740.0, Vector2.DOWN, 20)
	if p != null:
		p.z_index = 4


func _draw_hatch_rim() -> void:
	var w: float = hatch_cue.size.x
	var h: float = hatch_cue.size.y
	var brass := Color("d9a441")
	var dark := Color("1a100a")
	## A brass frame set into the floor around the opening.
	for r in [Rect2(-8, -8, w + 16, 8), Rect2(-8, h, w + 16, 8), Rect2(-8, 0, 8, h), Rect2(w, 0, 8, h)]:
		hatch_cue.draw_rect(r, dark)
	for r in [Rect2(-4, -4, w + 8, 4), Rect2(-4, h, w + 8, 4), Rect2(-4, 0, 4, h), Rect2(w, 0, 4, h)]:
		hatch_cue.draw_rect(r, brass)
	for c in [Vector2(-4, -4), Vector2(w, -4), Vector2(-4, h), Vector2(w, h)]:
		hatch_cue.draw_rect(Rect2(c, Vector2(4, 4)), Color("f6dc8a"))


func _process(delta: float) -> void:
	if cat_sleep == null or cat_sleep.animation != "z":
		return
	var rest: Vector2 = CAT_SLEEP * KIT.PX
	if COZY.motion_off(self, cabin):
		cat_sleep.scale = Vector2.ONE
		cat_sleep.position = rest
		return
	_cat_bob += minf(delta, 0.1)
	## Breathing: the body swells upward from the basket and settles, feet never moving.
	var k: float = 0.5 - 0.5 * cos(_cat_bob * TAU / CAT_BREATH_S)
	var rise: float = CAT_BREATH_RISE * k
	var h: float = 48.0
	if cat_sleep.sprite_frames != null and cat_sleep.sprite_frames.get_frame_count("z") > 0:
		h = float(cat_sleep.sprite_frames.get_frame_texture("z", 0).get_height())
	cat_sleep.scale = Vector2(1.0, 1.0 + rise)
	cat_sleep.position = rest + Vector2(0.0, -h * rise)


## How far the cat's breath has lifted it right now, 0 to 1 (0 with Reduce Motion).
func cat_breath() -> float:
	if cat_sleep == null:
		return 0.0
	return clampf((cat_sleep.scale.y - 1.0) / CAT_BREATH_RISE, 0.0, 1.0)


func play_rub() -> bool:
	if not _rub_ready():
		return false
	cat_sleep.scale = Vector2.ONE
	cat_sleep.position = CAT_RUB * KIT.PX
	cat_sleep.play("rub")
	return true


func pose_rub_frame(frame_i: int) -> void:
	if not _rub_ready():
		return
	var count := cat_sleep.sprite_frames.get_frame_count("rub")
	cat_sleep.scale = Vector2.ONE
	cat_sleep.position = CAT_RUB * KIT.PX
	cat_sleep.play("rub")
	cat_sleep.pause()
	cat_sleep.frame = clampi(frame_i, 0, count - 1)


func _rub_ready() -> bool:
	if cat_sleep == null or cat_sleep.sprite_frames == null:
		return false
	if not cat_sleep.sprite_frames.has_animation("rub"):
		return false
	return cat_sleep.sprite_frames.get_frame_count("rub") > 0


func _on_cat_anim_finished() -> void:
	if cat_sleep == null or cat_sleep.animation != "rub":
		return
	cat_sleep.position = CAT_SLEEP * KIT.PX
	if cat_sleep.sprite_frames and cat_sleep.sprite_frames.has_animation("z"):
		cat_sleep.play("z")


func _refresh_doors() -> void:
	if cabin and cabin.has_method("trunk_has_unread"):
		new_tag.visible = cabin.trunk_has_unread()
	var tr = spots.get("Trunk", null)
	if tr is CabinHotspot and cabin and bool(cabin.get("trunk_open")):
		tr.set_idle_tex(KIT.load_tex("props/trunk_open.png"))
		var toh: Texture2D = KIT.load_tex("props/trunk_open_hover.png")
		tr.set_hover_tex(toh if toh else KIT.load_tex("props/trunk_hover.png"))
	elif tr is CabinHotspot:
		tr.set_idle_tex(KIT.load_tex("props/trunk.png"))
		tr.set_hover_tex(KIT.load_tex("props/trunk_hover.png"))
