extends "res://scripts/cabin/cabin_room.gd"
## Front room. Fire / hero / Nib live here; cabin reparents the existing nodes in.
## Left door → study chain. Right door → trophy hall.

const NIB_HOST := preload("res://scripts/cabin/nib_host.gd")
const WILL_LEDGER := preload("res://scripts/cabin/will_ledger.gd")
## Rock overlays use measured 128×128 anchors on the Wave 1.5 Sprout (`hero_rock_f*`).
const WEARABLES_ON := true

var firefly: AnimatedSprite2D
var nib: AnimatedSprite2D
var prompt: NinePatchRect
var prompt_lab
var gear_layers: Dictionary = {}
var _prompt_rest: Vector2 = Vector2.ZERO
var _prompt_tw: Tween
## Cabin slice 2: Grandpa's Will as a standing ledger, where the radio used to be.
var will_ledger: Control


func _build_special() -> void:
	## Hide the static layout plate so only the looping Gloria jar shows,
	## seated in the radio's dedicated tube box (layout RadioFirefly origin).
	var static_ff = spots.get("RadioFirefly", null)
	var ff_origin := Vector2(166, 128)
	if static_ff is Control:
		ff_origin = (static_ff as Control).position / PX
		(static_ff as CanvasItem).visible = false
		(static_ff as CanvasItem).modulate.a = 0.0
	## Nudge 2 native px down from the old roof perch into the carved tube.
	if absf(ff_origin.y - 126.0) < 0.5:
		ff_origin.y = 128.0
	firefly = KIT.anim_sprite(
		["props/radio_firefly_f0.png", "props/radio_firefly_f1.png", "props/radio_firefly_f2.png", "props/radio_firefly_f3.png"],
		"fly", 1000.0 / 180.0, true, ff_origin
	)
	firefly.z_index = 4
	firefly.name = "RadioFireflyAnim"
	_build_firefly_glow(ff_origin)
	add_child(firefly)
	if firefly.sprite_frames:
		firefly.play("fly")
	var radio = spots.get("Radio", null)
	if radio is CabinHotspot and radio.has_method("start_idle_pulse"):
		radio.start_idle_pulse()
	## Wave 2 Priority 1: upscaled hearth rug layer (Nearest), same floor z as painted rug.
	_place_hearth_rug()
	_build_cozy()
	_build_will_ledger()
	nib = AnimatedSprite2D.new()
	nib.name = "NibSprite"
	nib.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	nib.centered = false
	## Uniform scale — never stretch Nib non-uniformly.
	nib.scale = Vector2(KIT.SCALE_MAIN_NIB, KIT.SCALE_MAIN_NIB)
	## Wave 2 Priority 1 (Nathan swap): Trophy-Hall Nib height; feet ~y=815, centre ~x=912.
	nib.position = KIT.pt(KIT.MAIN_NIB_IDLE_NATIVE.x, KIT.MAIN_NIB_IDLE_NATIVE.y)
	nib.set_meta("nib_base_scale", nib.scale)
	nib.z_index = 5
	var sf := SpriteFrames.new()
	_add_anim(sf, "idle", ["nib/nib_idle_f0.png", "nib/nib_idle_f1.png"], 1.0, true)
	_add_anim(sf, "psst", ["nib/nib_psst_f0.png", "nib/nib_psst_f1.png"], 1000.0 / 280.0, true)
	_add_anim(sf, "talk", ["nib/nib_talk_f0.png", "nib/nib_talk_f1.png", "nib/nib_talk_f2.png"], 1000.0 / 90.0, true)
	_add_anim(sf, "point", ["nib/nib_point.png"], 1.0, true)
	_add_anim(sf, "gasp", ["nib/nib_gasp.png"], 1.0, false)
	_add_anim(sf, "walk", ["nib/nib_walk_f0.png", "nib/nib_walk_f1.png", "nib/nib_walk_f2.png", "nib/nib_walk_f3.png"], 8.0, true)
	_add_anim(sf, "react", ["nib/nib_react_f0.png", "nib/nib_react_f1.png", "nib/nib_react_f2.png", "nib/nib_react_f3.png"], 10.0, false)
	_add_anim(sf, "cheer", ["nib/nib_cheer_f0.png", "nib/nib_cheer_f1.png", "nib/nib_cheer_f2.png", "nib/nib_cheer_f3.png", "nib/nib_cheer_f4.png"], 10.0, false)
	_add_anim(sf, "shrug", ["nib/nib_shrug_f0.png", "nib/nib_shrug_f1.png", "nib/nib_shrug_f2.png", "nib/nib_shrug_f3.png", "nib/nib_shrug_f4.png"], 10.0, false)
	nib.sprite_frames = sf
	add_child(nib)
	nib.play("idle")
	var nib_hot = spots.get("Nib", null)
	if nib_hot is CabinHotspot:
		nib_hot.z_index = 7
		nib_hot.idle_tex = null
		nib_hot.hover_tex = null
		nib_hot.press_tex = null
		nib_hot.texture = null
	## Package E: main Nib hides after nib_in_hall.
	if cabin != null and bool(cabin.get("nib_in_hall")):
		nib.visible = false
		if nib_hot is CanvasItem:
			(nib_hot as CanvasItem).visible = false
			if nib_hot is Control:
				(nib_hot as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt = KIT.nine("ui/dialog_box_9.png", Vector2(KIT.BUBBLE_PATCH_NATIVE, KIT.BUBBLE_PATCH_NATIVE))
	prompt.z_index = 6
	prompt.visible = false
	prompt.mouse_filter = Control.MOUSE_FILTER_STOP
	prompt.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	prompt.gui_input.connect(_on_prompt_input)
	add_child(prompt)
	prompt_lab = KIT.label("nib.prompt", KIT.BUBBLE_FONT, KIT.INK)
	prompt.add_child(prompt_lab)
	_fit_prompt()


## Cabin slice 3: the hearth breathes, dust hangs in the firelight, and the two picture
## signs sway over doors that now carry their names.
func _build_cozy() -> void:
	## Warm light around the mouth of the fireplace and out across the floor in front.
	_glow("HearthGlow", Rect2(40, 536, 656, 368), {
		"color": Color(1.0, 0.5, 0.18),
		"band_alpha": 0.06,
		"bands": 4,
		"breath": 0.4,
		"period": 3.4,
		"flicker": 0.12,
	}, 2)
	_motes("DustMotes", {
		"spawn": Rect2(140, 150, 1280, 600),
		"count": 14,
		"vel": Vector2(7, -3),
		"vel_jitter": Vector2(4, 3),
		"sway_px": 10.0,
		"sway_hz": 0.12,
		"life": Vector2(7.0, 12.0),
		"color_from": Color(1.0, 0.9, 0.68),
		"color_to": Color(1.0, 0.82, 0.55),
		"alpha": Vector2(0.24, 0.46),
		"twinkle_hz": 0.25,
	}, 6)
	_sway_sign("SignStudy", "LeftDoor", 0.0)
	_sway_sign("SignHall", "SideDoor", 1.9)
	_add_plaque("LeftDoor", "cabin.hot.door_study", 88.0, 500.0)
	_add_plaque("SideDoor", "cabin.hot.door_hall", 1544.0, 500.0)


## The firefly jar in the radio: a soft halo that swells and dims, and a few glints
## of her light drifting around the jar.
func _build_firefly_glow(jar_native: Vector2) -> void:
	var mid: Vector2 = jar_native * PX + Vector2(24, 32)
	_glow("FireflyGlow", Rect2(mid - Vector2(56, 56), Vector2(112, 112)), {
		"color": Color(0.72, 1.0, 0.35),
		"band_alpha": 0.06,
		"bands": 3,
		"breath": 0.45,
		"period": 2.6,
		"row": 4.0,
	}, 4)
	_motes("FireflyGlints", {
		"spawn": Rect2(mid - Vector2(36, 44), Vector2(72, 72)),
		"count": 3,
		"vel": Vector2(0, -4),
		"vel_jitter": Vector2(5, 3),
		"sway_px": 8.0,
		"sway_hz": 0.3,
		"life": Vector2(3.0, 5.0),
		"color_from": Color(0.85, 1.0, 0.45),
		"color_to": Color(0.6, 0.95, 0.3),
		"alpha": Vector2(0.4, 0.75),
		"twinkle_hz": 0.6,
	}, 5)


## The standing Will ledger. It reports as the "Will" hotspot, so the cabin opens the Will
## the same way the Study's does, and it shows the Will's hover label.
func _build_will_ledger() -> void:
	will_ledger = WILL_LEDGER.new()
	will_ledger.setup(cabin)
	add_child(will_ledger)
	spots["WillLedger"] = will_ledger
	will_ledger.activated.connect(func() -> void:
		hotspot_activated.emit("Will")
	)
	will_ledger.hovered.connect(func(hit: Control) -> void:
		hotspot_hovered.emit("WillLedger", "cabin.hot.will", hit)
	)
	will_ledger.unhovered.connect(func() -> void:
		hotspot_unhovered.emit("WillLedger")
	)
	if cabin != null and cabin.has_method("will_ledger_facts"):
		will_ledger.set_facts(cabin.will_ledger_facts())


func _place_hearth_rug() -> void:
	## Extracted from room_main.png and scaled ×1.3 about centre ~(115, 946).
	var tex: Texture2D = KIT.load_tex("props/hearth_rug.png")
	if tex == null:
		return
	var rug := TextureRect.new()
	rug.name = "HearthRug"
	rug.texture = tex
	rug.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rug.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rug.stretch_mode = TextureRect.STRETCH_KEEP
	rug.mouse_filter = Control.MOUSE_FILTER_IGNORE
	## Screen centre (115, 946), size 294×109 → top-left (115−147, 946−54) = (−32, 892).
	rug.position = Vector2(-32, 892)
	rug.size = Vector2(294, 109)
	rug.z_index = 1
	add_child(rug)


func _add_anim(sf: SpriteFrames, anim: String, rels: Array, fps: float, loop: bool) -> void:
	sf.add_animation(anim)
	sf.set_animation_speed(anim, fps)
	sf.set_animation_loop(anim, loop)
	for rel in rels:
		var tex: Texture2D = KIT.load_tex(str(rel))
		if tex:
			sf.add_frame(anim, tex)


func set_gate(on: bool) -> void:
	prompt.visible = on
	prompt.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	if on:
		_fit_prompt()
	if nib and nib.sprite_frames:
		nib.play("psst" if on else "idle")


func _fit_prompt() -> void:
	if prompt == null or prompt_lab == null:
		return
	var t: String = KIT.copy_text("nib.prompt")
	KIT.fit_bubble(prompt, prompt_lab, t, KIT.BUBBLE_FONT)
	_place_prompt()
	_bob_prompt()


func _place_prompt() -> void:
	if prompt == null or nib == null:
		return
	var want := Vector2(nib.position.x + 12.0 * PX * nib.scale.x, nib.position.y)
	var view := Vector2(KIT.ROOM_W, KIT.ROOM_H)
	_prompt_rest = KIT.place_bubble(prompt.size, want, view)
	prompt.position = _prompt_rest


func _bob_prompt() -> void:
	if prompt == null:
		return
	if _prompt_tw:
		_prompt_tw.kill()
	_prompt_tw = create_tween()
	_prompt_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_prompt_tw.set_loops()
	_prompt_tw.tween_property(prompt, "position:y", _prompt_rest.y - 2.0 * PX, 0.6)
	_prompt_tw.tween_property(prompt, "position:y", _prompt_rest.y, 0.6)


func _on_prompt_input(event: InputEvent) -> void:
	if not prompt.visible:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		hotspot_activated.emit("Nib")
		accept_event()


func _refresh_doors() -> void:
	var hall_open: bool = cabin != null and cabin.is_room_unlocked("hall")
	var study_open: bool = cabin != null and cabin.is_room_unlocked("study")
	var side = spots.get("SideDoor", null)
	if side is CabinHotspot:
		side.tag_key = "cabin.hot.door_hall" if hall_open else "cabin.hot.door_locked"
		side.set_locked(not hall_open, KIT.load_tex("doors/side_door_locked.png"))
		if hall_open:
			var closed: Texture2D = KIT.load_tex("doors/side_door_closed.png")
			side.locked_tex = null
			side.hover_tex = KIT.load_tex("doors/side_door_hover.png")
			if side.hover_tex == null:
				side.hover_tex = closed
			side.set_idle_tex(closed)
	var left = spots.get("LeftDoor", null)
	if left is CabinHotspot:
		left.tag_key = "cabin.hot.door_study" if study_open else "cabin.hot.door_locked"
		left.set_locked(not study_open, KIT.load_tex("doors/side_door_locked.png"))
		left.flip_h = true
		if study_open:
			var closed_l: Texture2D = KIT.load_tex("doors/side_door_closed.png")
			left.locked_tex = null
			left.hover_tex = KIT.load_tex("doors/side_door_hover.png")
			if left.hover_tex == null:
				left.hover_tex = closed_l
			left.set_idle_tex(closed_l)
	_plaque_text("SideDoor", "cabin.hot.door_hall", hall_open)
	_plaque_text("LeftDoor", "cabin.hot.door_study", study_open)
	## Package A: centre RunDoor (Toward the Outpost) removed from layout.
	_refresh_gear()


func _refresh_gear() -> void:
	if cabin == null:
		return
	var worn: Dictionary = cabin.gear_worn
	for piece in ["helm", "cap", "goggles", "rope"]:
		var n: String = "Gear_%s" % piece
		var hs = spots.get(n, null)
		if hs == null:
			continue
		if not WEARABLES_ON:
			hs.visible = false
			hs.mouse_filter = Control.MOUSE_FILTER_IGNORE
			continue
		var slot: String = str(extra.get("gear_slots", {}).get(piece, ""))
		var on: bool = str(worn.get(slot, "")) == piece
		hs.visible = true
		hs.modulate = Color(0.45, 0.45, 0.5, 0.85) if on else Color.WHITE
